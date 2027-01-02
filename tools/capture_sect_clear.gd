extends "res://addons/hatchery/testing/capture_runner.gd"
## The master behind and before the sanctuary's halls and grounds, with the
## camera where it would hide them.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_sect_clear.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "ending_four"]:
		run.first_time(id)
	for land: String in run.captured:
		run.first_time("after_" + land)
	for id: String in run.buildings:
		run.buildings[id] = maxi(run.buildings[id], 1)
	run.works.assign(Catalog.works().map(func(work: Dictionary) -> String: return work.id))
	main.run = run
	main.show_sect()
	await seconds(0.5)
	var view: Node = main.screens.current.view
	# [name, where the master stands, the camera's turn]
	for row: Array in [
		["lodge_near", Vector2(12.4, 11), PI * 0.5], ["lodge_far", Vector2(12.4, 11), -PI * 0.5],
		["alchemy_near", Vector2(20, -12.6), 0.0], ["alchemy_far", Vector2(20, -12.6), PI],
		["gate", Vector2(0.6, 21.5), 0.0], ["pond", Vector2(15, -13.4), 2.4], ["plum", Vector2(0, -4.0), 0.0], ["pagoda", Vector2(-14, -18), -PI * 0.5],
	]:
		view.master_at = view._clear(row[1])
		view.yaw = row[2]
		view.pitch = -0.3
		await seconds(0.9)
		await shot("sight_" + row[0])
