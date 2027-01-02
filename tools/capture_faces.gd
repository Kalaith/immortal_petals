extends "res://addons/hatchery/testing/capture_runner.gd"
## The juniors' faces up close (rules/faces.gd): all of them in one robe and one
## head of hair, from the front, half turned and in profile; as they are; and 24
## who do not exist, for juniors still to come. With --ends, each part at its least
## and its most, all else plain. With --pairs, every two of them beside each other at
## the sect, and their page.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_faces.gd -TimeoutSeconds 55
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Faces = preload("res://scripts/rules/faces.gd")
const JuniorView = preload("res://scripts/presentation/battle/junior_view.gd")
const Sects = preload("res://tools/checks/checks_companies.gd")
const JuniorsPanel = preload("res://scripts/presentation/sect/juniors_panel.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	if LaunchArgs.has("pairs"):
		await _pairs()
		return
	var people: Array = Catalog.juniors()
	var plain: Dictionary = people[0].look.duplicate(true)
	if LaunchArgs.has("ends"):
		var rule: Dictionary = Balance.dict("faces").parts
		var ends: Array = []
		for part: String in Faces.PARTS:
			for end in [0, 2]:
				var face: Dictionary = {"mark": "", "mark_side": 1.0}
				for other: String in Faces.PARTS:
					face[other] = rule[other][end if other == part else 1]
				ends.append(["%s %s" % [part, "least" if end == 0 else "most"], plain.merged({"face": face}, true)])
		await _rows("faces_ends_front", ends, 9, 0.0)
		await _rows("faces_ends_side", ends, 9, 1.2)
		return
	var same: Array = []
	var own: Array = []
	for who: Dictionary in people:
		var look: Dictionary = JuniorView.look_of(who.id, "lian")
		own.append([who.short, look])
		same.append([who.short, plain.merged({"face": look.face}, true)])
	for turned: Array in [["front", 0.0], ["half", 0.6], ["side", 1.5]]:
		await _rows("faces_same_" + turned[0], same, 4, turned[1])
	await _rows("faces_own", own, 4, 0.3)
	var others: Array = []
	for index in 24:
		others.append(["made_up_%d" % index, plain.merged({"face": Faces.of("made_up_%d" % index)}, true)])
	await _rows("faces_made_up", others, 8, 0.25)


func _pairs() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Sects.sect(["hong", "su"])
	run.first_time("intro")
	var ids: Array = Catalog.juniors().map(func(one: Dictionary) -> String: return one.id)
	for index in ids.size():
		run.Juniors.join(run, ids[index], ["lian", "hong"][index / 2])
	main.run = run
	main.show_sect()
	await seconds(0.5)
	var view: Node = main.screens.current.view
	for one in ids.size():
		for other in one:
			var at: Vector2 = view.master_at + Vector2(0, -2.4)
			for index in ids.size():
				view.summon(ids[index], at + Vector2([-0.42, 0.42][int(index == one)] if index in [one, other] else 6.0 + index, 0), "talk")
			var middle := Vector3(at.x, view.ground_under(at) + 1.5, at.y)
			view.gaze = {"from": middle + Vector3(0.5, 0.1, 2.0), "at": middle}
			await seconds(0.7)
			await shot("faces_pair_%s_%s" % [ids[other], ids[one]])
	view.gaze = {}
	main.screens.current.open(JuniorsPanel.new(main))
	await seconds(0.5)
	await shot("faces_page")


func _rows(called: String, looks: Array, across: int, turn: float) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9aafba")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("e1e5f0")
	env.environment.ambient_light_energy = 0.45
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 0.62
	stage.add_child(sun)
	var down: int = ceili(looks.size() / float(across))
	# A camera for each, as figures in one row would cover the next.
	for index in looks.size():
		var view := SubViewport.new()
		view.size = Vector2i(1920 / across, mini(1080 / down, 1080) - 30)
		view.own_world_3d = false
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		stage.add_child(view)
		var one := Figure.new(looks[index][1], "none")
		one.position = Vector3(index * 5.0, 0, 0)
		one.rotation.y = turn
		stage.add_child(one)
		for step in 20:
			one.hold_walk(0, 0.016, true)
			one.advance(0.016)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 0.36 * maxf(1.0, view.size.y / float(view.size.x))
		view.add_child(camera)
		camera.global_position = one.position + Vector3(0, 1.57, 3)
		var shown := TextureRect.new()
		shown.texture = view.get_texture()
		shown.position = Vector2((index % across) * (1920 / across), (index / across) * (1080 / down))
		stage.add_child(shown)
		var caption := Label.new()
		caption.text = looks[index][0]
		caption.position = shown.position + Vector2(8, view.size.y)
		stage.add_child(caption)
	await seconds(0.4)
	await shot(called)
	stage.free()
