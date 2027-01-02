extends RefCounted
## The next useful thing to do. `next` gives {id} and whatever its words need:
## the `land` the road goes to, `who` it is about, the `realm` she is to reach,
## and for a goal nobody is strong enough for yet what the nearest of them still
## `lack`s. The words are `aim_*` and `lack_*` in text_sect.json.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")


static func next(run: RefCounted) -> Dictionary:
	if run.captured.is_empty():
		return {"id": "ford"}
	if run.finished():
		return _after_the_last(run)
	for id: String in run.roster:
		if (run.realm_of(id) == 0 or Chapters.behind(run) > 0) and run.breakthrough_block(id).is_empty():
			return _breaks_through(run, id)
	if run.best_realm() == 0:
		if int(run.buildings.alchemy) == 0:
			return {"id": "alchemy"}
		if run.pills == 0 and run.herbs >= Balance.integer("pill_herbs"):
			return {"id": "pill"}
	if not run.guests.is_empty():
		var block: String = run.heal_block(run.guests[0])
		if block in ["", "lodge"]:
			return {"id": "heal" if block.is_empty() else "lodge", "who": run.guests[0]}
	var land: Dictionary = Chapters.open_lands(run)[0]
	if run.territory_block(land.id).is_empty():
		return {"id": "land", "land": land.id}
	return _needs(run, "land_realm", int(land.needs.realm), land.id)


static func _after_the_last(run: RefCounted) -> Dictionary:
	for id: String in run.roster:
		if run.realm_of(id) >= Catalog.highest_realm() and not run.heaven.has(id):
			return {"id": "heaven", "who": id}
	# Nobody has been up there, and nobody could go yet.
	if run.heaven.is_empty():
		for id: String in run.roster:
			if run.breakthrough_block(id).is_empty():
				return _breaks_through(run, id)
		return _needs(run, "heaven_far", Catalog.highest_realm(), Catalog.trial().id)
	return {"id": "done" if run.works.size() == Catalog.works().size() else "grounds"}


static func _breaks_through(run: RefCounted, id: String) -> Dictionary:
	return {"id": "breakthrough", "who": id, "realm": run.realm_of(id) + 1}


static func _needs(run: RefCounted, aim: String, realm: int, land: String) -> Dictionary:
	var who: String = nearest(run)
	return {"id": aim, "land": land, "realm": realm, "who": who, "lack": lack(run, who)}


## Whoever is furthest along: the highest realm, then the most qi.
static func nearest(run: RefCounted) -> String:
	var best: String = ""
	for id: String in run.roster:
		if best.is_empty() or run.realm_of(id) > run.realm_of(best) or (run.realm_of(id) == run.realm_of(best) and int(run.roster[id].qi) > int(run.roster[best].qi)):
			best = id
	return best


## What stands between her and her next realm: {id, count, realm}, `id` being
## "ready", "peak", "land", "qi", "pills", or "herbs" when there are too few to
## brew the pills from.
static func lack(run: RefCounted, who: String) -> Dictionary:
	var block: String = run.breakthrough_block(who)
	var found: Dictionary = {"id": "ready" if block.is_empty() else block, "count": 0, "realm": mini(run.realm_of(who) + 1, Catalog.highest_realm())}
	var wants: Dictionary = run.next_realm(who)
	match block:
		"land":
			found.count = int(wants.captured) - run.captured.size()
		"qi":
			found.count = int(wants.qi) - int(run.roster[who].qi)
		"pills":
			found.count = int(wants.pills) - run.pills
			var herbs: int = found.count * Balance.integer("pill_herbs") - run.herbs
			if herbs > 0:
				found.merge({"id": "herbs", "count": herbs}, true)
	return found
