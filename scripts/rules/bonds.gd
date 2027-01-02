extends RefCounted
## Two disciples who have sat over tea together know each other a little better.
## `bonds` in the run holds pair -> teas so far, and `tea_after` how many battles
## had been fought by the last tea: the next waits for another. A pair is named
## by its two ids in the order of the alphabet ("hong+lian"), and has as many teas
## as scenes.json has conversations for it (`tea_hong_lian_1` and on).
const Catalog = preload("res://scripts/core/catalog.gd")

const JOIN: String = "+"


static func key(one: String, other: String) -> String:
	return one + JOIN + other if one < other else other + JOIN + one


static func of(pair: String) -> Array:
	return Array(pair.split(JOIN))


static func scene_id(pair: String, tea: int) -> String:
	return "tea_%s_%d" % [pair.replace(JOIN, "_"), tea]


## Teas they have had.
static func had(run: RefCounted, pair: String) -> int:
	return int(run.bonds.get(pair, 0))


## Conversations written for a pair.
static func written(pair: String) -> int:
	var count: int = 0
	while not Catalog.scene(scene_id(pair, count + 1)).is_empty():
		count += 1
	return count


## Whether they have said all there is to say, and are close.
static func close(run: RefCounted, pair: String) -> bool:
	return written(pair) > 0 and had(run, pair) >= written(pair)


## Everyone she is close to.
static func friends(run: RefCounted, id: String) -> Array:
	return run.roster.keys().filter(func(other: String) -> bool: return other != id and close(run, key(id, other)))


## Every pair at the sect that has anything to say to each other, as they joined.
static func pairs(run: RefCounted) -> Array[String]:
	var found: Array[String] = []
	var here: Array = run.roster.keys()
	for second in here.size():
		for first in second:
			var pair: String = key(here[first], here[second])
			if written(pair) > 0:
				found.append(pair)
	return found


## Those of them who have something left to say.
static func open_pairs(run: RefCounted) -> Array[String]:
	return pairs(run).filter(func(pair: String) -> bool: return not close(run, pair))


## Whether two can be asked to tea now: once for each battle come home from.
static func may_ask(run: RefCounted) -> bool:
	return run.battles > run.tea_after and not open_pairs(run).is_empty()


## The conversation a pair would have next, or "".
static func next_scene(run: RefCounted, pair: String) -> String:
	return scene_id(pair, had(run, pair) + 1) if may_ask(run) and open_pairs(run).has(pair) else ""


## They have had it: called when it is over, and not before.
static func finish(run: RefCounted, pair: String) -> bool:
	if next_scene(run, pair).is_empty():
		return false
	run.bonds[pair] = had(run, pair) + 1
	run.tea_after = run.battles
	return true


static func known(pair: Variant) -> bool:
	if not pair is String:
		return false
	var two: Array = of(pair)
	return two.size() == 2 and two[0] < two[1] and two.all(func(id: String) -> bool: return Catalog.disciple_ids().has(id))


static func problems(rules: RefCounted, data: Dictionary) -> void:
	rules.integer_between(data, "tea_after", 0, int(data.get("battles", 0)))
	if not rules.object(data, "bonds"):
		return
	for pair: Variant in data.bonds:
		if not known(pair):
			rules.fail("bonds names no pair: " + str(pair))
		else:
			rules.integer_between(data.bonds, pair, 0, 99)
