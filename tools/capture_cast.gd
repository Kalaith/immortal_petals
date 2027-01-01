extends "res://tools/capture_lian.gd"
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")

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
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.95
	stage.add_child(camera)
	camera.position = Vector3(0, .9, 5)
	var figures: Array = []
	for info: Dictionary in [Catalog.disciple("hong"),Catalog.disciple("su"),Catalog.host("mei"),{"look":SectView.MASTER_LOOK}]:
		var one := Figure.new(info.look,info.get("weapon","none"))
		one.position.x = [-1.28,-.11,.92,1.99][figures.size()]
		stage.add_child(one)
		figures.append(one)
		if one.actor == null or one.actor.skeleton.get_bone_count()!=119:
			failed = true
	if "--reel" in OS.get_cmdline_user_args():
		await reel(camera,figures)
		stage.free()
		return
	await settle(figures,func(one: Node3D) -> void: one.hold_walk(0,.016))
	await shot("cast_front")
	for one: Node3D in figures:
		report_budget(one.look.model,one)
		one.rotation.y = PI
		one.position.x = [-2.12,-1.04,.06,1.12][figures.find(one)]
	await frames(4)
	await shot("cast_back")
	for one: Node3D in figures:
		one.rotation.y = .18
		one.position.x = [-.66,-.29,.07,.55][figures.find(one)]
	camera.size = 1.03
	camera.position.y = 1.43
	await settle(figures,func(one: Node3D) -> void: one.hold_walk(0,.016,true))
	await shot("cast_faces")
	camera.size = 3.1
	camera.position.y = 1
	for one: Node3D in figures:
		one.position.x = [-1.32,.24,1.42,2.24][figures.find(one)]
		one.rotation.y = -.55
	await settle(figures,func(one: Node3D) -> void:
		match figures.find(one):
			0: one.strike("slash_r",.2,.2,.5)
			1: one.strike("fans",.2,.2,.5)
			2: one.hold(Figure.Poses.TALK)
			3: one.hold_chair()
	)
	await shot("cast_action")
	# Compare both sleeves under frontal light without weapons obscuring the cuffs.
	figures.pop_back().free()
	var lian := Figure.new(Catalog.disciple("lian").look,"jian")
	stage.add_child(lian)
	figures.push_front(lian)
	sun.rotation_degrees = Vector3(-18,0,0)
	camera.size = 2.36
	camera.position.y = .9
	for one: Node3D in figures:
		one.rotation.y = 0
		one.position.x = (figures.find(one)-1.5)*1.03
	await settle(figures,func(one: Node3D) -> void: one.hold_walk(0,.016,true))
	await shot("cast_sleeves")
	stage.free()

## Record with --write-movie and --fixed-fps 30. Keep the camera on each
## costume for a full revolution before moving in for the expression.
func reel(camera: Camera3D, figures: Array) -> void:
	for one: Node3D in figures:
		one.hide()
		one.position.x = 0
	var caption := Label.new()
	caption.position = Vector2(80,920)
	caption.add_theme_font_size_override("font_size",44)
	caption.add_theme_color_override("font_color",Color("fff4de"))
	root.add_child(caption)
	for one: Node3D in figures:
		one.show()
		caption.text = ["Hong Yanmei","Su Qinglan","Mei Yun","Sect Master"][figures.find(one)]
		var armed: bool = one.weapon!="none"
		for i in 480:
			var t := float(i)/30
			var zoom := smoothstep(8,10,t)-smoothstep(12,13,t)
			camera.size = lerpf(2.14,.64,zoom)
			camera.position.y = lerpf(.91,1.47,zoom)
			one.rotation.y = TAU*smoothstep(0,8,t)+.32*sin((t-8)*1.2)*smoothstep(8,9,t)
			if t<9:
				one.hold_walk(0,1.0/30, true)
			elif t<13:
				one.hold(Figure.Poses.TALK)
			elif armed and t>14 and t<15:
				one.strike("fans" if one.weapon=="fans" else "slash_r",t-14,.4,1)
			else:
				one.hold_walk(0 if armed else 1.6,1.0/30)
			one.advance(1.0/30)
			await process_frame
		one.hide()
	caption.free()
