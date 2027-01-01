extends RefCounted
## What waits at the end of a road that leads nowhere else (`finds` in a land):
##   stones     offerings left at a shrine     {amount}
##   herbs      a broken cart's load           {amount}
##   spring     fills her health and spirit, once
##   traveller  says what `says` has, and joins with `friends` if any
## Marked on the map once seen, taken by walking up to it. Stones and herbs are
## brought home only from a battle that is won.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

const KINDS: Array[String] = ["stones", "herbs", "spring", "traveller"]
## Metres at which one is seen, and taken.
const SEEN: float = 26.0
const TAKEN: float = 2.6
## How near the end of a road a find must lie to be what it leads to.
const AT_END: float = 12.0


static func stand(sim: RefCounted) -> void:
	var blind: Array[Vector2] = ends(sim.land)
	for find: Dictionary in sim.land.get("finds", []):
		sim.finds.append({"kind": find.kind, "pos": Balance.vec(find.pos), "amount": int(find.get("amount", 0)), "says": find.get("says", ""), "friends": int(find.get("friends", 0)), "seen": false, "taken": false, "blind": at_end(blind, Balance.vec(find.pos))})
		if find.kind != "traveller":
			sim.solids.append(Vector3(find.pos[0], find.pos[1], 1.2))


static func tick(sim: RefCounted) -> void:
	if sim.finds.is_empty() or sim.ticks % 6 != 0 or not sim.hero.standing():
		return
	for find: Dictionary in sim.finds:
		if find.taken:
			continue
		var far: float = sim.hero.pos.distance_to(find.pos)
		if not find.seen:
			find.seen = far < SEEN and Ways.straight(sim, sim.hero.pos, find.pos)
		elif far < TAKEN:
			_take(sim, find)


static func _take(sim: RefCounted, find: Dictionary) -> void:
	find.taken = true
	match find.kind:
		"stones", "herbs":
			sim.found[find.kind] = int(sim.found.get(find.kind, 0)) + int(find.amount)
		"spring":
			sim.heal(1.0)
			sim.add_spirit(float(sim.rules.spirit_max))
		"traveller":
			Crowd.muster_allies(sim, int(find.friends), find.pos)
	sim.emit("found", {"find": find})


## Whether a find is what one of these blind roads leads to.
static func at_end(blind: Array[Vector2], at: Vector2) -> bool:
	return blind.any(func(end: Vector2) -> bool: return end.distance_to(at) < AT_END)


## Every problem with a land's blind roads: an end with nothing at it, or finds
## worth more than a quarter of what the land itself pays.
static func problems(land: Dictionary) -> Array[String]:
	var wrong: Array[String] = []
	# What waits at the end of a road that is held is home.
	var home: Array = land.get("hold", {}).get("roads", {}).values().map(func(road: Array) -> Vector2: return Balance.vec(road[-1]))
	# Nor is where a sister sets out from.
	home += land.get("fronts", {}).get("sides", []).map(func(side: Dictionary) -> Vector2: return Balance.vec(side.start))
	for at: Vector2 in ends(land):
		if home.any(func(gate: Vector2) -> bool: return gate.distance_to(at) < AT_END):
			continue
		if not land.get("finds", []).any(func(find: Dictionary) -> bool: return Balance.vec(find.pos).distance_to(at) < AT_END):
			wrong.append("nothing waits at the end of the road at %s" % at)
	for key: String in ["stones", "herbs"]:
		var worth: int = 0
		for find: Dictionary in land.get("finds", []):
			worth += int(find.get("amount", 0)) if find.kind == key else 0
		if worth > float(land.rewards[key]) * 0.25:
			wrong.append("its finds are worth too much in " + key)
	return wrong


## Where a road stops with no place and no other road there.
static func ends(land: Dictionary) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var roads: Array = land.get("roads", [])
	for road: Dictionary in roads:
		for at: Vector2 in [Balance.vec(road.points[0]), Balance.vec(road.points[-1])]:
			var blind: bool = at.distance_to(Balance.vec(land.start)) > Ground.START
			for place: Dictionary in Ground.places(land):
				blind = blind and at.distance_to(Balance.vec(place.pos)) > float(place.radius) + 6.0
			for other: Dictionary in roads:
				for index in other.points.size() - 1:
					blind = blind and (other == road or Ground.to_line(at, Balance.vec(other.points[index]), Balance.vec(other.points[index + 1])) > float(other.width) * 0.5)
			if blind:
				found.append(at)
	return found
