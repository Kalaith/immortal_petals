extends RefCounted
## Junior disciples: named recruits found on the road (data/juniors.json), each
## bound to one of the disciples as her mentor. The campaign's `juniors` keeps
## them, id -> {mentor}. They are nobody's sisters: never in the roster, never
## led with, never called. Static functions that take the run.
const Catalog = preload("res://scripts/core/catalog.gd")


## Those still to be found in a land, as a battle there needs them: {id, camp}.
static func waiting(run: RefCounted, land: String) -> Array:
	return Catalog.juniors().filter(func(one: Dictionary) -> bool: return one.land == land and not run.juniors.has(one.id)).map(func(one: Dictionary) -> Dictionary: return {"id": one.id, "camp": one.camp})


## What is said on the map of whoever waits in a camp, or "".
static func rumour(run: RefCounted, land: String, camp: String) -> String:
	for one: Dictionary in waiting(run, land):
		if one.camp == camp:
			return Catalog.junior(one.id).rumour
	return ""


## Takes home those a won battle set free, `freed` being junior -> whoever did
## it. Returns the ids of those who are new.
static func welcome(run: RefCounted, land: String, freed: Dictionary, leader: String) -> Array:
	var found: Array = []
	for one: Dictionary in waiting(run, land):
		if freed.has(one.id):
			# Someone met only today, and not of the sect yet, can teach nobody.
			run.juniors[one.id] = {"mentor": freed[one.id] if run.roster.has(freed[one.id]) else leader}
			found.append(one.id)
	return found


static func mentor(run: RefCounted, id: String) -> String:
	return run.juniors[id].mentor


## Whoever a disciple taught goes on with another when she is gone.
static func pass_on(run: RefCounted, gone: String) -> void:
	for id: String in run.juniors:
		if run.juniors[id].mentor == gone:
			run.juniors[id].mentor = run.roster.keys()[0]


static func check(rules: RefCounted) -> void:
	rules.unique_ids(Catalog.juniors())
	for one: Dictionary in Catalog.juniors():
		var at: RefCounted = rules.at("people[%s]" % one.get("id", "?"))
		for key: String in ["name", "short", "title", "rumour"]:
			at.text(one, key)
		at.integer_between(one, "age", 21, 999)
		at.one_of(one, "weapon", Catalog.WEAPONS)
		at.one_of(one, "role", ["sword"])
		at.one_of(one, "how", ["rescue"])
		at.object(one, "look")
		if not Catalog.territory(one.get("land", "")).get("strongholds", []).any(func(hold: Dictionary) -> bool: return hold.id == one.get("camp", "") and hold.get("optional", false)):
			at.fail("waits in no optional stronghold")
		for key: String in ["%s_meet", "talk_%s_1"]:
			if Catalog.scene(key % one.get("id", "")).is_empty():
				at.fail("has nothing to say: scenes.json needs " + key % one.get("id", ""))


static func problems(rules: RefCounted, data: Dictionary) -> void:
	if not rules.object(data, "juniors"):
		return
	for id: Variant in data.juniors:
		var entry: Variant = data.juniors[id]
		if Catalog.junior(id).is_empty() or not entry is Dictionary:
			rules.fail("juniors names unknown %s" % str(id))
		elif not data.get("roster") is Dictionary or not data.roster.has(entry.get("mentor", "")):
			rules.fail("junior %s has no mentor" % str(id))
