extends "res://addons/hatchery/testing/capture_runner.gd"
## Isolate the real hand/forearm transforms from a posed Figure. Independent
## clip regions keep the long sword from crossing a neighbouring review view.
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
var stage: Node3D
var phase: String
var disciple_id: String = "lian"
const Hands = preload("res://scripts/presentation/world/lian_hands.gd")


func tour() -> void:
	phase = LaunchArgs.value("phase", "after")
	disciple_id = LaunchArgs.value("disciple","lian")
	stage = Node3D.new()
	root.add_child(stage)
	await review("grip",func(one: Node3D) -> void: one.hold_walk(0,0.016),false)
	await review("attack",func(one: Node3D) -> void: one.strike("fans" if disciple_id == "su" else "slash_r",0.25,0.13,0.55),true)
	await review("meditation",func(one: Node3D) -> void: one.hold_sit(),true)
	if phase == "after":
		check_grip_clearance()
	stage.free()


func review(label: String, pose: Callable, sleeve: bool) -> void:
	var info: Dictionary = Catalog.disciple(disciple_id)
	var figure := Figure.new(info.look, info.weapon, 0)
	stage.add_child(figure)
	for i in 50:
		pose.call(figure)
		figure.advance(0.016)
		await process_frame
	var tiles: Array[Node] = []
	for i in 4:
		var side: String = "r" if i < 2 else "l"
		var hand: Node3D = figure.bones["hand_"+side]
		var fore: Node3D = figure.bones["fore_"+side]
		var view := SubViewport.new()
		view.size = Vector2i(960,540)
		view.own_world_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		tiles.append(view)
		var display := Node3D.new()
		view.add_child(display)
		var inv: Transform3D = hand.global_transform.affine_inverse()
		var sources: Array[Node3D] = [hand]
		if sleeve:
			sources.append(fore)
		for source: Node3D in sources:
			for child: Node in source.get_children():
				if child is MeshInstance3D and child.visible:
					var mesh := MeshInstance3D.new()
					mesh.mesh = child.mesh
					mesh.material_override = child.material_override
					display.add_child(mesh)
					mesh.transform = inv * (child as Node3D).global_transform
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("93a5b3")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("e1e5f0")
		env.environment.ambient_light_energy = 0.45
		view.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42,35,0)
		sun.light_energy = 0.62
		view.add_child(sun)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 0.26 if sleeve else 0.19
		camera.position = Vector3(-1.0 if i%2 == 0 else 1.0, -0.1, 0.36)
		view.add_child(camera)
		camera.look_at(Vector3(0,-0.046,0))
		var rect := TextureRect.new()
		rect.texture = view.get_texture()
		rect.position = Vector2(i%2*960, (i/2)*540)
		rect.size = Vector2(960,540)
		root.add_child(rect)
		tiles.append(rect)
		var caption := Label.new()
		caption.text = "%s | %s | %s" % ["Before" if phase == "before" else "After", "Right" if side == "r" else "Left", "−X view" if i%2 == 0 else "+X view"]
		caption.position = rect.position + Vector2(22,18)
		caption.add_theme_font_size_override("font_size",26)
		root.add_child(caption)
		tiles.append(caption)
	await frames(5)
	await shot(disciple_id+"_hands_"+label+"_"+phase)
	for tile in tiles:
		tile.free()
	figure.free()


func check_grip_clearance() -> void:
	# Check the actual generated skin/nail mesh against the jian shaft.
	# This measures mesh vertices, not an exhaustive swept collision test.
	var shaft_radius: float = 0.016 if disciple_id == "hong" else 0.013
	var mesh: ArrayMesh = Hands.held(shaft_radius).commit()
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nearest: float = INF
	var intersections: int = 0
	for point: Vector3 in points:
		if absf(point.z) < 0.065:
			var radius: float = Vector2(point.x,point.y-Hands.SHAFT_Y).length()
			nearest = minf(nearest,radius)
			if radius < shaft_radius:
				intersections += 1
	print("Grip: %d vertices; minimum radial distance %.5f m; %d shaft intersections" % [points.size(),nearest,intersections])
	if intersections > 0:
		failed = true