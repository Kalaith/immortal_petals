extends "res://addons/hatchery/testing/check_module.gd"
## A sect of ten: nothing may depend on which disciples there are, or how many.
## Six are stood in for by copies of the four under names nothing has heard of.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Growth = preload("res://tools/growth.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Party = preload("res://scripts/rules/party.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const BattleView = preload("res://scripts/presentation/battle/battle_view.gd")


static func stand_in() -> Array:
	var all: Array = Catalog.data.entries("disciples", "disciples")
	var made: Array = []
	for index in 6:
		var one: Dictionary = all[index % 4].duplicate(true)
		one.merge({"id": "tenth_%d" % index, "name": "Newcomer %d" % index, "short": "New %d" % index, "join": "yield"}, true)
		made.append(one)
	all.append_array(made)
	Catalog.data._index.clear()
	return made


static func take_away(made: Array) -> void:
	for one: Dictionary in made:
		Catalog.data.entries("disciples", "disciples").erase(one)
	Catalog.data._index.clear()


static func sect_of_ten(land: String) -> RefCounted:
	var run: RefCounted = Growth.sect_before(land, "lian", 5)
	for id: String in Catalog.disciple_ids():
		run.join(id)
		run.roster[id].merge({"realm": run.roster.lian.realm, "dao": Catalog.disciple(id).daos[0].id}, true)
	return run


func check_ten_rules():
	var made: Array = stand_in()
	var run: RefCounted = sect_of_ten("white_jade_registry")
	_check("ten", run.roster.size() == 10, str(run.roster.keys()))
	_check("a save of ten loads", Run.from_snapshot(run.snapshot()) != null)
	for land: String in ["willow_ford", "mirror_lake", "moonlit_tombs", "white_jade_registry"]:
		var sim := BattleSim.new(run.battle_setup(land, "tenth_3"))
		var ours: int = sim.fighters.filter(func(one: RefCounted) -> bool: return one.team == 0).size()
		_check("%s: a leader and three" % land, ours == 1 + Party.most(), str(ours))
		for step in 300:
			sim.tick()
		sim.release()
	take_away(made)
	return verdict()


func check_ten_battle_view():
	var made: Array = stand_in()
	var run: RefCounted = sect_of_ten("white_jade_registry")
	var sim := BattleSim.new(run.battle_setup("willow_ford", "tenth_2"))
	var view: Node3D = BattleView.new(sim)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	for step in 20:
		sim.tick()
		view.draw_state(1.0, sim.STEP)
	sim._wound_officer(sim.commander, 999999.0)
	view.ending = 0.01
	view._gather_dancers()
	_check("the four of them dance", view.dancers.size() == 4, str(view.dancers.size()))
	for step in 400:
		view.draw_state(1.0, 0.03)
	view.queue_free()
	sim.release()
	take_away(made)
	return verdict()


func check_ten_sect():
	var made: Array = stand_in()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game()
	main.run = sect_of_ten("white_jade_registry")
	for id: String in ["intro", "ending", "ending_two", "ending_three"]:
		main.run.first_time(id)
	main.show_sect()
	_check("all ten are at home", Catalog.disciple_ids().all(func(id: String) -> bool: return main.screens.current.view.people.has(id)))
	for place: String in ["map", "meditation", "forge", "yard"]:
		main.screens.current.use_place(place)
		var panel: Control = main.screens.current.panel
		_check("%s opens" % place, panel != null)
	main.screens.current.talk_to("tenth_1")
	main.queue_free()
	take_away(made)
	return verdict()


## A disciple added to the data alone is told what she still wants.
func check_ten_are_asked_for():
	var before: Array = Catalog.problems()
	var made: Array = stand_in()
	made[0].erase("voice")
	var errors: Array = Catalog.problems()
	take_away(made)
	_check("nothing wrong with the four", before.is_empty(), str(before))
	for what: String in ["no talk_tenth_0_stayed", "no answer_tenth_0", "no say_mirror_lake_bow_tenth_0", "tenth_0 has no voice"]:
		_check("asks for: " + what, errors.any(func(error: String) -> bool: return error.contains(what)), str(errors.size()))
	return verdict()


## Who goes: everyone while there is room, then whoever was chosen, and the
## reflections at Mirror Lake are of those who came.
func check_ten_party():
	var few: RefCounted = Growth.sect_before("mirror_lake", "su", 5)
	_check("four: everyone else, as they joined", not Party.has_choice(few) and Party.of(few, "su") == few.roster.keys().filter(func(id: String) -> bool: return id != "su"))
	var made: Array = stand_in()
	var run: RefCounted = sect_of_ten("mirror_lake")
	_check("ten: the first three until someone is chosen", Party.of(run, "lian") == ["hong", "su", "yulan"], str(Party.of(run, "lian")))
	for id: String in ["tenth_4", "tenth_1"]:
		Party.choose(run, "lian", id)
	_check("those chosen stay, whoever filled in goes", Party.of(run, "lian") == ["yulan", "tenth_1", "tenth_4"], str(Party.of(run, "lian")))
	Party.choose(run, "lian", "tenth_1")
	Party.choose(run, "lian", "lian")
	_check("nobody twice, nor the leader", Party.of(run, "lian").size() == 3 and not run.party.has("lian"))
	_check("when one of them leads, another fills in", Party.of(run, "tenth_1").size() == 3 and not Party.of(run, "tenth_1").has("tenth_1") and Party.of(run, "tenth_1").has("tenth_4"))
	var setup: Dictionary = run.battle_setup("mirror_lake", "lian")
	_check("the lake shows who came", setup.land.strongholds.map(func(hold: Dictionary) -> String: return hold.captain) == ["yulan", "tenth_1", "tenth_4"])
	_check("they are remembered", Run.from_snapshot(run.snapshot()).party == run.party)
	var old: Dictionary = few.snapshot()
	old.erase("party")
	old[SaveGame.KEY] = 8
	var now: Dictionary = SaveGame._migrate(old)
	_check("an older save has chosen nobody", now.get("party") == [] and SaveGame.valid(now))
	now.party = ["su", "su"]
	_check("nobody twice in a save", not SaveGame.valid(now))
	take_away(made)
	return verdict()
