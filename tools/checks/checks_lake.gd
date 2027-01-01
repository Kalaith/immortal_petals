extends "res://addons/hatchery/testing/check_module.gd"
## The Drowned Library: soldiers shoved off a causeway are gone, she is not, and
## ink holds her until an element washes it off.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
## On the causeway north of the landing, in nobody's sight.
const SPOT := Vector2(4.5, 84)


func _battle() -> RefCounted:
	var sim: RefCounted = BattleSim.new(Sects.sect_for("drowned_library", 5).battle_setup("drowned_library", "lian"))
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	return sim


func check_lake():
	var sim: RefCounted = _battle()
	_check("arrows fly over it, and nobody walks there", sim.ground.kind_at(Vector2(20, 84)) == "water" and sim.ground.sees(Vector2(0, 84), Vector2(46, 50)) and sim.ground.inside(Vector2(20, 84)) < 0.0)
	var one: Trooper = sim.troops.filter(func(each: Trooper) -> bool: return each.team == Fighter.THEIRS)[0]
	for way: Vector2 in [Vector2(0, -1), Vector2(1, 0)]:
		one.pos = SPOT + Vector2(0.6, 0)
		one.hp = 9999.0
		one.state = Trooper.WALK
		sim.take_events()
		Crowd.wound(sim, one, 1.0, way * 5.0, 4.0, sim.hero)
		for step in 50:
			sim.tick()
		var fell: bool = sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "thrown_down" and event.how == "river")
		_check("a light shove %s" % ("over the edge is for good" if way.x > 0.0 else "along it is only a shove"), fell == (way.x > 0.0) and (one.state == Trooper.DEAD) == fell)
	sim.hero.pos = SPOT
	sim.hero.enter("hurt")
	sim.hero.push = Vector2(30, 0)
	for step in 40:
		sim.tick()
	_check("she is held at the edge", sim.ground.inside(sim.hero.pos) > 0.0 and sim.hero.standing())
	sim.release()
	return verdict()


func check_ink():
	var sim: RefCounted = _battle()
	var hero: Fighter = sim.hero
	var yao: Fighter = sim.commander
	hero.pos = SPOT
	yao.pos = SPOT + Vector2(-2, -4)
	yao.dir = Vector2(0, 1)
	Patches.leave(sim, yao, {"shape": "circle", "radius": 3.0, "ahead": 4.0, "ink": true})
	Patches.leave(sim, yao, {"shape": "line", "range": 10.0, "ink": true})
	_check("one blot for a round, two for a stroke", sim.patches.size() == 3 and sim.patches.all(func(patch: Dictionary) -> bool: return patch.element == "ink"))
	sim.patches = [sim.patches[0]] as Array[Dictionary]
	sim.patches[0].pos = hero.pos
	sim.patches[0].age = 1.0
	_check("it holds her feet", Patches.pace(sim) < 1.0)
	hero.spirit = 0.0
	Patches.sweep(sim, hero, {"shape": "circle", "radius": 3.0, "ahead": 0.0}, 1.0)
	_check("a bare blade leaves it", sim.patches.size() == 1)
	Patches.sweep(sim, hero, {"shape": "circle", "radius": 3.0, "ahead": 0.0, "element": true}, 1.0)
	_check("an element washes it off, and is paid for it", sim.patches.is_empty() and hero.spirit > 0.0 and Patches.pace(sim) == 1.0)
	sim.release()
	return verdict()
