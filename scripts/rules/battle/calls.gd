extends RefCounted
## What the leader asks of her sisters: one runs in and casts her own technique
## where the leader is facing, or the one they have together (pairs.gd), or changes
## places with her and leads.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Pairs = preload("res://scripts/rules/battle/pairs.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


static func sisters(sim: RefCounted) -> Array[Fighter]:
	var found: Array[Fighter] = []
	for one: Fighter in sim.fighters:
		if one.team == Fighter.OURS and one != sim.hero and not one.friend and one.standing() and not Fronts.away(sim, one.pos) and not Companies.away(sim, one):
			found.append(one)
	return found


## The nearest sister rested enough to be called, or null.
static func ready(sim: RefCounted) -> Fighter:
	var found: Fighter = null
	if not sim.duel.is_empty() or not sim.climb.is_empty():
		return null
	for one in sisters(sim):
		if one.call_rest <= 0.0 and (found == null or one.pos.distance_to(sim.hero.pos) < found.pos.distance_to(sim.hero.pos)):
			found = one
	return found


static func call_sister(sim: RefCounted) -> bool:
	var one: Fighter = ready(sim)
	if one == null or not sim.hero.standing() or not sim.outcome.is_empty():
		sim.emit("refused", {"what": "call"})
		return false
	var hero: Fighter = sim.hero
	one.call_dir = hero.dir if sim.locked == null else hero.pos.direction_to(sim.locked.pos)
	var side: float = 1.0 if one.call_dir.cross(one.pos - hero.pos) >= 0.0 else -1.0
	one.call_spot = hero.pos + one.call_dir * 2.0 + one.call_dir.orthogonal() * side * 1.3
	one.call_left = float(sim.rules.call_run)
	# Under heaven's eye each may answer once.
	one.call_rest = float(sim.rules.call_rest) if sim.trial.is_empty() else 9999.0
	one.enter("free")
	sim.emit("called", {"who": one})
	return true


## Runs a called sister in and lets her cast. True while she is at it.
static func answer(sim: RefCounted, one: Fighter) -> bool:
	one.call_rest = maxf(one.call_rest - sim.STEP, 0.0)
	if one.call_left <= 0.0:
		return false
	one.call_left -= sim.STEP
	var apart: Vector2 = one.call_spot - one.pos
	if apart.length() > 0.8 and one.call_left > 0.0:
		one.dir = apart.normalized()
		# However far off she was, she is there before the moment has passed.
		one.velocity = one.dir * maxf(one.speed * 1.7, apart.length() / maxf(one.call_left - 0.2, 0.1))
		return true
	one.call_left = 0.0
	one.velocity = Vector2.ZERO
	one.dir = one.call_dir
	var joint: Dictionary = Pairs.of(sim, one)
	sim.begin_move(one, one.info.art if joint.is_empty() else joint, "art")
	if not joint.is_empty():
		sim.emit("joined", {"who": one, "with": sim.hero, "name": joint.name})
	return true


## How hard a fighter of ours strikes for her power: a sister left to herself
## only helps, one who was called fights like the leader.
static func strength(sim: RefCounted, one: Fighter, crowd: bool) -> float:
	if one.is_hero or one.team != Fighter.OURS:
		return 1.0
	if one.move_kind == "art":
		return float(sim.rules.call_power)
	# One who leads a company of her own gives more than a hand.
	return sim.SISTER_POWER * (2.0 if crowd else 1.0) * (float(sim.rules.companies.power) if Companies.away(sim, one) else 1.0)


## Why she cannot change places now: "", "busy", "alone", "duel" or "realm".
static func change_block(sim: RefCounted) -> String:
	if sim.hero.state != "free" or not sim.outcome.is_empty():
		return "busy"
	if not sim.sides.is_empty():
		return "duel" if not sim.duel.is_empty() else "" if Fronts.keeper(sim) != null else "alone"
	if not sim.companies.is_empty():
		return "" if sim.duel.is_empty() else "duel"
	if sisters(sim).is_empty():
		return "alone"
	if not sim.duel.is_empty() or not sim.trial.is_empty():
		return "duel"
	return "" if _next(sim) != null else "realm"


static func _next(sim: RefCounted) -> Fighter:
	var found: Fighter = null
	for one in sisters(sim):
		# A land only a higher realm may enter is led by no lower one.
		if int(one.stats.realm) < int(sim.land.needs.realm) or one.call_left > 0.0 or (one.state == "attack" and one.move_kind == "art"):
			continue
		if found == null or one.pos.distance_to(sim.hero.pos) < found.pos.distance_to(sim.hero.pos):
			found = one
	return found


## The nearest sister leads from now on, with the leader's share of health and
## her spirit; the leader fights on as a sister.
static func change_places(sim: RefCounted) -> bool:
	if not change_block(sim).is_empty():
		sim.emit("refused", {"what": "change"})
		return false
	var old: Fighter = sim.hero
	var next: Fighter = Companies.next(sim) if not sim.companies.is_empty() else _next(sim) if sim.sides.is_empty() else Fronts.keeper(sim)
	next.hp = next.max_hp * old.hp / old.max_hp
	next.spirit = old.spirit
	next.since_hurt = old.since_hurt
	old.spirit = 0.0
	for one: Fighter in [old, next]:
		one.is_hero = one == next
		one.enter("free")
		one.velocity = Vector2.ZERO
		one.combo = 0
		one.wanted = ""
		one.quarry = null
		one.victim = null
		one.dodge_rewarded = false
		one.dodge_gap = 0.0
		one.rest = 0.4
	sim.hero = next
	for one: Trooper in sim.troops:
		if one.target == old and sim.companies.is_empty():
			one.target = next
	Fronts.changed(sim)
	Companies.changed(sim)
	sim.emit("changed", {"who": next, "from": old})
	return true
