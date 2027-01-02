extends "res://addons/hatchery/testing/check_module.gd"
## Tea for two: who can be asked, how often, and what is kept of it.
const Run = preload("res://scripts/rules/run.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")


func check_bonds():
	var run: RefCounted = Run.new_game(4)
	run.battles = 1
	_check("nobody to ask while there is only one", not Bonds.may_ask(run) and Bonds.pairs(run).is_empty())
	run.join("hong")
	var pair: String = Bonds.key("lian", "hong")
	_check("one name for two, either way round", pair == Bonds.key("hong", "lian") and Bonds.pairs(run) == [pair])
	run.battles = 0
	_check("not before the first battle", not Bonds.may_ask(run) and not Bonds.finish(run, pair))
	for tea in 3:
		run.battles += 1
		_check("tea %d is the next talk" % (tea + 1), Bonds.next_scene(run, pair) == "tea_hong_lian_%d" % (tea + 1), Bonds.next_scene(run, pair))
		# Left in the middle, it has not been had.
		var left: RefCounted = Run.from_snapshot(run.snapshot())
		_check("and still is when it was not finished", Bonds.next_scene(left, pair) == Bonds.next_scene(run, pair))
		_check("it counts", Bonds.finish(run, pair) and Bonds.had(run, pair) == tea + 1)
		var loaded: RefCounted = Run.from_snapshot(run.snapshot())
		_check("once a battle, also after loading", not Bonds.may_ask(run) and not Bonds.finish(loaded, pair) and Bonds.had(loaded, pair) == tea + 1)
	run.battles += 1
	_check("then they are close, and have said it all", Bonds.close(run, pair) and not Bonds.may_ask(run))
	# A save from before.
	var old: Dictionary = run.snapshot()
	old.erase("bonds")
	old.erase("tea_after")
	old[SaveGame.KEY] = 9
	var now: Dictionary = SaveGame._migrate(old)
	_check("an older save loads, with tea to be had", SaveGame.valid(now) and now.bonds.is_empty() and Bonds.may_ask(Run.from_snapshot(now)))
	var older: Dictionary = run.snapshot()
	for key: String in ["bonds", "tea_after", "party", "forms", "training"]:
		older.erase(key)
	older[SaveGame.KEY] = 5
	_check("and one from version 5", SaveGame.valid(SaveGame._migrate(older)))
	for bad: Dictionary in [{"lian+hong": 1}, {"hong+nobody": 1}, {"hong": 1}, {"hong+lian": -1}]:
		now.bonds = bad
		_check("a save with %s is refused" % str(bad), not SaveGame.valid(now))
	now.bonds = {}
	now.tea_after = int(now.battles) + 1
	_check("nor is tea had after a battle still to come", not SaveGame.valid(now))
	return verdict()


func check_bond_pairs():
	var run: RefCounted = Run.new_game(4)
	run.battles = 1
	for id: String in ["hong", "su"]:
		run.join(id)
	_check("no Yulan before she is here", Bonds.pairs(run).size() == 3 and not Bonds.pairs(run).any(func(pair: String) -> bool: return pair.contains("yulan")))
	run.join("yulan")
	_check("four make six pairs, each with three talks", Bonds.pairs(run).size() == 6 and Bonds.pairs(run).all(func(pair: String) -> bool: return Bonds.written(pair) == 3))
	for pair in Bonds.pairs(run):
		for tea in 3:
			var lines: Array = Catalog.scene(Bonds.scene_id(pair, tea + 1))
			_check("%s %d: only those two speak" % [pair, tea + 1], lines.map(func(line: Array) -> String: return line[0]).all(func(id: String) -> bool: return Bonds.of(pair).has(id)) and Bonds.of(pair).all(func(id: String) -> bool: return lines.any(func(line: Array) -> bool: return line[0] == id)))
	_check("one tea is the tea for all of them", Bonds.finish(run, "hong+su") and not Bonds.may_ask(run) and Bonds.had(run, "hong+lian") == 0)
	run.battles += 1
	run.roster.erase("su")
	run.guests.append("su")
	_check("nobody who is a guest or has gone", Bonds.pairs(run).size() == 3 and Bonds.next_scene(run, "hong+su").is_empty() and not Bonds.finish(run, "hong+su"))
	_check("what they had is kept", Bonds.had(run, "hong+su") == 1)
	# Every conversation belongs to a pair, by its right name, with none missing between.
	for scene: Dictionary in Catalog.data.entries("scenes", "scenes"):
		if str(scene.id).begins_with("tea_"):
			var parts: PackedStringArray = str(scene.id).split("_")
			var tea: int = int(parts[-1])
			var named: String = "+".join(str(scene.id).trim_prefix("tea_").trim_suffix("_%d" % tea).split("_"))
			_check("%s can be reached" % scene.id, Bonds.known(named) and tea <= Bonds.written(named))
	return verdict()


## At either kind of table: two on its chairs, the master by it, and both off
## about their day when it is over.
func check_bond_seats():
	var run: RefCounted = Run.new_game(4)
	run.join("hong")
	run.works.append("pond")
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	for home: String in ["tea", "pond"]:
		for id: String in ["lian", "hong"]:
			view.folk.summon(id, Vector2(2, 8), "stroll")
			view.dismiss(id)
		var index: int = view._seats.find_custom(func(one: Dictionary) -> bool: return one.home == home and not view.folk.sits_at(one.at))
		var chairs: Array = view.table_of(index)
		_check("%s: both chairs are free" % home, chairs.size() == 2)
		view.serve(["hong", "lian"], chairs)
		for tick in 30:
			view.advance(1.0 / 60.0, Vector2.ZERO)
		_check("%s: they sit face to face" % home, view.people.hong.pos.distance_to(chairs[0].at) < 0.05 and view.people.lian.pos.distance_to(chairs[1].at) < 0.05 and (view.people.hong.dir as Vector2).dot(view.people.lian.dir) < -0.9)
		_check("%s: the table is taken" % home, view.table_of(index).is_empty())
		_check("%s: the master is beside it" % home, view.master_at.distance_to(chairs[0].table) < 3.0 and view.master_at.distance_to(chairs[0].at) > 0.3)
		for id: String in ["lian", "hong"]:
			view.dismiss(id)
		# They may well come back to a chair later: what counts is that they rose.
		var up: Dictionary = {}
		for tick in 60 * 12:
			view.advance(1.0 / 60.0, Vector2.ZERO)
			for id: String in ["lian", "hong"]:
				if view.people[id].pos.distance_to(chairs[0].table) > 1.2:
					up[id] = true
				if view.people[id].out == view.folk.NOWHERE and up.has(id) and not up.has(id + " ashore"):
					up[id + " ashore"] = true
					_check("%s: %s leaves by the way out" % [home, id], view.people[id].pos.distance_to(chairs[0].get("door", chairs[0].rise)) < 0.5, str(view.people[id].pos))
		_check("%s: then they get up" % home, up.has("lian") and up.has("hong"))
	view.queue_free()
	return verdict()
