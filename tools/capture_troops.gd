extends "res://addons/hatchery/testing/capture_runner.gd"
## Guard, run, draw back and thrust in one frame using the battle MultiMeshes.
const Crowd = preload("res://scripts/presentation/battle/crowd_view.gd")


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("d7e1ff")
	air.environment.ambient_light_energy = .44
	stage.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43, -32, 0)
	sun.light_color = Color("ffedd5")
	sun.light_energy = .63
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 15.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("768792")
	floor_mesh.material_override = mat
	stage.add_child(floor_mesh)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.07
	camera.position = Vector3(0, 2.63, 8)
	stage.add_child(camera)
	camera.look_at(Vector3(0, .97, 0))
	var crowd := Crowd.new(Color("7d5a3c"), Color("3f3128"))
	stage.add_child(crowd)
	if OS.get_cmdline_user_args().has("--fall"):
		camera.size = 9.5
		camera.position = Vector3(0, 7.5, 8)
		camera.look_at(Vector3(0, .3, -2.6))
		_fall(crowd, camera)
		await frames(5)
		await shot("troops_fall")
		stage.free()
		return
	var foot: MultiMesh = crowd._many[0]
	var ally: MultiMesh = crowd._many[Crowd.OURS]
	_pose(foot, -2.03, 21, 0, 0)
	_pose(ally, -.85, 150, 1.17, 0)
	_pose(foot, .33, 43, 0, .55)
	_pose(foot, 1.31, 32, 0, .71)
	for tier in 2:
		var model: Mesh = crowd._many[tier * Crowd.MODELS].mesh
		print("Foot rank tier %d triangles %d" % [tier, model.surface_get_array_index_len(0) / 3])
	await frames(5)
	await shot("troops_poses")
	stage.free()


func _pose(group: MultiMesh, x: float, angle: float, stride: float, swing: float) -> void:
	var index: int = group.visible_instance_count
	group.visible_instance_count += 1
	var pose := Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), Vector3(x, 0, 0))
	group.set_instance_transform(index, pose)
	group.set_instance_custom_data(index, Color(stride, swing, 0, 0))


## Three rows struck down together by one blow from the front: in the air, as
## they land, and lying. Everyone must end flat, and not all alike.
func _fall(crowd: Crowd, camera: Camera3D) -> void:
	const Run = preload("res://scripts/rules/run.gd")
	const Battle = preload("res://scripts/rules/battle/battle_sim.gd")
	const Soldiers = preload("res://scripts/rules/battle/crowd.gd")
	const Trooper = preload("res://scripts/rules/battle/trooper.gd")
	var sim := Battle.new(Run.new_game(12).battle_setup("willow_ford", "lian"))
	sim.troops.clear()
	var kinds: Array[int] = [Trooper.FOOT, Trooper.FOOT, Trooper.FOOT, Trooper.SHIELD, Trooper.FOOT, Trooper.ARCHER, Trooper.FOOT, Trooper.FOOT]
	var middle: Vector2 = sim.hero.pos
	for index in 24:
		var one := Trooper.new()
		one.camp = 0
		one.kind = kinds[index % 8]
		one.make = index * 5 + 1
		one.pos = middle + Vector2((index % 8 - 3.5) * 1.7, (index / 8 - 1) * 3.4)
		one.prev = one.pos
		one.dir = Vector2(0, 1)
		sim.troops.append(one)
	crowd.position = Vector3(-middle.x, 0, -middle.y)
	for tick in range(1, 91):
		# Each row is struck at its own time, so that one picture shows all three.
		for index in 24:
			if tick == [1, 72, 80][2 - index / 8]:
				var one: Trooper = sim.troops[index]
				Soldiers.wound(sim, one, 100, Vector2(0, -5), 4.0, sim.hero)
		Soldiers.tick(sim)
	camera.position -= crowd.position
	crowd.show_state(sim, 1.0, {}, camera)
	camera.position += crowd.position
	var lying: Array = sim.troops.slice(16)
	if not lying.all(func(one: Trooper) -> bool: return is_equal_approx(fmod(one.lean, TAU), PI * 0.5)):
		failed = true
	print("Lying: ", lying.map(func(one: Trooper) -> String: return "%.1f %.1f" % [one.pos.x - middle.x, one.pos.y - middle.y]))
	sim.release()
