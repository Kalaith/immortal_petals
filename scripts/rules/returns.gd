extends RefCounted
## Going back to a land the sect already holds: the vows that may be taken
## before setting out (`vows` in balance.json), what they are worth, and what
## waits in the optional camp now that its treasure is gone. Static functions
## that take the run.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

const MOST: int = 3
const CACHE: String = "cache"
const PRISONERS: String = "prisoners"


static func vow_ids() -> Array:
	return Balance.dict("vows").keys()


## Whether this vow can be taken for an expedition to `land`.
static func offered(run: RefCounted, land: String, vow: String) -> bool:
	return run.captured.has(land) and Balance.dict("vows").has(vow) and (vow != "alone" or run.roster.size() > 1)


## `wanted` without what cannot be taken, and no more than three.
static func allowed(run: RefCounted, land: String, wanted: Array) -> Array:
	var found: Array = []
	for vow: String in wanted:
		if offered(run, land, vow) and not found.has(vow) and found.size() < MOST:
			found.append(vow)
	return found


static func worth(vows: Array) -> float:
	var sum: float = 0.0
	for vow: String in vows:
		sum += float(Balance.dict("vows")[vow])
	return sum


## The share of a land's spoils an expedition brings home.
static func share(held: bool, vows: Array) -> float:
	return Balance.number("replay_share") + worth(vows) if held else 1.0


## Remembers the best set kept in a land.
static func keep(run: RefCounted, land: String, vows: Array) -> void:
	if not vows.is_empty() and worth(vows) > worth(run.vows_kept.get(land, [])):
		run.vows_kept[land] = vows.duplicate()


## What the optional camp of `land` holds on a return: "" while it is as it was
## the first time, CACHE, PRISONERS, or the id of a captain from another land.
static func waiting(run: RefCounted, land: String) -> String:
	if not run.captured.has(land) or run.has_unfinished_business(land) or not _has_room(land):
		return ""
	return run.returns.get(land, CACHE)


static func _has_room(land: String) -> bool:
	return Catalog.territory(land).strongholds.any(func(hold: Dictionary) -> bool: return hold.get("optional", false))


## Chosen as an expedition comes home, so that the map table can say it.
static func choose(run: RefCounted, land: String) -> void:
	var rivals: Array[String] = captains(run, land)
	var last: String = run.returns.get(land, "")
	var kinds: Array = [CACHE, PRISONERS]
	if not rivals.is_empty():
		kinds.append(rivals[run.rng.randi() % rivals.size()])
	# Never the same one twice running.
	kinds = kinds.filter(func(kind: String) -> bool: return kind != last)
	run.returns[land] = kinds[run.rng.randi() % kinds.size()]


## Captains of the other lands the sect holds; none who has joined it.
static func captains(run: RefCounted, land: String) -> Array[String]:
	var found: Array[String] = []
	for other: Dictionary in Catalog.territories():
		if other.id == land or not run.captured.has(other.id):
			continue
		for hold: Dictionary in other.strongholds:
			if hold.has("captain") and not Catalog.officer(hold.captain).has("disciple"):
				found.append(hold.captain)
	return found


static func cache_of(land: String) -> Dictionary:
	var level: float = float(Catalog.territory(land).level)
	var held: Dictionary = Balance.dict("returns.cache")
	return {"herbs": roundi(float(held.herbs) * level), "iron": roundi(float(held.iron) * level)}


## The level of the land a captain comes from.
static func home_level(officer: String) -> float:
	for land: Dictionary in Catalog.territories():
		for hold: Dictionary in land.strongholds:
			# Where they come back to is not where they come from.
			if hold.get("captain", "") == officer and not hold.get("matched", false):
				return float(land.level)
	return 1.0


static func problems(rules: RefCounted, data: Dictionary) -> void:
	var lands: Array = Catalog.territories().map(func(land: Dictionary) -> String: return land.id)
	if rules.object(data, "vows_kept"):
		for land: Variant in data.vows_kept:
			var kept: Variant = data.vows_kept[land]
			if not lands.has(land) or not kept is Array or kept.size() > MOST or not kept.all(func(vow: Variant) -> bool: return vow_ids().has(vow)):
				rules.fail("vows_kept names an unknown land or vow")
	if rules.object(data, "returns"):
		for land: Variant in data.returns:
			var kind: Variant = data.returns[land]
			if not lands.has(land) or not kind is String or (kind not in [CACHE, PRISONERS] and not Catalog.officer(kind).has("bow")):
				rules.fail("returns names an unknown land or captain")
