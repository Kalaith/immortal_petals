extends RefCounted
## Plays a battle as a middling player would: takes strongholds nearest first,
## swings at what is closest, sidesteps what it sees coming most of the time,
## and spends spirit when it has it. For checks and balance reports.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Openings = preload("res://scripts/rules/battle/openings.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")
const Waves = preload("res://scripts/rules/battle/waves.gd")
const Vents = preload("res://scripts/rules/battle/vents.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Tribulation = preload("res://scripts/rules/battle/tribulation.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

var rng := RandomNumberGenerator.new()
## Takes optional strongholds too.
var thorough: bool = true
## The share of attacks it sees coming.
var care: float = 0.6
## Bows to every captain who would answer.
var bows: bool = false
## Takes the strongholds furthest from the start first.
var far_first: bool = false
## In a pursuit: takes every place that could shelter him before going after him.
var clears: bool = false
## Until this tick it goes round things by their other side.
var _back_until: int = 0
## Where it last came to a stop beside something, and since when.
var _stood := Vector2.INF
var _stood_from: int = 0
var _read: Dictionary = {}
var _start := Vector2.ZERO


func _init(seed_value: int = 5) -> void:
	rng.seed = seed_value


func play(sim: RefCounted, most_seconds: float) -> void:
	while sim.outcome.is_empty() and sim.clock < most_seconds:
		act(sim)
		sim.tick()
		sim.take_events()


func act(sim: RefCounted) -> void:
	var hero: Fighter = sim.hero
	if sim.ticks == 0:
		_start = hero.pos
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and one.state == "windup" and one.time > float(one.move.windup) - 0.12:
			var key: String = "%s:%d" % [one.id, one.swings]
			if not _read.has(key):
				_read[key] = rng.randf() < care
				if _read[key] and one.pos.distance_to(hero.pos) < float(one.move.reach) + 4.0:
					sim.steer(one.pos.direction_to(hero.pos).orthogonal())
					sim.press("dodge")
					return
	for wave: Dictionary in sim.waves:
		var gap: float = hero.pos.distance_to(wave.middle) - float(wave.radius)
		if not wave.struck and gap < float(wave.speed) * 0.14 and not wave.has("read"):
			wave["read"] = true
			if rng.randf() < care and not Waves.in_gap(wave, hero.pos):
				sim.steer(hero.pos.direction_to(wave.middle))
				sim.press("dodge")
				return
	# Out from under what is being written, to wherever near by is left blank.
	if Strokes.threatens(sim, hero.pos) and hero.state in ["free", "attack"]:
		var key: String = "strokes:%d" % sim.commander.swings
		if not _read.has(key):
			_read[key] = rng.randf() < care
		for step in 16 if _read[key] else 0:
			var way: Vector2 = Vector2.from_angle(step * TAU / 8.0)
			if not Strokes.threatens(sim, hero.pos + way * (2.0 + 2.0 * (step / 8))):
				sim.steer(way)
				return
	# Out of a vent's mark, or through the burst when it is too late for that.
	var vent: Dictionary = Vents.under(sim, hero.pos)
	if not vent.is_empty() and hero.state in ["free", "attack"] and sim.duel.is_empty():
		var late: bool = Vents.marked(sim, vent) > 0.88
		if late and not vent.has("read"):
			vent["read"] = rng.randf() < care
			if vent.read:
				sim.steer(vent.pos.direction_to(hero.pos))
				sim.press("dodge")
				return
		elif not late:
			vent.erase("read")
			if hero.state == "free":
				sim.steer(vent.pos.direction_to(hero.pos) if hero.pos != vent.pos else Vector2.DOWN)
				return
	if _heed_the_wind(sim):
		return
	# Off bad ground, most of the time she notices it.
	var ground: Dictionary = Patches.under(sim, hero.pos)
	if not ground.is_empty() and hero.state == "free" and rng.randf() < care:
		sim.steer(ground.pos.direction_to(hero.pos) if hero.pos != ground.pos else Vector2.DOWN)
		return
	# One of hers written out is fetched, if this seed would think of it.
	if sim.commander != null and sim.commander.struck != null and hero.state == "free":
		if not _read.has("struck"):
			_read["struck"] = rng.randf() < care
		if _read["struck"]:
			sim.steer(_around(sim, hero.pos.direction_to(sim.commander.struck.pos)))
			return
	if not sim.trial.is_empty() and _heed_the_sky(sim):
		return
	# Over to the other side when it is called for, or nothing is left here.
	if not sim.sides.is_empty() and hero.state == "free":
		var far: Dictionary = Fronts.other(sim)
		if (not far.won and (far.steady < 0.45 or (Jobs.errand(sim).is_empty() and _left_over(sim) < 0))) and Calls.change_block(sim).is_empty():
			Calls.change_places(sim)
			return
	if bows and Challenge.bow(sim):
		return
	# Tea when it is needed, and not before.
	if Ladder.offers(sim) >= 0 and hero.hp < hero.max_hp * 0.5:
		Ladder.ask(sim)
	# Hemmed in, or face to face with an officer, she calls for help.
	if sim.ticks % 45 == 0 and Calls.ready(sim) != null and (sim.inside >= 4 or _officer_near(sim)):
		Calls.call_sister(sim)
	if hero.state == "dodge":
		if hero.time > 0.2 and hero.wanted.is_empty():
			sim.press("light")
		return
	# A broken guard is hard to miss, though not for the one she is not near.
	if hero.state == "free" and sim.ticks % 9 == 0 and Openings.open_officer(sim) != null:
		sim.press("heavy")
		return
	var goal: Vector2 = _goal(sim)
	# Someone down is helped up before anything else, fighting over them.
	if sim.ward != null and sim.ward.state == "down" and hero.pos.distance_to(sim.ward.pos) > 2.4 and hero.state == "free":
		sim.steer(_around(sim, hero.pos.direction_to(Ways.round_to_camp(sim, sim.commander.camp, hero.pos, sim.ward.pos))))
		return
	var mark: Variant = null
	var best: float = 9.0
	for one: Fighter in sim.fighters:
		if one.team == Fighter.THEIRS and one.standing() and one.awake and not one.shielded and one.pos.distance_to(hero.pos) < best + 3.0 and Ways.straight(sim, hero.pos, one.pos):
			best = one.pos.distance_to(hero.pos)
			mark = one.pos
	var shield: bool = false
	for one: Trooper in sim.troops if sim.duel.is_empty() and sim.climb.is_empty() else []:
		if one.team != Fighter.THEIRS or one.state == Trooper.DEAD or one.kind == Trooper.VILLAGER:
			continue
		# A drum is worth crossing the crowd for.
		var far: float = one.pos.distance_to(hero.pos) * (0.4 if one.kind == Trooper.DRUMMER or (sim.ward != null and one.target == sim.ward) else 1.0)
		if far < best and Ways.straight(sim, hero.pos, one.pos):
			best = far
			mark = one.pos
			shield = one.kind == Trooper.SHIELD
	# The bell before its guards, unless they are close about her.
	for bell: Dictionary in sim.bells:
		var far: float = bell.pos.distance_to(hero.pos) - 1.3
		if not bell.broken and far < 9.0 and (best > 3.0 or far < 2.0):
			best = far
			mark = bell.pos
	if not sim.duel.is_empty():
		mark = sim.duel.captain.pos
		best = mark.distance_to(hero.pos)
	if mark == null:
		# Medicine in a camp that fell, when it would do her good.
		for jar: Dictionary in sim.remedies:
			if not jar.taken and hero.hp < hero.max_hp * 0.85 and jar.pos.distance_to(hero.pos) < 30.0 and (sim.ground == null or sim.ground.clear(hero.pos, jar.pos, 0.8)):
				sim.steer(_around(sim, hero.pos.direction_to(jar.pos)))
				return
		for find: Dictionary in sim.finds:
			# What it sees beside the road it goes and looks at.
			if find.seen and not find.taken and find.pos.distance_to(hero.pos) < 30.0 and (sim.ground == null or sim.ground.clear(hero.pos, find.pos, 0.8)):
				sim.steer(hero.pos.direction_to(find.pos))
				return
		sim.steer(_around(sim, hero.pos.direction_to(goal)))
		return
	sim.steer(_around(sim, hero.pos.direction_to(mark)) * (1.0 if best > 2.2 else 0.3))
	if best > (7.0 if hero.info.weapon == "fans" else 3.0) or sim.ticks % 9 != 0:
		return
	if sim.bloom and best < 3.0 and (sim.inside >= 3 or _officer_near(sim)):
		sim.press("art")
	elif sim.can_cast("secret") and rng.randf() < 0.3:
		sim.press("secret")
	elif sim.can_cast("art") and rng.randf() < 0.15 and int(hero.stats.realm) < 1:
		sim.press("art")
	else:
		sim.press("heavy" if (shield and rng.randf() < 0.7) or hero.combo >= 3 and rng.randf() < 0.6 else "light")


## Under lightning: walks out of the marks, or dodges through one it saw late.
func _heed_the_sky(sim: RefCounted) -> bool:
	var hero: Fighter = sim.hero
	if hero.state != "free" and hero.state != "attack":
		return false
	for strike: Dictionary in sim.strikes:
		if strike.left < 0.14 and not strike.has("read") and hero.pos.distance_to(strike.pos) < float(strike.radius) + 0.3:
			strike["read"] = true
			if rng.randf() < care:
				sim.steer(strike.pos.direction_to(hero.pos))
				sim.press("dodge")
				return true
	var here: float = Tribulation.danger(sim, hero.pos)
	if here <= 0.0:
		return false
	var best: float = here + 0.01
	var way := Vector2.ZERO
	for step in 12:
		var turn := Vector2.from_angle(TAU * step / 12.0)
		var worst: float = Tribulation.danger(sim, sim.keep_clear(hero.pos + turn * 3.4, 0.6))
		if worst < best:
			best = worst
			way = turn
	sim.steer(way)
	return way != Vector2.ZERO and hero.state == "free"


## Before a gust: behind a pillar if one is near, or else well upwind of the
## edge. At the edge itself, back through it with a dodge.
func _heed_the_wind(sim: RefCounted) -> bool:
	var hero: Fighter = sim.hero
	if Gust.lifted(sim) <= 0.0 or hero.state not in ["free", "attack"] or not Gust.open_to(sim, hero.pos):
		return false
	var key: String = "wind:%d" % sim.air.blown
	if not _read.has(key):
		_read[key] = rng.randf() < care + 0.2
	if not _read[key]:
		return false
	var left: float = Gust.room(sim, hero.pos)
	if Gust.blowing(sim) and left < 1.0:
		sim.steer(-sim.air.way)
		sim.press("dodge")
		return true
	if hero.state != "free":
		return false
	var lee: Vector2 = Gust.lee(sim, hero.pos)
	if lee.distance_to(hero.pos) < 7.0 and not Gust.blowing(sim):
		sim.steer(_around(sim, hero.pos.direction_to(lee)))
		return true
	if left < 6.5:
		sim.steer(-sim.air.way)
		return true
	return false


func _officer_near(sim: RefCounted) -> bool:
	return sim.fighters.any(func(one: Fighter) -> bool: return one.team == Fighter.THEIRS and one.awake and one.standing() and not one.shielded and one.pos.distance_to(sim.hero.pos) < 6.0)


## `way`, turned to slide along a rock or building instead of running into it.
func _around(sim: RefCounted, way: Vector2) -> Vector2:
	var hero: Fighter = sim.hero
	for solid: Vector3 in sim.solids:
		var apart := Vector2(solid.x, solid.y) - hero.pos
		if apart.length() < solid.z + 1.6 and way.dot(apart.normalized()) > 0.3:
			var side: Vector2 = apart.normalized().orthogonal()
			side = side if side.dot(way) >= 0.0 else -side
			# Wedged between it and the edge of the ground: round the other side.
			if hero.pos.distance_to(_stood) > 0.3:
				_stood = hero.pos
				_stood_from = sim.ticks
			elif sim.ticks - _stood_from > 90:
				_stood_from = sim.ticks
				_back_until = sim.ticks + 90
			return -side if sim.ticks < _back_until else side
	return way


func _goal(sim: RefCounted) -> Vector2:
	if not sim.front.is_empty():
		return _hold(sim)
	var errand: Dictionary = Jobs.errand(sim)
	if errand.is_empty():
		var more: int = _left_over(sim)
		return sim.commander.pos if more < 0 else Ways.round_to_camp(sim, more, sim.hero.pos, sim.camps[more].pos)
	var place: int = errand.camp
	# After one who runs straight away, or every place that could shelter him first.
	if (sim.ward != null or not sim.chase.is_empty()) and not (clears and sim.camps.any(func(camp: Dictionary) -> bool: return camp.kind == "stronghold" and not camp.taken)):
		return Ways.round_to_camp(sim, place, sim.hero.pos, errand.pos)
	var found: Vector2 = sim.commander.pos if sim.camps[place].kind == "seat" else sim.camps[place].pos
	var best: float = 9999.0
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if camp.taken or camp.kind in ["seat", "band"] or (camp.optional and not thorough):
			continue
		var far: float = 999.0 - _start.distance_to(camp.pos) if far_first else Ways.walk_to_camp(sim, index, sim.hero.pos)
		if far < best:
			best = far
			place = index
			found = camp.pos
			if camp.captain != null and camp.captain.standing():
				found = camp.captain.pos
			elif camp.holds != "bell" and sim.hero.pos.distance_to(camp.pos) < float(camp.radius):
				found = _straggler(sim, found)
	return Ways.round_to_camp(sim, place, sim.hero.pos, found)


## A camp nobody has to take that can still be walked to, for one who wants all; or -1.
func _left_over(sim: RefCounted) -> int:
	return sim.camps.find_custom(func(camp: Dictionary) -> bool: return thorough and camp.optional and not camp.taken and Ways.walk_to_camp(sim, sim.camps.find(camp), sim.hero.pos) < INF)


## To the next road before the horn, and then wherever they have come furthest,
## but never far out ahead of the line.
func _hold(sim: RefCounted) -> Vector2:
	var errand: Dictionary = Hold.errand(sim)
	if sim.front.left >= 0.0 and sim.hero.pos.distance_to(errand.pos) < 7.0:
		Hold.set_down(sim)
	# One who wants everything takes the camp by the road between two companies.
	for index in sim.camps.size() if thorough and int(sim.front.at) >= 0 else 0:
		var camp: Dictionary = sim.camps[index]
		if camp.optional and not camp.taken and (sim.front.left >= 0.0 or (camp.awake and Hold.over(sim, errand.pos) < -14.0)):
			return Ways.round_to_camp(sim, index, sim.hero.pos, camp.pos)
	var to: Vector2 = errand.pos
	if Hold.over(sim, to) < -32.0:
		to = Hold.meets(sim, errand.camp)
	return Ways.round_to_camp(sim, errand.camp, sim.hero.pos, to) if not Ways.passable(sim, sim.hero.pos, to) else to


## The nearest enemy soldier, for a camp whose last defenders keep their distance.
func _straggler(sim: RefCounted, otherwise: Vector2) -> Vector2:
	var found: Vector2 = otherwise
	var best: float = 30.0
	for one: Trooper in sim.troops:
		if one.team == Fighter.THEIRS and one.state != Trooper.DEAD and one.kind != Trooper.VILLAGER and one.pos.distance_to(sim.hero.pos) < best:
			best = one.pos.distance_to(sim.hero.pos)
			found = one.pos
	return found
