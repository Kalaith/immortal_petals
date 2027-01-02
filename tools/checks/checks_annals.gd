extends "res://addons/hatchery/testing/check_module.gd"
## The annals tell of what has been done, in order, and of nothing else.
const Run = preload("res://scripts/rules/run.gd")
const Annals = preload("res://scripts/rules/annals.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")


func _lands(run: RefCounted) -> Array:
	return Annals.pages(run).map(func(page: Dictionary) -> String: return page.land)


func check_annals_known_lands():
	var run: RefCounted = Run.new_game(4)
	_check("a new sect has nothing to read", Annals.pages(run).is_empty())
	var one: Array = ["willow_ford", "mist_vale", "crimson_gate"]
	run.captured.assign(one)
	_check("three lands, three pages, in order", _lands(run) == one)
	_check("nobody is named who was not met", not Annals.pages(run)[0].text.contains("Hong Yanmei"))
	run.join("hong")
	_check("and whoever was, is", Annals.pages(run)[0].text.contains("Hong Yanmei"))
	# Both ways round each fork: no page names a land not held.
	for forks: Array in [["nine_bend", "salt_flats", "ember_quarry", "drowned_library", "cloud_stair", "mirror_lake"], ["salt_flats", "nine_bend", "drowned_library", "ember_quarry", "mirror_lake", "cloud_stair"]]:
		var route: Array = one + ["lantern_market", forks[0], forks[1], "snow_crane", forks[2], forks[3], "lotus_marsh", "mountain_foot", "moonlit_tombs", forks[4], forks[5], "white_jade_registry"]
		run.captured.clear()
		for land: String in route:
			run.captured.append(land)
			var pages: Array[Dictionary] = Annals.pages(run)
			_check("%s: a page for each" % land, pages.size() == run.captured.size())
			for other: Dictionary in Catalog.territories():
				if not run.captured.has(other.id):
					_check("%s: nothing of %s yet" % [land, other.id], not pages.any(func(page: Dictionary) -> bool: return (page.title + page.text).contains(other.name)))
			if Catalog.territory(land).chapter != "four":
				_check("%s: nor of a later chapter" % land, not pages.any(func(page: Dictionary) -> bool: return page.heading.contains("The register")))
		_check("as they were won", _lands(run) == route, str(_lands(run)))
	_check("every one has its words", Annals.pages(run).all(func(page: Dictionary) -> bool: return page.text.length() > 80))
	_check("the last land is not the sky", not Annals.pages(run).any(func(page: Dictionary) -> bool: return page.title == Catalog.trial().name))
	run.heaven["hong"] = Ascension.STAYED
	var last: Dictionary = Annals.pages(run)[-1]
	_check("who climbed it is told at the end", last.land.is_empty() and last.who == "hong" and last.text.contains("Hong Yanmei") and Annals.pages(run).size() == 16)
	return verdict()


func check_annals_page():
	var main: Control = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game()
	var run: RefCounted = main.run
	var sect: Node = main.screens.current
	sect.use_place("pagoda")
	_check("an empty book can be closed", sect.panel != null and sect.panel._pages.is_empty())
	sect.shut()
	run.captured.assign(["willow_ford", "mist_vale", "crimson_gate"])
	sect.use_place("map")
	sect.panel.to_annals.emit()
	_check("the map opens the same book", sect.panel._pages.size() == 3 and sect.panel.at == 0)
	var turn := InputEventJoypadButton.new()
	turn.button_index = JOY_BUTTON_RIGHT_SHOULDER
	turn.pressed = true
	for step in 5:
		sect.panel._unhandled_input(turn)
	_check("the pages turn, and end", sect.panel.at == 2)
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	sect.panel._unhandled_input(back)
	_check("and it closes", sect.panel == null)
	run.heaven["lian"] = Ascension.STAYED
	sect.use_place("pagoda")
	sect.panel.turn(1)
	sect.panel.turn(1)
	sect.panel.turn(1)
	_check("the last page has someone on it", sect.panel.at == 3 and sect.panel._figures.size() == 1)
	# The pagoda's door is there once it is.
	sect.view.master_at = sect.view.BOOKS
	_check("no pagoda, no door", sect.view.within_reach().get("id", "") != "pagoda")
	run.works.append("pagoda")
	_check("then there is, and it can be stood at", sect.view.within_reach().get("id", "") == "pagoda" and sect.view._clear(sect.view.BOOKS).distance_to(sect.view.BOOKS) < 0.4)
	main.queue_free()
	return verdict()
