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
		camera.size = 4.8
		camera.position = Vector3(0, 5.6, 8)
		camera.look_at(Vector3(0, .61, 0))
		_fall(crowd, camera)
		await frames(5)
		await shot("troops_fall")
		stage.free()
		return
	var foot: MultiMesh = crowd._many[0]
	var ally: MultiMesh = crowd._many[Crowd.MODELS - 1]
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


## Follow one fatal hit tick by tick. Show the flight, landing, old removal
## time and final grounded pose side by side, keeping the real instance data.
func _fall(crowd: Crowd, camera: Camera3D) -> void:
	const Run = preload("res://scripts/rules/run.gd")
	const Battle = preload("res://scripts/rules/battle/battle_sim.gd")
	const Soldiers = preload("res://scripts/rules/battle/crowd.gd")
	const Trooper = preload("res://scripts/rules/battle/trooper.gd")
	var sim := Battle.new(Run.new_game(12).battle_setup("willow_ford", "lian"))
	sim.troops.clear()
	var one := Trooper.new()
	one.camp = 0
	one.pos = sim.hero.pos
	one.prev = one.pos
	one.dir = Vector2(-.8, .6)
	sim.troops.append(one)
	Soldiers.wound(sim, one, 100, -one.dir * 5, 4, sim.hero)
	var foot: MultiMesh = crowd._many[Trooper.FOOT]
	var poses: Array[Transform3D] = []
	var states: Array[Color] = []
	var landed: int = -1
	var removed: int = -1
	for tick in range(1, 181):
		Soldiers.tick(sim)
		crowd.position = Vector3(-one.pos.x, 0, -one.pos.y)
		# Use the camera in battlefield coordinates for the visibility check.
		camera.position -= crowd.position
		crowd.show_state(sim, 1.0, {}, camera)
		camera.position += crowd.position
		if sim.troops.is_empty():
			if removed < 0:
				removed = tick
			if foot.visible_instance_count != 0:
				failed = true
			continue
		var pose: Transform3D = foot.get_instance_transform(0)
		if foot.visible_instance_count != 1 or (tick >= 21 and absf(pose.basis.y.y) > .001):
			failed = true
		if landed < 0 and one.grounded_for > 0:
			landed = tick
		if tick in [10, 39, 78, 144]:
			pose.origin = Vector3(-3.8 + poses.size() * 2.05, pose.origin.y, .5)
			poses.append(pose)
			states.append(foot.get_instance_custom_data(0))
	if landed < 0 or removed - landed != 120 or poses.size() != 4:
		failed = true
	print("Fall settled at tick %d, removed at tick %d" % [landed, removed])
	crowd.position = Vector3.ZERO
	foot.visible_instance_count = poses.size()
	for i in poses.size():
		foot.set_instance_transform(i, poses[i])
		foot.set_instance_custom_data(i, states[i])
	sim.release()
