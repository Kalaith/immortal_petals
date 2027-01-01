extends "res://addons/hatchery/testing/capture_runner.gd"
## The trailer's takes, fought by the real game for the movie writer to record.
## One a run, listed in shots.json: .\tools\trailer\Record.ps1 ring. Prints
## `MARK <name> <frame>` and `KOS <frame> <count>` as things happen, so the cut
## can be timed by them. Nothing is saved.
##
##   --land= --leader= --camp=<index, the commander's is last>
##   --do=fight|walk|stand|duel  --warm=<seconds fought before filming>  --long=<seconds filmed>
##   --from=x,y     where she starts, in metres from the camp's middle
##   --cast=<seconds into the film>:<art|secret>
##   --lens=play    the player's own camera and instruments, or
##   --lens=turn,far,high,look_high,fov,drift,closer   (degrees, metres, a second)
##   --alone        her sisters and soldiers stay behind
##   --realm=0..2   how far they have risen, which shows in their dress
##   --watch=hero|camp
## --do=home films the sanctuary in full flower instead, with --who=lian|hong|su|all.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const LANDS: Array[String] = ["willow_ford", "mist_vale", "crimson_gate"]

var screen: Node
var sim: RefCounted
var camp: Dictionary
var what: String
var bot := Bot.new(3)
var _began: int = -1
var _kos: int = 0
var _focus := Vector3.ZERO


## Hands each tick of the battle to the take.
class Pilot extends RefCounted:
	var _act: Callable

	func _init(how: Callable) -> void:
		_act = how

	func act(battle: RefCounted) -> void:
		_act.call(battle)


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn", 3)
	# The movie writer's own driver is called Dummy, for which the toolkit keeps quiet.
	for one: Node in [main.sound.cues, main.sound.voice]:
		one.output_enabled = true
	main.run = _sect(LaunchArgs.value("land", "crimson_gate"))
	if LaunchArgs.value("do") == "home":
		await _home(main)
		return
	main.start_battle(LaunchArgs.value("land", "crimson_gate"), LaunchArgs.value("leader", "lian"))
	screen = main.screens.current
	sim = screen.sim
	# The trailer has music of its own.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	main.sound.cues.add("drum", AudioStreamWAV.new(), -80.0)
	main.sound.cues.add("rim", AudioStreamWAV.new(), -80.0)
	what = LaunchArgs.value("do", "fight")
	camp = sim.camps[int(LaunchArgs.value("camp", "0"))]
	var from: PackedStringArray = LaunchArgs.value("from", "0,8").split(",")
	_place(camp.pos + Vector2(float(from[0]), float(from[1])))
	# Nobody gives up while the camera runs, unless the count of them is on show.
	if LaunchArgs.value("lens", "play") != "play":
		camp.hold = 9999
	if what == "duel":
		sim.commander.shielded = false
		sim.locked = camp.captain
	screen.autopilot = Pilot.new(act)
	var warm: float = float(LaunchArgs.value("warm", "0"))
	if warm > 0.0:
		screen.skip(warm)
	await frames(12)
	_film()
	await _filmed(float(LaunchArgs.value("long", "6")))
	mark("end")


## The whole sect at its strength, as it stands late in of the campaign.
func _sect(land: String) -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	for index in LANDS.find(land):
		run.captured.append(LANDS[index])
	if land != "willow_ford":
		run.join("hong")
		run.join("su")
	for id: String in run.roster:
		run.roster[id].realm = int(LaunchArgs.value("realm", "1"))
		run.roster[id].dao = Catalog.disciple(id).daos[0].id
		run.roster[id].temper = 1
	# Past the battles that teach the controls.
	run.battles = 5
	return run


func _place(at: Vector2) -> void:
	var moved: Vector2 = at - sim.hero.pos
	if LaunchArgs.has("alone"):
		sim.fighters.assign(sim.fighters.filter(func(one: RefCounted) -> bool: return one.team != 0 or one.is_hero))
		sim.troops.assign(sim.troops.filter(func(one: RefCounted) -> bool: return one.team != 0))
	for one: RefCounted in sim.fighters:
		if one.team == 0:
			one.pos += moved
			one.prev = one.pos
	for one: RefCounted in sim.troops:
		if one.team == 0:
			one.pos = sim.keep_clear(one.pos + moved + Vector2(0, 3), 0.4)
			one.prev = one.pos
	sim.hero.dir = sim.hero.pos.direction_to(camp.pos)


func mark(name: String) -> void:
	print("MARK %s %d" % [name, Engine.get_process_frames()])


## Plays her, in place of the player.
func act(_sim: RefCounted) -> void:
	sim.hero.hp = sim.hero.max_hp
	var at: float = 0.0 if _began < 0 else (Engine.get_process_frames() - _began) / 60.0
	var cast: PackedStringArray = LaunchArgs.value("cast", "99:art").split(":")
	if _began >= 0 and at >= float(cast[0]) and at < float(cast[0]) + 1.0 and not _cast_done:
		sim.hero.spirit = 100.0
		sim.steer(Vector2.ZERO)
		if sim.hero.state == "attack" and sim.hero.move_kind == cast[1]:
			_cast_done = true
			mark("cast")
		else:
			sim.press(cast[1])
		return
	# Only what the take asks for: no technique of the bot's own.
	sim.hero.spirit = 30.0
	match what:
		"stand":
			sim.steer(Vector2.ZERO)
		"walk":
			sim.steer(sim.hero.pos.direction_to(camp.pos) * 0.55 if sim.hero.pos.distance_to(camp.pos) > 1.0 else Vector2.ZERO)
		_:
			bot.act(sim)


var _cast_done: bool = false
## What the camera turns about in the sanctuary.
var _home_at := Vector3.INF


## The disciples before the old plum tree.
func _home(main: Node) -> void:
	main.run.captured.append("crimson_gate")
	for id: String in main.run.buildings:
		main.run.buildings[id] = maxi(int(main.run.buildings[id]), 1)
	for scene: String in ["intro", "hong_joined", "su_guest", "ending"]:
		main.run.first_time(scene)
	main.show_sect({})
	screen = main.screens.current
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	var view: Node3D = screen.view
	view.master.visible = false
	var who: String = LaunchArgs.value("who", "all")
	var order: Array[String] = ["hong", "lian", "su"]
	for index in order.size():
		var at := Vector2((index - 1) * 1.25, 6.6 + absf(index - 1) * 0.35) if who == "all" else Vector2(0, 7)
		if who != "all" and order[index] != who:
			at = Vector2(-26, -20)
		view.summon(order[index], at, "stroll", Vector2((1 - index) * 0.12, 1))
	_began = Engine.get_process_frames()
	_home_at = Vector3(0, 0, 7)
	RenderingServer.frame_pre_draw.connect(_aim)
	await seconds(1.0)
	mark("ready")
	_began = Engine.get_process_frames()
	await seconds(float(LaunchArgs.value("long", "5")))
	mark("end")


func _film() -> void:
	_began = Engine.get_process_frames()
	_kos = sim.kos
	_focus = _watched()
	screen.hud.visible = LaunchArgs.value("lens", "play") == "play"
	screen.hud._banner_left = 0.0
	screen.hud._lines.clear()
	RenderingServer.frame_pre_draw.connect(_aim)
	mark("ready")


func _filmed(long: float) -> void:
	for i in int(long * 60.0):
		await process_frame
		if sim.kos != _kos:
			_kos = sim.kos
			print("KOS %d %d" % [Engine.get_process_frames(), _kos])


func _watched() -> Vector3:
	if _home_at != Vector3.INF:
		return _home_at
	var at: Vector2 = camp.pos if LaunchArgs.value("watch", "hero") == "camp" else sim.hero.pos
	if what == "duel":
		at = at.lerp(sim.locked.pos if sim.locked != null else at, 0.4)
	return Vector3(at.x, 0, at.y)


func _aim() -> void:
	var lens: String = LaunchArgs.value("lens", "play")
	if lens == "play":
		return
	var n: PackedFloat64Array = lens.split_floats(",")
	var t: float = (Engine.get_process_frames() - _began) / 60.0
	_focus = _focus.lerp(_watched(), 0.16) if _home_at == Vector3.INF else _home_at
	var turn: float = deg_to_rad(n[0] + n[5] * t)
	var camera: Camera3D = screen.view.camera
	camera.fov = n[4]
	camera.position = _focus + Vector3(sin(turn), 0, cos(turn)) * (n[1] - n[6] * t) + Vector3(0, n[2], 0)
	camera.look_at(_focus + Vector3(0, n[3], 0))
	# The frame is about to be drawn: too late for the move to go out by itself.
	camera.force_update_transform()
	if _home_at != Vector3.INF:
		for part in screen.get_children():
			if part is CanvasItem:
				part.visible = false
	if _home_at == Vector3.INF:
		screen.view._sun.directional_shadow_max_distance = 45.0 + n[1]
