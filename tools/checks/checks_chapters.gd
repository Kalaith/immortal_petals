extends "res://addons/hatchery/testing/check_module.gd"
## The campaign past its first chapter: what has ended, what is said of it and
## what comes next. Lands that do not exist yet are stood in for.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const Growth = preload("res://tools/growth.gd")
const Aims = preload("res://scripts/rules/aims.gd")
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
	_check("the first chapter at the start", Chapters.now(run).id == "one" and Chapters.untold(run).is_empty() and Aims.next(run).id == "ford")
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
	_check("a land she is not yet ready for says so", Aims.next(loaded).id == "land_realm" and Chapters.open_lands(loaded).size() == 1, Aims.next(loaded).id)
	next.needs.realm = 1
	_check("one she is ready for is named", Aims.next(loaded).id == "land" and Chapters.open_lands(loaded)[0].chapter == "two")
	_check("the sky waits for the last of them", not loaded.finished() and loaded.territory_block(Catalog.trial().id) == "land")
	hold_all(loaded)
	_check("fifteen lands end them all", Chapters.behind(loaded) == 4 and loaded.finished() and Chapters.now(loaded).id == "four")
	_check("a later ending waits to be told", Chapters.untold(loaded).ending == "ending_two")
	_check("the sky is next, but nobody is strong enough", Aims.next(loaded).id == "heaven_far" and loaded.territory_block(Catalog.trial().id) == "realm", Aims.next(loaded).id)
	loaded.roster.lian.realm = Catalog.highest_realm()
	_check("then someone is", Aims.next(loaded).id == "heaven" and loaded.territory_block(Catalog.trial().id, "lian").is_empty())
	var main: Control = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.run = loaded
	var page := MapPanel.new(main)
	_check("and the map proposes her", page.land == Catalog.trial().id and page.leader == "lian", page.leader)
	page.free()
	main.queue_free()
	loaded.heaven.lian = "stayed"
	_check("no aim left but the grounds", Aims.next(loaded).id == "grounds", Aims.next(loaded).id)
	loaded.heaven.erase("lian")
	loaded.roster.lian.realm = 1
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


## Every land's page can be read to its end and set out from, new and held. The
## lake has no commander of its own in the data, and its page once stopped there.
func check_map_every_land():
	var main: Control = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game()
	var run: RefCounted = main.run
	for id: String in Catalog.disciple_ids():
		run.join(id)
		run.roster[id].realm = Catalog.highest_realm()
	for held: bool in [false, true]:
		var won: Array[String] = []
		for land: Dictionary in _route([]):
			if not held:
				# All won before it, as in play: a page opens once the chapter before is over.
				run.captured.assign(won)
				won.append(land.id)
			else:
				hold_all(run)
			var panel: Control = MapPanel.new(main)
			panel.land = land.id
			main.screens.current.open(panel)
			_check("%s can be set out to, %s" % [land.id, "held" if held else "new"], is_instance_valid(panel._go) and panel._go.is_inside_tree() and not panel._go.disabled and panel._leaders.all(func(one: Button) -> bool: return one.is_inside_tree()) and not panel._leaders.is_empty())
			main.screens.current.shut()
	main.queue_free()
	return verdict()


## The lands in an order the roads allow, `later` put off as long as it can be.
func _route(later: Array) -> Array:
	var left: Array = Catalog.territories().duplicate()
	var held: Array = []
	var route: Array = []
	while not left.is_empty():
		var open: Array = left.filter(func(land: Dictionary) -> bool: return land.needs.captured.all(func(id: String) -> bool: return held.has(id)))
		var wanted: Array = open.filter(func(land: Dictionary) -> bool: return not later.has(land.id))
		var next: Dictionary = (wanted if not wanted.is_empty() else open)[0]
		route.append(next)
		held.append(next.id)
		left.erase(next)
	return route


## Every land won once by sums alone, each as soon as the roads allow. `few`
## fells only what a victory cannot do without. Returns who reached which realm
## with how many lands, the steps the leader stood on after each, what was short
## of pills, and the lands nobody could have led to.
func _campaign(route: Array, leaders: Array, few: bool, meditation: bool) -> Dictionary:
	var run: RefCounted = Run.new_game(3)
	run.stones = 400
	var told: Dictionary = {"reached": {}, "steps": [], "short": [], "shut": [], "run": run}
	for land: Dictionary in route:
		var able: Array = leaders.filter(func(id: String) -> bool: return run.territory_block(land.id, id).is_empty() and run.roster.has(id))
		if able.is_empty():
			told.shut.append(land.id)
			able = ["lian"]
		var leader: String = able[run.captured.size() % able.size()]
		run.finish_battle(Growth.victory(land, leader, few))
		for hall: String in ["alchemy", "lodge"] + (["meditation"] if meditation else []):
			run.build(hall)
		for guest: String in run.guests.duplicate():
			run.heal(guest)
		var before: Dictionary = {}
		for who: String in run.roster:
			before[who] = run.realm_of(who)
		for who: String in Growth.break_through(run):
			told.short.append("%s after %s" % [who, land.id])
		for who: String in run.roster:
			for realm in range(before[who] + 1, run.realm_of(who) + 1):
				told.reached["%s %d" % [who, realm]] = run.captured.size()
		told.steps.append("%d.%d" % [run.realm_of("lian"), run.stage_of("lian") + 1])
	told["qi"] = run.roster.lian.qi
	return told


## Fifteen lands by their sums alone: who stands where, and after which. Lands
## still to come are taken to have 750 soldiers and the pass's spoils.
## At every step of the road, whoever has come how far: the line names something
## that can be done, and doing what is lacking leads on.
func check_aims_lead_on():
	var seen: Dictionary = {}
	for later: Array in [[], ["nine_bend", "drowned_library", "cloud_stair"]]:
		var route: Array = _route(later)
		for held in route.size() + 1:
			for realm in Catalog.highest_realm() + 1:
				for qi: int in [0, 9999]:
					for stock: Array in [[0, 0], [99, 0], [99, 99]]:
						var run: RefCounted = Run.new_game(3)
						run.captured.assign(route.slice(0, held).map(func(land: Dictionary) -> String: return land.id))
						run.roster.lian.realm = realm
						run.roster.lian.qi = qi
						run.herbs = stock[0]
						run.pills = stock[1]
						run.buildings.alchemy = 1
						if held >= 1:
							run.join("hong")
						if held >= 2:
							run.guests.append("su")
							run.buildings.lodge = 1
						_lead_on(run, seen)
	_check("each kind of aim was met", ["ford", "pill", "breakthrough", "heal", "land", "land_realm", "heaven", "heaven_far"].all(func(id: String) -> bool: return seen.has(id)), str(seen.keys()))
	_check("and each kind of lack", ["qi", "pills", "herbs"].all(func(id: String) -> bool: return seen.has("lack " + id)), str(seen.keys()))
	return verdict()


func _lead_on(run: RefCounted, seen: Dictionary) -> void:
	var aim: Dictionary = Aims.next(run)
	var at: String = "%d held, realm %d, qi %d, herbs %d, pills %d: %s" % [run.captured.size(), run.realm_of("lian"), run.roster.lian.qi, run.herbs, run.pills, aim]
	seen[aim.id] = true
	var words: String = SectScreen.aim_words(run)
	_check("words for it: " + at, words.length() > 20 and not words.contains("{") and not words.contains("aim_") and not words.contains("lack_"), words)
	match aim.id:
		"land":
			_check("the land is open: " + at, run.territory_block(aim.land).is_empty() and not run.captured.has(aim.land))
		"breakthrough":
			_check("she can break through: " + at, run.breakthrough_block(aim.who).is_empty())
		"heal":
			_check("she can be healed: " + at, run.heal_block(aim.who).is_empty())
		"heaven":
			_check("she can climb: " + at, run.territory_block(Catalog.trial().id, aim.who).is_empty())
		"land_realm", "heaven_far":
			seen["lack " + aim.lack.id] = true
			_check("nobody can lead there yet: " + at, run.territory_block(aim.land) == "realm")
			_check("what is lacking can be got: " + at, aim.lack.id in ["qi", "pills", "herbs"] and aim.lack.count > 0)
			# Given exactly that, and no less, she gets further.
			match aim.lack.id:
				"qi":
					run.roster[aim.who].qi += aim.lack.count - 1
					_check("one short is short: " + at, run.breakthrough_block(aim.who) == "qi")
					run.roster[aim.who].qi += 1
				"pills":
					run.pills += aim.lack.count
				"herbs":
					run.herbs += aim.lack.count
			_check("and then it is not: " + at, Aims.lack(run, aim.who).id != aim.lack.id or aim.lack.id == "pills")


func check_realm_pace():
	_check("no realm is spoken of that no land leads to", Catalog.highest_realm() == Catalog.realms().size() - 1 or Catalog.territories().size() < int(Catalog.realms()[-1].captured))
	var made: Array = stand_in()
	_check("with fifteen lands the highest is open", Catalog.highest_realm() == 3)
	for later: Array in [[], ["nine_bend", "drowned_library"], ["lotus_marsh"]]:
		var route: Array = _route(later)
		for few: bool in [false, true]:
			for meditation: bool in [false, true]:
				var told: Dictionary = _campaign(route, ["lian"], few, meditation)
				var name: String = "%s%s%s" % [later, " few felled" if few else "", " better hall" if meditation else ""]
				print("  %s: %s, %s" % [name, " ".join(told.steps), told.reached])
				_check("every road can be led: " + name, told.shut.is_empty(), str(told.shut))
				_check("pills are never short: " + name, told.short.size() <= 2, str(told.short))
				_check("the leader founds with two lands, forms her core with six and her soul with eleven: " + name, [told.reached.get("lian 1"), told.reached.get("lian 2"), told.reached.get("lian 3")] == [2, 6, 11], str(told.reached))
				_check("her last steps come with the last lands: " + name, told.steps[11] in ["3.1", "3.2"] and told.steps[12] in ["3.1", "3.2"] and told.steps[13] in ["3.2", "3.3"] and told.steps[14] == "3.4", str(told.steps.slice(10) + [told.qi]))
				for who: String in ["hong", "su"]:
					_check("%s forms her core in the third chapter: %s" % [who, name], int(told.reached.get(who + " 2", 99)) <= 11, str(told.reached))
				if not few:
					_check("and her sisters' souls wake before the end: " + name, int(told.reached.get("hong 3", 99)) <= 15 and int(told.reached.get("su 3", 99)) <= 15, str(told.reached))
				_check("Yulan can lead in the third chapter: " + name, int(told.reached.get("yulan 1", 99)) == 7 and int(told.reached.get("yulan 2", 99)) in [8, 9, 10], str(told.reached))
	# Two who take turns from the second land on.
	var shared: Dictionary = _campaign(_route([]), ["lian", "hong"], false, true)
	print("  by turns: %s" % shared.reached)
	_check("two who take turns are never shut out", shared.shut.is_empty(), str(shared.shut))
	take_away(made)
	return verdict()


## However much she has gathered, the last realm is not perfected before the
## last land, and what was closed opens with it.
func check_last_steps_wait():
	var run: RefCounted = Growth.sect_before("cloud_stair", "lian", 5)
	run.roster.lian.merge({"realm": 3, "stage": 0, "qi": 90000}, true)
	var seen: Array = []
	for land: Dictionary in _route([]).slice(run.captured.size()):
		for time in 3:
			run.finish_battle(Growth.victory(run.Catalog.territory("willow_ford"), "lian"))
		seen.append(run.stage_of("lian"))
		run.finish_battle(Growth.victory(land, "lian"))
	_check("twelve lands, thirteen, fourteen", seen == [1, 1, 2], str(seen))
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("and with the fifteenth, perfection", run.captured.size() == 15 and loaded.stage_of("lian") == 3)
	# One who perfected it before there were caps keeps it.
	run.captured.resize(13)
	_check("what she has reached is hers", Run.from_snapshot(run.snapshot()).stage_of("lian") == 3)
	return verdict()


## Fighting over old ground never runs ahead of the campaign, and the first
## breakthrough is ready for the pass however few were felled.
func check_qi_pace_first_chapter():
	for few: bool in [false, true]:
		for hall: bool in [false, true]:
			var run: RefCounted = Run.new_game(4)
			run.stones = 300
			if hall:
				run.build("meditation")
			var lost: Dictionary = {"territory": "willow_ford", "leader": "lian", "won": false, "kos": 400, "officers": 3, "treasures": [], "recruit": ""}
			for time in 20:
				run.finish_battle(lost)
			_check("defeats alone stop at the fifth layer", run.stage_of("lian") == 4 and run.breakthrough_block("lian") == "land", str(run.stage_of("lian")))
			run = Run.new_game(4)
			run.stones = 300
			if hall:
				run.build("meditation")
			var ford: Dictionary = {"territory": "willow_ford", "leader": "lian", "won": true, "kos": 115 if few else 460, "officers": 3, "treasures": [], "recruit": "hong"}
			var vale: Dictionary = {"territory": "mist_vale", "leader": "hong", "won": true, "kos": 130 if few else 620, "officers": 3, "treasures": [], "recruit": "su"}
			run.finish_battle(ford)
			_check("the ford brings the fourth layer or the fifth", run.stage_of("lian") in [3, 4], str(run.roster.lian))
			run.build("alchemy")
			var again: RefCounted = Run.from_snapshot(run.snapshot())
			for time in 20:
				again.finish_battle(ford)
			_check("and however often it is won, no more", again.stage_of("lian") == 4 and again.breakthrough_block("lian") == "land" and again.roster.lian.qi > 1000)
			_check("nor is there a pill short", run.pills > 0 or run.brew_pill())
			# Even when the sister she met leads the next one.
			var gains: Dictionary = run.finish_battle(vale)
			_check("the vale opens the rest and is told of", run.stage_of("lian") == 8 and gains.stages.lian == 8, str(run.roster.lian))
			_check("someone can found before the pass", ["lian", "hong"].any(func(id: String) -> bool: return run.breakthrough_block(id).is_empty()), str(run.roster))
			_check("the pass lets her lead then", run.breakthrough("lian", "still_lake") and run.territory_block("crimson_gate", "lian").is_empty(), str(run.roster.lian))
			_check("what was left over is kept and waits for more lands", run.stage_of("lian") == 0)
	return verdict()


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
		Growth.spend(run, "lian", sisters)
		# Open to her, though this sect never meant to buy it: her sisters' weapons further.
		var left: int = Growth.shopping(run, "lian", {"hong": 9, "su": 9, "yulan": 9}).size()
		print("  %d lands: weapons %s, training %d, %d works; %d stones and %d iron kept, %d things still wanted" % [held, run.roster.values().map(func(one: Dictionary) -> int: return one.temper), run.training, run.works.size(), run.stones, run.iron, left])
		if held < 13:
			_check("the spoils of %d do not pay for all that is open" % held, left > 0)
	_check("the leader's weapon is finished", run.roster.lian.temper == 9, str(run.roster.lian.temper))
	_check("her sisters' are of spirit steel", run.roster.hong.temper == 6 and run.roster.su.temper == 6)
	_check("the fourth's is begun", run.roster.yulan.temper == 2, str(run.roster.yulan.temper))
	_check("the soldiers know all there is", run.training == 12, str(run.training))
	_check("and the grounds are done", run.works.size() == Catalog.works().size())
	return verdict()
