extends "res://addons/hatchery/testing/check_module.gd"
## The bout for practice: every pairing can be fought to its end, each opponent
## fights as herself, and nothing of it reaches the campaign.
const Growth = preload("res://tools/growth.gd")
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Spar = preload("res://scripts/rules/battle/spar.gd")
const Training = preload("res://scripts/rules/training.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const DataRules = preload("res://addons/hatchery/core/data_rules.gd")

const AGAINST: Dictionary = {"hp": 800.0, "power": 100.0}


func check_spar_isolated():
	for stage in 2:
		var run: RefCounted = Growth.sect_before("cloud_stair", "lian", 5) if stage == 1 else Run.new_game(5)
		if stage == 0:
			run.join("hong")
		var before: String = JSON.stringify(run.snapshot())
		for mine: String in Spar.able(run):
			for foe: String in Spar.able(run):
				if mine == foe:
					continue
				var sim := BattleSim.new(Spar.setup(run, mine, foe, 11))
				_check("nobody else is there", sim.troops.is_empty() and sim.fighters.size() == 2)
				var bot := Bot.new(11)
				var bound: bool = false
				while sim.outcome.is_empty() and sim.clock < 120.0:
					bot.act(sim)
					sim.tick()
					bound = bound or not sim.duel.is_empty()
				print("  %s against %s: %s in %d s, health %d%%" % [mine, foe, sim.outcome, sim.clock, 100.0 * sim.hero.hp / sim.hero.max_hp])
				_check("%s and %s come to an end" % [mine, foe], bound and not sim.outcome.is_empty(), str(sim.clock))
				_check("nobody is struck down", sim.outcome != "lost" or sim.hero.standing())
				sim.release()
		_check("the run is as it was, its dice too", JSON.stringify(run.snapshot()) == before)
	return verdict()


## A lesson fought instead of watched: one rank, bought before the bout, and
## nothing more for winning, losing or leaving.
func check_spar_lesson():
	var run: RefCounted = Growth.sect_before("mist_vale", "lian", 5, true)
	run.stones = 500
	_check("the lesson is paid for", Training.trade(run, ["lian", "hong"]) and run.training == 1)
	var before: String = JSON.stringify(run.snapshot())
	for way: String in ["won", "lost", "left"]:
		var sim := BattleSim.new(Spar.setup(run, "lian", "hong", 4))
		if way != "left":
			sim.hero.pos = Vector2(0, 4)
			sim.tick()
			if way == "won":
				sim.commander.enter("stunned")
			else:
				sim.hero.hp = 1.0
			sim.tick()
			_check("it was " + way, sim.outcome == way, sim.outcome)
		sim.release()
		_check("still one rank and nothing else once " + way, JSON.stringify(run.snapshot()) == before)
	return verdict()


## On the real screen: the key that bows also bows out, before or after a blow,
## and the sect it comes back to is the one that was left.
func check_spar_bows_out():
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.run = Run.new_game(5)
	main.run.join("hong")
	main.show_sect()
	var before: String = JSON.stringify(main.run.snapshot())
	for action: String in ["interact", "bow"]:
		main.start_spar("lian", "hong")
		var screen: Control = main.screens.current
		_check("she is in the ring", screen.has_method("is_spar") and screen.is_spar())
		screen.sim.hero.hp *= 0.5
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		screen._unhandled_input(press)
		_check("%s goes back to the sect" % action, main.screens.current != screen and main.screens.current.has_method("use_place"))
		_check("with nothing changed", JSON.stringify(main.run.snapshot()) == before)
	main.queue_free()
	return verdict()


func check_spar_opponents():
	var run: RefCounted = Growth.sect_before("cloud_stair", "lian", 5)
	var errors: Array[String] = []
	var sets: Dictionary = {}
	for id: String in Catalog.disciple_ids():
		var stats: Dictionary = run.stats(id)
		var made: Dictionary = Spar.opponent(id, stats, AGAINST, Balance.dict("spar"))
		Catalog._check_officer_moves(DataRules.new(errors, id), made)
		sets[JSON.stringify(made.moves)] = true
		_check("%s has her own weapon and element" % id, made.weapon == Catalog.disciple(id).weapon and made.element == Catalog.disciple(id).element)
		for move: Dictionary in made.moves:
			var whole: float = 0.0
			for hit: Dictionary in move.hits:
				whole += float(hit.dmg) * int(hit.get("count", 1))
			_check("%s: no move takes a third" % id, whole * float(made.power) * 1.25 < 800.0 * 0.34, "%.0f" % (whole * float(made.power) * 1.25))
		var swift: Dictionary = stats.duplicate()
		swift.art_reach = 1.3
		_check("%s: her dao is in it" % id, float(Spar.opponent(id, swift, AGAINST, Balance.dict("spar")).moves[-1].reach) > float(made.moves[-1].reach))
	_check("every move is sound", errors.is_empty(), str(errors))
	_check("four different fighters", sets.size() == 4)
	return verdict()
