extends "res://addons/hatchery/testing/capture_runner.gd"
## The lotus pond on foot: from the court, over the bridge, to a chair at the
## tea table. Run: .\tools\Capture.ps1 -Tour res://tools/capture_pond.gd
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.first_time("ending")
	for id: String in run.buildings:
		run.buildings[id] = 2 if id == "meditation" else 1
	for work: Dictionary in Catalog.works():
		run.works.append(work.id)
	main.run = run
	main.show_sect()
	var sect: Node = main.screens.current
	var view: Node = sect.view
	var pond: Vector2 = view.WORKS.pond.plot
	var way: Vector2 = Works.BRIDGE_WAY
	view.yaw = atan2(way.x, way.y)
	for stop: Array in [[9.0, "pond_foot"], [4.2, "pond_bridge"], [1.2, "pond_pavilion"]]:
		view.master_at = pond + Works.ISLET + way * stop[0]
		view.master_dir = -way
		await seconds(0.9)
		await shot(stop[1])
	await press_action("interact", 1, 2)
	assert(view.seat >= 0)
	view.pitch = -0.2
	await seconds(1.2)
	await shot("pond_seated")
	view.gaze = {"from": Vector3(pond.x + Works.ISLET.x + way.x * 3.0, 1.9, pond.y + Works.ISLET.y + way.y * 3.0), "at": Vector3(pond.x + Works.ISLET.x, 1.0, pond.y + Works.ISLET.y)}
	await seconds(1.0)
	await shot("pond_seated_near")
	view.gaze = {}
	view.pitch = -0.7
	await seconds(1.0)
	await shot("pond_seated_above")
