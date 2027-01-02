extends RefCounted
## A climb of duels (the "ladder" job of jobs.gd): one court above another, each
## with one who tests her and monks along its walls who only watch. Stepping
## into a court begins its duel; there is no walking out of it, and nothing to
## break. No one fights between courts and nothing mends her there, unless she
## asks: once in each court she has won, for tea, at the price of one of the
## bows she has earned. Who never asks is given the land's `gift` at the top.
##
## battle_sim's `climb` is empty but in a ladder: {asked}.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Spar = preload("res://scripts/rules/battle/spar.gd")

## How much of a court's width she has stepped into when its duel begins.
const INTO: float = 0.72
## Degrees to either side of the road that the monks leave free.
const AISLE: float = 26.0


static func set_out(sim: RefCounted) -> void:
	sim.climb = {"asked": 0}
	sim.commander.shielded = false
	if sim.land.has("spar"):
		Spar.set_out(sim)
	# Shoulder to shoulder along the walls, and nobody in the way.
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		var monks: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.camp == index)
		for place in monks.size():
			var one: Trooper = monks[place]
			var right: bool = place % 2 == 0
			var share: float = (place / 2 + 0.5) / ceilf(monks.size() / 2.0)
			var turn: float = deg_to_rad(lerpf(-90.0 + AISLE, 90.0 - AISLE, share) + (0.0 if right else 180.0))
			one.pos = camp.pos + Vector2.from_angle(turn) * (float(camp.radius) + 1.6)
			one.prev = one.pos
			one.home = one.pos
			one.dir = one.pos.direction_to(camp.pos)


static func tick(sim: RefCounted) -> void:
	if sim.land.has("spar"):
		Spar.tick(sim)
	var hero: Fighter = sim.hero
	if not sim.duel.is_empty() or hero.state not in ["free", "attack", "dodge"]:
		return
	for camp: Dictionary in sim.camps:
		if camp.taken or camp.captain == null or not camp.captain.standing() or hero.pos.distance_to(camp.pos) > float(camp.radius) * INTO:
			continue
		if camp.kind == "seat" and sim.camps_left() > 0:
			continue
		camp.captain.awake = true
		Challenge.begin(sim, camp.captain, camp.pos, float(camp.radius))
		return


## A court won: they bow, and that is all.
static func won(sim: RefCounted, index: int) -> void:
	sim.refuge = index
	sim.emit("captured", {"camp": index})


## At the top: what they give to one who asked for nothing.
static func reward(sim: RefCounted) -> void:
	if int(sim.climb.asked) == 0 and sim.land.has("gift"):
		sim.treasures.append(sim.land.gift)


## The won court she stands in that still has tea to give, or -1.
static func offers(sim: RefCounted) -> int:
	if sim.climb.is_empty() or not sim.duel.is_empty() or not sim.outcome.is_empty() or sim.hero.state != "free" or sim.vows.has("unhealed"):
		return -1
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if camp.taken and not camp.spurned and sim.hero.pos.distance_to(camp.pos) < float(camp.radius) + 2.5:
			return index
	return -1


static func ask(sim: RefCounted) -> bool:
	var index: int = offers(sim)
	if index < 0 or sim.hero.hp >= sim.hero.max_hp:
		return false
	sim.camps[index].spurned = true
	sim.climb.asked += 1
	sim.honour = maxi(sim.honour - 1, 0)
	sim.heal(float(sim.rules.ladder.tea))
	sim.emit("tea", {"camp": index})
	return true


## One who is not fighting: testers wait in their courts, sisters keep by her.
static func wait(sim: RefCounted, one: Fighter) -> void:
	one.call_rest = maxf(one.call_rest - sim.STEP, 0.0)
	if one.state != "free":
		if one.state in ["attack", "windup", "bow"]:
			one.enter("free")
		one.velocity = Vector2.ZERO
		return
	var goal: Vector2 = one.home
	if one.team == Fighter.OURS:
		goal = sim.hero.pos + (Vector2(3.0, 3.0) if sim.fighters.find(one) % 2 else Vector2(-3.0, 3.0))
		if not Ways.straight(sim, sim.hero.pos, goal):
			goal = sim.hero.pos
		if Ways.walk_to_her(sim, one.pos) > 5.0:
			goal = Ways.round_to_her(sim, one.pos, goal)
	var apart: Vector2 = goal - one.pos
	one.velocity = apart.limit_length(1.0) * one.speed if apart.length() > 1.2 else Vector2.ZERO
	var towards: Vector2 = apart if apart.length() > 1.2 else sim.hero.pos - one.pos
	if towards.length() > 0.2:
		one.dir = sim._turn(one.dir, towards.normalized(), 6.0 * sim.STEP)


## A monk: at the wall, with eyes on her.
static func attend(sim: RefCounted, one: Trooper) -> void:
	if not sim.duel.is_empty() and one.team == Fighter.OURS:
		Challenge.watch(sim, one)
		return
	var back: Vector2 = one.home - one.pos
	one.velocity = back.limit_length(1.0) * 3.0 if back.length() > 0.3 else Vector2.ZERO
	one.dir = one.dir.lerp(one.pos.direction_to(sim.hero.pos), 0.1).normalized()
