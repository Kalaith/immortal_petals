extends RefCounted
## Falling in a long battle. In a land of roads the first fall is not the end,
## once a stronghold is held: she is carried back to the last one taken and
## rises with some of her health and no spirit. The second fall loses.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


## Whether there is a place to carry her to. She is down either way.
static func may(sim: RefCounted) -> bool:
	return sim.ground != null and not sim.risen and Fronts.refuge(sim) >= 0


static func fall(sim: RefCounted) -> void:
	sim.risen = true
	sim.refuge = Fronts.refuge(sim)
	sim.hero.wanted = ""
	if not sim.duel.is_empty():
		Challenge._end(sim)
	sim.emit("carried", {"camp": sim.refuge})


## While she is down: after a moment she stands where she was carried to.
static func tick(sim: RefCounted) -> void:
	var hero: Fighter = sim.hero
	hero.velocity = Vector2.ZERO
	if hero.time < float(sim.rules.rise.seconds):
		return
	var camp: Dictionary = sim.camps[sim.refuge]
	hero.pos = sim.keep_clear(camp.pos, hero.radius)
	hero.prev = hero.pos
	hero.hp = hero.max_hp * float(sim.rules.rise.health)
	hero.spirit = 0.0
	hero.since_hurt = 0.0
	hero.chill = 0.0
	hero.burn = 0.0
	hero.enter("free")
	sim.locked = null
	sim.shots.clear()
	sim.waves.clear()
	sim.patches.clear()
	var place: int = 0
	for one: Fighter in sim.fighters:
		if one == hero or not one.standing() or (one.team == Fighter.OURS and Fronts.away(sim, one.pos)):
			continue
		if one.team == Fighter.OURS:
			place += 1
			one.pos = sim.keep_clear(camp.pos + Vector2(2.4 if place % 2 else -2.4, 1.6), one.radius)
		elif one.awake:
			# Whoever beat her goes back to their place, as hurt as they were.
			one.pos = one.home
			one.awake = false
			one.velocity = Vector2.ZERO
			one.enter("free")
		else:
			continue
		one.prev = one.pos
	for one: Trooper in sim.troops:
		if one.target == hero:
			one.target = null
	sim.emit("risen", {"camp": sim.refuge})
