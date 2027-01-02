extends RefCounted
## Junior disciples in the field (rules/juniors.gd). Each is one of our soldiers
## in every way the crowd knows, in place of one who would have come: she walks,
## strikes and is struck as they are, with more health and a harder blow. What
## sets her apart is whom she follows. She stays about her mentor, whoever leads,
## and fights only what comes near them both. Out of health she withdraws until
## the next expedition.
##
## She is no fighter of the simulation: never called, never led with, and a
## stronghold does not fall to her alone, for its garrison sleeps until a
## disciple is near.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

## How far from herself, and from her mentor, she looks for somebody to fight.
const SIGHT: float = 10.0
const LEASH: float = 9.0
## At least this much better than a soldier of today's training, and never more
## than this share of her mentor.
const ABOVE: float = 1.25
const BELOW: float = 0.6
## The most any one thing takes of her health. What bursts, falls or is thrown is
## weighed for soldiers, whom it is meant to fell outright.
const AT_ONCE: float = 0.18


## The place of each junior is taken out of the soldiers who set out.
static func places(sim: RefCounted) -> int:
	return sim.squad.size()


static func set_out(sim: RefCounted) -> void:
	for entry: Dictionary in sim.squad:
		var found: Array = sim.fighters.filter(func(one: Fighter) -> bool: return one.team == Fighter.OURS and one.id == entry.mentor)
		if found.is_empty():
			continue
		var mentor: Fighter = found[0]
		var one: Trooper = Crowd._enlist(sim, Fighter.OURS, mentor.pos + _side(sim.novices.size()), false)
		one.junior = entry.id
		one.mentor = mentor
		one.lead = mentor
		one.hp = clampf(one.hp * float(sim.rules.company.health) * ABOVE, float(entry.hp), maxf(float(entry.hp), mentor.max_hp * BELOW))
		one.full = one.hp
		one.blow = clampf(float(sim.rules.company.damage) * ABOVE, float(entry.power), maxf(float(entry.power), mentor.power * BELOW))
		sim.novices.append(one)


## Where she stands beside her mentor, by her place among them all.
static func _side(place: int) -> Vector2:
	return Vector2(2.2 if place % 2 else -2.2, 1.6 + (place / 2) * 0.5)


static func choose(sim: RefCounted, one: Trooper, foes: Array) -> RefCounted:
	var found: Trooper = null
	var best: float = SIGHT * SIGHT
	for other: Trooper in foes:
		var far: float = one.pos.distance_squared_to(other.pos)
		if far < best and other.state != Trooper.DEAD and other.pos.distance_squared_to(one.mentor.pos) < LEASH * LEASH:
			best = far
			found = other
	return null if found != null and not Ways.straight(sim, one.pos, found.pos) else found


## Her place beside her mentor, or her mentor where that place is shut.
static func spot(sim: RefCounted, one: Trooper) -> Vector2:
	var at: Vector2 = one.mentor.pos + _side(sim.novices.find(one))
	return at if Ways.straight(sim, one.mentor.pos, at) else one.mentor.pos


## By which corner to go when her mentor is out of sight.
static func look_round(sim: RefCounted, one: Trooper) -> void:
	if one.target != null or Ways.straight(sim, one.pos, one.mentor.pos):
		return
	one.corner = Companies.way(sim, one.pos, one.mentor)
	one.going_round = one.corner != one.mentor.pos


## Whoever has fallen behind runs, as fast as the one in front and a little more.
static func haste(one: Trooper, far: float, pace: float) -> float:
	return maxf(one.lead.speed * 1.1 / pace, 1.0) if far > 3.0 else 1.0


static func withdraw(sim: RefCounted, one: Trooper) -> void:
	sim.novices.erase(one)
	sim.emit("junior_down", {"id": one.junior, "pos": one.pos})
