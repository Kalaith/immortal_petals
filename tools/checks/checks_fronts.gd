extends "res://addons/hatchery/testing/check_module.gd"
## A field cut in two: who stands where, what a side left alone does, changing
## over, winning both, and losing one.
const Sects = preload("res://tools/checks/checks_battle.gd")
const Growth = preload("res://tools/growth.gd")
const Training = preload("res://scripts/rules/training.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Camps = preload("res://scripts/rules/battle/camps.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")


func _start(wanted: Array = []) -> RefCounted:
	return BattleSim.new(Sects.sect_for("moonlit_tombs", 7).battle_setup("moonlit_tombs", "lian", wanted))


func _wait(sim: RefCounted, seconds: float) -> Array[String]:
	var heard: Array[String] = []
	for tick in int(seconds * 60.0):
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			heard.append(event.kind)
	return heard


func _on(sim: RefCounted, place: int) -> Array:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS and one.state != Trooper.DEAD and Fronts.side_of(sim, one.pos) == place)


func check_two_fronts():
	var sim: RefCounted = _start()
	_check("a sister keeps the other side", sim.sides.size() == 2 and Fronts.keeper(sim) != null and Fronts.side_of(sim, Fronts.keeper(sim).pos) == 1)
	_check("with people on both", _on(sim, 0).size() >= 6 and _on(sim, 1).size() >= 6)
	_check("nobody walks from one to the other", Ways.walk_to_camp(sim, Fronts.holds(sim, sim.sides[1])[0], sim.hero.pos) == INF)
	_check("only who is with her can be called", not Calls.sisters(sim).has(Fronts.keeper(sim)))
	var theirs: Array[int] = Fronts.holds(sim, sim.sides[1])
	_wait(sim, 30.0)
	_check("a side left alone is pressed", sim.troops.any(func(one: Trooper) -> bool: return one.marching and theirs.has(one.camp)))
	_check("and does not win", not theirs.any(func(index: int) -> bool: return sim.camps[index].taken) and not sim.sides[1].won)
	sim.sides[1].steady = 0.51
	var heard: Array[String] = []
	for part in 40:
		heard.append_array(_wait(sim, 1.0))
		if heard.has("side_calls"):
			break
	_check("pressed too long, it calls", heard.has("side_calls"))
	var old: Fighter = sim.hero
	var next: Fighter = Fronts.keeper(sim)
	_check("they change places from any distance", Calls.change_block(sim) == "" and Calls.change_places(sim) and sim.hero == next and old.pos.distance_to(next.pos) > 40.0)
	_check("and the one she was keeps the other", Fronts.keeper(sim) == old)
	_wait(sim, 8.0)
	_check("with her there it steadies", sim.sides[1].steady > 0.9, str(sim.sides[1].steady))
	for index in theirs:
		Camps.take(sim, index)
	_check("a side is won when its strongholds are", sim.sides[1].won and sim.gates.filter(func(gate: Dictionary) -> bool: return gate.open).size() == 1)
	_check("there is still the other", sim.commander.shielded and Calls.change_places(sim) and Fronts.side_of(sim, sim.hero.pos) == 0)
	for index: int in Fronts.holds(sim, sim.sides[0]):
		Camps.take(sim, index)
	_check("both won, they are one again", sim.sides.is_empty() and not sim.commander.shielded and sim.gates.all(func(gate: Dictionary) -> bool: return gate.open))
	sim.hero.pos = sim.commander.pos + Vector2(0, 18)
	sim.commander.hp = 99999.0
	_wait(sim, 24.0)
	_check("and the other comes to her", next.pos.distance_to(sim.hero.pos) < 30.0, str(next.pos))
	return verdict()


## However well they are trained, a side she never goes to falls in the end.
func check_two_fronts_need_her():
	var run: RefCounted = Growth.sect_before("moonlit_tombs", "lian", 7)
	run.forms.assign(Training.forms().keys())
	var sim := BattleSim.new(run.battle_setup("moonlit_tombs", "lian"))
	while sim.outcome.is_empty() and sim.clock < 260.0:
		_wait(sim, 5.0)
	print("  the side without her: %s after %d s, steady %.2f" % [sim.outcome, sim.clock, sim.sides[1].steady if sim.sides.size() > 1 else -1.0])
	_check("trained soldiers alone lose it", sim.outcome == "lost" and sim.result().wounds.has("side"), "rank %d" % run.training)
	return verdict()


func check_two_fronts_lost():
	var sim: RefCounted = _start()
	for one: Trooper in _on(sim, 1):
		one.state = Trooper.DEAD
	sim.sides[1].steady = 0.3
	for part in 20:
		_wait(sim, 5.0)
		if not sim.outcome.is_empty():
			break
	_check("a side never gone to is lost, and the field with it", sim.outcome == "lost" and sim.result().wounds.has("side"), sim.outcome)
	sim = _start()
	sim.hero.enter("down")
	_check("she cannot be carried to the side she is not on", Fronts.refuge(sim) < 0)
	Camps.take(sim, Fronts.holds(sim, sim.sides[1])[0])
	_check("even when that one has a camp", Fronts.refuge(sim) < 0)
	var run: RefCounted = Sects.sect_for("moonlit_tombs", 7)
	var setup: Dictionary = run.battle_setup("moonlit_tombs", "lian")
	setup.sisters = []
	sim = BattleSim.new(setup)
	_check("alone, it is one field with every gate open", sim.sides.is_empty() and sim.gates.all(func(gate: Dictionary) -> bool: return gate.open))
	_wait(sim, 3.0)
	_check("and she can walk to all of it", Ways.walk_to_camp(sim, sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == "banners"), sim.hero.pos) < INF)
	return verdict()
