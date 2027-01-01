extends RefCounted
## A field cut in two (the "fronts" job of jobs.gd). She leads one side and a
## sister keeps the other, and they may change places from any distance. A side
## left alone falls back to its last camp and is pressed there by bands from the
## next stronghold: it holds, does not win, and cannot hold for ever. A side is won
## when its strongholds are, and its gate to the common ground opens; once both
## are, everyone is together again.
##
## `fronts` in territories.json is {wall (x between the sides), head (y above
## which the ground is common), sides: [{id, name, start}, {...}]}; a gate that
## `opens` by a side's id opens when the side is won.
##
## The simulation's `sides` is empty in every other battle, before and after, or
## two of {id, name, start, post (camp held last, -1 for the start), way (the
## flood to the start), won, steady (1 to 0), alone (seconds), next (seconds to
## the next band), sent, warned}.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Flood = preload("res://scripts/rules/battle/flood.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")


## Last of all, when everybody of ours has been stood at the start.
static func set_out(sim: RefCounted) -> void:
	if not sim.land.has("fronts"):
		return
	var keeper: Fighter = null
	for one: Fighter in sim.fighters:
		if one.team == Fighter.OURS and not one.is_hero and int(one.stats.realm) >= int(sim.land.needs.realm):
			keeper = one
			break
	if keeper == null:
		# Nobody to keep the other side, so there is none: one field, every gate open.
		for gate: Dictionary in sim.gates:
			Posts.open_gate(sim, gate)
		return
	for plan: Dictionary in sim.land.fronts.sides:
		var start: Vector2 = Balance.vec(plan.start)
		sim.sides.append({"id": plan.id, "name": plan.name, "start": start, "post": -1, "way": sim.ways.lay(start), "won": false, "steady": 1.0, "alone": 0.0,
			"next": float(sim.rules.fronts.first), "sent": 0, "warned": false})
	var far: Dictionary = sim.sides[1 - side_of(sim, sim.hero.pos)]
	_stand(sim, keeper, far.start)
	var every: int = 0
	for one: Trooper in sim.troops:
		if one.team == Fighter.OURS:
			every += 1
			if every % 2 == 0:
				_stand(sim, one, far.start + (one.pos - sim.hero.pos))
				one.home = one.pos


static func _stand(sim: RefCounted, one: RefCounted, at: Vector2) -> void:
	one.pos = sim.keep_clear(at, 0.6)
	one.prev = one.pos


## Which side a spot belongs to. Common ground belongs to whichever is won.
static func side_of(sim: RefCounted, at: Vector2) -> int:
	if at.y < float(sim.land.fronts.head) and not sim.sides.is_empty():
		return 0 if sim.sides[0].won else 1
	return 0 if at.x < float(sim.land.fronts.wall) else 1


## Whether a spot lies on the side she is not on.
static func away(sim: RefCounted, at: Vector2) -> bool:
	return not sim.sides.is_empty() and side_of(sim, at) != side_of(sim, sim.hero.pos)


## The side she is not on, or {}.
static func other(sim: RefCounted) -> Dictionary:
	return {} if sim.sides.is_empty() else sim.sides[1 - side_of(sim, sim.hero.pos)]


## Who can take the lead on the side she is not on, or null.
static func keeper(sim: RefCounted) -> Fighter:
	for one: Fighter in sim.fighters:
		if one.team == Fighter.OURS and not one.is_hero and not one.friend and one.standing() and away(sim, one.pos) and int(one.stats.realm) >= int(sim.land.needs.realm):
			return one
	return null


static func post(sim: RefCounted, at: Vector2) -> Vector2:
	var side: Dictionary = sim.sides[side_of(sim, at)]
	return side.start if int(side.post) < 0 else sim.camps[side.post].pos + Vector2(0, float(sim.camps[side.post].radius) * 0.4)


## Where to head from `from` to come back to the post of that side.
static func back(sim: RefCounted, from: Vector2, to: Vector2) -> Vector2:
	if Ways.passable(sim, from, to):
		return to
	var side: Dictionary = sim.sides[side_of(sim, from)]
	return sim.ways._next(side.way, from) if int(side.post) < 0 else sim.ways.next_to_place(side.post, from)


## The strongholds of a side that it takes to win it, by their places in `camps`.
static func holds(sim: RefCounted, side: Dictionary) -> Array[int]:
	var found: Array[int] = []
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if camp.kind == "stronghold" and not camp.optional and sim.sides[0 if camp.pos.x < float(sim.land.fronts.wall) else 1] == side:
			found.append(index)
	return found


static func tick(sim: RefCounted) -> void:
	if sim.sides.is_empty() or not sim.duel.is_empty():
		return
	var rule: Dictionary = sim.rules.fronts
	var here: int = side_of(sim, sim.hero.pos)
	for place in 2:
		var side: Dictionary = sim.sides[place]
		if side.won:
			continue
		if place == here:
			side.steady = minf(side.steady + float(rule.led) * sim.STEP, 1.0)
			side.alone = 0.0
			side.sent = 0
			side.next = float(rule.first)
		else:
			_left_alone(sim, side, place, rule)
		if side.steady > 0.7:
			side.warned = false
		if side.steady <= 0.0:
			sim._finish("lost")
			return


static func _left_alone(sim: RefCounted, side: Dictionary, place: int, rule: Dictionary) -> void:
	side.alone += sim.STEP
	side.next -= sim.STEP
	if side.next <= 0.0:
		side.next = float(rule.every)
		_press(sim, side, rule)
	var at: Vector2 = side.start if int(side.post) < 0 else sim.camps[side.post].pos
	var about: int = 0
	for one: Trooper in sim.troops:
		if one.team == Fighter.THEIRS and one.marching and one.state != Trooper.DEAD and one.pos.distance_squared_to(at) < float(rule.near) * float(rule.near):
			about += 1
	side.steady = clampf(side.steady + (float(rule.mend) if about == 0 else -float(rule.drain) * about) * sim.STEP, 0.0, 1.0)
	if side.steady < float(rule.calls) and not side.warned:
		side.warned = true
		sim.emit("side_calls", {"side": place, "who": keeper(sim)})


## A band sets out from the nearest stronghold that can still spare one.
static func _press(sim: RefCounted, side: Dictionary, rule: Dictionary) -> void:
	var at: Vector2 = side.start if int(side.post) < 0 else sim.camps[side.post].pos
	var from: int = -1
	for index in holds(sim, side):
		var camp: Dictionary = sim.camps[index]
		if not camp.taken and int(camp.hold) * 3 > int(camp.full) and (from < 0 or camp.pos.distance_to(at) < sim.camps[from].pos.distance_to(at)):
			from = index
	if from < 0:
		return
	var left: int = int(rule.band) + int(rule.more) * int(side.sent)
	side.sent += 1
	for one: Trooper in sim.troops:
		if left > 0 and one.camp == from and one.kind == Trooper.FOOT and one.state == Trooper.WALK and not one.marching:
			one.marching = true
			left -= 1


## A camp has fallen: its side stands there from now on, and may be won.
static func taken(sim: RefCounted, index: int) -> void:
	if sim.sides.is_empty() or sim.camps[index].kind == "band" or sim.camps[index].optional:
		return
	var side: Dictionary = sim.sides[side_of(sim, sim.camps[index].pos)]
	side.post = index
	if side.won or holds(sim, side).any(func(one: int) -> bool: return not sim.camps[one].taken):
		return
	side.won = true
	side.steady = 1.0
	for gate: Dictionary in sim.gates:
		if gate.opens == side.id:
			Posts.open_gate(sim, gate)
	# Whoever was still on the road goes home with the rest.
	if sim.sides.all(func(one: Dictionary) -> bool: return one.won):
		sim.sides.clear()
		sim.emit("joined")
	else:
		sim.emit("side_won", {"side": side})


## The leads have changed: nobody is after someone a field away.
static func changed(sim: RefCounted) -> void:
	if sim.sides.is_empty():
		return
	sim.locked = null
	for one: Trooper in sim.troops:
		if one.target is Fighter:
			one.target = null


## Where she can be carried when she falls: the last stronghold of her own side.
static func refuge(sim: RefCounted) -> int:
	if sim.sides.is_empty():
		return sim.refuge
	return int(sim.sides[side_of(sim, sim.hero.pos)].post)


static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = []
	if (land.get("job", "") == "fronts") != land.has("fronts"):
		return ["a field is cut in two where the job is fronts, and nowhere else"] as Array[String]
	if not land.has("fronts"):
		return found
	var plan: Dictionary = land.fronts
	if plan.sides.size() != 2 or float(plan.sides[0].start[0]) >= float(plan.wall) or float(plan.sides[1].start[0]) <= float(plan.wall):
		return ["two sides, the first to the west of the wall and the second to the east"] as Array[String]
	for index in 2:
		if not land.strongholds.any(func(hold: Dictionary) -> bool: return not hold.get("optional", false) and (float(hold.pos[0]) < float(plan.wall)) == (index == 0)):
			found.append("nothing to win on the side of " + str(plan.sides[index].name))
		if not land.gates.any(func(gate: Dictionary) -> bool: return gate.opens == plan.sides[index].id):
			found.append("no gate opens when %s is won" % plan.sides[index].name)
	if float(land.commander.pos[1]) > float(plan.head):
		found.append("the commander stands on common ground")
	return found
