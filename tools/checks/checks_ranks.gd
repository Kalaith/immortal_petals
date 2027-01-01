extends "res://addons/hatchery/testing/check_module.gd"
## Shields turn light blows from the front and nothing else; drums drive those
## around them until the drummer falls.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func _battle(land: String, kind: int, keep: int) -> RefCounted:
	var sim := BattleSim.new(Sects.sect_for(land, 3).battle_setup(land, "lian"))
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.kind == kind and one.camp == 0).slice(0, keep)
	return sim


func check_shields():
	var sim := BattleSim.new(Sects.sect_for("mist_vale", 3).battle_setup("mist_vale", "lian"))
	for camp: Dictionary in sim.camps:
		# The garrisons that matter carry them; outposts and bands on the road do not.
		var bears: bool = camp.kind not in ["band", "outpost"]
		var index: int = sim.camps.find(camp)
		var all: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.camp == index)
		var shields: int = all.filter(func(one: Trooper) -> bool: return one.kind == Trooper.SHIELD).size()
		_check("%s has its shields, and nobody more" % camp.name, shields == int(camp.shields) and (shields > 0) == bears and all.size() == int(camp.troops), str([shields, all.size()]))
		_check("%s can break without opening one" % camp.name, int(camp.hold) <= all.size() - shields)
	sim.release()
	sim = _battle("mist_vale", Trooper.SHIELD, 1)
	var one: Trooper = sim.troops[0]
	var full: float = one.hp
	var hero: RefCounted = sim.hero
	for blow: Array in [["a light blow from the front", "light", 1.0, hero.info.lights[0].hits[0], false], ["a light blow from behind", "light", -1.0, hero.info.lights[0].hits[0], true],
			["a heavy blow", "heavy", 1.0, hero.info.heavies[1].hits[0], true], ["a dash", "dash", 1.0, hero.info.dash.hits[0], true], ["a technique", "art", 1.0, hero.info.art.hits[0], true]]:
		one.hp = full
		one.state = Trooper.WALK
		one.chill = 0.0
		one.dir = Vector2(0, 1)
		hero.pos = one.pos + Vector2(0, 1.5 * blow[2])
		hero.dir = hero.pos.direction_to(one.pos)
		hero.move_kind = blow[1]
		sim.take_events()
		sim._strike(hero, blow[3], 1.0)
		_check("%s %s" % [blow[0], "hurts" if blow[4] else "only rings"], (one.hp < full) == blow[4])
		_check("%s: heard" % blow[0], sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "warded") != blow[4])
	sim.release()
	return verdict()


func check_drummers():
	var sim := BattleSim.new(Sects.sect_for("crimson_gate", 3).battle_setup("crimson_gate", "lian"))
	var hero: RefCounted = sim.hero
	hero.max_hp = 99999.0
	hero.hp = 99999.0
	var drums: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.kind == Trooper.DRUMMER)
	_check("four drums at the gate", drums.size() == 4, str(drums.size()))
	var drum: Trooper = drums[0]
	for other: Trooper in drums.slice(1):
		other.state = Trooper.DEAD
	hero.pos = drum.pos + Vector2(3, 0)
	sim.camps[drum.camp].awake = true
	for step in 40:
		sim.tick()
	var wide: float = float(sim.rules.drum.radius)
	var driven := func() -> Array: return sim.troops.filter(func(one: Trooper) -> bool: return one.driven > 0.0)
	_check("those in its ring are driven, and no others", driven.call().size() > 10 and driven.call().all(func(one: Trooper) -> bool: return one.pos.distance_to(drum.pos) < wide + 2.5), str(driven.call().size()))
	_check("a few more may strike at her there", sim.drummed and Crowd.attackers(sim) == int(sim.rules.attackers) + int(sim.rules.drum.attackers))
	_check("the drummer backs away from her", drum.pos.distance_to(hero.pos) > 3.5)
	Crowd.wound(sim, drum, 9999.0, Vector2.UP, 0.0, hero)
	_check("the drum falls silent at once", driven.call().all(func(one: Trooper) -> bool: return one.pos.distance_to(drum.pos) > wide))
	_check("and they falter", sim.troops.any(func(one: Trooper) -> bool: return one.rest >= float(sim.rules.drum.falter)))
	for step in 20:
		sim.tick()
	_check("nobody is driven now", driven.call().is_empty() and not sim.drummed)
	sim.release()
	# Two drums over the same soldiers drive them no harder than one.
	sim = BattleSim.new(Sects.sect_for("crimson_gate", 3).battle_setup("crimson_gate", "lian"))
	drums = sim.troops.filter(func(one: Trooper) -> bool: return one.kind == Trooper.DRUMMER and one.camp == 2)
	sim.camps[2].awake = true
	drums[1].pos = drums[0].pos + Vector2(2, 0)
	for step in 16:
		sim.tick()
	_check("two drums count once", sim.troops.all(func(one: Trooper) -> bool: return one.driven <= 0.5))
	sim.release()
	return verdict()
