extends RefCounted
## Holes in the rock that breathe fire on a beat (`vents` in territories.json):
## quiet, then a mark that fills, then a burst that spares nobody. Each is fed
## by a stronghold and goes cold when that falls. A hammer blow with `vents`
## makes every one near it answer at once. During a duel they hold their breath.
##
## The simulation's `vents` are {pos, radius, camp, clock}: a vent bursts when
## its clock reaches the beat.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")


static func stand(sim: RefCounted) -> void:
	var beat: float = float(sim.rules.vents.beat)
	for entry: Dictionary in sim.land.get("vents", []):
		var fed: int = sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == entry.of)
		# One after another along each camp, so that the beat can be walked through.
		var place: int = sim.vents.filter(func(one: Dictionary) -> bool: return one.camp == fed).size()
		sim.vents.append({"pos": Vector2(entry.pos[0], entry.pos[1]), "radius": float(sim.rules.vents.radius), "camp": fed, "clock": fmod(place * beat * 0.38, beat * 0.7)})


static func cold(sim: RefCounted, vent: Dictionary) -> bool:
	return vent.camp >= 0 and sim.camps[vent.camp].taken


## How far its mark has filled, 0 while it is quiet.
static func marked(sim: RefCounted, vent: Dictionary) -> float:
	var rule: Dictionary = sim.rules.vents
	return 0.0 if cold(sim, vent) else clampf((float(vent.clock) - float(rule.beat) + float(rule.mark)) / float(rule.mark), 0.0, 1.0)


static func tick(sim: RefCounted) -> void:
	if sim.vents.is_empty() or not sim.duel.is_empty() or not sim.outcome.is_empty():
		return
	for vent: Dictionary in sim.vents:
		if cold(sim, vent):
			continue
		vent.clock += sim.STEP
		if vent.clock >= float(sim.rules.vents.beat):
			vent.clock = 0.0
			_burst(sim, vent)


## The ground is struck hard: those near skip to their mark.
static func answer(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	Gust.answer(sim, one, hit)
	if not hit.get("vents", false):
		return
	var rule: Dictionary = sim.rules.vents
	for vent: Dictionary in sim.vents:
		if not cold(sim, vent) and vent.pos.distance_to(one.pos) < float(rule.hears):
			vent.clock = maxf(vent.clock, float(rule.beat) - float(rule.mark))


## The one she stands on, or is about to, that will burst next; {} if none.
static func under(sim: RefCounted, at: Vector2) -> Dictionary:
	for vent: Dictionary in sim.vents:
		if marked(sim, vent) > 0.0 and at.distance_to(vent.pos) < float(vent.radius) + 0.4:
			return vent
	return {}


static func _burst(sim: RefCounted, vent: Dictionary) -> void:
	var rule: Dictionary = sim.rules.vents
	var at: Vector2 = vent.pos
	var wide: float = vent.radius
	sim.emit("vent", {"pos": at, "radius": wide})
	for other: Fighter in sim.fighters:
		if not other.standing() or other.shielded or other.pos.distance_to(at) > wide + other.radius * 0.5:
			continue
		if other.is_hero:
			sim.hurt_hero(other.max_hp * float(rule.hero), other.pos - at, float(rule.push), "vent")
		elif other.team == Fighter.THEIRS:
			var amount: float = minf(other.max_hp * float(rule.officer), other.hp - 1.0)
			if amount > 0.0:
				sim.emit("hit", {"pos": other.pos, "amount": amount, "who": other, "by": sim.hero, "element": "fire", "big": true})
				sim._wound_officer(other, amount)
	for other: Trooper in sim.soldiers_near(at, wide):
		if other.state != Trooper.DEAD and other.pos.distance_to(at) <= wide:
			Crowd.wound(sim, other, float(rule.soldier) * sim.level, at.direction_to(other.pos) * float(rule.push), float(rule.lift), sim.hero)
