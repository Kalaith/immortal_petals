extends "res://addons/hatchery/testing/capture_runner.gd"
## The named figures side by side, still and striking: a quick look at a change
## to a body, a robe or a pose without playing to it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_figures.gd
const Figure = preload("res://scripts/presentation/world/figure.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("9fb6c9")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("c9d4ea")
	air.environment.ambient_light_energy = 0.45
	stage.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 30
	camera.position = Vector3(0, 1.25, 7.2)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 1.0, 0))
	var figures: Array = []
	var ids: PackedStringArray = LaunchArgs.value("ids", "lian,hong,su").split(",")
	for index in 6:
		var id: String = ids[index % ids.size()]
		var info: Dictionary = Catalog.disciple(id)
		var one := Figure.new(info.look, info.weapon, index / 3)
		one.position = Vector3((index - 2.5) * 1.15, 0, 0)
		stage.add_child(one)
		figures.append(one)
	await _settle(figures, func(one: Node3D) -> void: one.hold_walk(0.0, 0.016))
	await shot("figures_disciples")
	camera.position = Vector3(-1.7, 1.62, 2.3)
	camera.look_at(Vector3(-1.7, 1.45, 0))
	await shot("figures_faces")
	camera.position = Vector3(0, 1.25, 7.2)
	camera.look_at(Vector3(0, 1.0, 0))
	var poses: Array = ["slash_r", "slash_l", "thrust", "spin", "overhead", "cast"]
	await _settle(figures, func(one: Node3D) -> void: one.strike(poses[figures.find(one)], 0.3, 0.2, 0.6))
	await shot("figures_strikes")
	await _settle(figures, func(one: Node3D) -> void:
		match figures.find(one):
			0: one.hold_walk(7.0, 0.016)
			1: one.hold_sit()
			2: one.hold_kneel()
			3: one.hold_windup("overhead", 1.0)
			4: one.hold_walk(7.0, 0.016)
			5: one.hold_down()
	)
	await shot("figures_poses")
	for one: Node3D in figures:
		one.free()
	figures.clear()
	for id: String in ["ford_captain", "ford_lord", "bell_acolyte", "bell_elder", "gate_guard", "sovereign"]:
		var info: Dictionary = Catalog.officer(id)
		var one := Figure.new(info.look, info.weapon, 0)
		one.position = Vector3((figures.size() - 2.5) * 1.2, 0, 0)
		one.scale = Vector3.ONE * float(info.scale)
		stage.add_child(one)
		figures.append(one)
	await _settle(figures, func(one: Node3D) -> void: one.hold_walk(0.0, 0.016))
	await shot("figures_officers")
	stage.free()


func _settle(figures: Array, pose: Callable) -> void:
	for step in 50:
		for one: Node3D in figures:
			pose.call(one)
			one.advance(0.016)
		await process_frame
