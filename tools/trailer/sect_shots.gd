extends "res://addons/hatchery/testing/capture_runner.gd"
## The trailer's takes of the sect and of the dance after a battle, listed in
## shots_second.json. Prints `MARK <name> <frame>` as shots.gd does, for the cut.
## Nothing is saved. Also runs in the game as it was at the first trailer, whose
## sect had halls but no grounds.
##
##   --stage=full     the sect with every hall and work (the default)
##           rise     bare, and then each hall and work in turn, a beat apart
##           walk     the master walks in through the gate, as it is played
##           smith    full, filmed from when the hammer is at work
##           spar     full, filmed from when a bout is under way
##           dice     a round of Big or Small, with its page
##           dance    the dance after a won battle
##   --rail=x,y,z,x,y,z;...   where the camera is and what it looks at, key by key
##   --fov=  --warm=<seconds before filming>  --long=<seconds filmed>
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const HALLS: Array[String] = ["meditation", "forge", "alchemy", "lodge"]
const LANDS: Array[String] = ["willow_ford", "mist_vale", "crimson_gate"]

var screen: Node
var view: Node
var _keys: Array[PackedFloat64Array] = []
var _began: int = -1


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn", 3)
	# The movie writer's own driver is called Dummy, for which the toolkit keeps quiet.
	for one: Node in [main.sound.cues, main.sound.voice]:
		one.output_enabled = true
	var stage: String = LaunchArgs.value("stage", "full")
	main.run = _sect(stage != "rise")
	if stage == "dance":
		await _dance(main)
		return
	main.show_sect({})
	screen = main.screens.current
	view = screen.view
	_hush()
	_hide_page()
	for key in LaunchArgs.value("rail", "").split(";", false):
		_keys.append(key.split_floats(","))
	view.master.visible = stage == "walk"
	view.camera.fov = float(LaunchArgs.value("fov", "52"))
	if not _keys.is_empty():
		RenderingServer.frame_pre_draw.connect(_aim)
	if stage == "walk":
		view.master_at = Vector2(0, 37)
		view.pitch = -0.16
	await seconds(float(LaunchArgs.value("warm", "1.5")))
	match stage:
		"smith":
			await _until(func() -> bool: return view.people.gu.doing == "work" and view.people.gu.get("struck", false))
		"spar":
			await _until(func() -> bool: return not view.folk._bouts[0].is_empty() and view.folk._bouts[0].time > 2.0)
		"dice":
			_keys.clear()
			screen.use_place("dice")
			await seconds(0.4)
			screen.panel._roll("big")
		"walk":
			Input.action_press("move_up")
			await seconds(0.3)
	_film()
	if stage == "rise":
		await _rise()
	await _wait(float(LaunchArgs.value("long", "5")))
	mark("end")


## Everything the campaign gives, or only the lands and the people.
func _sect(whole: bool) -> RefCounted:
	var run: RefCounted = Run.new_game(4)
	for scene: String in ["intro", "hong_joined", "su_guest", "ending"]:
		run.first_time(scene)
	run.captured.append_array(LANDS)
	run.join("hong")
	run.join("su")
	run.stones = 500
	for id: String in run.roster:
		run.roster[id].realm = 1
		run.roster[id].dao = Catalog.disciple(id).daos[0].id
		run.roster[id].temper = 1
	run.battles = 5
	if whole:
		# Asked for by name: the first trailer's game has no such thing.
		var catalog: GDScript = Catalog
		for id: String in HALLS:
			run.buildings[id] = 2 if id == "meditation" else 1
		if "works" in run:
			for work: Dictionary in catalog.call("works"):
				run.works.append(work.id)
	return run


## A hall or a work on every beat of the music.
func _rise() -> void:
	var fx: Node = view.fx
	await _wait(1.0)
	for id: String in HALLS:
		view.run.buildings[id] = 2 if id == "meditation" else 1
		view.raise(id, true)
		mark(id)
		await _wait(0.5)
	for work: Dictionary in (Catalog as GDScript).call("works"):
		view.run.works.append(work.id)
		view.finish_work(work.id)
		mark(work.id)
		await _wait(0.5)


func _dance(main: Node) -> void:
	main.start_battle("crimson_gate", "lian")
	_hush()
	await frames(20)
	screen = main.screens.current
	screen.skip(1.0)
	screen.hud.visible = false
	screen.sim._finish("won")
	_film()
	await _wait(float(LaunchArgs.value("long", "6")))
	mark("end")


func mark(name: String) -> void:
	print("MARK %s %d" % [name, Engine.get_process_frames()])


func _film() -> void:
	_began = Engine.get_process_frames()
	mark("ready")


## By the frame, so that the cut and the take keep the same time.
func _wait(long: float) -> void:
	await frames(roundi(long * 60.0))


func _until(ready: Callable) -> void:
	for i in 1200:
		if ready.call():
			return
		await process_frame
	push_error("What the take was waiting for never came")


## The trailer has music of its own.
func _hush() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)


func _hide_page() -> void:
	for part in screen.get_children():
		if part is CanvasItem:
			part.modulate.a = 0.0


func _aim() -> void:
	if _keys.is_empty():
		return
	var long: float = float(LaunchArgs.value("long", "5")) + (6.0 if LaunchArgs.value("stage") == "rise" else 0.0)
	var t: float = 0.0 if _began < 0 else clampf((Engine.get_process_frames() - _began) / 60.0 / long, 0.0, 1.0)
	var along: float = t * (_keys.size() - 1)
	var i: int = mini(int(along), maxi(_keys.size() - 2, 0))
	var n: Array[float] = []
	for axis in 6:
		n.append(cubic_interpolate(_key(i, axis), _key(i + 1, axis), _key(i - 1, axis), _key(i + 2, axis), along - i))
	var from := Vector3(n[0], n[1], n[2])
	var at := Vector3(n[3], n[4], n[5])
	# The view opens roofs by where it believes the eye to be.
	if "_eye" in view:
		view._eye = from
		view.gaze = {"from": from, "at": at}
	view.camera.position = from
	view.camera.look_at(at)
	# The frame is about to be drawn: too late for the move to go out by itself.
	view.camera.force_update_transform()


func _key(i: int, axis: int) -> float:
	return _keys[clampi(i, 0, _keys.size() - 1)][axis]
