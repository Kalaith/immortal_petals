extends "res://addons/hatchery/testing/capture_runner.gd"
## A whole land from above, its paper map, and the road at each of its places
## as she would see it coming in.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_land.gd -GameArgs '--land=willow_ford'
## [--fell=toll] that place has fallen first. [--at=name/x/y/degrees,...] the spots to look from
const Sects = preload("res://tools/checks/checks_battle.gd")
const Posts = preload("res://tools/checks/checks_posts.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	var land: String = LaunchArgs.value("land", "willow_ford")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.start_battle(land, "lian")
	await seconds(3.4)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	await shot("land_%s_start" % land)
	screen.hud.open_map(true)
	await seconds(0.2)
	await shot("land_%s_map" % land)
	screen.hud.open_map(false)
	if "--taken" in OS.get_cmdline_user_args():
		for camp: Dictionary in sim.camps:
			camp.hold = 0
		await seconds(6.0)
	var fallen: String = LaunchArgs.value("fell", "")
	if not fallen.is_empty():
		Posts._fell(sim, Posts._find(sim, fallen))
		await seconds(1.9)
	for name: String in LaunchArgs.value("at", "").split(",", false):
		var spot: PackedStringArray = name.split("/")
		sim.hero.pos = Vector2(float(spot[1]), float(spot[2]))
		screen.view.yaw = deg_to_rad(float(spot[3]))
		await seconds(0.8)
		await shot("land_%s_%s" % [land, spot[0]])
	screen.set_process(false)
	screen.hud.visible = false
	# From up there by daylight, whatever the hour and the weather.
	RenderingServer.global_shader_parameter_set("night", 0.0)
	for air: WorldEnvironment in screen.view.find_children("*", "WorldEnvironment", true, false):
		air.environment.fog_density = minf(air.environment.fog_density, 0.0045)
	var camera := Camera3D.new()
	camera.fov = 42.0
	camera.far = 900.0
	main.add_child(camera)
	camera.position = Vector3(0, sim.half.y * 2.1, sim.half.y * 1.35)
	camera.look_at(Vector3(0, 0, sim.half.y * 0.08))
	camera.make_current()
	await seconds(0.3)
	await shot("land_%s_above" % land)
