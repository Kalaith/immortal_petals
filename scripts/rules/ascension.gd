extends RefCounted
## After the tribulation: she goes on, or comes back down. The campaign's
## `heaven` keeps what was chosen, disciple id -> OPEN until the master has
## answered, then STAYED or GONE. One who has gone is no longer in the roster,
## and her gift (`gift` in disciples.json) works for everyone who remains.
const Catalog = preload("res://scripts/core/catalog.gd")

const OPEN: String = "open"
const STAYED: String = "stayed"
const GONE: String = "gone"


static func answered(run: RefCounted, id: String) -> void:
	if run.roster.has(id):
		run.heaven[id] = OPEN


## Who still waits to be told, or "".
static func waiting(run: RefCounted) -> String:
	for id: String in run.heaven:
		if run.heaven[id] == OPEN:
			return id
	return ""


static func gone(run: RefCounted) -> Array:
	return run.heaven.keys().filter(func(id: String) -> bool: return run.heaven[id] == GONE)


## She may go only if someone remains whom every land would admit.
static func may_go(run: RefCounted, id: String) -> bool:
	var needed: int = 0
	for land: Dictionary in Catalog.territories():
		needed = maxi(needed, int(land.needs.realm))
	return run.heaven.get(id, "") == OPEN and run.roster.keys().any(func(other: String) -> bool: return other != id and run.realm_of(other) >= needed)


static func go(run: RefCounted, id: String) -> bool:
	if not may_go(run, id):
		return false
	run.heaven[id] = GONE
	run.roster.erase(id)
	run.Juniors.pass_on(run, id)
	return true


static func stay(run: RefCounted, id: String) -> bool:
	if run.heaven.get(id, "") != OPEN:
		return false
	run.heaven[id] = STAYED
	return true


static func gifts(run: RefCounted) -> Array:
	return gone(run).map(func(id: String) -> Dictionary: return Catalog.disciple(id).gift)


static func problems(rules: RefCounted, data: Dictionary) -> void:
	if not rules.object(data, "heaven"):
		return
	for id: Variant in data.heaven:
		if not Catalog.disciple_ids().has(id) or data.heaven[id] not in [OPEN, STAYED, GONE]:
			rules.fail("heaven names an unknown disciple or answer")
		elif data.get("roster") is Dictionary and data.roster.has(id) == (data.heaven[id] == GONE):
			rules.fail("heaven and the roster disagree about " + str(id))
