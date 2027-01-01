extends "res://addons/hatchery/testing/capture_runner.gd"
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
var phase: String

func tour() -> void:
	phase = LaunchArgs.value("phase","after")
	var heroes: Array = []
	for id: String in Catalog.disciple_ids():
		var info: Dictionary = Catalog.disciple(id)
		heroes.append([info.name,info.look,info.weapon])
	if LaunchArgs.value("ids","").is_empty():
		await group("disciples",heroes,true)
	var enemies: Array = []
	for id: String in ["ford_captain","ford_lord","bell_acolyte","bell_warden","bell_elder","gate_guard","gate_twin","sovereign"]:
		var info: Dictionary = Catalog.officer(id)
		enemies.append([info.name,Catalog.look_of(info),info.weapon])
	# `--ids=a,b,c`: those officers alone, as the picture of their land.
	var ids: PackedStringArray = LaunchArgs.value("ids","").split(",",false)
	if not ids.is_empty():
		enemies.clear()
		for id: String in ids:
			var info: Dictionary = Catalog.officer(id)
			enemies.append([info.name,Catalog.look_of(info),info.weapon])
		await group("officers_"+LaunchArgs.value("name","new"),enemies,false)
		return
	await group("officers_west",enemies.slice(0,4),false)
	await group("officers_east",enemies.slice(4,8),false)
	await group("master",[["Sect Master",SectView.MASTER_LOOK,"none"]],true)

func group(label: String, entries: Array, portraits: bool) -> void:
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
	sun.rotation_degrees = Vector3(-42,35,0)
	sun.light_energy = 0.62
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(camera)
	camera.position = Vector3(0,1.2,5)
	camera.look_at(Vector3(0,1.2,0))
	camera.size = maxf(3.0,entries.size()*0.80)
	var figures: Array[Node3D] = []
	for i in entries.size():
		var row: Array = entries[i]
		var look: Dictionary = row[1].duplicate()
		if phase == "before" and look.get("model","") != "lian": look.erase("model")
		var one := Figure.new(look,row[2],0)
		one.position = Vector3((i-(entries.size()-1)/2.0)*1.4,0,0)
		stage.add_child(one)
		figures.append(one)
		report_budget(row[0],one)
		var caption := Label.new()
		caption.text = row[0]
		caption.add_theme_font_size_override("font_size",26)
		caption.position = Vector2(camera.unproject_position(one.position).x-215,1010)
		caption.size = Vector2(430,42)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stage.add_child(caption)
	for angle: float in [0.0,PI*0.68]:
		for one: Node3D in figures:
			one.rotation.y = angle
		for step in 50:
			for one: Node3D in figures:
				one.hold_walk(0,0.016)
				one.advance(0.016)
			await process_frame
		await shot("named_%s_%s_%s" % [label,"front" if angle == 0.0 else "back",phase])
	if portraits:
		camera.size = 0.62
		camera.position = Vector3(0,1.62,5)
		camera.look_at(Vector3(0,1.62,0))
		for i in figures.size():
			figures[i].position.x = (i-(figures.size()-1)/2.0)*0.36
			figures[i].rotation.y = 0.34
		for node: Node in stage.get_children():
			if node is Label:
				node.visible = false
		for step in 50:
			for one: Node3D in figures:
				one.hold_walk(0,0.016,true)
				one.advance(0.016)
			await process_frame
		await shot("named_%s_portrait_%s" % [label,phase])
	stage.free()



func report_budget(label: String, figure: Node3D) -> void:
	var triangles: int = 0
	var surfaces: int = 0
	for mesh: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree(): continue
		for i in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(i)
			triangles += (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
			surfaces += 1
	print("%s %s: %d visible triangles, %d surfaces" % [phase,label,triangles,surfaces])