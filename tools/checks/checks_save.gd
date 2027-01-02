extends "res://addons/hatchery/testing/check_module.gd"
## The campaign survives the save, carries on with the same draws, and a
## damaged save is refused rather than loaded.
const Expect = preload("res://addons/hatchery/testing/expect.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Run = preload("res://scripts/rules/run.gd")


func check_save_round_trip():
	var path: String = Expect.scratch_path("save_round_trip.json")
	AtomicFile.remove_all(path)
	SaveGame.use_path(path)
	var run: RefCounted = Run.new_game(11)
	run.finish_battle({"territory": "willow_ford", "leader": "lian", "won": true, "kos": 90, "officers": 3, "treasures": ["willow_pendant"], "recruit": "hong"})
	run.build("alchemy")
	run.brew_pill()
	run.breakthrough("lian", "still_lake")
	run.guests.append("su")
	run.stones = 500
	_check("the soldiers are taught", run.Training.trade(run, ["lian", "hong"]))
	_check("a work on the grounds is done", run.add_work("garden"))
	run.first_time("hello")
	_check("the run saves", SaveGame.save_run(run), SaveGame.last_error())
	var loaded: RefCounted = SaveGame.load_run()
	_check("the run loads", loaded != null, SaveGame.last_error())
	if loaded != null:
		_check("it loads as it was saved", loaded.snapshot() == run.snapshot())
		_check("it carries on with the same draws", loaded.battle_setup("willow_ford", "lian") == run.battle_setup("willow_ford", "lian"))
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_save_from_before_the_works_loads():
	var path: String = Expect.scratch_path("save_first_version.json")
	AtomicFile.remove_all(path)
	var old: Dictionary = Run.new_game(5).snapshot()
	old.erase("works")
	old[SaveGame.KEY] = 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	SaveGame.use_path(path)
	var loaded: RefCounted = SaveGame.load_run()
	_check("an older save loads with none done", loaded != null and loaded.works.is_empty() and loaded.stones == old.stones, SaveGame.last_error())
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_save_from_before_the_training_loads():
	var path: String = Expect.scratch_path("save_fifth_version.json")
	AtomicFile.remove_all(path)
	var run: RefCounted = Run.new_game(5)
	run.join("hong")
	run.captured.append_array(["willow_ford", "mist_vale"])
	run.roster.lian.temper = 3
	var old: Dictionary = run.snapshot()
	old.erase("training")
	old.erase("forms")
	old[SaveGame.KEY] = 5
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	SaveGame.use_path(path)
	var loaded: RefCounted = SaveGame.load_run()
	_check("a save of version 5 loads untrained, nothing else changed", loaded != null and loaded.training == 0 and loaded.snapshot() == run.snapshot(), SaveGame.last_error())
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


## The soldiers had passed the third rank before there were forms to learn.
func check_save_from_before_the_forms_loads():
	const Training = preload("res://scripts/rules/training.gd")
	var path: String = Expect.scratch_path("save_sixth_version.json")
	AtomicFile.remove_all(path)
	var run: RefCounted = Run.new_game(5)
	run.join("hong")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate", "nine_bend"])
	run.training = 4
	var old: Dictionary = run.snapshot()
	old.erase("forms")
	old[SaveGame.KEY] = 6
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	SaveGame.use_path(path)
	var loaded: RefCounted = SaveGame.load_run()
	_check("a save of version 6 loads, nothing else changed", loaded != null and loaded.snapshot() == run.snapshot(), SaveGame.last_error())
	_check("and its choice is waiting", Training.owed(loaded) == 1 and Training.teachable(loaded, ["lian", "hong"]).size() == 2)
	Training.teach(loaded, ["lian", "hong"], "ember_charge")
	_check("what is chosen is kept", SaveGame.save_run(loaded) and SaveGame.load_run().forms == ["ember_charge"], SaveGame.last_error())
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_damaged_save_refused():
	for damage: Callable in [
		func(d: Dictionary) -> void: d["stones"] = -4,
		func(d: Dictionary) -> void: d.erase("rng"),
		func(d: Dictionary) -> void: d["roster"] = {},
		func(d: Dictionary) -> void: d["roster"]["nobody"] = {"realm": 0, "qi": 0, "dao": "", "temper": 0, "kos": 0},
		func(d: Dictionary) -> void: d["roster"]["lian"]["realm"] = 9,
		func(d: Dictionary) -> void: d["captured"] = ["the_moon"],
		func(d: Dictionary) -> void: d["works"] = ["a_casino"],
		func(d: Dictionary) -> void: d["training"] = 99,
		func(d: Dictionary) -> void: d["forms"] = ["still_water"],
		func(d: Dictionary) -> void: d.merge({"training": 6, "forms": ["still_water", "still_water"]}, true),
		func(d: Dictionary) -> void: d.merge({"training": 3, "forms": ["drunken_goose"]}, true),
	]:
		var data: Dictionary = Run.new_game(3).snapshot()
		data[SaveGame.KEY] = SaveGame.VERSION
		_check("sound to begin with", SaveGame.valid(data))
		damage.call(data)
		_check("damage is refused", not SaveGame.valid(data), str(data).left(200))
	return verdict()
