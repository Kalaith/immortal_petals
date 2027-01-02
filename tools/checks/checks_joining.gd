extends "res://addons/hatchery/testing/check_module.gd"
## Somebody joins: each is shown once, in order, and the rest of the news is told.
const Run = preload("res://scripts/rules/run.gd")
const Joining = preload("res://scripts/presentation/sect/joining.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const STEP: float = 0.1


func _gains(run: RefCounted, land: String, more: Dictionary) -> Dictionary:
	var gains: Dictionary = {"won": true, "land": land, "first": true, "honour": 0, "stones": 0, "herbs": 0, "iron": 0, "qi": 0, "treasures": [], "juniors": [], "recruit": "", "guest": ""}
	gains.merge(preload("res://tools/growth.gd").victory(Catalog.territory(land), "lian"))
	gains.merge(more, true)
	if not run.captured.has(land):
		run.captured.append(land)
	return gains


func _main(run: RefCounted) -> Control:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game()
	main.run = run
	return main


## The sect after a battle, its news just closed.
func _home(main: Control, gains: Dictionary) -> Node:
	main.show_sect(gains)
	var sect: Node = main.screens.current
	if sect.panel == null:
		sect._open_day()
	sect.panel.close()
	return sect


func _press(sect: Node, action: String = "interact") -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	sect._unhandled_input(press)


## By the key, by the button that goes back and by a click, in turn.
func _break_off(sect: Node, turn: int) -> void:
	if turn % 3 < 2:
		_press(sect, ["interact", "ui_cancel"][turn % 3])
	else:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		sect._unhandled_input(click)
	_check("one press is enough", sect._joining.over)


## Goes through everything to the master's own steps again. Returns who was shown
## and what was first said after each. `skip` breaks each off after so long.
func _through(sect: Node, skip: float = INF) -> Array:
	var told: Array = []
	var shown: RefCounted = null
	var quiet: bool = true
	for step in 1200:
		if sect._joining != null:
			if sect._joining != shown:
				shown = sect._joining
				told.append(shown.key(shown.id, shown.kind))
			if shown.time >= skip:
				_break_off(sect, told.size())
			quiet = true
		elif not sect._speaker.is_empty():
			if quiet:
				told.append(sect._talk_words.text)
			var left: int = sect._lines.size()
			_press(sect)
			# One talk may lead straight into the next.
			quiet = left == 0
		elif sect.panel != null:
			sect.panel.close()
			quiet = true
		else:
			break
		sect._process(STEP)
	_check("the master walks again", sect._walking() and sect.view.gaze.is_empty() and sect.view.master.visible and sect._card.modulate.a == 0.0)
	_check("nobody is left hidden or held", sect.view.people.values().all(func(who: Dictionary) -> bool: return who.figure.visible and (float(who.left) < 900.0 or who.doing == "tend")))
	return told


func _first(scene: String) -> String:
	return Catalog.scene(scene)[0][1]


func check_recruit_queue():
	var run: RefCounted = Run.new_game(5)
	run.first_time("intro")
	Juniors.join(run, "xiaoyu", "lian")
	var main: Control = _main(run)
	var gains: Dictionary = _gains(run, "willow_ford", {"juniors": ["xiaoyu"]})
	var told: Array = _through(_home(main, gains))
	_check("she comes, and says what she has to", told.slice(0, 2) == ["joining_xiaoyu", _first("xiaoyu_meet")], str(told))
	_check("which counts as told", run.seen.has("xiaoyu_meet"))
	_check("not a second time", not _through(_home(main, gains)).has("joining_xiaoyu"))
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("nor once it is loaded", Joining.of(loaded, gains).is_empty())
	_check("a lost battle brings nobody", Joining.of(Run.new_game(5), {"won": false, "juniors": ["xiaoyu"]}).is_empty())
	main.free()
	return verdict()


func check_recruit_queue_many():
	var run: RefCounted = Run.new_game(6)
	run.first_time("intro")
	run.join("hong")
	run.join("yulan")
	Juniors.join(run, "ping", "hong")
	Juniors.join(run, "zhen", "hong")
	var main: Control = _main(run)
	# More in one battle than any land has: one after another, then the land's own.
	var gains: Dictionary = _gains(run, "snow_crane", {"recruit": "yulan", "juniors": ["ping", "zhen"]})
	var sect: Node = _home(main, gains)
	var note: String = sect._card_note.text
	_check("she is said to have joined", sect._card_title.text == Catalog.name_of("yulan") and not note.is_empty())
	var told: Array = _through(sect)
	_check("all in order, and the rest after", told.slice(0, 7) == ["joining_yulan", _first("yulan_joined"), "joining_ping", _first("ping_meet"), "joining_zhen", _first("zhen_meet"), _first("after_snow_crane")], str(told.slice(6)))
	main.free()
	return verdict()


func check_recruit_mentors():
	var run: RefCounted = Run.new_game(7)
	run.first_time("intro")
	run.join("hong")
	var main: Control = _main(run)
	for id: String in ["xiaoyu", "zhen", "ping", "sang"]:
		for mentor: String in ["lian", "hong"]:
			run.juniors.clear()
			run.seen.erase("joining_" + id)
			Juniors.join(run, id, mentor)
			run.juniors[id].active = mentor == "lian"
			var junior: Dictionary = Catalog.junior(id)
			var sect: Node = _home(main, _gains(run, junior.land, {"juniors": [id]}))
			var scene: RefCounted = sect._joining
			_check("%s is met by %s" % [id, mentor], scene != null and scene.by == mentor and sect._card_note.text.contains(Catalog.disciple(mentor).name))
			_check("%s: at home or not" % id, sect._card_note.text.contains("home") == (mentor == "hong"), sect._card_note.text)
			_check("%s: six to twelve seconds" % id, scene.length() >= 6.0 and scene.length() <= 12.0)
			var bows: Dictionary = {}
			while sect._joining != null:
				sect._process(STEP)
				for who: String in [id, mentor]:
					if sect.view.people[who].doing == "bow" and not bows.has(who):
						bows[who] = scene.time
			_check("%s bows" % id, bows.has(id))
			if junior.how == "honour":
				_check("and %s first, then her mentor" % id, bows.has(mentor) and bows[id] < bows[mentor], str(bows))
	main.free()
	return verdict()


func check_recruit_disciples():
	var run: RefCounted = Run.new_game(8)
	run.first_time("intro")
	run.join("hong")
	var main: Control = _main(run)
	_check("Hong", _through(_home(main, _gains(run, "willow_ford", {"recruit": "hong"}))).slice(0, 2) == ["joining_hong", _first("hong_joined")])
	run.guests.append("su")
	var sect: Node = _home(main, _gains(run, "mist_vale", {"guest": "su"}))
	_check("a guest is not said to have joined", not sect._card_note.text.contains("joined"), sect._card_note.text)
	_check("Su is brought home", _through(sect).slice(0, 2) == ["brought_su", _first("su_guest")])
	run.join("su")
	sect.use_place("lodge")
	sect.panel.healed.emit("su")
	_check("and joins once she is well", _through(sect) == ["joining_su", _first("su_joined")])
	_check("both kept", run.seen.has("brought_su") and run.seen.has("joining_su"))
	_check("to be seen again", Joining.again(run, "mist_vale").size() == 2 and Joining.again(run, "willow_ford").size() == 1)
	var before: Dictionary = run.snapshot()
	sect.use_place("pagoda")
	sect.panel.watch.emit(Joining.again(run, "willow_ford")[0])
	_check("seen again, without the words", _through(sect) == ["joining_hong"])
	_check("and nothing has changed", str(run.snapshot()) == str(before))
	main.free()
	return verdict()


func check_recruit_skipped():
	var run: RefCounted = Run.new_game(9)
	run.first_time("intro")
	run.join("hong")
	Juniors.join(run, "sang", "hong")
	var main: Control = _main(run)
	for skip: float in [0.0, 1.5, 3.3, 5.0, 7.5, 9.0]:
		run.seen.erase("joining_hong")
		run.seen.erase("joining_sang")
		var told: Array = _through(_home(main, _gains(run, "willow_ford", {"recruit": "hong", "juniors": ["sang"]})), skip)
		_check("skipped at %s, and all is told" % skip, told.slice(0, 4) == ["joining_hong", _first("hong_joined"), "joining_sang", _first("sang_meet")], str(told))
	main.free()
	return verdict()


## Whatever has been built or planted, nothing stands between the camera and her.
## Halls, trees, walls, the gate and the tea house are asked for their own shapes.
func check_recruit_in_sight():
	for stage in 5:
		var run: RefCounted = Run.new_game(11)
		run.first_time("intro")
		run.join("hong")
		run.captured.assign(Catalog.territories().map(func(land: Dictionary) -> String: return land.id).slice(0, [0, 1, 2, 3, 99][stage]))
		if stage >= 3:
			for hall: String in Catalog.BUILDINGS:
				run.buildings[hall] = maxi(1, int(run.buildings[hall]))
		if stage == 4:
			run.works.assign(Catalog.works().map(func(work: Dictionary) -> String: return work.id))
		Juniors.join(run, "sang", "hong")
		run.join("yulan")
		run.guests.append("su")
		var main: Control = _main(run)
		main.show_sect()
		var sect: Node = main.screens.current
		sect.view.sight.add_each("tea", sect.view._tea)
		for one: Array in [["sang", "honour", false], ["su", "guest", false], ["yulan", "disciple", false], ["yulan", "disciple", true]]:
			if one[2] and stage < 3:
				continue
			sect._show_joining({"id": one[0], "kind": one[1]}, Callable(), one[2])
			var scene: RefCounted = sect._joining
			var hidden: Array = []
			while not scene.over:
				sect._process(0.3)
				if scene.over:
					break
				var she: Vector3 = sect.view.people[one[0]].figure.position
				var sitting: bool = sect.view.people[one[0]].doing == "sit"
				for high: float in ([0.5, 0.9] if sitting else [0.9, 1.5]):
					for key: String in sect.view.sight._things:
						if sect.view.sight._things[key].any(func(thing: Dictionary) -> bool: return sect.view.sight.crosses(thing, sect.view.gaze.from, she + Vector3.UP * high)):
							hidden.append("%s at %.1f" % [key, scene.time])
			_check("stage %d, %s%s in sight" % [stage, one[1], " from the lodge" if one[2] else ""], hidden.is_empty(), str(hidden))
			sect._lines = []
			sect._end_talk()
		main.free()
	return verdict()


## An old save knows nothing of it, and those who aren't in the story yet have no
## words of their own.
func check_recruit_old_and_new():
	var run: RefCounted = Run.new_game(10)
	run.first_time("intro")
	run.join("hong")
	Juniors.join(run, "xiaoyu", "hong")
	var old: RefCounted = Run.from_snapshot(run.snapshot())
	_check("nobody joins twice in an old save", Joining.of(old, _gains(old, "willow_ford", {})).is_empty() and Joining.again(old, "willow_ford").is_empty())
	var made: Array = preload("res://tools/checks/checks_juniors.gd").stand_in(6)
	var main: Control = _main(run)
	var ids: Array = made.map(func(one: Dictionary) -> String: return one.id)
	for id: String in ids:
		Juniors.join(run, id, "lian")
	var told: Array = _through(_home(main, _gains(run, "crimson_gate", {"juniors": ids})), 1.0)
	_check("six at once, wordless", told.slice(0, 6) == ids.map(func(id: String) -> String: return "joining_" + id), str(told))
	preload("res://tools/checks/checks_juniors.gd").take_away(made)
	run.juniors.clear()
	# The six disciples of the full game as well.
	var six: Array = preload("res://tools/checks/checks_ten.gd").stand_in()
	for one: Dictionary in six:
		run.join(one.id)
		var seen: Array = _through(_home(main, _gains(run, "crimson_gate", {"recruit": one.id})), 2.0)
		_check("%s joins" % one.id, seen.has("joining_" + one.id), str(seen))
	main.free()
	preload("res://tools/checks/checks_ten.gd").take_away(six)
	return verdict()
