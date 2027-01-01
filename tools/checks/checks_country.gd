extends "res://addons/hatchery/testing/check_module.gd"
## Crossing a wide land: the light-footed run, and being carried back once.
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Posts = preload("res://tools/checks/checks_posts.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func check_light_foot():
	var sim: RefCounted = Grounds.battle()
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	_run(sim, 60, Vector2(0, -1))
	_check("not at once", sim.hero.lightness == 0.0)
	sim.hero.pos = Vector2(0, 80)
	_run(sim, 90, Vector2(0, -1))
	_check("after a moment alone she runs", sim.hero.lightness == 1.0 and absf(sim.hero.velocity.length() / sim.hero.speed - 1.5) < 0.02, str(sim.hero.velocity.length() / sim.hero.speed))
	sim.press("light")
	_run(sim, 2, Vector2(0, -1))
	_check("a blow ends it", sim.hero.lightness == 0.0)
	_run(sim, 150, Vector2(0, 1))
	sim.press("dodge")
	_run(sim, 2, Vector2(0, 1))
	_check("a dodge ends it", sim.hero.lightness == 0.0)
	sim.hero.pos = Vector2(0, 72)
	_run(sim, 150, Vector2(0, 1))
	_check("it comes again", sim.hero.lightness > 0.9)
	_run(sim, 30, Vector2.ZERO)
	_check("standing still ends it", sim.hero.lightness == 0.0)
	sim.release()
	# Beside a garrison, awake or not, it never begins.
	sim = Grounds.battle()
	sim.hero.hp = 99999.0
	sim.hero.max_hp = 99999.0
	sim.hero.pos = Vector2(-34, 36)
	var most: float = 0.0
	for step in 240:
		_run(sim, 1, Vector2.from_angle(step * 0.05))
		most = maxf(most, sim.hero.lightness)
	_check("never in a fight", most == 0.0, str(most))
	sim.release()
	return verdict()


func check_rises_once():
	var sim: RefCounted = Grounds.battle(Grounds.land_with_posts())
	sim.hero.pos = Vector2(-45, 34)
	_check("before a stronghold is held, one fall is the end", _fall(sim) == "lost")
	sim.release()
	sim = Grounds.battle(Grounds.land_with_posts())
	sim.camps[0].captain.enter("down")
	Posts._fell(sim, 0)
	# With the commander, far from there, and hurt.
	sim.hero.pos = Vector2(10, -66)
	sim.hero.prev = sim.hero.pos
	sim.hero.spirit = 60.0
	sim.commander.shielded = false
	sim.commander.awake = true
	sim.commander.hp = sim.commander.max_hp * 0.4
	sim.take_events()
	_check("then the first is not", _fall(sim).is_empty() and sim.hero.state == "down")
	var kinds: Array = []
	for step in 130:
		sim.tick()
		for event: Dictionary in sim.take_events():
			kinds.append(event.kind)
	var hero: Fighter = sim.hero
	_check("she rises at the stronghold", hero.state == "free" and hero.pos.distance_to(sim.camps[0].pos) < 3.0, "%s at %s" % [hero.state, hero.pos])
	_check("with half her health and no spirit", absf(hero.hp / hero.max_hp - 0.5) < 0.05 and hero.spirit < 1.0, str([hero.hp / hero.max_hp, hero.spirit]))
	_check("it is told", kinds.has("risen"))
	var chief: Fighter = sim.commander
	_check("the commander is back at his seat, as hurt as he was", chief.pos.distance_to(chief.home) < 1.0 and not chief.awake and absf(chief.hp / chief.max_hp - 0.4) < 0.03, str([chief.pos, chief.hp / chief.max_hp]))
	_check("the second fall is the end", _fall(sim) == "lost")
	sim.release()
	# The three lands without roads are as they were.
	sim = BattleSim.new(Sects.sect_for("crimson_gate", 3).battle_setup("crimson_gate", "lian"))
	sim.refuge = 0
	_check("in a small land one fall is the end", _fall(sim) == "lost")
	sim.release()
	return verdict()


static func _run(sim: RefCounted, ticks: int, way: Vector2) -> void:
	for step in ticks:
		sim.steer(way)
		sim.tick()
		sim.take_events()


static func _fall(sim: RefCounted) -> String:
	sim.hurt_hero(99999.0, Vector2.UP, 1.0, "foot")
	return sim.outcome
