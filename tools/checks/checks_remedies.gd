extends "res://addons/hatchery/testing/check_module.gd"
## What gives her health back in the field: medicine in fallen camps and rest.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const FieldMap = preload("res://scripts/presentation/ui/field_map.gd")


func _sim(vows: Array = []) -> RefCounted:
	var run: RefCounted = Sects.sect_for("crimson_gate", 3)
	var sim := BattleSim.new(run.battle_setup("mist_vale", "lian", vows))
	sim.troops.clear()
	sim.hero.hp = sim.hero.max_hp * 0.3
	sim.hero.since_hurt = 0.0
	return sim


func _jars(sim: RefCounted) -> Array:
	return sim.remedies.filter(func(jar: Dictionary) -> bool: return not jar.taken)


func check_remedies():
	var sim: RefCounted = _sim()
	var hero: RefCounted = sim.hero
	var rule: Dictionary = sim.rules.remedies
	var before: float = hero.hp
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if camp.kind == "seat":
			continue
		var had: int = sim.remedies.size()
		var last: bool = camp.kind == "stronghold" and not camp.optional and sim.camps_left() == 1
		sim.Camps.take(sim, index)
		var wanted: int = 0
		if camp.kind == "stronghold":
			wanted = int(rule.last if last else rule.stronghold)
		elif camp.kind == "outpost" and camp.gives == "healing":
			wanted = int(rule.medicine)
		_check("%s leaves what it should" % camp.name, sim.remedies.size() - had == wanted, str(sim.remedies.size() - had))
	_check("taking every camp heals nothing by itself", hero.hp == before)
	_check("the map shows each jar", FieldMap.marks(sim.land, sim).filter(func(mark: Dictionary) -> bool: return mark.kind == "remedy").size() == sim.remedies.size())
	_check("each can be stood beside", sim.remedies.all(func(jar: Dictionary) -> bool: return sim.keep_clear(jar.pos, hero.radius).distance_to(jar.pos) < 1.2))
	var count: int = sim.remedies.size()
	hero.pos = sim.remedies[0].pos
	hero.hp = hero.max_hp
	for step in 12:
		sim.Remedies.tick(sim)
		sim.ticks += 1
	_check("unhurt, she leaves it lying", _jars(sim).size() == count)
	hero.hp = hero.max_hp * 0.3
	sim.take_events()
	# Another jar of the same camp may lie within reach of the first.
	sim.ticks = 0
	sim.Remedies.tick(sim)
	var drunk: int = count - _jars(sim).size()
	_check("hurt, she takes it", drunk >= 1 and is_equal_approx(hero.hp, hero.max_hp * (0.3 + drunk * float(rule.heals))))
	_check("and it is told", sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "remedy").size() == drunk)
	sim.release()
	sim = _sim(["unhealed"])
	sim.Camps.take(sim, 0)
	_check("none for one who vowed to go unhealed", sim.remedies.is_empty())
	sim.release()
	return verdict()


func check_rest_heals():
	var sim: RefCounted = _sim()
	var hero: RefCounted = sim.hero
	var rule: Dictionary = sim.rules.remedies
	hero.since_hurt = float(rule.rest) - 0.5
	sim.Remedies.tick(sim)
	_check("not straight after a blow", is_equal_approx(hero.hp, hero.max_hp * 0.3))
	hero.since_hurt = float(rule.rest) + 1.0
	for step in 60:
		sim.Remedies.tick(sim)
	_check("then slowly", is_equal_approx(hero.hp, hero.max_hp * (0.3 + float(rule.rate))), str(hero.hp / hero.max_hp))
	for step in 60 * 60:
		sim.Remedies.tick(sim)
	_check("never the whole way", hero.hp >= hero.max_hp * float(rule.up_to) and hero.hp < hero.max_hp * (float(rule.up_to) + 0.01), str(hero.hp / hero.max_hp))
	sim.release()
	return verdict()
