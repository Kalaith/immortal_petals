extends "res://addons/hatchery/testing/capture_runner.gd"
## Where the scripts of a battle's frame spend their time at one moment of it: the
## median of each part, called by hand. It is the battle of capture_frames.gd.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_script_cost.gd -GameArgs '--land=mountain_foot','--leader=lian','--at=21'
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var land: String = LaunchArgs.value("land", "mountain_foot")
	main.run = Sects.sect_for(land, 21)
	main.start_battle(land, LaunchArgs.value("leader", "lian"))
	var screen: Node = main.screens.current
	screen.autopilot = Bot.new(3)
	await frames(10)
	while screen.sim.clock < float(LaunchArgs.value("at", "21")):
		screen.skip(0.5)
		await frames(1)
	await seconds(1.0)
	screen.set_physics_process(false)
	screen.set_process(false)
	var view: Node = screen.view
	var sim: RefCounted = screen.sim
	var parts: Dictionary = {
		"bot": func() -> void: screen.autopilot.act(sim),
		"rules": func() -> void: sim.tick(); sim.take_events(),
		"view, whole": func() -> void: view.draw_state(0.5, 0.016),
		"  crowd": func() -> void: view.crowd.show_state(sim, 0.5, Fx.TONES, view.camera),
		"  a fighter": func() -> void: view._draw_fighter(sim.hero, 0.5, 0.016),
		"  aim": func() -> void: view._aim_camera(0.5, 0.016),
		"  clear": func() -> void: view.clear.update(sim.hero.pos, view.camera.position, 0.016),
		"  ring": func() -> void: view._draw_ring(0.016),
		"  hold": func() -> void: view.hold.show_state(sim, 0.016),
		"  drums": func() -> void: view.drums.show_state(sim, 0.5, 0.016),
		"  posts": func() -> void: view.posts.show_state(sim, 0.016),
		"  petals": func() -> void: view.petals.show_state(sim, 0.5, 0.016),
		"  bands": func() -> void: view.bands.show_state(sim, 0.5),
		"instruments": func() -> void: screen.hud.advance(0.016),
	}
	for part: String in parts:
		var times: Array[int] = []
		for index in 60:
			var from: int = Time.get_ticks_usec()
			parts[part].call()
			times.append(Time.get_ticks_usec() - from)
			await frames(1)
		times.sort()
		print("%s: median %.2f ms, worst %.2f ms" % [part, times[30] / 1000.0, times[59] / 1000.0])
	# What is only drawn costs its time in the frame.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("%d soldiers, %d fighters" % [sim.troops.size(), sim.fighters.size()])
	for round_of in 2:
		await _frame("still", func() -> void: screen.hud.queue_redraw())
		screen.hud.corner.visible = false
		await _frame("without the corner map", func() -> void: screen.hud.queue_redraw())
		screen.hud.corner.visible = true
		screen.hud.visible = false
		await _frame("without any instruments", func() -> void: pass)
		screen.hud.visible = true


func _frame(what: String, each: Callable) -> void:
	await frames(5)
	var began: int = Time.get_ticks_usec()
	for index in 150:
		each.call()
		await process_frame
	print("frame, %s: %.2f ms" % [what, (Time.get_ticks_usec() - began) / 150000.0])
