extends "res://addons/hatchery/testing/check_module.gd"
## Holding a road: each company at its horn and not before, the breath between,
## the line won and lost, and captains who remember a duel.
const Sects = preload("res://tools/checks/checks_battle.gd")
const Growth = preload("res://tools/growth.gd")
const Training = preload("res://scripts/rules/training.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")


func _start(bowed: Array = []) -> RefCounted:
	var run: RefCounted = Sects.sect_for("mountain_foot", 7)
	run.bowed = bowed
	return BattleSim.new(run.battle_setup("mountain_foot", "lian"))


## Lets time pass with her out of harm's way.
func _wait(sim: RefCounted, seconds: float) -> Array[String]:
	var heard: Array[String] = []
	for tick in int(seconds * 60.0):
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			heard.append(event.kind)
	return heard


func _clear(sim: RefCounted, camp: int) -> void:
	for one: Trooper in sim.troops:
		if one.camp == camp and one.state != Trooper.DEAD:
			Crowd.wound(sim, one, 9999.0, Vector2(3, 0), 3.0, sim.hero)
	var chief: Fighter = sim.camps[camp].captain
	if chief != null:
		chief.hp = 0.0
		chief.enter("down")


func check_hold():
	var sim: RefCounted = _start()
	var order: Array = sim.front.order
	_check("three companies and then their leader", order.size() == 4 and sim.camps[order[3]].kind == "seat")
	_check("they stand in sight from the start", order.all(func(camp: int) -> bool: return sim.troops.any(func(one: Trooper) -> bool: return one.camp == camp)))
	sim.hero.pos = Vector2(-62, 24)
	var heard: Array[String] = _wait(sim, float(sim.rules.hold.first) - 1.0)
	_check("nobody sets out before the horn", not heard.has("horn") and not sim.troops.any(func(one: Trooper) -> bool: return one.marching))
	_check("the next is known before it comes", Hold.next(sim) == order[0])
	for place in 3:
		heard = _wait(sim, maxf(sim.front.left, 0.0) + 0.5)
		_check("horn %d" % (place + 1), heard.count("horn") == 1 and Hold.latest(sim) == order[place])
		_check("only those called march %d" % (place + 1), not sim.troops.any(func(one: Trooper) -> bool: return one.marching and one.camp != order[place] and one.state != Trooper.DEAD))
		_clear(sim, order[place])
		heard = _wait(sim, 1.0)
		_check("then a breath %d" % (place + 1), heard.has("breath") and sim.front.left > 0.0 and Hold.next(sim) == order[place + 1])
	_wait(sim, sim.front.left + 0.5)
	_check("their leader comes last", Hold.latest(sim) == order[3] and not sim.commander.shielded)
	return verdict()


func check_hold_line():
	var sim: RefCounted = _start()
	for one: Trooper in sim.troops:
		if one.team == Fighter.OURS:
			one.state = Trooper.DEAD
	sim.hero.pos = Vector2(-62, 24)
	var limit: int = sim.front.most
	_wait(sim, 20.0)
	_check("nobody has passed yet", int(sim.front.passed) == 0)
	_check("they do not turn aside for her", not sim.troops.any(func(one: Trooper) -> bool: return one.marching and one.target == sim.hero))
	for part in 20:
		_wait(sim, 5.0)
		if not sim.outcome.is_empty():
			break
	_check("a road nobody holds is lost", sim.outcome == "lost" and int(sim.front.passed) >= limit, "%s %d" % [sim.outcome, sim.front.passed])
	_check("and it says why", sim.result().wounds.has("line"))
	return verdict()


## However well they are trained, her soldiers cannot do it without her.
func check_hold_needs_her():
	var run: RefCounted = Growth.sect_before("mountain_foot", "lian", 7)
	run.forms.assign(Training.forms().keys())
	var sim := BattleSim.new(run.battle_setup("mountain_foot", "lian"))
	sim.hero.pos = Vector2(-62, 40)
	while sim.outcome.is_empty() and sim.clock < 330.0:
		_wait(sim, 5.0)
	print("  the road without her: %s after %d s, %d got by, companies sent %d" % [sim.outcome, sim.clock, sim.front.passed, sim.front.at + 1])
	_check("trained soldiers alone lose the road", sim.outcome == "lost", "rank %d" % run.training)
	return verdict()


func check_hold_breath():
	var sim: RefCounted = _start()
	var before: int = sim.props.size()
	_check("something is set down", Hold.set_down(sim) and sim.props.size() == before + 1)
	while Hold.set_down(sim):
		pass
	_check("only so many", sim.front.stock == 0 and sim.props.size() == before + int(sim.rules.hold.stock))
	sim.hero.pos += Vector2(12, 0)
	_wait(sim, 4.0)
	var beside: Callable = func(one: Trooper) -> bool: return one.team == Fighter.OURS and one.pos.distance_to(sim.hero.pos) < 14.0
	_check("they come with her before the horn", sim.troops.filter(beside).size() > 8)
	sim.front.left = 0.01
	_wait(sim, 0.1)
	_check("nothing is set down after it", not Hold.can_set(sim))
	return verdict()


func check_hold_friends():
	var sim: RefCounted = _start(["ford_captain"])
	var friends: Array = sim.fighters.filter(func(one: Fighter) -> bool: return one.friend)
	_check("one beaten fairly stands with her", friends.size() == 1 and friends[0].id == "ford_captain" and friends[0].team == Fighter.OURS)
	_check("another leads that company", sim.camps[sim.front.order[0]].captain.id == "levy_deng")
	_check("the rest come as they were", sim.camps[sim.front.order[1]].captain.id == "bell_warden")
	var run: RefCounted = Sects.sect_for("mountain_foot", 7)
	run.add_work("garden")
	run.buildings.alchemy = 1
	sim = BattleSim.new(run.battle_setup("mountain_foot", "lian"))
	var helpers: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.helper)
	_check("those who live at the sect stand with her", helpers.size() == run.attendants().size() and not helpers.is_empty(), str(helpers.size()))
	for one: Trooper in helpers:
		Crowd.wound(sim, one, 9999.0, Vector2(4, 0), 3.0, sim.commander)
	_check("and cannot be lost", helpers.all(func(one: Trooper) -> bool: return one.state != Trooper.DEAD))
	return verdict()


func check_save_remembers_duels():
	var run: RefCounted = Sects.sect_for("mist_vale", 3)
	run.finish_battle({"territory": "mist_vale", "leader": "lian", "won": true, "kos": 9, "officers": 1, "treasures": [], "recruit": "", "bowed": ["ford_captain"]})
	_check("a duel won is remembered", run.bowed == ["ford_captain"])
	var data: Dictionary = run.snapshot()
	data[SaveGame.KEY] = SaveGame.VERSION
	_check("and saved", SaveGame.valid(data))
	data.erase("bowed")
	data[SaveGame.KEY] = 4
	var moved: Dictionary = SaveGame._migrate(data)
	_check("a save from before loads with none", moved.get("bowed") == [] and SaveGame.valid(moved))
	return verdict()
