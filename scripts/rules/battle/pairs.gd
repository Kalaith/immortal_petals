extends RefCounted
## What two who are close do together (bonds.gd): called by the other, a sister
## casts their joint technique instead of her own, on the same call and the same
## rest. The moves are `pairs` in disciples.json. Each hit names whose element it
## carries (`of`), one after the other, so that the two meet (reactions.gd) once
## on everyone they reach. All of it is struck by the sister, at a call's strength.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")


## The technique `one` and the leader have together, or {}.
static func of(sim: RefCounted, one: Fighter) -> Dictionary:
	var hero: Fighter = sim.hero
	if one == hero or one.friend or not one.stats.get("close", []).has(hero.disciple):
		return {}
	return Catalog.pair(Bonds.key(one.disciple, hero.disciple))


static func element(one: Fighter, hit: Dictionary) -> String:
	return Catalog.disciple(hit.of).element if hit.has("of") else one.element


## One blow, with the element it was lent.
static func strike(sim: RefCounted, one: Fighter, hit: Dictionary, reach: float) -> void:
	var own: String = one.element
	one.element = element(one, hit)
	sim._strike(one, hit, reach)
	one.element = own
