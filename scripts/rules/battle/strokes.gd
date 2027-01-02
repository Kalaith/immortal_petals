extends RefCounted
## A character written on the ground round her, one stroke after another (hits
## of the shape "stroke", in a commander's `special`). It is laid out where she
## stood as the brush was lifted and stays there: `from` and `to` of each stroke
## are metres from that spot, always the same way up, so the place between the
## strokes can be learned. Each strikes once as it lands and can be dodged.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")

const BODY: float = 0.5
## Ink stays along a stroke in blots this wide, as shares of its length.
const BLOT: float = 1.3
const BLOTS: Array[float] = [0.3, 0.75]


static func from(one: Fighter, hit: Dictionary) -> Vector2:
	return one.spot + Balance.vec(hit.from)


static func to(one: Fighter, hit: Dictionary) -> Vector2:
	return one.spot + Balance.vec(hit.to)


## Where a stroke passes closest to a spot.
static func nearest(one: Fighter, hit: Dictionary, at: Vector2) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(at, from(one, hit), to(one, hit))


static func covers(one: Fighter, hit: Dictionary, at: Vector2) -> bool:
	return at.distance_to(nearest(one, hit, at)) < float(hit.width) * 0.5 + BODY


static func land(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	var power: float = one.power * float(hit.dmg)
	if covers(one, hit, sim.hero.pos):
		sim.hurt_hero(power, sim.hero.pos - nearest(one, hit, sim.hero.pos), float(hit.push), one.id)
	for other: Trooper in sim.troops:
		if other.team != one.team and other.state != Trooper.DEAD and covers(one, hit, other.pos):
			Crowd.wound(sim, other, power * 0.5, nearest(one, hit, other.pos).direction_to(other.pos) * 4.0, 3.0, one)


## The strokes of the character under way that have still to land.
static func coming(one: Fighter) -> Array:
	if one.state not in ["windup", "attack"]:
		return []
	return one.move.get("hits", []).slice(one.next_hit if one.state == "attack" else 0).filter(func(hit: Dictionary) -> bool: return hit.shape == "stroke")


## Whether any stroke still to come would strike a spot.
static func threatens(sim: RefCounted, at: Vector2) -> bool:
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and coming(one).any(func(hit: Dictionary) -> bool: return covers(one, hit, at)):
			return true
	return false
