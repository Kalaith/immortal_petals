extends "res://addons/hatchery/testing/capture_runner.gd"
## How smoothly a battle really plays: every frame timed, vsync off, as the bot
## fights in real time at several moments of it. `counter` is what the engine's
## once-a-second FPS counter says right after running the fight forward, which
## still holds the slow frames of that run: never quote it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_frames.gd -GameArgs '--land=crimson_gate','--leader=hong'
## [--at=6,20,40] the moments, in seconds of the battle
## [--companies=3] [--juniors=6] a land already held, by several roads and with pupils
## [--simple] with the simpler graphics of the settings page
## [--still] the same instant of the same battle every run, held and pictured
## (battle_still_*.png): what a change to the drawing costs or saves, and shows.
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const SPAN: float = 3.0
## Milliseconds from which a frame is told of by itself.
const HITCH: float = 12.0


func tour() -> void:
	var land: String = LaunchArgs.value("land", "crimson_gate")
	if land == "test":
		# The land of checks_ground.gd, with roads and cliffs.
		load("res://tools/checks/checks_ground.gd").stand_in()
		land = "willow_ford"
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	if "--simple" in OS.get_cmdline_user_args():
		main.settings.store.values.simple_graphics = true
		main.settings.apply("simple_graphics")
	var split: int = int(LaunchArgs.value("companies", "1"))
	if split > 1 or LaunchArgs.value("juniors", "0") != "0":
		main.run.captured.append(land)
		for id: String in ["hong", "su"]:
			main.run.join(id)
		var count: int = int(LaunchArgs.value("juniors", "0"))
		load("res://tools/checks/checks_juniors.gd").stand_in(count)
		for index in count:
			main.run.Juniors.join(main.run, "junior_%d" % index, ["lian", "hong", "su"][index % 3])
	var still: bool = "--still" in OS.get_cmdline_user_args()
	var began: int = Time.get_ticks_usec()
	main.start_battle(land, LaunchArgs.value("leader", "hong"), [], split)
	var screen: Node = main.screens.current
	screen.set_physics_process(not still)
	print("%s: built in %d ms" % [land, (Time.get_ticks_usec() - began) / 1000])
	await frames(10)
	screen.autopilot = Bot.new(3)
	if still:
		await _hold(screen, "%s start" % land)
	for moment in LaunchArgs.value("at", "6,20,40,60,80").split(","):
		while screen.sim.clock < float(moment) and screen.sim.outcome.is_empty():
			screen.skip(0.5)
			await frames(1)
		if not screen.sim.outcome.is_empty():
			print("%s: the battle was %s by %.0f s" % [land, screen.sim.outcome, screen.sim.clock])
			return
		if still:
			await _hold(screen, "%s %ss" % [land, moment])
			continue
		await seconds(1.0)
		var counter: float = Performance.get_monitor(Performance.TIME_FPS)
		await _play(screen, "%s %ss" % [land, moment], counter)


## The draw alone, with the rules stopped.
func _hold(screen: Node, what: String) -> void:
	screen.view.yaw = atan2(-screen.sim.hero.dir.x, -screen.sim.hero.dir.y)
	await seconds(1.5)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await frames(10)
	var gpu: float = 0.0
	var began: int = Time.get_ticks_usec()
	for index in 400:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
	print("%s held, %d soldiers: %.2f ms a frame, gpu %.2f ms, %d k triangles, %d draws" % [what, screen.sim.troops.size(), (Time.get_ticks_usec() - began) / 400000.0, gpu / 400.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	await shot("battle_still_" + what.replace(" ", "_"))


func _play(screen: Node, what: String, counter: float) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await frames(10)
	var times: Array[float] = []
	var gpu: float = 0.0
	var began: int = Time.get_ticks_usec()
	var last: int = began
	var ticked: int = screen.sim.ticks
	var fallen: int = screen.sim.kos
	var stood: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	while last - began < SPAN * 1000000.0:
		await process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if times[times.size() - 1] > HITCH:
			print("  hitch %.1f ms, %.2f s in: %d ticks, %d falls, %d new nodes, rules clock %.2f, gpu %.1f, drawing %.1f ms, she is at %s %s" % [
				times[times.size() - 1], (now - began) / 1000000.0, screen.sim.ticks - ticked, screen.sim.kos - fallen, nodes - stood, screen.sim.clock,
				RenderingServer.viewport_get_measured_render_time_gpu(view), RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(), screen.sim.hero.state, screen.sim.hero.move_kind])
		ticked = screen.sim.ticks
		fallen = screen.sim.kos
		stood = nodes
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
		last = now
	var triangles: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000)
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var mean: float = (last - began) / 1000.0 / times.size()
	times.sort()
	# The rules alone, a tick at a time.
	var ticks: Array[float] = []
	for index in 60:
		var from: int = Time.get_ticks_usec()
		screen.autopilot.act(screen.sim)
		screen.sim.tick()
		ticks.append((Time.get_ticks_usec() - from) / 1000.0)
		screen.sim.take_events()
	ticks.sort()
	print("%s, %d soldiers: mean %.1f ms (%d fps), 99%% under %.1f ms, worst %.1f ms, gpu %.1f ms | tick median %.1f, worst %.1f ms | %d k triangles, %d draws | counter %d" % [
		what, screen.sim.troops.size(), mean, int(1000.0 / mean), times[int(times.size() * 0.99)], times[times.size() - 1], gpu / times.size(),
		ticks[30], ticks[59], triangles, draws, int(counter)])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
