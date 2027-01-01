extends RefCounted
## Plays a battle as a middling player would: takes strongholds nearest first,
## swings at what is closest, sidesteps what it sees coming most of the time,
## and spends spirit when it has it. For checks and balance reports.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

var rng := RandomNumberGenerator.new()
## Takes optional strongholds too.
var thorough: bool = true
## The share of attacks it sees coming.
var care: float = 0.6
var _read: Dictionary = {}


func _init(seed_value: int = 5) -> void:
	rng.seed = seed_value


func play(sim: RefCounted, most_seconds: float) -> void:
	while sim.outcome.is_empty() and sim.clock < most_seconds:
		act(sim)
		sim.tick()
		sim.take_events()


func act(sim: RefCounted) -> void:
	var hero: Fighter = sim.hero
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and one.state == "windup" and one.time > float(one.move.windup) - 0.12:
			var key: String = "%s:%d" % [one.id, one.swings]
			if not _read.has(key):
				_read[key] = rng.randf() < care
				if _read[key] and one.pos.distance_to(hero.pos) < float(one.move.reach) + 4.0:
					sim.steer(one.pos.direction_to(hero.pos).orthogonal())
					sim.press("dodge")
					return
	if hero.state == "dodge":
		return
	var goal: Vector2 = _goal(sim)
	var mark: Variant = null
	var best: float = 9.0
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and one.standing() and one.awake and not one.shielded and one.pos.distance_to(hero.pos) < best + 3.0:
			best = one.pos.distance_to(hero.pos)
			mark = one.pos
	for one: Trooper in sim.troops:
		if one.team == Fighter.THEIRS and one.state != Trooper.DEAD and one.pos.distance_to(hero.pos) < best:
			best = one.pos.distance_to(hero.pos)
			mark = one.pos
	if mark == null:
		# Slides along a rock instead of running into it.
		var way: Vector2 = hero.pos.direction_to(goal)
		for rock: Vector3 in sim.obstacles:
			var at := Vector2(rock.x, rock.y)
			if hero.pos.distance_to(at) < rock.z + 1.6 and way.dot(hero.pos.direction_to(at)) > 0.3:
				way = hero.pos.direction_to(at).orthogonal()
		sim.steer(way)
		return
	sim.steer(hero.pos.direction_to(mark) * (1.0 if best > 2.2 else 0.3))
	if best > (7.0 if hero.info.weapon == "fans" else 3.0) or sim.ticks % 9 != 0:
		return
	if sim.can_cast("secret") and rng.randf() < 0.3:
		sim.press("secret")
	elif sim.can_cast("art") and rng.randf() < 0.15 and int(hero.stats.realm) < 1:
		sim.press("art")
	else:
		sim.press("heavy" if hero.combo >= 3 and rng.randf() < 0.6 else "light")


func _goal(sim: RefCounted) -> Vector2:
	var found: Vector2 = sim.commander.pos
	var best: float = 9999.0
	for camp: Dictionary in sim.camps:
		if camp.taken or camp.commander or (camp.optional and not thorough):
			continue
		var far: float = sim.hero.pos.distance_to(camp.pos)
		if far < best:
			best = far
			found = camp.pos
			if camp.captain != null and camp.captain.standing():
				found = camp.captain.pos
	return found
