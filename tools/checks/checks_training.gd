extends "res://addons/hatchery/testing/check_module.gd"
## Trading pointers: what a lesson costs, how far the soldiers can be taught,
## and that only the soldiers are the better for it.
const Run = preload("res://scripts/rules/run.gd")
const Training = preload("res://scripts/rules/training.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")


func check_training_ranks():
	var run: RefCounted = Run.new_game(1)
	run.stones = 10000
	run.captured.append("willow_ford")
	_check("it takes two", Training.block(run, ["lian"]) == "pair" and Training.block(run, ["lian", "lian"]) == "pair")
	_check("who are here", Training.block(run, ["lian", "hong"]) == "pair")
	run.join("hong")
	var pair: Array = ["lian", "hong"]
	var before: Dictionary = run.stats("lian")
	var dice: int = run.rng.state
	_check("a lesson is given", Training.trade(run, pair) and run.training == 1)
	_check("paid once", run.stones == 9980)
	_check("the two gain nothing and no luck is spent", run.stats("lian") == before and run.rng.state == dice)
	_check("one rank for each land", Training.block(run, pair) == "land" and not Training.trade(run, pair) and run.training == 1 and run.stones == 9980)
	run.captured = Catalog.territories().map(func(land: Dictionary) -> String: return land.id)
	var given: int = 1
	while Training.trade(run, pair):
		given += 1
	_check("twelve in all, several in a row", given == 12 and run.training == 12 and Training.block(run, pair) == "done", str(given))
	_check("at the prices set", run.stones == 10000 - 610, str(run.stones))
	_check("and it is saved", Run.from_snapshot(run.snapshot()).training == 12)
	run.training = 3
	run.stones = 34
	_check("never on credit", Training.block(run, pair) == "cost" and not Training.trade(run, pair))
	run.heaven.hong = Ascension.GONE
	run.roster.erase("hong")
	run.stones = 35
	_check("one left alone has someone to face", Training.trade(run, Training.teachers(run)), str(Training.teachers(run)))
	return verdict()


func check_training_reaches_the_field():
	var run: RefCounted = Run.new_game(3)
	var plain := BattleSim.new(run.battle_setup("willow_ford", "lian"))
	run = Run.new_game(3)
	run.training = 5
	var taught := BattleSim.new(run.battle_setup("willow_ford", "lian"))
	_check("as many as before", plain.troops.size() == taught.troops.size())
	var ours: int = 0
	var theirs: bool = true
	for index in plain.troops.size():
		var one: Trooper = plain.troops[index]
		var other: Trooper = taught.troops[index]
		if one.team == Fighter.OURS:
			ours += 1
			_check("healthier by rank", is_equal_approx(other.hp, one.hp * 1.4), "%s %s" % [one.hp, other.hp])
		else:
			theirs = theirs and one.hp == other.hp
	_check("there are some", ours > 0)
	_check("the enemy learns nothing", theirs)
	_check("untrained is as it always was", plain.troops[-1].hp == float(plain.rules.troop.foot.hp) and _blow(plain, false) == float(plain.rules.ally_damage))
	_check("harder blows by rank", is_equal_approx(_blow(taught, false), float(plain.rules.ally_damage) * 1.6), str(_blow(taught, false)))
	_check("helpers strike as they did", _blow(taught, true) == float(plain.rules.ally_damage))
	var before: int = taught.troops.size()
	Crowd.muster_allies(taught, 1, taught.hero.pos)
	_check("those who come later are taught too", taught.troops.size() == before + 1 and is_equal_approx(taught.troops[-1].hp, 28.0 * 1.4))
	plain.release()
	taught.release()
	return verdict()


## What one of ours takes off an enemy with one blow.
func _blow(sim: BattleSim, helper: bool) -> float:
	var one: Trooper = Crowd._enlist(sim, Fighter.OURS, sim.hero.pos, false)
	var foe: Trooper = Crowd._enlist(sim, Fighter.THEIRS, sim.hero.pos, false)
	foe.camp = 0
	foe.hp = 1000.0
	foe.pos = one.pos + Vector2(1, 0)
	one.helper = helper
	one.target = foe
	Crowd._land(sim, one, sim.rules.troop.foot)
	sim.troops.erase(one)
	sim.troops.erase(foe)
	return 1000.0 - foe.hp
