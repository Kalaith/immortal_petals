extends RefCounted
## What has hurt her, by source: an officer's id, a kind of soldier
## (Trooper.NAMES), or one of OTHERS. A lost battle says which was worst and
## what answers it (`wounds_*` and `answer_*` in text_battle.json).
const Catalog = preload("res://scripts/core/catalog.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

const OTHERS: Array[String] = ["wave", "ground", "jar", "brazier", "lightning", "ward", "line", "side", "gust"]


static func sources() -> Array:
	return Catalog.officers().map(func(one: Dictionary) -> String: return one.id) + Catalog.disciple_ids() + Trooper.NAMES + OTHERS


static func add(sim: RefCounted, source: String, amount: float) -> void:
	sim.wounds[source] = float(sim.wounds.get(source, 0.0)) + amount


## {source, share} of the worst, or {} when nothing is known.
static func worst(wounds: Dictionary) -> Dictionary:
	var found: String = ""
	var all: float = 0.0
	for source: String in wounds:
		all += float(wounds[source])
		if found.is_empty() or float(wounds[source]) > float(wounds[found]):
			found = source
	return {} if found.is_empty() or all <= 0.0 else {"source": found, "share": float(wounds[found]) / all}
