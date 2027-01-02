extends "res://tools/capture_lian.gd"
## The actual sanctuary rig in a neutral light, then at the pond.
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const Run = preload("res://scripts/rules/run.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	root.msaa_3d = Viewport.MSAA_4X
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("899399")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("efeae8")
	air.environment.ambient_light_energy = .64
	stage.add_child(air)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, -34, 0)
	key.light_energy = .77
	stage.add_child(key)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.18
	stage.add_child(camera)
	camera.position = Vector3(0,.88,5)
	if "--reel" in OS.get_cmdline_user_args():
		await turntable(stage, camera)
		stage.free()
		return
	var figures: Array[Node3D] = []
	for i in 4:
		var one := Figure.new(SectView.MASTER_LOOK)
		stage.add_child(one)
		one.position.x = [-1.405,-.54,.34,1.31][i]
		one.rotation.y = [0.0,-PI*.5,PI,-PI*.23][i]
		figures.append(one)
	await settle(figures, func(one: Node3D) -> void: one.hold_walk(0,.016,true))
	for one in figures:
		one.actor.sample("relax",0,.2)
	await frames(3)
	report_budget("Master",figures[0])
	await shot("master_views")
	figures.pop_back().free()
	camera.size = .54
	camera.position.y = 1.506
	for i in 3:
		figures[i].position.x = (i-1)*.32
		figures[i].rotation.y = [.22,0.0,-.4][i]
		figures[i].actor.mood = ["relaxed","amused","serious"][i]
	await settle(figures, func(one: Node3D) -> void: one.hold_walk(0,.016,true))
	for one in figures:
		one.actor.sample("relax",0,.2)
	await frames(3)
	await shot("master_expressions")
	# Approach the mark along each figure's own forward axis so the controller
	# sees the correct direction and the hair trails behind the stride.
	camera.position.y = .88
	camera.size = 2.1
	var paces := [2.1, SectView.MASTER_PACE, 0.0]
	for i in 3:
		figures[i].position.x = (i-1)*1.2
		figures[i].rotation.y = [-.43,-PI*.5,1.15][i]
		figures[i].position -= figures[i].basis.z * paces[i] * .8
		figures[i].actor.mood = ""
	await settle(figures,func(one: Node3D) -> void: one.hold_walk(0,.016,true))
	await settle(figures,func(one: Node3D) -> void:
		var pace: float = paces[figures.find(one)]
		if pace > 0:
			one.position += one.basis.z * pace * .016
			one.hold_walk(pace,.016,true)
		else:
			one.hold_chair()
	)
	for i in 3:
		if figures[i].actor.action != ["stroll","jog","CHAIR"][i]:
			push_error("Unexpected Master pose " + figures[i].actor.action)
			failed = true
	await shot("master_motion")
	stage.free()
	if "--sect" in OS.get_cmdline_user_args():
		await sanctuary()


## Orbit the still figure so turning the camera never triggers a sidestep.
func turntable(stage: Node3D, camera: Camera3D) -> void:
	var one := Figure.new(SectView.MASTER_LOOK)
	stage.add_child(one)
	for i in 36:
		one.hold_walk(0,.016,true)
		one.advance(.016)
	for i in 480:
		var t := i/30.0
		var angle := TAU*smoothstep(0,8,t) - .28*smoothstep(8,10,t) + .5*smoothstep(10,15,t)
		var close := smoothstep(8,10,t)
		camera.size = lerpf(2.06,.69,close)
		camera.position = Vector3(5*sin(angle),lerpf(.88,1.47,close),5*cos(angle))
		camera.rotation.y = angle
		one.actor.mood = "relaxed" if t < 10.5 else ("amused" if t < 13.3 else "serious")
		one.hold_walk(0,1.0/30,true)
		one.advance(1.0/30)
		await process_frame


func sanctuary() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run := Run.new_game(4)
	run.works.append("pond")
	main.run = run
	main.show_sect()
	var sect: Node = main.screens.current
	var view: Node = sect.view
	await frames(5)
	for i in 8:
		if sect._speaker.is_empty() or sect._speaker == "master":
			break
		await press_action("interact", 1, 2)
	await seconds(.8)
	if view.master.actor.action != "talk":
		push_error("The Master did not answer Lian")
		failed = true
	await shot("master_intro")
	for i in 8:
		if sect._speaker.is_empty():
			break
		await press_action("interact", 1, 2)
	await seconds(.8)
	await shot("master_sanctuary")
	var pond: Vector2 = view.WORKS.pond.plot + Works.ISLET
	var way: Vector2 = Works.BRIDGE_WAY
	view.master_at = pond + way*1.2
	view.master_dir = -way
	await seconds(.6)
	await press_action("interact",1,2)
	await seconds(.8)
	if view.seat < 0 or view.master.actor.action != "CHAIR":
		push_error("The Master did not sit at the tea table")
		failed = true
	var at: Vector3 = view.master.global_position + Vector3.UP*.9
	var forward := Vector3(view.master_dir.x,0,view.master_dir.y)
	view.gaze = {"from": at + forward.rotated(Vector3.UP,.76)*1.65 + Vector3.UP*.36, "at": at}
	await seconds(.9)
	await shot("master_tea")
	await hold_key(KEY_W,.24)
	if view.seat >= 0:
		push_error("The Master did not leave the chair")
		failed = true
