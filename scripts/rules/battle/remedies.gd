extends RefCounted
## What gives the leader her health back in the field. Taking a camp heals
## nobody by itself: medicine is left lying in it, and each jar gives some back
## to whoever walks up to it hurt. Left alone for a while she also recovers by
## herself, slowly and never the whole way. Her flask is flask.gd. `remedies` in
## balance.json has the numbers; the simulation's `remedies` are {pos, taken}.

## Metres at which a jar is picked up, and how far from the middle they lie.
const TAKEN: float = 1.8
const SPREAD: float = 2.4


## A camp has fallen: its medicine is there to be taken, now or later.
static func leave(sim: RefCounted, camp: Dictionary) -> void:
	if sim.vows.has("unhealed"):
		return
	var rule: Dictionary = sim.rules.remedies
	var count: int = int(rule.stronghold)
	if camp.kind == "outpost":
		count = int(rule.medicine) if camp.gives == "healing" else 0
	elif sim.camps_left() == 0 and sim.commander.shielded:
		# The last of them, before the barrier falls.
		count = int(rule.last)
	for index in count:
		var at: Vector2 = camp.pos + Vector2.from_angle(TAU * index / count + 0.6) * SPREAD
		sim.remedies.append({"pos": sim.keep_clear(at, 0.6), "taken": false})


static func tick(sim: RefCounted) -> void:
	if not sim.hero.standing() or not sim.duel.is_empty() or not sim.climb.is_empty():
		return
	var rule: Dictionary = sim.rules.remedies
	if sim.hero.since_hurt > float(rule.rest) and sim.hero.hp < sim.hero.max_hp * float(rule.up_to):
		sim.heal(float(rule.rate) * sim.STEP)
	if sim.ticks % 6 != 0:
		return
	for jar: Dictionary in sim.remedies:
		# Left where it is until most of it would do her good.
		if jar.taken or sim.hero.hp > sim.hero.max_hp * (1.0 - float(rule.heals) * 0.5) or sim.hero.pos.distance_to(jar.pos) > TAKEN:
			continue
		jar.taken = true
		var before: float = sim.hero.hp
		sim.heal(float(rule.heals))
		sim.emit("remedy", {"pos": sim.hero.pos, "amount": sim.hero.hp - before})
