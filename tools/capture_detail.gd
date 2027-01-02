extends "res://addons/hatchery/testing/capture_runner.gd"
## What the simpler graphics of the settings page save, one part of them after
## another, at one held instant of a battle. The card's time is taken with the
## world drawn at twice the size, so that even a fast card is kept busy.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_detail.gd -GameArgs '--land=mountain_foot','--at=20'
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Detail = preload("res://scripts/presentation/world/detail.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")

var _main: Node


func tour() -> void:
	_main = await open_scene("res://scenes/main.tscn")
	var land: String = LaunchArgs.value("land", "mountain_foot")
	_main.run = Sects.sect_for(land, 21)
	_main.start_battle(land, "lian")
	var screen: Node = _main.screens.current
	screen.set_physics_process(false)
	screen.autopilot = Bot.new(3)
	await frames(10)
	while screen.sim.clock < float(LaunchArgs.value("at", "20")) and screen.sim.outcome.is_empty():
		screen.skip(0.5)
		await frames(1)
	await seconds(1.0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for turn in 2:
		_choose(false)
		await _cost("full")
		_choose(true)
		await _cost("simpler")
	if "--parts" in OS.get_cmdline_user_args():
		_choose(false)
		var sun: DirectionalLight3D = screen.view._sun
		sun.shadow_enabled = false
		await _cost("full without shadows")
		sun.shadow_enabled = true
		screen.view.crowd.visible = false
		await _cost("full without the crowd")
		screen.view.crowd.visible = true
		for threshold: float in [2.0, 4.0, 8.0]:
			root.mesh_lod_threshold = threshold
			await _cost("full, meshes off by %d" % roundi(threshold))
	for simple: bool in [false, true]:
		_choose(simple)
		screen.view.draw_state(1.0, 0.016)
		await seconds(0.3)
		await shot("detail_simple" if simple else "detail_full")
	_main.open_settings()
	await seconds(0.5)
	await shot("detail_settings")
	_choose(false)


func _choose(simple: bool) -> void:
	_main.settings.store.values.simple_graphics = simple
	_main.settings.apply("simple_graphics")


func _cost(what: String) -> void:
	var share: float = root.scaling_3d_scale
	root.scaling_3d_scale = share * 2.0
	await frames(30)
	var gpu: float = 0.0
	for index in 200:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	root.scaling_3d_scale = share
	await frames(10)
	print("%s: gpu %.2f ms at twice the size, %d k triangles, %d draws" % [what, gpu / 200.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
