extends RefCounted
## Whom the played disciple's blow is most likely meant for.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


## A place, or null when nobody is in reach before her.
static func find(sim: RefCounted) -> Variant:
	var hero: Fighter = sim.hero
	if sim.locked != null and sim.locked.pos.distance_to(hero.pos) > 0.1:
		return sim.locked.pos
	if not sim.duel.is_empty() and sim.duel.captain.pos.distance_to(hero.pos) <= sim.AIM_REACH:
		return sim.duel.captain.pos
	var found: Variant = null
	var best: float = sim.AIM_REACH
	for one: Fighter in sim.fighters:
		if one.team == Fighter.OURS or not one.standing():
			continue
		var score: float = _score(sim, one.pos) - 2.0
		if score < best:
			best = score
			found = one.pos
	for bell: Dictionary in sim.bells:
		if not bell.broken and _score(sim, bell.pos) - 3.0 < best:
			best = _score(sim, bell.pos) - 3.0
			found = bell.pos
	for one: Trooper in sim.troops:
		if one.team == Fighter.OURS or one.state == Trooper.DEAD:
			continue
		var score: float = _score(sim, one.pos) + (4.0 if one.kind == Trooper.VILLAGER else 0.0)
		if score < best:
			best = score
			found = one.pos
	return found


static func _score(sim: RefCounted, at: Vector2) -> float:
	var hero: Fighter = sim.hero
	var apart: Vector2 = at - hero.pos
	var far: float = apart.length()
	if far > sim.AIM_REACH or far < 0.05 or absf(hero.dir.angle_to(apart)) > 1.3:
		return 1000.0
	return far + absf(hero.dir.angle_to(apart)) * 2.5
