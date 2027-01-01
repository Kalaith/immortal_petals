extends "res://addons/hatchery/testing/check_module.gd"
## Ember Quarry: vents that burn either side on a beat, go cold with the camp
## that feeds them and answer a hammer. And corners, which nobody sticks at.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Vents = preload("res://scripts/rules/battle/vents.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func check_vents():
	var sim: RefCounted = BattleSim.new(Sects.sect_for("ember_quarry", 5).battle_setup("ember_quarry", "lian"))
	var rule: Dictionary = sim.rules.vents
	_check("every camp feeds some", range(5).all(func(index: int) -> bool: return sim.vents.any(func(vent: Dictionary) -> bool: return sim.camps[vent.camp].id == ["slag", "moulds", "floor", "pay", sim.camps[sim.commander.camp].id][index])))
	_check("they stand where people walk", sim.vents.all(func(vent: Dictionary) -> bool: return sim.ground.inside(vent.pos) > 1.0))
	var vent: Dictionary = sim.vents[0]
	sim.vents = [vent] as Array[Dictionary]
	sim.hero.max_hp = 1000.0
	sim.hero.hp = 1000.0
	sim.hero.pos = vent.pos
	for one: Trooper in sim.troops:
		one.pos = Vector2(66, 84)
	var soldier: Trooper = sim.troops[0]
	soldier.pos = vent.pos + Vector2(1, 0)
	sim.camps[soldier.camp].awake = true
	sim.Crowd.tick(sim)
	vent.clock = float(rule.beat) - float(rule.mark) - 0.1
	_check("quiet, it warns of nothing", Vents.marked(sim, vent) == 0.0 and Vents.under(sim, vent.pos).is_empty())
	for step in int(float(rule.mark) * 30.0) + 6:
		Vents.tick(sim)
	_check("then a mark that fills", Vents.marked(sim, vent) > 0.3 and is_same(Vents.under(sim, vent.pos), vent) and sim.hero.hp == 1000.0)
	for step in int(float(rule.mark) * 30.0) + 6:
		Vents.tick(sim)
	_check("then fire, for her and for them", sim.hero.hp < 1000.0 and soldier.state in [Trooper.DEAD, Trooper.TUMBLE], str([sim.hero.hp, soldier.state]))
	_check("and quiet again", Vents.marked(sim, vent) == 0.0)
	sim.commander.pos = vent.pos + Vector2(0, 5)
	Vents.answer(sim, sim.commander, {"vents": true})
	Vents.tick(sim)
	_check("a hammer wakes it", Vents.marked(sim, vent) > 0.0)
	sim.duel = {"captain": sim.camps[0].captain}
	var clock: float = vent.clock
	Vents.tick(sim)
	_check("it holds its breath for a duel", vent.clock == clock)
	sim.duel = {}
	sim.camps[vent.camp].taken = true
	Vents.tick(sim)
	_check("it is cold once its camp has fallen", vent.clock == clock and Vents.marked(sim, vent) == 0.0)
	sim.release()
	return verdict()


func check_corners():
	var sim: RefCounted = BattleSim.new(Sects.sect_for("ember_quarry", 5).battle_setup("ember_quarry", "lian"))
	# In sight past a corner of rock, with less room than a body needs.
	var from := Vector2(-58.72471, -24.05514)
	var to := Vector2(-48, -52)
	_check("seen, but not walked to", Ways.straight(sim, from, to) and not Ways.passable(sim, from, to))
	var at: Vector2 = from
	for step in 600:
		var way: Vector2 = Ways.round_to_camp(sim, sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == "quench"), at, to)
		at = sim.keep_clear(at + at.direction_to(way) * 0.11, 0.6)
	_check("she comes round it", at.distance_to(to) < 2.0, str(at))
	sim.release()
	return verdict()
