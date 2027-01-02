extends RefCounted
## Holding a road (the "hold" job of jobs.gd). The enemy's companies stand in
## sight from the start, each at the head of a road, and set out one after
## another when a horn blows. They make for the gate at the end of it and mind
## only who stands in their way. Too many over the line loses the battle; the
## last to come is their commander, and with them it is won.
##
## `hold` in territories.json is {line: [[x, y], [x, y]], most, roads: {name:
## points}}; each company `comes` by one of the roads. A captain who was once
## beaten in a duel stands with her instead of against her (`instead`).
##
## The simulation's `front` is empty in every other battle, or {a, b, out (which
## way the gate lies), most, passed, order, at (place in `order` last sent, -1 at
## first), left (seconds until the next, below 0 while one is out), since,
## stock, full, posted, near}.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

## What she can set down in a breath, in turn.
const GIFTS: Array[String] = ["jar", "brazier"]
## A captain marches until she is this near.
const MEETS: float = 11.0


static func set_out(sim: RefCounted, setup: Dictionary) -> void:
	if not sim.land.has("hold"):
		return
	var plan: Dictionary = sim.land.hold
	var a: Vector2 = Balance.vec(plan.line[0])
	var b: Vector2 = Balance.vec(plan.line[1])
	var road: Array = plan.roads.values()[0]
	var gate: Vector2 = (b - a).orthogonal().normalized()
	if (Balance.vec(road[road.size() - 1]) - a).dot(gate) < 0.0:
		gate = -gate
	var order: Array[int] = []
	for index in sim.camps.size():
		if sim.camps[index].kind == "seat" or (sim.camps[index].kind == "stronghold" and not sim.camps[index].optional):
			order.append(index)
	sim.front = {"a": a, "b": b, "out": gate, "most": int(plan.most), "passed": 0, "order": order, "at": -1, "left": float(sim.rules.hold.first), "since": 0.0,
		"stock": int(sim.rules.hold.stock), "full": int(setup.allies) + int(setup.get("helpers", 0)), "posted": false, "near": 0}
	var home: Dictionary = plan.home
	sim.solids.append(Vector3(home.tea[0], home.tea[1], 5.4))
	for side: float in [-1.0, 1.0]:
		sim.solids.append(Vector3(home.gate[0] + side * 4.3, home.gate[1], 0.7))
	for step in int(setup.get("helpers", 0)):
		var one: Trooper = Crowd._enlist(sim, Fighter.OURS, sim.hero.pos + Vector2(step * 1.6 - 8.0, 4.0), false)
		one.helper = true
	for id: String in setup.get("bowed", []):
		if sim.land.strongholds.any(func(hold: Dictionary) -> bool: return hold.get("captain", "") == id and hold.has("instead")):
			befriend(sim, id, sim.hero.pos + Vector2(4.0 if sim.fighters.size() % 2 else -4.0, 3.0))


## One who was beaten fairly stands on her side from now on.
static func befriend(sim: RefCounted, id: String, at: Vector2, one: Fighter = null) -> void:
	var info: Dictionary = Catalog.officer(id).duplicate()
	info["lights"] = info.moves
	info["heavies"] = [info.moves[0], info.moves[0], info.moves[0]]
	if one == null:
		one = Fighter.new()
		sim.fighters.append(one)
	one.id = id
	one.name = info.name
	one.team = Fighter.OURS
	one.friend = true
	one.info = info
	one.stats = sim.hero.stats.duplicate()
	one.power = float(sim.hero.stats.power)
	one.speed = float(sim.hero.stats.speed)
	one.radius = 0.6 * float(info.scale)
	one.awake = true
	one.camp = -1
	one.enter("free")
	one.pos = sim.keep_clear(at, one.radius)
	one.prev = one.pos
	Crowd.muster_allies(sim, int(sim.rules.hold.friends), one.pos)
	sim.emit("befriended", {"who": one})


static func points(sim: RefCounted, camp: int) -> Array:
	return sim.land.hold.roads[sim.camps[camp].comes]


## The company that will come next, or -1.
static func next(sim: RefCounted) -> int:
	var place: int = int(sim.front.at) + 1
	return sim.front.order[place] if place < sim.front.order.size() else -1


## The company sent last, or -1.
static func latest(sim: RefCounted) -> int:
	return sim.front.order[sim.front.at] if int(sim.front.at) >= 0 else -1


static func out(sim: RefCounted, camp: int) -> bool:
	return not sim.front.is_empty() and sim.front.order.find(camp) >= 0 and sim.front.order.find(camp) <= int(sim.front.at)


## Whether a company is one of those who march, out yet or not.
static func marches(sim: RefCounted, camp: int) -> bool:
	return not sim.front.is_empty() and sim.front.order.has(camp)


## How far over the line a spot is, below 0 before it.
static func over(sim: RefCounted, at: Vector2) -> float:
	return (at - sim.front.a).dot(sim.front.out)


static func tick(sim: RefCounted) -> void:
	var front: Dictionary = sim.front
	if front.is_empty() or not sim.duel.is_empty() or not sim.outcome.is_empty():
		return
	front.since += sim.STEP
	var coming: int = next(sim)
	if coming >= 0:
		if front.left >= 0.0:
			front.left -= sim.STEP
			if front.left < 0.0:
				_send(sim, coming)
		elif sim.camps[front.order[front.at]].taken or (front.since > float(sim.rules.hold.patience) and sim.camps[coming].kind != "seat"):
			_breathe(sim)
		if front.left >= 0.0 and sim.hero.pos.distance_to(sim.camps[coming].pos) < float(sim.camps[coming].radius) + float(sim.rules.hold.shy):
			# Whoever goes to meet them has them at once.
			front.left = -1.0
			_send(sim, coming)
	front.near = 0
	var gone: bool = false
	var sent: Array = range(sim.camps.size()).map(func(camp: int) -> bool: return out(sim, camp))
	for one: Trooper in sim.troops:
		if one.team != Fighter.THEIRS or one.camp < 0 or not sent[one.camp] or one.state == Trooper.DEAD:
			continue
		front.near += 1 if one.target == sim.hero else 0
		if one.through:
			if one.pos.distance_to(_end(sim, one.camp)) < 3.0:
				one.state = Trooper.DEAD
				one.time = 99.0
				gone = true
		elif one.state != Trooper.TUMBLE and over(sim, one.pos) > 0.0:
			_cross(sim, one)
	if gone:
		sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.time < 99.0)
	if front.passed >= front.most:
		sim._finish("lost")


static func _end(sim: RefCounted, camp: int) -> Vector2:
	var road: Array = points(sim, camp)
	return Balance.vec(road[road.size() - 1])


static func _cross(sim: RefCounted, one: Trooper) -> void:
	one.through = true
	one.target = null
	if one.state != Trooper.WALK:
		one.state = Trooper.WALK
	sim.front.passed += 1
	# Gone by, they are no longer there to be beaten.
	sim.camps[one.camp].hold = maxi(int(sim.camps[one.camp].hold) - 1, 0)
	sim.emit("through", {"pos": one.pos, "passed": sim.front.passed})


static func _breathe(sim: RefCounted) -> void:
	var front: Dictionary = sim.front
	front.left = float(sim.rules.hold.breath)
	front.stock = mini(int(front.stock) + 1, int(sim.rules.hold.stock))
	front.posted = false
	# Those who were struck down are on their feet again, and back.
	var ours: int = Crowd._count(sim, Fighter.OURS)
	if ours < front.full:
		Crowd.muster_allies(sim, front.full - ours, _end(sim, front.order[0]) - front.out * 4.0)
	sim.emit("breath", {"camp": next(sim)})


static func _send(sim: RefCounted, camp: int) -> void:
	var front: Dictionary = sim.front
	front.at += 1
	front.since = 0.0
	front.left = -1.0
	sim.camps[camp].awake = true
	for one: Trooper in sim.troops:
		if one.camp == camp:
			one.marching = true
		elif one.team == Fighter.OURS:
			# They stand where they are now until this is over.
			one.home = one.pos
	front.posted = true
	sim.emit("horn", {"camp": camp})


## Where a marching soldier goes now: along the road, each in a file of their own.
static func step(sim: RefCounted, one: Trooper) -> Vector2:
	var road: Array = points(sim, one.camp)
	var side: float = (one.slot % 9 - 4) * 1.25
	while true:
		var to: Vector2 = Balance.vec(road[one.leg])
		if one.leg >= road.size() - 1:
			return to
		var way: Vector2 = to.direction_to(Balance.vec(road[one.leg + 1]))
		if one.pos.distance_to(to) > 7.0 and (one.pos - to).dot(way) < 0.0:
			return to + way.orthogonal() * side
		one.leg += 1
	return one.pos


## Whom a marching soldier turns on: who bars the way, and only a few of them.
static func choose(sim: RefCounted, one: Trooper, foes: Array) -> RefCounted:
	if one.through or one.kind == Trooper.DRUMMER:
		return null
	var wide: float = float(sim.rules.hold.minds) * (2.2 if one.kind == Trooper.ARCHER else 1.0)
	if sim.hero.standing() and one.pos.distance_to(sim.hero.pos) < wide and (one.target == sim.hero or sim.front.near < int(sim.rules.hold.most)):
		if one.target != sim.hero:
			sim.front.near += 1
		return sim.hero
	var found: RefCounted = null
	var best: float = wide * wide * 0.6
	for other: Trooper in foes:
		var far: float = one.pos.distance_squared_to(other.pos)
		if other.state != Trooper.DEAD and far < best:
			best = far
			found = other
	return found


## A captain at the head of a company. True while there is nothing to do but walk.
static func leads(sim: RefCounted, one: Fighter) -> bool:
	if not marches(sim, one.camp):
		return false
	if not out(sim, one.camp):
		one.velocity = Vector2.ZERO
		return true
	if one.state != "free" or one.pos.distance_to(sim.hero.pos) < MEETS:
		return false
	var road: Array = points(sim, one.camp)
	# They stop short of the line and wait for her there.
	var to: Vector2 = Balance.vec(road[mini(one.leg, road.size() - 1)])
	if one.pos.distance_to(to) < 3.0 and one.leg < road.size() - 1:
		one.leg += 1
	if over(sim, one.pos) > -3.0:
		one.velocity = Vector2.ZERO
		one.dir = sim._turn(one.dir, one.pos.direction_to(sim.hero.pos), 8.0 * sim.STEP)
		return true
	one.dir = sim._turn(one.dir, one.pos.direction_to(to), 8.0 * sim.STEP)
	one.velocity = one.dir * float(sim.rules.hold.pace)
	return true


## Whether something can be set down now.
static func can_set(sim: RefCounted) -> bool:
	return not sim.front.is_empty() and sim.front.left >= 0.0 and sim.front.stock > 0 and sim.hero.state == "free" and sim.duel.is_empty() and sim.outcome.is_empty()


static func gift(sim: RefCounted) -> String:
	return GIFTS[sim.props.size() % GIFTS.size()]


static func set_down(sim: RefCounted) -> bool:
	if not can_set(sim):
		return false
	var at: Vector2 = sim.keep_clear(sim.hero.pos + sim.hero.dir * 1.8, 0.6)
	var kind: String = gift(sim)
	sim.front.stock -= 1
	sim.props.append({"kind": kind, "pos": at, "used": false, "by": null})
	sim.emit("set_down", {"what": kind, "pos": at})
	return true


## Where she is needed: {camp, pos, name, near}. Where they have come furthest,
## or where the next will come to the line.
static func errand(sim: RefCounted) -> Dictionary:
	var front: Dictionary = sim.front
	var best: float = -INF
	var first: Trooper = null
	# Settled once for all of them: most of a garrison is not out yet.
	var on_road: Array = front.order.slice(0, int(front.at) + 1)
	for one: Trooper in sim.troops if front.left < 0.0 else []:
		if one.team == Fighter.THEIRS and one.state != Trooper.DEAD and not one.through and on_road.has(one.camp):
			var gone: float = over(sim, one.pos)
			if gone > best:
				best = gone
				first = one
	if first != null:
		return {"camp": first.camp, "pos": first.pos, "name": sim.camps[first.camp].name, "near": 9.0}
	var camp: int = next(sim) if front.left >= 0.0 else front.order[maxi(front.at, 0)]
	var chief: Fighter = sim.camps[camp].captain
	if front.left < 0.0 and chief != null and chief.standing():
		return {"camp": camp, "pos": chief.pos, "name": chief.name, "near": 6.0}
	return {"camp": camp, "pos": meets(sim, camp), "name": "", "near": 5.0}


## The spot where a company's road comes to the line.
static func meets(sim: RefCounted, camp: int) -> Vector2:
	var road: Array = points(sim, camp)
	for index in road.size() - 1:
		var from: float = over(sim, Balance.vec(road[index]))
		var to: float = over(sim, Balance.vec(road[index + 1]))
		if from <= 0.0 and to > 0.0:
			return Balance.vec(road[index]).lerp(Balance.vec(road[index + 1]), -from / (to - from)) - sim.front.out * 3.0
	return sim.front.a.lerp(sim.front.b, 0.5)


static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = []
	if (land.get("job", "") == "hold") != land.has("hold"):
		return ["a road is held where the job is hold, and nowhere else"] as Array[String]
	if not land.has("hold"):
		return found
	var ground: Ground = Ground.of(land)
	if ground == null:
		return ["a road cannot be held without roads"] as Array[String]
	var plan: Dictionary = land.hold
	if not plan.has("home") or not plan.home.has("tea") or not plan.home.has("gate"):
		found.append("a road that is held leads home: a tea house and a gate")
	for name: String in plan.roads:
		var road: Array = plan.roads[name]
		for index in road.size() - 1:
			if not ground.clear(Balance.vec(road[index]), Balance.vec(road[index + 1]), 5.5):
				found.append("the %s road is too narrow to march by after %s" % [name, str(road[index])])
		if (Balance.vec(road[0]) - Balance.vec(plan.line[0])).dot(Balance.vec(road[road.size() - 1]) - Balance.vec(plan.line[0])) >= 0.0:
			found.append("the %s road does not cross the line" % name)
	for hold: Dictionary in land.strongholds + [land.commander]:
		if not hold.get("optional", false) and not plan.roads.has(hold.get("comes", "")):
			found.append("%s comes by no road" % hold.name)
		if hold.has("instead") and Catalog.officer(hold.instead).is_empty():
			found.append("nobody stands in for the captain of " + str(hold.name))
	return found
