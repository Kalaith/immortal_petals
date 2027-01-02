extends RefCounted
## The edge a weapon is given at its third tempering: one of the two in
## disciples.json `edges`. The first choice costs nothing; grinding it into the
## other costs iron. Later temperings keep it.
##
## An edge changes her plain blows (light, heavy and out of a dodge) by `hits`,
## and her stats by `effects` like a dao. Techniques are not struck with an edge.
##   reach   times as far               guard   times as hard on a guard
##   bodies  so many more at full force  throw   times as far thrown
##   back    thrown fans come back, at this share of the blow
##   gather  thrown fans draw people in, at most this fast
##   daze    seconds a soldier struck does not strike back
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

const HITS: Array[String] = ["reach", "guard", "bodies", "throw", "back", "gather", "daze"]
## Her plain attacks, and what `blow_bodies` in balance.json calls each.
const PLAIN: Dictionary = {"lights": "light", "heavies": "heavy", "dash": "dash"}


static func of(id: String) -> Array:
	return Catalog.disciple(id).get("edges", [])


static func find(id: String, edge: String) -> Dictionary:
	for one: Dictionary in of(id):
		if one.id == edge:
			return one
	return {}


## 1 or 2, as the two stand in the data, and 0 for none.
static func place(id: String, edge: String) -> int:
	return of(id).find_custom(func(one: Dictionary) -> bool: return one.id == edge) + 1


static func chosen(run: RefCounted, id: String) -> String:
	return run.roster[id].get("edge", "") if run.roster.has(id) else ""


## What `edge` would cost her now: {} for the first.
static func cost(run: RefCounted, id: String) -> Dictionary:
	return {} if chosen(run, id).is_empty() else {"iron": Balance.integer("temper.regrind")}


## Why she can't have it: "", "none", "temper", "same" or "cost".
static func block(run: RefCounted, id: String, edge: String) -> String:
	if not run.roster.has(id) or find(id, edge).is_empty():
		return "none"
	if int(run.buildings.forge) < 1 or int(run.roster[id].temper) < Balance.integer("temper.edge"):
		return "temper"
	if chosen(run, id) == edge:
		return "same"
	return "" if run.can_pay(cost(run, id)) else "cost"


static func choose(run: RefCounted, id: String, edge: String) -> bool:
	if not block(run, id, edge).is_empty():
		return false
	run.pay(cost(run, id))
	run.roster[id]["edge"] = edge
	return true


## A disciple's data with her plain blows struck by this edge; the same data when
## there is none.
static func sharpen(info: Dictionary, edge: String) -> Dictionary:
	var change: Dictionary = find(info.id, edge).get("hits", {})
	if change.is_empty():
		return info
	var made: Dictionary = info.duplicate()
	for kind: String in PLAIN:
		made[kind] = info[kind].duplicate(true)
		for move: Dictionary in made[kind] if made[kind] is Array else [made[kind]]:
			for hit: Dictionary in move.hits:
				_grind(hit, change, Balance.integer("battle.blow_bodies." + PLAIN[kind]))
	return made


static func _grind(hit: Dictionary, change: Dictionary, bodies: int) -> void:
	for key: String in ["range", "radius"]:
		if hit.has(key):
			hit[key] = float(hit[key]) * float(change.get("reach", 1.0))
	for key: String in ["push", "lift"]:
		if hit.has(key):
			hit[key] = float(hit[key]) * float(change.get("throw", 1.0))
	if change.has("bodies"):
		hit["bodies"] = int(hit.get("bodies", bodies)) + int(change.bodies)
	for key: String in ["guard", "daze"]:
		if change.has(key):
			hit[key] = float(change[key])
	if hit.shape == "bolt" and change.has("back"):
		hit["returns"] = true
		hit["back"] = float(change.back)
	if hit.shape == "bolt" and change.has("gather"):
		hit["gather"] = float(change.gather)


static func check(at: RefCounted, entry: Dictionary) -> void:
	if not at.list(entry, "edges", false):
		return
	at.at("edges").unique_ids(entry.edges)
	if entry.edges.size() != 2:
		at.fail("edges must hold two to choose between")
	for edge: Dictionary in entry.edges:
		at.text(edge, "name")
		at.text(edge, "text")
		if edge.get("hits", {}).is_empty() and edge.get("effects", {}).is_empty():
			at.fail("an edge must change something")
		for key: String in edge.get("hits", {}):
			if not HITS.has(key):
				at.fail("edge with an unknown change: " + key)


static func problems(at: RefCounted, id: String, entry: Dictionary) -> void:
	var edge: Variant = entry.get("edge")
	if not edge is String or (edge != "" and (find(id, edge).is_empty() or int(entry.get("temper", 0)) < Balance.integer("temper.edge"))):
		at.fail("unknown edge, or one too early")
