extends RefCounted
## The run between fights: with nobody near for a moment she goes light-footed,
## half as fast again. It ends the moment she strikes, dodges, is hurt or seen.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

## Ticks between two looks about her.
const LOOK: int = 6


static func tick(sim: RefCounted) -> void:
	var hero: Fighter = sim.hero
	var rule: Dictionary = sim.rules.light_foot
	var going: bool = hero.state == "free" and sim._steer.length() > 0.5
	if not going or hero.since_hurt < float(rule.after) or not sim.duel.is_empty() or not sim.trial.is_empty():
		hero.alone = 0.0
	elif sim.ticks % LOOK == 0 and _seen(sim, float(rule.near)):
		hero.alone = 0.0
	else:
		hero.alone += sim.STEP
	hero.lightness = move_toward(hero.lightness, 1.0, sim.STEP * 2.5) if hero.alone >= float(rule.after) else 0.0 if not going else move_toward(hero.lightness, 0.0, sim.STEP * 5.0)


static func pace(sim: RefCounted) -> float:
	return 1.0 + (float(sim.rules.light_foot.pace) - 1.0) * sim.hero.lightness


static func _seen(sim: RefCounted, near: float) -> bool:
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and one.standing() and one.pos.distance_to(sim.hero.pos) < near + 3.0:
			return true
	for one: Trooper in sim.troops:
		if one.team == Fighter.THEIRS and one.state != Trooper.DEAD and (one.target == sim.hero or one.pos.distance_to(sim.hero.pos) < near):
			return true
	return false
