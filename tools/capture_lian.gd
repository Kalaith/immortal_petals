extends "res://addons/hatchery/testing/capture_runner.gd"
## Real in-engine checks of the refitted Lian body, with the existing bone poses.
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("9aafba")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("e1e5f0")
	air.environment.ambient_light_energy = 0.45
	stage.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.2
	stage.add_child(camera)
	camera.position = Vector3(0, 1.1, 5)
	camera.look_at(Vector3(0, 1.0, 0))
	var info: Dictionary = Catalog.disciple("lian")
	var figures: Array = []
	for i in 3:
		var one := Figure.new(info.look, info.weapon, 0)
		one.position = Vector3((i-1)*1.2,0,0)
		one.rotation.y = float(i) * PI * 0.5
		stage.add_child(one)
		figures.append(one)
	await settle(figures, func(one: Node3D) -> void: one.hold_walk(0.0, 0.016))
	await shot("lian_three_views")
	for one: Node3D in figures:
		one.position.x *= 0.30
		one.rotation.y = (figures.find(one)-1) * PI * 0.28
	camera.size = 0.65
	camera.position = Vector3(0,1.57,5)
	camera.look_at(Vector3(0,1.57,0))
	await frames(5)
	await shot("lian_portrait")
	for one: Node3D in figures:
		one.position.x *= 3.3333
		one.rotation.y = -0.25
	camera.size = 2.3
	camera.position = Vector3(0, 1.2, 5)
	camera.look_at(Vector3(0, 1.0, 0))
	await settle(figures,func(one: Node3D) -> void:
		match figures.find(one):
			0: one.hold_walk(7.0,0.016)
			1: one.strike("slash_r",0.25,0.13,0.55)
			2: one.hold_sit()
	)
	await shot("lian_action_poses")
	# Comparison and budget are measured from the current pipeline and from
	# the unchanged original look in the same renderer and camera.
	for one: Node3D in figures:
		one.free()
	figures.clear()
	var baseline: Dictionary = info.look.duplicate()
	baseline.erase("model")
	var old := Figure.new(baseline, info.weapon, 0)
	var new := Figure.new(info.look, info.weapon, 0)
	old.position.x = -0.7
	new.position.x = 0.7
	stage.add_child(old)
	stage.add_child(new)
	figures.assign([old,new])
	await settle(figures,func(one: Node3D) -> void: one.hold_walk(0,0.016))
	await shot("lian_before_after")
	report_budget("Original", old)
	report_budget("Refitted", new)
	stage.free()


func report_budget(label: String, figure: Node3D) -> void:
	var triangles: int = 0
	var draws: int = 0
	var visible_triangles: int = 0
	for mesh: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		for surface_idx in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface_idx)
			var count: int = (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
			triangles += count
			if mesh.is_visible_in_tree():
				visible_triangles += count
				draws += 1
	print("%s: %d visible mesh surfaces, %d visible source triangles (%d allocated)" % [label,draws,visible_triangles,triangles])

func settle(figures: Array, pose: Callable) -> void:
	for step in 50:
		for one: Node3D in figures:
			pose.call(one)
			one.advance(0.016)
		await process_frame
