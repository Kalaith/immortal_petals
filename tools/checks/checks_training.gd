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
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const Folk = preload("res://scripts/presentation/sect/folk.gd")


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


func check_temper_grades():
	var run: RefCounted = Run.new_game(1)
	run.stones = 10000
	run.iron = 1000
	_check("no forge, no tempering", run.temper_block("lian") == "forge" and not run.temper("lian"))
	run.build("forge")
	run.stones = 10000
	var base: float = run.stats("lian").power
	for step in 3:
		_check("mortal steel waits for no land", run.temper("lian"))
		_check("each worth 12%", is_equal_approx(run.stats("lian").power, base * (1.0 + 0.12 * (step + 1))), str(run.stats("lian").power / base))
	_check("at the old price", run.stones == 10000 - 105 and run.iron == 1000 - 16, str([run.stones, run.iron]))
	var lands: Array = Catalog.territories().map(func(land: Dictionary) -> String: return land.id)
	run.captured = lands.slice(0, 3)
	_check("spirit steel waits for the fourth land", run.temper_block("lian") == "land" and run.temper_lands("lian") == 4 and not run.temper("lian") and run.iron == 984)
	# A save from when three was all there was.
	run = Run.from_snapshot(run.snapshot())
	for needed: int in [4, 5, 7, 9, 11, 13]:
		run.captured = lands.slice(0, needed - 1)
		_check("not before %d lands" % needed, run.temper_block("lian") == "land")
		run.captured = lands.slice(0, needed)
		var power: float = run.stats("lian").power
		_check("tempered with %d" % needed, run.temper("lian"))
		_check("for 5% of her base", is_equal_approx(run.stats("lian").power - power, base * 0.05))
	_check("finer steel at its price", run.stones == 10000 - 660 and run.iron == 1000 - 70, str([run.stones, run.iron]))
	run.iron = 0
	run.join("hong")
	_check("nor on credit", run.temper_block("hong") == "cost" and not run.temper("hong"))
	_check("the grade is saved", Run.problems(run.snapshot()).is_empty() and Run.from_snapshot(run.snapshot()).roster.lian.temper == 9 and run.temper_block("lian") == "done")
	_check("three grades of three", range(10).map(func(steps: int) -> int: return Run.grade_of(steps)) == [0, 0, 0, 0, 1, 1, 1, 2, 2, 2])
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


## Every two of them can be watched, whatever they were doing before, and go
## back to their day after it.
func check_pointers_bout():
	var run: RefCounted = Run.new_game(1)
	for id: String in ["hong", "su", "yulan"]:
		run.join(id)
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.works.append("quarters")
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var folk: Folk = view.folk
	folk._rng.seed = 5
	view.master_at = SectView.PLACES.yard[2]
	var who: Array = run.roster.keys()
	for a in who.size():
		for b in who.size():
			if a == b:
				continue
			# The ring is in use, and one of the two is busy in another.
			folk._start_bout(0, who[(a + 1) % 4], who[(a + 2) % 4])
			if folk._bouts[1].is_empty():
				folk._start_bout(1, who[a], "qin" if folk.people.has("qin") else who[(a + 3) % 4])
			var pair: Array = [who[a], who[b]]
			var long: float = folk.trade_pointers(pair)
			_check("%s take the ring over" % [pair], folk._bouts[0].sides == pair and pair.all(func(id: String) -> bool: return folk._there(folk.people[id])))
			_check("nobody is in two bouts", not pair.any(func(id: String) -> bool: return folk._bouts.slice(1).any(func(bout: Dictionary) -> bool: return not bout.is_empty() and bout.sides.has(id))))
			var round_them: Array = folk.people.keys().filter(func(id: String) -> bool: return folk.people[id].doing == "watch")
			_check("they are watched", round_them.size() >= 5, str(round_them))
			for id: String in round_them:
				_check("%s has room to stand" % id, view._clear(folk.people[id].pos).distance_to(folk.people[id].pos) < 0.06)
			# Every other one is cut short.
			for step in int((long + 0.3 if b % 2 else 2.0) * 20.0):
				folk.advance(0.05)
			folk.end_lesson()
			_check("the ring is free again", folk._bouts[0].is_empty())
			for step in 100:
				folk.advance(0.05)
			_check("everyone is back to their day", folk.people.keys().all(func(id: String) -> bool: return folk.people[id].doing != "watch" and (id == "mei" or float(folk.people[id].left) < Folk.HELD)))
	view.queue_free()
	return verdict()


## The map table tells of every land, those whose strongholds hold nothing too.
func check_map_tells_the_company():
	const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")
	const Holdings = preload("res://scripts/rules/battle/holdings.gd")
	var run: RefCounted = Run.new_game(1)
	run.training = 5
	run.buildings.lodge = 1
	var main := FakeMain.new()
	main.run = run
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(main)
	var page := MapPanel.new(main)
	root.add_child(page)
	var company: String = "22 soldiers"
	var told: Callable = func() -> bool: return page._side.get_children().any(func(line: Node) -> bool: return line is Label and line.text.contains(company) and line.text.contains("5 of 12"))
	_check("alone with her soldiers", told.call() and run.battle_setup("willow_ford", "lian").allies == 22)
	run.join("hong")
	page._tell()
	_check("with her sisters", told.call())
	for land: Dictionary in Catalog.territories():
		for hold: Dictionary in land.strongholds:
			var key: String = Holdings.words(land.id, hold, "")
			_check("%s says what it holds or nothing" % hold.name, key.is_empty() == str(hold.get("holds", "")).is_empty())
	page.free()
	main.free()
	return verdict()


## Soldiers trained past the third rank before there were forms: the yard offers
## the choice at once, and the button teaches it.
func check_training_form_waiting():
	var run: RefCounted = Run.new_game(1)
	run.join("hong")
	run.join("su")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate", "nine_bend"])
	run.training = 4
	run.stones = 0
	var main := FakeMain.new()
	main.run = run
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(main)
	var page: Control = load("res://scripts/presentation/sect/yard_panel.gd").new(main)
	root.add_child(page)
	_check("the first of them is suggested", page.form == "still_water")
	page._pick("ember_charge")
	page._learn()
	_check("learned for nothing", run.forms == ["ember_charge"] and run.training == 4 and run.stones == 0)
	page._learn()
	_check("and only one", run.forms.size() == 1 and page.form.is_empty())
	run.training = 8
	run.forms.append("rising_wind")
	page.pair = ["hong", "su"]
	page.refresh()
	_check("a pair with none left to teach offers none", page.form.is_empty())
	page.free()
	main.free()
	return verdict()


## The third rank gives the outer disciples a new sash, and the fourth does not.
func check_training_changes_the_sashes():
	var run: RefCounted = Run.new_game(1)
	run.join("hong")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate", "nine_bend"])
	run.works.append("quarters")
	run.stones = 500
	run.training = 2
	run.first_time("intro")
	var main := FakeMain.new()
	main.run = run
	var screen: Control = load("res://scripts/presentation/sect/sect_screen.gd").new(main, {})
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(main)
	root.add_child(screen)
	screen.view.master_at = SectView.PLACES.yard[2]
	for rank in [3, 4]:
		screen.use_place("yard")
		screen.panel._trade()
		var folk: Folk = screen.view.folk
		var outer: Array = folk.people.keys().filter(func(id: String) -> bool: return Folk.POSTS.has(id))
		var bodies: Array = outer.map(func(id: String) -> Node: return folk.people[id].figure)
		screen._skip_lesson()
		screen._process(0.05)
		for step in outer.size() + 1:
			folk.advance(0.02)
		var kept: bool = outer.map(func(id: String) -> Node: return folk.people[id].figure) == bodies
		_check("rank %d %s" % [rank, "changes them" if rank == 3 else "changes nobody"], not outer.is_empty() and run.training == rank and kept == (rank == 4))
		_check("they wear the sash earned", outer.all(func(id: String) -> bool: return folk.people[id].figure.look.sash == CompanyLook.LOOKS[1].sash))
		screen._skip_lesson()
	screen.free()
	main.free()
	return verdict()


## The lesson is paid for and saved before anyone bows, so skipping costs nothing.
func check_pointers_bout_skipped():
	var run: RefCounted = Run.new_game(1)
	run.join("hong")
	run.captured.append("willow_ford")
	run.stones = 50
	run.first_time("intro")
	var main := FakeMain.new()
	main.run = run
	var screen: Control = load("res://scripts/presentation/sect/sect_screen.gd").new(main, {})
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	root.add_child(main)
	root.add_child(screen)
	screen.view.master_at = SectView.PLACES.yard[2]
	screen.use_place("yard")
	screen.panel._trade()
	_check("learned and saved at once", run.training == 1 and run.stones == 30 and main.saved.get("training") == 1 and main.saved.get("stones") == 30, str(main.saved.get("training")))
	_check("the bout is on", screen._lesson >= 0.0 and not screen._walking())
	screen._process(0.1)
	screen._skip_lesson()
	screen._process(0.1)
	_check("skipping shows the rank", screen._lesson >= 0.0 and screen._card.modulate.a > 0.0)
	screen._skip_lesson()
	_check("then the grounds are open again", screen._walking() and screen.view.gaze.is_empty() and screen._card.modulate.a == 0.0)
	_check("one rank, paid once", run.training == 1 and run.stones == 30)
	screen.free()
	main.free()
	return verdict()


## What the sect's screen asks of main.gd.
class FakeMain extends Node:
	var run: RefCounted
	var saved: Dictionary = {}
	var scripted: bool = true
	var sound := FakeSound.new()
	var settings := {"store": {"values": {"camera_speed": 0.5}}}

	func save() -> void:
		saved = run.snapshot()


class FakeSound extends RefCounted:
	func cue(_key: String, _pitch: float = 1.0, _loud: float = 0.0) -> void:
		pass

	func set_mood(_mood: String) -> void:
		pass
