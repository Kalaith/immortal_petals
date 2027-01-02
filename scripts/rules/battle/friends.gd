extends RefCounted
## Bands from the lands the sect has helped, for a land that says `friends`.
## A land sends one once what its people had to give was found there: the
## treasure of its optional stronghold, or where there is none its gift.
##
## They stand under the same limit as the rest of ours, fight as our soldiers
## do and have had the same training. Some come with her and some each time a
## stronghold falls (balance.json `battle.friends`), in the order the lands were
## to be taken. The simulation's `friends` are {id, name, cloth, trim, came}; a
## trooper's `band` is its place among them.
const Catalog = preload("res://scripts/core/catalog.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Novices = preload("res://scripts/rules/battle/novices.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")


## Who would come to `land`, for battle_setup.
static func of(run: RefCounted, land: Dictionary) -> Array:
	var found: Array = []
	if not land.get("friends", false):
		return found
	for other: Dictionary in Catalog.territories():
		if other.id != land.id and run.captured.has(other.id) and _helped(run, other):
			found.append({"id": other.id, "name": other.name, "cloth": other.look.cloth, "trim": other.look.trim})
	return found


static func _helped(run: RefCounted, land: Dictionary) -> bool:
	var theirs: Array = land.strongholds.filter(func(hold: Dictionary) -> bool: return hold.has("treasure"))
	if theirs.is_empty():
		return land.has("gift") and run.treasures.has(land.gift)
	return theirs.all(func(hold: Dictionary) -> bool: return run.treasures.has(hold.treasure))


## Everyone who sets out with her. Nobody brings soldiers to a climb.
static func set_out(sim: RefCounted, setup: Dictionary, at: Vector2) -> void:
	for one: Dictionary in setup.get("friends", []):
		sim.friends.append(one.merged({"came": false}))
	Crowd.muster_allies(sim, maxi(int(setup.allies) - Novices.places(sim), 0) if sim.climb.is_empty() else 0, at)
	Novices.set_out(sim)
	come(sim, int(sim.rules.friends.first), at)


## Brings in up to `most` more bands, and returns the names of their lands. A
## band there is no room for waits for the next time.
static func come(sim: RefCounted, most: int, at: Vector2) -> Array:
	var names: Array = []
	for index in sim.friends.size():
		var band: Dictionary = sim.friends[index]
		if names.size() >= most:
			break
		if band.came or int(sim.rules.ally_limit) - Crowd._count(sim, Fighter.OURS) < int(sim.rules.friends.each):
			continue
		for one: Trooper in Crowd.muster_allies(sim, int(sim.rules.friends.each), at):
			one.band = index
		band.came = true
		names.append(band.name)
	return names
