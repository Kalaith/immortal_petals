extends "res://addons/hatchery/testing/capture_runner.gd"
## What a crowded moment costs to draw: real milliseconds a frame with vsync
## off, whole and then with one part hidden at a time. Run it alone.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_cost.gd -GameArgs '--land=willow_ford'
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	var land: String = LaunchArgs.value("land", "willow_ford")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.start_battle(land, "lian")
	await frames(10)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var screen: Node = main.screens.current
	screen.autopilot = Bot.new(3)
	while screen.sim.clock < 7.0:
		screen.skip(0.5)
		await frames(1)
	var view: Node = screen.view
	view.yaw = atan2(-screen.sim.hero.dir.x, -screen.sim.hero.dir.y)
	await _cost("whole, %d soldiers" % screen.sim.troops.size())
	screen.set_physics_process(false)
	await _cost("without the rules")
	screen.hud.visible = false
	await _cost("  and the instruments")
	view.crowd.visible = false
	await _cost("  and the soldiers drawn")
	screen.set_process(false)
	await _cost("  and the view's own work")
	for child: Node in view.get_children():
		if child is MultiMeshInstance3D:
			child.visible = false
	await _cost("  and the plants")
	await shot("battle_cost")


func _cost(what: String) -> void:
	await frames(5)
	var began: int = Time.get_ticks_usec()
	await frames(60)
	print("%s %s: %.1f ms, %d k triangles" % [LaunchArgs.value("land"), what, (Time.get_ticks_usec() - began) / 60000.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
