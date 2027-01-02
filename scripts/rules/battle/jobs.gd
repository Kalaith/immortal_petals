extends RefCounted
## What a land asks for, by `job` in territories.json.
##
## "strongholds", when none is named: the commander waits behind a barrier that
## falls with the last stronghold still needed.
##
## "pursuit": there is no barrier, and the commander will not stand. He begins at
## the first stronghold and runs for the next once he is hurt enough, or has
## stood long enough, or the place has fallen. One not yet taken shelters and
## heals him. At his own seat there is nowhere left to run. Nothing is lost by
## being slow: he never leaves the field.
##
## "escort": someone is brought across alive (escort.gd). There is no barrier
## either, and the commander stands on the road.
##
## "bells": as strongholds, but each is held by a bell and not by a captain
## (bells.gd).
##
## "hold": they come to her, company by company (hold.gd).
##
## "fronts": two sides at once, one of them kept by a sister (fronts.gd).
##
## "ladder": duels one after another, and nobody else to fight (ladder.gd).
##
## battle_sim's `chase` is empty but in a pursuit: {stops, running, left, leave}.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Escort = preload("res://scripts/rules/battle/escort.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Relief = preload("res://scripts/rules/battle/relief.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")

const ALL: Array = ["strongholds", "pursuit", "escort", "ladder", "bells", "hold", "fronts"]
## Where in a camp he stands, beside its captain.
const BESIDE := Vector2(3.0, -2.0)


static func of(land: Dictionary) -> String:
	return land.get("job", "strongholds")


static func set_out(sim: RefCounted) -> void:
	match of(sim.land):
		"escort":
			Escort.set_out(sim)
		"ladder":
			Ladder.set_out(sim)
	if of(sim.land) != "pursuit":
		return
	var stops: Array[int] = []
	for index in sim.camps.size():
		if sim.camps[index].kind == "seat" or (sim.camps[index].kind == "stronghold" and not sim.camps[index].optional):
			stops.append(index)
	var one: Fighter = sim.commander
	# The seat's own people sleep and wake without him.
	sim.camps[one.camp].captain = null
	one.shielded = false
	sim.chase = {"stops": stops, "running": false, "left": 0.0, "leave": 0.0}
	_stand(sim, one, stops[0])
	one.pos = one.home
	one.prev = one.home


## Why a battle was lost with her still on her feet.
static func lost_by(sim: RefCounted) -> Dictionary:
	return {"line" if not sim.front.is_empty() else "side" if not sim.sides.is_empty() else "ward": 1.0}


static func tick(sim: RefCounted) -> void:
	Hold.tick(sim)
	Fronts.tick(sim)
	if sim.ward != null:
		Escort.tick(sim)
	if not sim.climb.is_empty():
		Ladder.tick(sim)


## The commander has fallen. True when that is the end of it.
static func won_by_commander(sim: RefCounted) -> bool:
	if not sim.climb.is_empty():
		Ladder.reward(sim)
	if sim.ward == null:
		return true
	var seat: int = sim.commander.camp
	sim.camps[seat].taken = true
	Crowd.rout(sim, seat)
	return false


static func _stand(sim: RefCounted, one: Fighter, camp: int) -> void:
	one.camp = camp
	one.home = sim.camps[camp].pos + BESIDE
	sim.chase.left = float(sim.rules.pursuit.patience)
	sim.chase.leave = one.hp - one.max_hp * float(sim.rules.pursuit.hurt)


static func cornered(sim: RefCounted) -> bool:
	return not sim.chase.is_empty() and sim.commander.camp == sim.chase.stops[-1] and not sim.chase.running


## True while he is on the road and minds nothing else.
static func runs(sim: RefCounted, one: Fighter) -> bool:
	if not sim.front.is_empty():
		return Hold.leads(sim, one)
	if sim.chase.is_empty() or not one.is_commander:
		return false
	var chase: Dictionary = sim.chase
	if one.awake and not chase.running:
		chase.left -= sim.STEP
	if one.state != "free":
		return false
	var fallen: bool = sim.camps[one.camp].taken
	if not chase.running:
		if one.camp == chase.stops[-1] or (chase.left > 0.0 and one.hp > chase.leave and not fallen):
			return false
		one.awake = true
		chase.running = true
		one.camp = _next(sim, one.camp)
		sim.emit("runs", {"who": one, "camp": one.camp})
	elif fallen:
		one.camp = _next(sim, one.camp)
	var goal: Vector2 = sim.camps[one.camp].pos + BESIDE
	if one.pos.distance_to(goal) < 1.5:
		chase.running = false
		if not sim.camps[one.camp].taken:
			one.hp = minf(one.hp + one.max_hp * float(sim.rules.pursuit.heal), one.max_hp)
		_stand(sim, one, one.camp)
		one.rest = 0.8
		sim.emit("sheltered", {"who": one, "camp": one.camp, "last": cornered(sim)})
		return false
	one.dir = sim._turn(one.dir, one.pos.direction_to(Ways.round_to_camp(sim, one.camp, one.pos, goal)), 12.0 * sim.STEP)
	one.velocity = one.dir * float(sim.rules.pursuit.speed)
	return true


## The next place along the road that could still shelter him, or his seat.
static func _next(sim: RefCounted, from: int) -> int:
	var stops: Array = sim.chase.stops
	for index in range(stops.find(from) + 1, stops.size()):
		if not sim.camps[stops[index]].taken:
			return stops[index]
	return stops[-1]


## What to make for now: {camp, pos, name, far}; empty when nothing is left.
## `camp` is whose road leads there.
static func errand(sim: RefCounted) -> Dictionary:
	if sim.ward != null:
		return _escort_errand(sim)
	if not sim.front.is_empty():
		var place: Dictionary = Hold.errand(sim)
		place["far"] = sim.hero.pos.distance_to(place.pos)
		return place
	if not sim.chase.is_empty():
		var one: Fighter = sim.commander
		var far: float = Ways.walk_to_her(sim, one.pos)
		return {"camp": one.camp, "pos": one.pos, "name": one.name, "near": 6.0, "far": far if far < INF else Ways.walk_to_camp(sim, one.camp, sim.hero.pos)}
	var index: int = Posts.errand(sim)
	if index < 0:
		return {}
	var camp: Dictionary = sim.camps[index]
	return {"camp": index, "pos": camp.pos, "name": camp.name, "near": float(camp.radius) + 4.0, "far": Ways.walk_to_camp(sim, index, sim.hero.pos)}


## Back to them if they are down or left behind, to whatever bars the road, or
## on ahead along it, which has no name.
static func _escort_errand(sim: RefCounted) -> Dictionary:
	var one: Fighter = sim.ward
	var found: Dictionary = {"camp": sim.commander.camp, "pos": one.pos, "name": one.name, "near": 6.0}
	if one.state == "down":
		found.near = 2.0
	elif one.pos.distance_to(sim.hero.pos) < float(sim.rules.escort.follow) - 2.0:
		found.pos = Escort.along(sim, sim.way.gone + 16.0)
		found.name = ""
		if sim.way.threat != null:
			found.pos = sim.way.threat
			found.name = sim.way.name
	found.far = sim.hero.pos.distance_to(found.pos)
	return found


## The lines of the list of goals: {key, name, tone, camp, place}. `key` is words in
## text_battle.json; `tone` is "todo", "open", "shut" or "ours".
static func goals(sim: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var hunted: bool = not sim.chase.is_empty()
	if sim.commander != null and sim.commander.struck != null:
		found.append({"key": "goal_struck", "name": sim.commander.struck.name, "place": str(ceili(sim.commander.struck_left)), "tone": "open", "camp": {}})
	if hunted:
		var how: String = "goal_catch_runs" if sim.chase.running else "goal_catch_last" if cornered(sim) else "goal_catch"
		found.append({"key": how, "name": sim.commander.name, "place": sim.camps[sim.commander.camp].name, "tone": "open", "camp": {}})
	if sim.ward != null:
		found.append({"key": "goal_ward_" + Escort.state(sim), "name": sim.ward.name, "place": str(roundi(sim.way.long - sim.way.gone)), "tone": "open", "camp": {}})
	if not sim.climb.is_empty():
		return _climb_goals(sim)
	if not sim.front.is_empty():
		var coming: int = Hold.next(sim)
		if coming >= 0 and sim.front.left >= 0.0:
			found.append({"key": "goal_next", "name": sim.camps[coming].name, "place": str(ceili(sim.front.left)), "tone": "open", "camp": {}})
	if not sim.sides.is_empty() and errand(sim).is_empty():
		found.append({"key": "goal_go_over", "name": "", "place": "", "tone": "open", "camp": {}})
	for camp: Dictionary in sim.camps:
		if camp.kind in ["outpost", "band"] or (hunted and camp.kind == "seat") or (camp.kind == "stronghold" and Fronts.away(sim, camp.pos)):
			continue
		var line: Dictionary = {"name": camp.name, "place": "", "camp": camp, "tone": "todo", "key": "goal_optional" if camp.optional else "goal_shelter" if hunted else "goal_on_road" if sim.ward != null else "goal_take"}
		if camp.kind == "seat" and not camp.taken:
			line.merge({"name": sim.commander.name, "key": "goal_commander" if sim.commander.shielded else "goal_commander_open", "tone": "shut" if sim.commander.shielded else "open"}, true)
		elif camp.taken:
			line.merge({"key": "goal_taken", "tone": "ours"}, true)
		elif Hold.marches(sim, sim.camps.find(camp)):
			if sim.front.left >= 0.0 and sim.camps.find(camp) == Hold.next(sim):
				continue
			line.key = "goal_out" if Hold.out(sim, sim.camps.find(camp)) else "goal_waits"
			line.tone = "todo" if Hold.out(sim, sim.camps.find(camp)) else "shut"
		elif camp.holds == "bell" and not Bells.of(sim, sim.camps.find(camp)).broken:
			line.key = "goal_bell"
		elif not camp.relief.is_empty() and camp.relief.state != "":
			line.key = "goal_relief" if camp.relief.state == "coming" else "goal_retake"
		found.append(line)
	return found


## Each court in turn, and how she stands with the monks.
static func _climb_goals(sim: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var next: bool = true
	for camp: Dictionary in sim.camps:
		var who: String = camp.captain.name if camp.captain != null else ""
		found.append({"key": "goal_court_won" if camp.taken else "goal_court", "name": who, "place": camp.name, "tone": "ours" if camp.taken else "open" if next else "shut", "camp": camp})
		next = next and camp.taken
	if sim.land.has("spar"):
		return found
	found.append({"key": "goal_honour" + ("_mirror" if sim.land.has("mirror") else ""), "name": "", "place": str(sim.honour), "tone": "open", "camp": {}})
	return found


## Every problem with a land's job. One who runs must be able to come to each of
## his places while every gate is still shut.
static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = Bells.problems(land) + Relief.problems(land) + Hold.problems(land) + Fronts.problems(land)
	var ground: Ground = Ground.of(land)
	if of(land) == "escort":
		var road: Array = land.get("escort", {}).get("road", [])
		if road.size() < 2:
			return ["an escort needs a road of two points or more"]
		for index in road.size() - 1:
			if ground != null and not ground.clear(Balance.vec(road[index]), Balance.vec(road[index + 1]), 1.0):
				found.append("the road of the escort leaves open ground after %s" % str(road[index]))
	if of(land) != "pursuit":
		return found
	if ground == null:
		return ["a pursuit needs roads"]
	for gate: Dictionary in land.get("gates", []):
		var made: Dictionary = Posts.place_gate(land, gate)
		ground.bar(made.pos, made.dir, made.width)
	var reached: Dictionary = ground.flood(Balance.vec(land.start))
	for place: Dictionary in land.strongholds + [land.commander]:
		if not place.get("optional", false) and not reached.has(Vector2i(Balance.vec(place.pos).round())):
			found.append("the one who runs cannot come to " + str(place.name))
	return found
