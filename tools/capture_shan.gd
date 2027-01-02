extends "res://addons/hatchery/testing/capture_runner.gd"
## Guard, unarmed rear view and the follow-through of Mountain-Splitting Axe.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_shan.gd
const Figure = preload("res://scripts/presentation/world/figure.gd")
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
	camera.fov = 20
	camera.position = Vector3(0, 1.25, 7.2)
	stage.add_child(camera)
	camera.look_at(Vector3(0, .95, 0))
	var info := Catalog.disciple("shan")
	for i in 3:
		var one := Figure.new(info.look,info.weapon)
		one.position.x = [-1.36,.16,1.44][i]
		one.rotation_degrees.y = [22,204,-66][i]
		stage.add_child(one)
		for tick in 36:
			if i == 2:
				one.strike("overhead",tick/60.0,.52,1.14)
			else:
				one.hold_walk(0,.016,i == 1)
			one.advance(1.0/60)
	await shot("tie_shan")
	stage.free()
