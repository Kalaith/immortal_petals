extends RefCounted
## Rings that run out along the ground from a great bell. Each strikes whoever
## it passes, once; there are gaps in it to stand in, and it can be dodged
## through like any other blow.
##
## Waves are dictionaries {middle, radius, speed, range, gaps, wide, hit, owner,
## struck} in the simulation's `waves`: `gaps` are angles, `wide` half the width
## of each.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")


## A blow that is not struck from where its owner stands: a ring, or a stroke of
## the brush.
static func ring(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	if hit.shape == "stroke":
		Strokes.land(sim, one, hit)
		return
	var gaps: Array[float] = []
	var first: float = sim.rng.randf() * TAU
	for index in int(hit.gaps):
		gaps.append(wrapf(first + TAU * index / int(hit.gaps), -PI, PI))
	var wave: Dictionary = {
		"middle": one.pos, "radius": 0.0, "speed": float(hit.speed), "range": float(hit.range), "gaps": gaps,
		"wide": deg_to_rad(float(hit.gap)) * 0.5, "hit": hit, "owner": one, "struck": false,
	}
	sim.waves.append(wave)
	sim.emit("wave", {"wave": wave})


static func in_gap(wave: Dictionary, at: Vector2) -> bool:
	var angle: float = (at - wave.middle).angle()
	return wave.gaps.any(func(gap: float) -> bool: return absf(angle_difference(gap, angle)) <= float(wave.wide))


static func tick(sim: RefCounted) -> void:
	if sim.waves.is_empty():
		return
	var hero: Fighter = sim.hero
	for wave: Dictionary in sim.waves:
		var before: float = wave.radius
		wave.radius += float(wave.speed) * sim.STEP
		var power: float = wave.owner.power * float(wave.hit.dmg)
		# Passed once is passed: in a gap, through it or under it.
		if not wave.struck and hero.pos.distance_to(wave.middle) <= float(wave.radius):
			wave.struck = true
			if not in_gap(wave, hero.pos):
				sim.hurt_hero(power, hero.pos - wave.middle, float(wave.hit.push), "wave")
		for other: Trooper in sim.troops:
			if other.team == wave.owner.team or other.state == Trooper.DEAD:
				continue
			var far: float = other.pos.distance_to(wave.middle)
			if far > before and far <= float(wave.radius) and not in_gap(wave, other.pos):
				Crowd.wound(sim, other, power * 0.5, wave.middle.direction_to(other.pos) * 4.0, 3.0, wave.owner)
	sim.waves = sim.waves.filter(func(wave: Dictionary) -> bool: return wave.radius < wave.range and wave.owner.standing())
