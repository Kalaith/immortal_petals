extends "res://addons/hatchery/testing/check_module.gd"
## White Jade Registry: when it opens, its courts in any order, and what its
## fall ends. That it can be won is check_registry_won (checks_battle.gd).
const Growth = preload("res://tools/growth.gd")
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")

const HALL: String = "white_jade_registry"


func check_registry_opens_and_ends():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	_check("fourteen lands lead to it", run.captured.size() == 14 and run.territory_block(HALL, "lian").is_empty())
	for missing: String in ["mirror_lake", "cloud_stair"]:
		var short: RefCounted = Run.from_snapshot(run.snapshot())
		short.captured.erase(missing)
		_check("shut without " + missing, short.territory_block(HALL, "lian") == "land")
	# A save from when there were thirteen lands goes on from where it was.
	var old: Dictionary = run.snapshot()
	old.captured.erase("mirror_lake")
	var loaded: RefCounted = Run.from_snapshot(old)
	_check("a save of thirteen lands loads and has the lake to go to", loaded != null and loaded.captured.size() == 13 and Chapters.open_lands(loaded).map(func(land: Dictionary) -> String: return land.id) == ["mirror_lake"])
	_check("the Step waits for the Registry", not run.finished() and run.territory_block(Catalog.trial().id) == "land" and not Chapters.done(run, "four"))
	var won: Dictionary = Growth.victory(Catalog.territory(HALL), "lian")
	for time in 2:
		run.finish_battle(won)
	_check("it is held once, however often it is won", run.captured.size() == 15 and run.captured.count(HALL) == 1 and run.treasures.count("blank_page") == 1)
	for id: String in ["ending", "ending_two", "ending_three"]:
		run.first_time(id)
	_check("and it ends the last chapter", run.finished() and Chapters.untold(run).ending == "ending_four")
	_check("the Step is open to the highest realm", run.territory_block(Catalog.trial().id, "lian").is_empty())
	run.roster.su.realm = Catalog.highest_realm() - 1
	_check("and to nobody under it", run.territory_block(Catalog.trial().id, "su") == "realm")
	_check("all of it is kept", Run.from_snapshot(run.snapshot()).captured == run.captured)
	return verdict()


## What a land gives for being won, and not only to a sect that wins it first.
func check_gifts_come_home():
	for land: Dictionary in Catalog.territories():
		if not land.has("gift"):
			continue
		var run: RefCounted = Growth.sect_before(land.id, "lian", 5)
		var climb: bool = land.get("job", "") == "ladder"
		run.treasures.erase(land.gift)
		run.captured.append(land.id)
		var gains: Dictionary = run.finish_battle(Growth.victory(land, "lian"))
		_check("%s: %s" % [land.name, "its gift is the climber's to earn" if climb else "its gift comes home, late or not"], run.treasures.has(land.gift) != climb and gains.treasures.has(land.gift) != climb)
		run.finish_battle(Growth.victory(land, "lian"))
		_check("%s: and only one of it" % land.name, run.treasures.count(land.gift) == int(not climb))
	return verdict()


func check_registry_courts_in_any_order():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	for order: Array in [[0, 1, 2, 3], [3, 2, 1, 0], [2, 0, 3, 1]]:
		var sim := BattleSim.new(run.battle_setup(HALL, "lian"))
		for index in order.size():
			_check("Wuyou waits while a court stands %s" % [order], sim.commander.shielded)
			sim.Camps.take(sim, order[index])
			sim.tick()
		_check("and can be fought when none does %s" % [order], not sim.commander.shielded and sim.outcome.is_empty())
		sim.release()
	return verdict()
