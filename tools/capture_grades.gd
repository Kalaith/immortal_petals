extends "res://tools/capture_figures.gd"
## The four disciples' weapons in hand, a row for each grade of steel.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_grades.gd


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("6f8496")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("c9d4ea")
	air.environment.ambient_light_energy = 0.45
	stage.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 0.62
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 30
	stage.add_child(camera)
	var figures: Array = []
	for index in 12:
		var info: Dictionary = Catalog.disciple(["lian", "hong", "su", "yulan"][index / 3])
		var one := Figure.new(info.look, info.weapon, 1, index % 3)
		one.position = Vector3((index % 6 - 2.5) * 1.12, 0, 0)
		one.visible = index < 6
		stage.add_child(one)
		figures.append(one)
	camera.position = Vector3(0, 1.35, 8.4)
	camera.look_at(Vector3(0, 1.05, 0))
	await _settle(figures, func(one: Node3D) -> void: one.hold_walk(0.0, 0.016))
	await shot("grades_lian_hong")
	for one: Node3D in figures:
		one.visible = not one.visible
	await shot("grades_su_yulan")
	for index in 12:
		figures[index].visible = index % 3 == 2
		figures[index].position.x = (index / 3 - 1.5) * 1.45
	camera.position = Vector3(0, 1.5, 6.4)
	camera.look_at(Vector3(0, 1.1, 0))
	var poses: Array = ["slash_r", "overhead", "fans", "slash_l"]
	await _settle(figures, func(one: Node3D) -> void: one.strike(poses[figures.find(one) / 3], 0.3, 0.2, 0.6))
	await shot("grades_strikes")
	stage.free()
