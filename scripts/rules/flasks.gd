extends RefCounted
## Flasks from the alchemy pavilion: one may be taken on an expedition, and it
## is gone once they set out, however it goes. `flasks` in balance.json says what
## each costs and does, `flasks` in the run how many of each stand ready, and
## `flask` which is packed ("" for none). In a battle it is battle/flask.gd.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

## As many of a kind as the shelf holds.
const MOST: int = 9


static func ids() -> Array:
	return Balance.dict("flasks").keys()


static func cost(id: String) -> Dictionary:
	return {"herbs": Balance.integer("flasks.%s.herbs" % id)}


static func have(run: RefCounted, id: String) -> int:
	return int(run.flasks.get(id, 0))


static func can_brew(run: RefCounted, id: String) -> bool:
	return ids().has(id) and int(run.buildings.alchemy) > 0 and have(run, id) < MOST and run.can_pay(cost(id))


static func brew(run: RefCounted, id: String) -> bool:
	if not can_brew(run, id):
		return false
	run.pay(cost(id))
	run.flasks[id] = have(run, id) + 1
	return true


## Packs one for the next expedition, or none with "".
static func pack(run: RefCounted, id: String) -> void:
	run.flask = id if id.is_empty() or have(run, id) > 0 else run.flask


## Why `id` is of no use in a land: "", "none", "trial", "ladder" or "unhealed".
static func block(run: RefCounted, land: String, vows: Array, id: String) -> String:
	if id.is_empty() or have(run, id) < 1:
		return "none"
	var info: Dictionary = Catalog.territory(land)
	if info.has("trial"):
		return "trial"
	if Balance.dict("flasks." + id).has("heals"):
		# Nothing mends her on a climb, nor when she has vowed it.
		if info.get("job", "") == "ladder":
			return "ladder"
		if vows.has("unhealed"):
			return "unhealed"
	return ""


## The one that goes with them, or "".
static func carried(run: RefCounted, land: String, vows: Array) -> String:
	return run.flask if block(run, land, vows, run.flask).is_empty() else ""


## They set out: what goes with them is used up. Returns it, or "".
static func take(run: RefCounted, land: String, leader: String, vows: Array) -> String:
	var id: String = carried(run, land, vows) if run.territory_block(land, leader).is_empty() else ""
	if not id.is_empty():
		run.flasks[id] = have(run, id) - 1
		if have(run, id) < 1:
			run.flasks.erase(id)
			run.flask = ""
	return id


static func problems(rules: RefCounted, data: Dictionary) -> void:
	if rules.object(data, "flasks"):
		for id: Variant in data.flasks:
			if not ids().has(id):
				rules.fail("flasks names no flask: " + str(id))
			else:
				rules.integer_between(data.flasks, id, 1, MOST)
		if not data.get("flask") is String or (data.flask != "" and not data.flasks.has(data.flask)):
			rules.fail("flask is not one that stands ready")
