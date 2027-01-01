extends "res://addons/hatchery/testing/capture_runner.gd"
## Lian review, using the same lighting as the other disciples.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_ruoxue.gd
## Add -GameArgs '--hands' for the grip and both open hands only.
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
	camera.fov = 30
	camera.position = Vector3(0, 1.25, 7.2)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 1.0, 0))
	var info := Catalog.disciple("lian")
	var one := Figure.new(info.look,info.weapon)
	stage.add_child(one)
	if "--hands" in OS.get_cmdline_user_args():
		await spin_grip(one,camera,sun)
		await hands(one,camera,sun)
		stage.free()
		return
	camera.position = Vector3(0,1.25,4.1)
	camera.look_at(Vector3(0,0.88,0))
	for label: String in ["guard","relax","walk","run","talk","SIT","CHAIR","DODGE","HURT","STUNNED","down","KNEEL"]:
		one._unarmed = label in ["talk","SIT","CHAIR"]
		for step in (12 if label in ["DODGE","HURT"] else 48):
			match label:
				"guard": one.hold_walk(0,0.016)
				"relax": one.hold_walk(0,0.016,true)
				"walk": one.hold_walk(2,0.016,true)
				"run": one.hold_walk(7,0.016)
				"talk": one.hold(one.Poses.TALK)
				"SIT": one.hold_sit()
				"CHAIR": one.hold_chair()
				"DODGE": one.hold(one.Poses.DODGE)
				"HURT": one.hold(one.Poses.HURT)
				"STUNNED": one.hold(one.Poses.STUNNED)
				"down": one.hold_down()
				"KNEEL": one.hold_kneel()
			one.advance(.016)
		if label=="down":
			camera.position = Vector3(1.3,3.1,1.7)
			camera.look_at(Vector3(0,.14,0))
		await shot("lian_play_"+label)
		camera.position = Vector3(0,1.25,4.1)
		camera.look_at(Vector3(0,.88,0))
	one._unarmed = false
	for move: Dictionary in info.lights+info.heavies+[info.art,info.secret]:
		camera.position = Vector3(-2.6,1.52,4.7)
		camera.look_at(Vector3(0,1.26,0))
		if move.pose in ["rise","cast"]:
			camera.position = Vector3(-3.2,1.9,6.8)
			camera.look_at(Vector3(0,1.84,0))
		for step in 24:
			one.hold_walk(0,.016)
			one.advance(.016)
		for step in 25:
			one.strike(move.pose,move.hits[0].at*step/24,move.hits[0].at,move.t,move==info.secret)
			one.advance(.016)
		await shot("lian_hit_"+move.pose+str(roundi(move.t*100)))
	camera.position = Vector3(0,1.53,0.86)
	camera.look_at(Vector3(0,1.524,0))
	for expression: String in one.actor.MOODS:
		one.actor.mood = expression
		for step in 25:
			one.hold_walk(0,.016,true)
			one.advance(.016)
		await shot("lian_face_"+expression)
	await spin_grip(one,camera,sun)
	one.free()
	sun.rotation_degrees = Vector3(-42,35,0)
	for realm in 3:
		one = Figure.new(info.look,info.weapon,realm)
		stage.add_child(one)
		for step in 50:
			one.hold_walk(0,.016)
			one.advance(.016)
		camera.position = Vector3(1.5,1.36,3.9)
		camera.look_at(Vector3(0,.9,0))
		await shot("lian_realm_"+str(realm))
		one.free()
	stage.free()


func spin_grip(one: Figure, camera: Camera3D, sun: DirectionalLight3D) -> void:
	for step in 60:
		one.strike("spin",0.18,0.18,0.56)
		one._spin = 0
		one.advance(.016)
	var at: Vector3 = one.actor.skeleton.get_bone_global_pose(one.actor.skeleton.find_bone("Sword")).origin
	for side: int in [-1,1]:
		camera.position = at+Vector3(side*.17,side*.14,side*.38)
		sun.rotation_degrees = Vector3(-40,30 if side>0 else 215,0)
		camera.look_at(at)
		await shot("lian_grasp_"+str(side))


func hands(one: Figure, camera: Camera3D, sun: DirectionalLight3D) -> void:
	var sk: Skeleton3D = one.actor.skeleton
	for step in 48:
		one.hold_walk(0,.016)
		one.advance(.016)
	var right := wrist(sk, "RightHand")
	var left := wrist(sk, "LeftHand")
	frame_hand(camera, sun, right, Vector3(-.080,-.037,.004), Vector3(-.041,-.108,.327), Vector3(-.09,1,0))
	await shot("lian_grasp_thumb")
	frame_hand(camera, sun, right, Vector3(-.088,-.040,0), Vector3(-.059,-.053,-.293), Vector3(-.26,1,0))
	await shot("lian_grasp_guard")
	frame_hand(camera, sun, left, Vector3(.069,-.015,.008), Vector3(.021,.294,.035), Vector3(.18,0,-1))
	await shot("lian_free_left")
	for step in 48:
		one.hold_walk(0,.016,true)
		one.advance(.016)
	right = wrist(sk, "RightHand")
	frame_hand(camera, sun, right, Vector3(-.069,-.010,.01), Vector3(-.054,.264,.07), Vector3(.31,0,1))
	await shot("lian_open_right")


## Undo the arm's A-pose angle so the camera follows each posed wrist in sleeve coordinates.
func wrist(sk: Skeleton3D, hand: String) -> Transform3D:
	var id := sk.find_bone(hand)
	var pose := sk.global_transform * sk.get_bone_global_pose(id)
	var angle := .55 if hand == "RightHand" else -.55
	var axes := pose.basis * sk.get_bone_global_rest(id).basis.inverse()
	return Transform3D(axes * Basis(Vector3.BACK, angle), pose.origin)


func frame_hand(camera: Camera3D, sun: DirectionalLight3D, frame: Transform3D,
		center: Vector3, offset: Vector3, up: Vector3) -> void:
	camera.position = frame * (center + offset)
	camera.look_at(frame * center, frame.basis * up)
	sun.basis = camera.basis * Basis.from_euler(Vector3(-.62,.55,0))
