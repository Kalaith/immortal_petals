extends RefCounted
## The duel: she bows to a captain, the soldiers step back into a ring, and the
## two fight alone. Won, the camp lays down its arms. Striking one of those who
## watch, or walking out of the ring, breaks it, and that captain bows no more.
##
## The simulation's `duel` is empty, or {captain, middle, radius, power, speed}:
## the last two are the captain's own, given back when it is over.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


## The captain who would answer a bow now, or null.
static func offer(sim: RefCounted) -> Fighter:
	if not sim.duel.is_empty() or sim.hero.state != "free" or not sim.outcome.is_empty():
		return null
	var found: Fighter = null
	var best: float = float(sim.rules.duel.reach)
	for one: Fighter in sim.fighters:
		if one.team == Fighter.OURS or one.is_commander or one.camp < 0 or not one.awake or one.state not in ["free", "windup"]:
			continue
		var camp: Dictionary = sim.camps[one.camp]
		# A captain already half beaten is owed no fair fight, and asks for none.
		if camp.spurned or camp.taken or int(camp.hold) <= 0 or one.hp < one.max_hp * float(sim.rules.duel.health):
			continue
		var apart: Vector2 = one.pos - sim.hero.pos
		if apart.length() < best and (sim.locked == one or sim.hero.dir.dot(apart.normalized()) > 0.2):
			best = apart.length()
			found = one
	return found


static func bow(sim: RefCounted) -> bool:
	var captain: Fighter = offer(sim)
	if captain == null:
		return false
	begin(sim, captain, (sim.hero.pos + captain.pos) * 0.5, float(sim.rules.duel.radius))
	return true


## The two bow to each other in a ring of this size.
static func begin(sim: RefCounted, captain: Fighter, middle: Vector2, radius: float) -> void:
	var rule: Dictionary = sim.rules.duel
	var hero: Fighter = sim.hero
	sim.duel = {"captain": captain, "middle": middle, "radius": radius, "power": captain.power, "speed": captain.speed}
	captain.power *= float(rule.power)
	captain.speed *= float(rule.speed)
	captain.enter("bow" if captain.info.bow.bows else "free")
	captain.rest = float(captain.info.bow.wait)
	captain.velocity = Vector2.ZERO
	captain.dir = captain.pos.direction_to(hero.pos)
	hero.enter("bow")
	hero.velocity = Vector2.ZERO
	hero.dir = -captain.dir
	hero.wanted = ""
	hero.combo = 0
	sim.locked = captain
	# What others had already sent her way is not part of a fair fight.
	sim.shots.clear()
	for one: Fighter in sim.fighters:
		if one != hero and one != captain and one.state in ["windup", "attack"] and not Companies.far(sim, one.pos):
			one.enter("free")
		one.call_left = 0.0
	for one: Trooper in sim.troops:
		if Companies.far(sim, one.pos):
			continue
		if one.state in [Trooper.WINDUP, Trooper.STRIKE]:
			one.state = Trooper.WALK
		one.chill = 0.0
	sim.emit("bowed", {"who": captain})


## Whether `other` only watches, out of reach of every blow.
static func watches(sim: RefCounted, other: Fighter) -> bool:
	if not sim.climb.is_empty() and sim.duel.is_empty():
		return other != sim.hero
	return not sim.duel.is_empty() and other != sim.hero and other != sim.duel.captain and not Companies.far(sim, other.pos)


## A blow in the duel has reached those who watch. True when it does them no
## harm: they duck back from one meant for the captain. One meant for them, with
## the captain nowhere before her, breaks the duel.
static func spares(sim: RefCounted, by: RefCounted) -> bool:
	# In a climb nobody else is ever fought.
	if not sim.climb.is_empty():
		return true
	if sim.duel.is_empty() or Companies.far(sim, by.pos):
		return false
	if by != sim.hero:
		return true
	var apart: Vector2 = sim.duel.captain.pos - by.pos
	if apart.length() <= sim.AIM_REACH or absf(by.dir.angle_to(apart)) < 0.6:
		return true
	_break(sim)
	return false


static func tick(sim: RefCounted) -> void:
	if sim.duel.is_empty():
		return
	var captain: Fighter = sim.duel.captain
	if not captain.standing():
		var camp: Dictionary = sim.camps[captain.camp]
		camp.hold = 0
		camp.honour = true
		sim.honour += 1
		if sim.climb.is_empty():
			sim.beaten_fairly.append(captain.id)
		_end(sim)
		return
	var middle: Vector2 = sim.duel.middle
	var wide: float = sim.duel.radius
	captain.pos = middle + (captain.pos - middle).limit_length(wide)
	var hero: Fighter = sim.hero
	var edge: float = wide + float(sim.rules.duel.margin)
	if hero.pos.distance_to(middle) <= edge:
		return
	# Thrown, lunging or rolling, she is stopped at the edge. Only walking on
	# from there is leaving.
	if sim.climb.is_empty() and hero.state == "free" and hero.push.length() < 0.5 and hero.velocity.dot(hero.pos - middle) > 0.0:
		_break(sim)
	else:
		hero.pos = middle + (hero.pos - middle).limit_length(edge - 0.05)


static func _break(sim: RefCounted) -> void:
	var captain: Fighter = sim.duel.captain
	sim.camps[captain.camp].spurned = true
	for one: Trooper in sim.troops:
		if one.team == Fighter.THEIRS and one.state != Trooper.DEAD and one.pos.distance_to(sim.duel.middle) < float(sim.duel.radius) + 12.0:
			one.target = sim.hero
			one.rest = sim.rng.randf_range(0.2, 1.4)
			one.driven = maxf(one.driven, float(sim.rules.duel.fury))
	_end(sim)
	sim.emit("duel_broken", {"who": captain})


static func _end(sim: RefCounted) -> void:
	var captain: Fighter = sim.duel.captain
	captain.power = sim.duel.power
	captain.speed = sim.duel.speed
	sim.duel = {}


## A soldier of either side during a duel: steps back out of the ring, facing
## it, and stands there. Nobody on the field lifts a hand meanwhile.
static func watch(sim: RefCounted, one: Trooper) -> void:
	var apart: Vector2 = one.pos - sim.duel.middle
	var far: float = apart.length()
	var out: Vector2 = apart / far if far > 0.05 else Vector2.from_angle(one.slot)
	var line: float = float(sim.duel.radius) + 1.6 + (one.slot % 4) * 0.9
	var wish := Vector2.ZERO
	if far < line:
		wish = out * clampf((line - far) * 0.8, 0.0, 1.6)
	elif far > line + 1.5 and far < 30.0:
		wish = -out * 0.7
	one.velocity = one.velocity.lerp(wish * float(sim.rules.troop.foot.speed), 0.15)
	one.dir = one.dir.lerp(-out, 0.14).normalized()


## A sister, or another officer: to the edge of the ring, to wait.
static func stand_aside(sim: RefCounted, one: Fighter) -> void:
	var middle: Vector2 = sim.duel.middle
	var out: Vector2 = middle.direction_to(one.pos) if one.pos != middle else Vector2(0, 1)
	var apart: Vector2 = middle + out * (float(sim.duel.radius) + 0.8) - one.pos
	var inside: bool = one.pos.distance_to(middle) < float(sim.duel.radius)
	one.velocity = apart.limit_length(1.0) * one.speed if apart.length() > 0.5 and (inside or one.team == Fighter.OURS) else Vector2.ZERO
	one.dir = sim._turn(one.dir, -out, 8.0 * sim.STEP)
