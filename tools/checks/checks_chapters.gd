extends "res://addons/hatchery/testing/check_module.gd"
## The campaign past its first chapter: what has ended, what is said of it and
## what comes next. Lands that do not exist yet are stood in for.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const SectScreen = preload("res://scripts/presentation/sect/sect_screen.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")


## Stands in for the lands still to be made, four to a chapter.
## Returns them; `take_away` removes them again.
static func stand_in() -> Array:
	var made: Array = []
	for row: Array in [["two", 4], ["three", 4], ["four", 4]]:
		if not Chapters.lands(row[0]).is_empty():
			continue
		var before: Array = Catalog.territories().map(func(land: Dictionary) -> String: return land.id)
		for index in row[1]:
			var land: Dictionary = Catalog.territory("crimson_gate").duplicate(true)
			land.merge({"id": "%s_%d" % [row[0], index + 1], "name": "Land %s %d" % [row[0], index + 1], "chapter": row[0], "map": [0.2 + 0.2 * index, 0.7 - 0.4 * (index % 2)]}, true)
			land.needs = {"captured": before if made.is_empty() else [made[-1].id], "realm": 1}
			made.append(land)
	Catalog.territories().append_array(made)
	_learn_anew()
	return made


static func take_away(made: Array) -> void:
	for land: Dictionary in made:
		Catalog.territories().erase(land)
	_learn_anew()


## The catalogue finds lands by an index it made before these were added.
static func _learn_anew() -> void:
	Catalog.data._index.clear()


func check_chapters():
	var run: RefCounted = Run.new_game(2)
	_check("the first chapter at the start", Chapters.now(run).id == "one" and Chapters.untold(run).is_empty() and SectScreen.next_aim(run) == "ford")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	_check("three lands end it", Chapters.behind(run) == 1 and Chapters.untold(run).ending == "ending" and Chapters.now(run).id == "two")
	_check("its ending is told once", run.first_time("ending") and Chapters.untold(run).is_empty())
	# An old save goes on, and its player is not shown the ending again.
	var saved: Dictionary = run.snapshot()
	var made: Array = stand_in()
	var loaded: RefCounted = Run.from_snapshot(saved)
	_check("a save with three lands loads among fifteen", loaded != null and loaded.captured.size() == 3 and Catalog.territories().size() == 15)
	_check("and the ending is not told again", Chapters.untold(loaded).is_empty())
	loaded.roster.lian.realm = 1
	made[0].needs.realm = 2
	_check("a land she is not yet ready for says so", SectScreen.next_aim(loaded) == "land_realm" and Chapters.open_lands(loaded).size() == 1, SectScreen.next_aim(loaded))
	made[0].needs.realm = 1
	_check("one she is ready for is named", SectScreen.next_aim(loaded) == "land" and Chapters.open_lands(loaded)[0].chapter == "two")
	_check("the sky waits for the last of them", not loaded.finished() and loaded.territory_block(Catalog.trial().id) == "land")
	for land: Dictionary in made:
		loaded.captured.append(land.id)
	_check("fifteen lands end them all", Chapters.behind(loaded) == 4 and loaded.finished() and Chapters.now(loaded).id == "four")
	_check("a later ending waits to be told", Chapters.untold(loaded).ending == "ending_two")
	_check("no aim left but the grounds", SectScreen.next_aim(loaded) in ["grounds", "heaven"])
	# The court has stopped growing, and there is room round all of it.
	for id: String in loaded.buildings:
		loaded.buildings[id] = 2 if id == "meditation" else 1
	for work: Dictionary in Catalog.works():
		loaded.works.append(work.id)
	var view := SectView.new(loaded)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	for id: String in SectView.PLACES:
		var at: Vector2 = SectView.PLACES[id][2]
		_check("room to use " + id, view._clear(at).distance_to(at) < 0.01, str(view._clear(at)))
	for kind: String in SectView.SPOTS:
		for at: Vector2 in SectView.SPOTS[kind]:
			_check("room to %s at %s" % [kind, at], view._clear(at).distance_to(at) < 0.01, str(view._clear(at)))
	view.queue_free()
	take_away(made)
	_check("nothing is left standing in", Catalog.territories().size() == 3 or not Chapters.lands("two").is_empty())
	return verdict()
