extends RefCounted
## Everything in flight: a volley thrown by a fighter, or a soldier's arrow.
## Shots are dictionaries {pos, prev, dir, speed, left, width, hit, owner, team,
## arrow, struck, damage} in the simulation's `shots`.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")


static func loose(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	var count: int = int(hit.count)
	if one.team == Fighter.OURS and count > 1:
		count += int(one.stats.extra_bolts)
	for i in count:
		var turn: float = deg_to_rad(float(hit.spread)) * (i - (count - 1) * 0.5)
		var aim: Vector2 = one.dir.rotated(turn)
		sim.shots.append({
			"pos": one.pos + aim * 0.8, "prev": one.pos, "dir": aim, "speed": float(hit.speed), "left": float(hit.range),
			"width": float(hit.width), "hit": hit, "owner": one, "team": one.team, "arrow": false, "struck": [], "damage": 0.0,
		})


static func tick(sim: RefCounted) -> void:
	var flying: Array[Dictionary] = []
	for shot in sim.shots:
		shot.prev = shot.pos
		var travel: float = float(shot.speed) * sim.STEP
		shot.pos += shot.dir * travel
		shot.left -= travel
		if _lands(sim, shot) or float(shot.left) <= 0.0:
			continue
		flying.append(shot)
	sim.shots = flying


## Strikes whoever the shot touches; true when that stops it.
static func _lands(sim: RefCounted, shot: Dictionary) -> bool:
	var at: Vector2 = shot.pos
	for rock: Vector3 in sim._solid_squares.get(Vector2i((at / sim.SQUARE).floor()), []):
		if at.distance_to(Vector2(rock.x, rock.y)) < rock.z:
			return true
	var wide: float = float(shot.width) * 0.5
	var gained: float = 0.0
	for other in sim.fighters:
		if other.team == int(shot.team) or not other.standing() or shot.struck.has(other):
			continue
		if at.distance_to(other.pos) > wide + other.radius:
			continue
		if shot.arrow:
			if other.is_hero:
				sim.hurt_hero(float(shot.damage), shot.dir, 1.0)
			return true
		shot.struck.append(other)
		if sim.hurt_fighter(other, shot.owner, shot.hit, at - shot.dir):
			gained += float(sim.rules.spirit_officer)
		if other.is_hero:
			return true
	for other in sim.soldiers_near(at, wide + 0.4):
		if other.team == int(shot.team) or other.state == Trooper.DEAD or at.distance_to(other.pos) > wide + 0.4:
			continue
		if shot.arrow:
			Crowd.wound(sim, other, float(shot.damage), shot.dir, 0.0, null)
			return true
		if shot.struck.has(other):
			continue
		shot.struck.append(other)
		sim.hurt_trooper(other, shot.owner, shot.hit, at - shot.dir)
		gained += float(sim.rules.spirit_troop)
	if not shot.arrow:
		sim._reward(shot.owner, gained)
	return false
