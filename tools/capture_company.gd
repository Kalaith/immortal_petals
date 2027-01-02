extends "res://addons/hatchery/testing/capture_runner.gd"
## Our soldiers as their training shows: the four looks from before and behind,
## beside one of the enemy, or with --rank=<n> in battle, from its own camera.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_company.gd [-GameArgs '--rank=9','--forms=still_water','--land=lantern_market'] -TimeoutSeconds 60
const Crowd = preload("res://scripts/presentation/battle/crowd_view.gd")
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	if LaunchArgs.value("rank", "").is_empty():
		await _line_up()
	else:
		await _in_battle(LaunchArgs.int_value("rank"), LaunchArgs.value("land", "crimson_gate"))


func _in_battle(rank: int, land: String) -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.run.training = rank
	main.run.forms = Array(LaunchArgs.value("forms").split(",", false))
	main.start_battle(land, "lian")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	screen.autopilot = Bot.new(3)
	while screen.sim.clock < 6.0:
		screen.skip(0.5)
		await frames(1)
	# With bows, on until an arrow of ours is well on its way near her.
	var ours: Callable = func(shot: Dictionary) -> bool: return shot.team == 0 and shot.owner == null and shot.left < 18.0 and shot.pos.distance_to(screen.sim.hero.pos) < 9.0
	while main.run.forms.has("rising_wind") and screen.sim.clock < 90.0 and not screen.sim.shots.any(ours):
		screen.skip(0.1)
	# Towards the thick of our own.
	var sum := Vector2.ZERO
	for one: RefCounted in screen.sim.troops:
		if one.team == 0 and not one.helper:
			sum += (one.pos - screen.sim.hero.pos).limit_length(12.0)
	var near: Array = screen.sim.shots.filter(ours)
	if not near.is_empty():
		sum = near[0].pos - screen.sim.hero.pos
	screen.view.yaw = atan2(-sum.x, -sum.y)
	await seconds(1.0)
	if main.run.forms.has("following_thunder"):
		# The spark is over in a blink: struck again on someone near, for the picture.
		for one: RefCounted in screen.sim.troops:
			if one.team == 1 and one.state != 4 and one.pos.distance_to(screen.sim.hero.pos) < 9.0:
				screen.view._sparked = -1.0
				screen.view.react({"kind": "followed", "pos": one.pos})
		await frames(3)
	await shot("company_%s_%d%s" % [land, rank, "" if main.run.forms.is_empty() else "_" + "_".join(main.run.forms)])


func _line_up() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("768792")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("d7e1ff")
	air.environment.ambient_light_energy = 0.44
	stage.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43, -32, 0)
	sun.light_energy = 0.63
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.0
	camera.position = Vector3(0, 2.5, 8)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 0.9, 0))
	for look in CompanyLook.LOOKS.size():
		var crowd := Crowd.new(Color("a8323a"), Color("e3b653"), look * CompanyLook.SPAN)
		stage.add_child(crowd)
		# Near ones from before and behind, and the plain model behind them.
		_stand(crowd._many[Crowd.OURS], Vector3(-3.6 + look * 1.9, 0, 0), 25.0)
		_stand(crowd._many[Crowd.OURS], Vector3(-2.75 + look * 1.9, 0, 0), 200.0)
		_stand(crowd._many[Crowd.MODELS + Crowd.OURS], Vector3(-3.1 + look * 1.9, 1.75, -3), 200.0)
		_stand(crowd._many[Crowd.BEARER], Vector3(-2.2 + look * 1.9, 1.75, -3), 25.0)
		_stand(crowd._many[Crowd.BOWMAN], Vector3(-3.4 + look * 1.9, -2.1, 0), 200.0)
		if look == 0:
			_stand(crowd._many[0], Vector3(3.85, 0, 0), 25.0)
	await frames(5)
	await shot("company_looks")
	stage.free()


func _stand(group: MultiMesh, at: Vector3, angle: float) -> void:
	var index: int = group.visible_instance_count
	group.visible_instance_count += 1
	group.set_instance_transform(index, Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), at))
	group.set_instance_custom_data(index, Color(0, 0, 0, 0))
