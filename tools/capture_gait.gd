extends "res://addons/hatchery/testing/capture_runner.gd"
## One full stride of each named figure, side on, as a strip of eight moments.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_gait.gd [-GameArgs '--only=hong']
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const Gaits = preload("res://scripts/presentation/world/gaits.gd")
const MOMENTS: int = 8
## Steps run before the picture, for cloth and blends to settle.
const WARM: int = 50
const TICK: float = 1.0 / 60.0


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("7a8a98")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("f3e7df")
	air.environment.ambient_light_energy = 0.52
	stage.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_energy = 0.74
	stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 6)
	floor_mesh.mesh = plane
	stage.add_child(floor_mesh)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.6
	camera.position = Vector3(0, 1.5, 8)
	camera.rotation.x = -0.08
	stage.add_child(camera)
	var only: String = LaunchArgs.value("only", "")
	for id: String in ["master", "lian", "hong", "su", "yulan"]:
		if only != "" and only != id:
			continue
		for row: Array in ([["walk", 2.1, true, false], ["run", SectView.MASTER_PACE, true, false]] if id == "master" else [["run", 7.0, false, false], ["light", 10.5, false, true]]):
			var figures: Array = []
			for i in MOMENTS:
				var info: Dictionary = {"look": SectView.MASTER_LOOK} if id == "master" else Catalog.disciple(id)
				var one := Figure.new(info.look, info.get("weapon", "none"))
				stage.add_child(one)
				one.rotation.y = PI * 0.5
				figures.append(one)
				var x: float = (i - (MOMENTS - 1) * 0.5) * 1.22
				# Set back by what it is about to run, so that it ends on its own moment.
				var gait: String = Gaits.of(row[1], row[3])
				one._stride = TAU * (float(i) / MOMENTS - WARM * TICK * row[1] / Gaits.LENGTH[gait])
				for step in WARM:
					one.position.x += row[1] * TICK
					one.hold_walk(row[1], TICK, row[2], false, row[3])
					one.advance(TICK)
				one.position.x = x
			await frames(3)
			await shot("gait_%s_%s" % [id, row[0]])
			for one: Node3D in figures:
				one.free()
	stage.free()
