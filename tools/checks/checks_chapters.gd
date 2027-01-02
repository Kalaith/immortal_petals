extends "res://addons/hatchery/testing/check_module.gd"
## The campaign past its first chapter: what has ended, what is said of it and
## what comes next. Lands that do not exist yet are stood in for.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const Training = preload("res://scripts/rules/training.gd")
const SectScreen = preload("res://scripts/presentation/sect/sect_screen.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")


## Stands in for the lands still to be made, each chapter up to its full count.
## Returns them; `take_away` removes them again.
static func stand_in() -> Array:
	var made: Array = []
	for chapter: Dictionary in Chapters.all():
		var row: Array = [chapter.id]
		var before: Array = Catalog.territories().map(func(land: Dictionary) -> String: return land.id)
		for index in range(Chapters.lands(row[0]).size(), int(chapter.lands)):
			var land: Dictionary = Catalog.territory("crimson_gate").duplicate(true)
			land.merge({"id": "%s_%d" % [row[0], index + 1], "name": "Land %s %d" % [row[0], index + 1], "chapter": row[0], "map": _room_on_page(row[0], made)}, true)
			land.needs = {"captured": before if made.is_empty() else [made[-1].id], "realm": 1}
			land.strongholds = []
			made.append(land)
	Catalog.territories().append_array(made)
	_learn_anew()
	return made


## The corner of a chapter's page furthest from every land already on it.
static func _room_on_page(chapter: String, made: Array) -> Array:
	var best: Array = []
	var room: float = -1.0
	for spot: Array in [[0.2, 0.7], [0.4, 0.3], [0.6, 0.7], [0.8, 0.3], [0.15, 0.3], [0.82, 0.72]]:
		var near: float = INF
		for land: Dictionary in Catalog.territories() + made:
			if land.chapter == chapter:
				near = minf(near, Vector2(spot[0], spot[1]).distance_to(Vector2(land.map[0], land.map[1])))
		if near > room:
			room = near
			best = spot
	return best


static func hold_all(run: RefCounted) -> void:
	run.captured.assign(Catalog.territories().map(func(land: Dictionary) -> String: return land.id))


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
	var next: Dictionary = Chapters.open_lands(loaded)[0]
	next.needs.realm = 2
	_check("a land she is not yet ready for says so", SectScreen.next_aim(loaded) == "land_realm" and Chapters.open_lands(loaded).size() == 1, SectScreen.next_aim(loaded))
	next.needs.realm = 1
	_check("one she is ready for is named", SectScreen.next_aim(loaded) == "land" and Chapters.open_lands(loaded)[0].chapter == "two")
	_check("the sky waits for the last of them", not loaded.finished() and loaded.territory_block(Catalog.trial().id) == "land")
	hold_all(loaded)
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
	_check("nothing is left standing in", not Catalog.territories().any(func(land: Dictionary) -> bool: return made.has(land)))
	return verdict()


func check_map_pages():
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.new_game()
	var run: RefCounted = main.run
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.roster.lian.realm = 1
	_check("the road goes by the land before, not past it", Chapters.roads_to(Catalog.territory("crimson_gate")).map(func(land: Dictionary) -> String: return land.id) == ["mist_vale"] and Chapters.roads_to(Catalog.territory("willow_ford")).is_empty())
	var made: Array = stand_in()
	var panel: Control = MapPanel.new(main)
	main.screens.current.open(panel)
	var map: Control = panel._map
	_check("it opens on the newest chapter", map.page == "two" and panel.land == Chapters.open_lands(run)[0].id, str([map.page, panel.land]))
	_check("with that chapter's lands on it", map._buttons().size() == Chapters.lands("two").size())
	map.size = Vector2(880, 766)
	for one: Button in map._buttons():
		for other: Button in map._buttons():
			_check("no two lands touch", one == other or not one.get_rect().intersects(other.get_rect()))
		for leaf: Button in map.leaves:
			_check("nor a land and a page's corner", not one.get_rect().intersects(leaf.get_rect()))
		_check("each can be chosen", one.focus_mode == Control.FOCUS_ALL and not one.focus_neighbor_right.is_empty())
	map.leaves[0].pressed.emit()
	_check("back to the first, whose lands can be fought again", map.page == "one" and map._buttons().size() == 3 and run.captured.has(panel.land) and not panel._go.disabled)
	_check("nothing before it", map.leaves[0].disabled and not map.leaves[1].disabled)
	var turn := InputEventJoypadButton.new()
	turn.button_index = JOY_BUTTON_RIGHT_SHOULDER
	turn.pressed = true
	for step in 2:
		panel._unhandled_input(turn)
	_check("a chapter not reached is a blank sheet", map.page == "three" and map._buttons().is_empty() and panel.land.is_empty())
	panel._unhandled_input(turn)
	panel._unhandled_input(turn)
	_check("the last page is the last", map.page == "four" and map.leaves[1].disabled)
	hold_all(run)
	_check("the summit is on the last page", Chapters.on_page(run, "four").size() == 5 and Chapters.on_page(run, "one").size() == 3)
	take_away(made)
	var last: String = Catalog.territories()[-1].chapter
	_check("with fewer lands it is on the last that has any", Chapters.on_page(run, last).size() == Chapters.lands(last).size() + 1)
	main.queue_free()
	return verdict()


## Fifteen lands by their sums alone: who stands where, and after which. Lands
## still to come are taken to have 750 soldiers and the pass's spoils.
func check_realm_pace():
	_check("no realm is spoken of that no land leads to", Catalog.highest_realm() == Catalog.realms().size() - 1 or Catalog.territories().size() < int(Catalog.realms()[-1].captured))
	var made: Array = stand_in()
	_check("with fifteen lands the highest is open", Catalog.highest_realm() == 3)
	var run: RefCounted = Run.new_game(3)
	run.stones = 400
	var reached: Dictionary = {}
	var short: Array = []
	for land: Dictionary in Catalog.territories().duplicate():
		var soldiers: int = 0
		for place: Dictionary in land.strongholds + land.get("outposts", []) + land.get("bands", []) + [land.commander]:
			soldiers += int(place.troops)
		if land.strongholds.is_empty():
			soldiers = 750
		run.finish_battle({"territory": land.id, "leader": "lian", "won": true, "kos": int(soldiers * 0.85), "officers": maxi(land.strongholds.size(), 4), "treasures": [], "recruit": str(land.get("recruit", {}).get("id", "")), "seconds": 200.0, "best_streak": 40})
		for hall: String in ["alchemy", "lodge", "meditation"]:
			if not run.build(hall):
				pass
		for guest: String in run.guests.duplicate():
			run.heal(guest)
		for who: String in run.roster:
			while true:
				var block: String = run.breakthrough_block(who)
				if block == "pills" and run.brew_pill():
					continue
				if block == "pills":
					short.append("%s after %s" % [who, land.id])
				if not block.is_empty() or not run.breakthrough(who, Catalog.disciple(who).daos[0].id):
					break
				reached["%s %d" % [who, run.realm_of(who)]] = run.captured.size()
	print("  realms reached after so many lands: %s; herbs left %d" % [reached, run.herbs])
	_check("the one who leads reaches the last about the ninth land", int(reached.get("lian 3", 99)) in [8, 9, 10], str(reached))
	for who: String in ["hong", "su"]:
		_check("%s by the twelfth, after her" % who, int(reached.get(who + " 3", 99)) <= 12 and int(reached.get(who + " 3", 99)) > int(reached.get("lian 3", 99)), str(reached))
	_check("herbs are enough for it", short.size() <= 2, str(short))
	take_away(made)
	return verdict()


## What is open to buy on the side of strength, dearest to the campaign first:
## halls, the leader's weapon, the soldiers, her sisters' weapons, the grounds.
## `sisters` is how often each of them is tempered: id -> times.
func _shopping(run: RefCounted, sisters: Dictionary) -> Array:
	var wants: Array = []
	for hall: String in ["alchemy", "lodge", "forge", "meditation"]:
		if not run.building_cost(hall).is_empty():
			wants.append([run.building_cost(hall), run.build.bind(hall)])
	if run.temper_block("lian") in ["", "cost"]:
		wants.append([run.temper_cost("lian"), run.temper.bind("lian")])
	if run.roster.has("hong") and Training.block(run, ["lian", "hong"]) in ["", "cost"]:
		wants.append([Training.cost(run), Training.trade.bind(run, ["lian", "hong"])])
	for who: String in sisters:
		if run.roster.has(who) and int(run.roster[who].temper) < int(sisters[who]) and run.temper_block(who) in ["", "cost"]:
			wants.append([run.temper_cost(who), run.temper.bind(who)])
	for work: Dictionary in Catalog.works():
		if run.work_block(work.id) in ["", "cost"]:
			wants.append([work.cost, run.add_work.bind(work.id)])
	return wants


## The stores played through the lands there are, each won once and nothing
## picked up on the way: enough for everything by the thirteenth, and never
## enough at once for all that is open.
func check_growth_pace():
	var run: RefCounted = Run.new_game(3)
	var sisters: Dictionary = {"hong": 6, "su": 6, "yulan": 2}
	for land: Dictionary in Catalog.territories().slice(0, 13):
		run.finish_battle({"territory": land.id, "leader": "lian", "won": true, "kos": 500, "officers": 4, "treasures": [], "recruit": str(land.get("recruit", {}).get("id", "")), "seconds": 200.0, "best_streak": 40})
		run.herbs = maxi(run.herbs, 20)
		var held: int = run.captured.size()
		var bought: bool = true
		while bought:
			bought = false
			for want: Array in _shopping(run, sisters):
				if run.can_pay(want[0]) and want[1].call():
					bought = true
					break
			for guest: String in run.guests.duplicate():
				run.heal(guest)
		# Open to her, though this sect never meant to buy it: her sisters' weapons further.
		var left: int = _shopping(run, {"hong": 9, "su": 9, "yulan": 9}).size()
		print("  %d lands: weapons %s, training %d, %d works; %d stones and %d iron kept, %d things still wanted" % [held, run.roster.values().map(func(one: Dictionary) -> int: return one.temper), run.training, run.works.size(), run.stones, run.iron, left])
		if held < 13:
			_check("the spoils of %d do not pay for all that is open" % held, left > 0)
	_check("the leader's weapon is finished", run.roster.lian.temper == 9, str(run.roster.lian.temper))
	_check("her sisters' are of spirit steel", run.roster.hong.temper == 6 and run.roster.su.temper == 6)
	_check("the fourth's is begun", run.roster.yulan.temper == 2, str(run.roster.yulan.temper))
	_check("the soldiers know all there is", run.training == 12, str(run.training))
	_check("and the grounds are done", run.works.size() == Catalog.works().size())
	return verdict()
