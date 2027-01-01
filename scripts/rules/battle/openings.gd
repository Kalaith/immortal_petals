extends RefCounted
## What good timing opens for the played disciple: an attack of its own out of
## a dodge, and a finishing blow on an officer whose guard is broken.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")


## Answers a waiting light or heavy attack with one of these, if one is open.
static func answer(sim: RefCounted) -> bool:
	var hero: Fighter = sim.hero
	if hero.wanted == "heavy":
		var officer: Fighter = open_officer(sim)
		if officer != null:
			_finish(sim, officer)
			return true
	if hero.wanted in ["light", "heavy"] and _out_of_dodge(sim):
		_dash(sim)
		return true
	return false


## The last part of a dodge, and the breath after it.
static func _out_of_dodge(sim: RefCounted) -> bool:
	var hero: Fighter = sim.hero
	return hero.time >= float(sim.rules.dash_from) if hero.state == "dodge" else hero.state == "free" and hero.dodge_gap > 0.0


static func _dash(sim: RefCounted) -> void:
	var hero: Fighter = sim.hero
	# The dash is no way round the pause between two dodges.
	hero.dodge_gap = float(sim.rules.dodge_gap)
	var move: Dictionary = hero.info.dash
	if hero.dodge_rewarded:
		move = move.duplicate(true)
		for hit: Dictionary in move.hits:
			hit.dmg = float(hit.dmg) * float(sim.rules.dash_rewarded)
		sim.emit("riposte", {"pos": hero.pos})
	sim.begin_move(hero, move, "dash")
	hero.combo = 0


## The nearest officer whose guard is broken, in reach of a finishing blow.
static func open_officer(sim: RefCounted) -> Fighter:
	var found: Fighter = null
	var best: float = float(sim.rules.finish_reach)
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and one.state == "stunned" and one.pos.distance_to(sim.hero.pos) < best + one.radius:
			best = one.pos.distance_to(sim.hero.pos) - one.radius
			found = one
	return found


static func _finish(sim: RefCounted, officer: Fighter) -> void:
	var hero: Fighter = sim.hero
	var apart: Vector2 = officer.pos - hero.pos
	# She covers whatever ground there is between them, and no more.
	var move: Dictionary = hero.info.finish.duplicate()
	move.step = clampf(apart.length() - 1.7, 0.0, 6.0)
	sim.begin_move(hero, move, "finish")
	if apart.length() > 0.05:
		hero.dir = apart.normalized()
	hero.combo = 0
	hero.victim = officer


## While she gathers it, the officer cannot rise; when it falls, the officer is
## thrown and the stun is over.
static func tick(sim: RefCounted) -> void:
	var hero: Fighter = sim.hero
	var officer: Fighter = hero.victim
	if officer == null:
		return
	if hero.state != "attack" or hero.move_kind != "finish" or not officer.standing():
		hero.victim = null
	elif hero.next_hit > 0:
		hero.victim = null
		sim.emit("finish", {"who": officer, "by": hero})
		sim.hurt_fighter(officer, hero, {"dmg": float(hero.move.blow), "push": 0.0, "element": true}, hero.pos)
		sim.add_spirit(float(sim.rules.spirit_finish))
		if officer.standing():
			officer.enter("thrown")
			officer.push = hero.dir * float(sim.rules.finish_throw)
			officer.poise = officer.max_poise
	else:
		officer.time = minf(officer.time, float(sim.rules.stun_seconds) - 0.1)
