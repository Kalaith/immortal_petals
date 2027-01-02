extends RefCounted
## Everything in flight: a volley thrown by a fighter, or a soldier's arrow.
## Shots are dictionaries {pos, prev, dir, speed, left, width, hit, owner, team,
## arrow, struck, damage} in the simulation's `shots`; an arrow also has the
## `archer` who loosed it, and a `mark` once she has sent it back. What is thrown
## with a hit that `returns` turns round where it ends and flies `home` to the hand.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Props = preload("res://scripts/rules/battle/props.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")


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


## Her swing meets an arrow: it is knocked away, or goes back where it came from
## when the swing had only just begun. True when it is gone.
static func _turned(sim: RefCounted, shot: Dictionary) -> bool:
	var hero: Fighter = sim.hero
	if int(shot.team) == Fighter.OURS or hero.state != "attack" or hero.move_kind not in sim.PLAIN_ATTACKS:
		return false
	var hits: Array = hero.move.hits
	if hero.time > float(hits[hits.size() - 1].at) + float(sim.rules.turn_after):
		return false
	# Fans are thrown, but the sweep that throws them is an arm's length wide.
	var sweep: Dictionary = sim.rules.turn_fans if hits[0].shape == "bolt" else hits[mini(hero.next_hit, hits.size() - 1)]
	if not sim.covers(sweep, hero.pos, hero.dir, shot.pos, 0.3):
		return false
	# Only a spin guards her back, however near the arrow is.
	if sweep.shape != "circle" and hero.dir.dot(shot.pos - hero.pos) < 0.0:
		return false
	var back: bool = hero.time <= float(sim.rules.turn_window)
	sim.emit("turned", {"pos": shot.pos, "back": back})
	if not back:
		return true
	shot.team = Fighter.OURS
	shot.owner = hero
	shot.mark = shot.archer if shot.archer != null and shot.archer.state != Trooper.DEAD else null
	shot.dir = shot.pos.direction_to(shot.mark.pos) if shot.mark != null else -shot.dir
	shot.left = 24.0
	shot.damage = float(sim.rules.turn_damage) * sim.level
	return false


## A technique sweeps every arrow out of its shape.
static func clear(sim: RefCounted, one: Fighter, hit: Dictionary, reach: float) -> void:
	if hit.shape == "bolt":
		return
	sim.shots = sim.shots.filter(func(shot: Dictionary) -> bool:
		if not shot.arrow or int(shot.team) == one.team or not sim.covers(hit, one.pos, one.dir, shot.pos, 0.3, reach):
			return true
		sim.emit("turned", {"pos": shot.pos, "back": false})
		return false)


static func tick(sim: RefCounted) -> void:
	var flying: Array[Dictionary] = []
	for shot in sim.shots:
		shot.prev = shot.pos
		var travel: float = float(shot.speed) * sim.STEP
		shot.pos += shot.dir * travel
		shot.left -= travel
		if shot.arrow and _turned(sim, shot):
			continue
		if _lands(sim, shot) or (float(shot.left) <= 0.0 and not _turns_home(shot)) or _home(shot):
			continue
		flying.append(shot)
	sim.shots = flying


## At the end of its flight: true if it comes back, to strike again on the way.
static func _turns_home(shot: Dictionary) -> bool:
	if shot.arrow or shot.has("home") or not shot.hit.get("returns", false) or not shot.owner.standing():
		return false
	shot["home"] = true
	shot.struck.clear()
	if shot.hit.has("back"):
		shot.hit = shot.hit.duplicate()
		shot.hit.dmg = float(shot.hit.dmg) * float(shot.hit.back)
	shot.left = float(shot.hit.range) * 2.0
	return true


## Steers one that is on its way back; true once it is in the hand.
static func _home(shot: Dictionary) -> bool:
	if not shot.has("home"):
		return false
	shot.dir = shot.pos.direction_to(shot.owner.pos)
	return not shot.owner.standing() or shot.pos.distance_to(shot.owner.pos) < 0.9


## Strikes whoever the shot touches; true when that stops it.
static func _lands(sim: RefCounted, shot: Dictionary) -> bool:
	var at: Vector2 = shot.pos
	Bells.touch(sim, shot)
	for rock: Vector3 in sim._solid_squares.get(Vector2i((at / sim.SQUARE).floor()), []):
		if at.distance_to(Vector2(rock.x, rock.y)) < rock.z:
			return true
	if sim.ground != null and sim.ground.kind_at(at) not in ["", "water"]:
		return true
	if not shot.arrow:
		Patches.touch(sim, shot.owner, shot.hit, at)
		Props.touch(sim, shot.owner, at, float(shot.width) * 0.5)
	var wide: float = float(shot.width) * 0.5
	var gained: float = 0.0
	for other in sim.fighters:
		if other.team == int(shot.team) or not other.standing() or shot.struck.has(other):
			continue
		if at.distance_to(other.pos) > wide + other.radius:
			continue
		if shot.arrow:
			if other.is_hero:
				sim.hurt_hero(float(shot.damage), shot.dir, 1.0, "archer")
			return true
		shot.struck.append(other)
		if sim.hurt_fighter(other, shot.owner, shot.hit, at - shot.dir):
			gained += float(sim.rules.spirit_officer)
		if other.is_hero:
			return true
	for other in sim.soldiers_near(at, wide + 0.4):
		if other.team == int(shot.team) or other.state == Trooper.DEAD or at.distance_to(other.pos) > wide + 0.4:
			continue
		if Challenge.spares(sim, shot.owner):
			break
		if shot.arrow:
			# Our own archers shoot over the villagers.
			if shot.owner == null and other.kind == Trooper.VILLAGER:
				continue
			# One sent back flies over the rest to the archer who loosed it.
			if shot.get("mark") != null and shot.mark != other and shot.mark.state != Trooper.DEAD:
				continue
			if shot.owner != null or shot.archer == null:
				Crowd.wound(sim, other, float(shot.damage), shot.dir, 0.0, shot.owner)
			else:
				Crowd.wound(sim, other, Crowd.follow(sim, shot.archer, other, float(shot.damage)), shot.dir, 0.0, shot.archer)
			return true
		if shot.struck.has(other):
			continue
		shot.struck.append(other)
		if not sim.hurt_trooper(other, shot.owner, shot.hit, at - shot.dir):
			continue
		gained += float(sim.rules.spirit_troop)
	if not shot.arrow:
		sim._reward(shot.owner, gained)
	return false
