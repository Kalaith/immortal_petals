extends "res://addons/hatchery/testing/capture_runner.gd"
## The annals: an early page, a late one and the last, and the pagoda's door.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_annals.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "ending_four", "mei_meet"]:
		run.first_time(id)
	run.captured.append("white_jade_registry")
	run.heaven["lian"] = "stayed"
	if not run.works.has("pagoda"):
		run.works.append("pagoda")
	main.run = run
	main.show_sect()
	await seconds(0.6)
	var sect: Node = main.screens.current
	sect.view.master_at = sect.view.BOOKS
	sect.view.yaw = 0.75
	await seconds(1.0)
	await shot("annals_door")
	run.join("su")
	for seen: String in ["joining_hong", "joining_xiaoyu", "brought_su", "joining_su"]:
		run.first_time(seen)
	sect.use_place("pagoda")
	for page: Array in [[0, "early"], [1, "watch"], [13, "late"], [15, "last"]]:
		sect.panel.at = page[0]
		sect.panel.refresh()
		await seconds(0.3)
		await shot("annals_" + page[1])
