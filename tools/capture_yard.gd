extends "res://addons/hatchery/testing/capture_runner.gd"
## The training yard: the striking post it is opened from, and the page where
## two are chosen to trade pointers, their bout with the others
## gathered round, and the rank gained.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_yard.gd -TimeoutSeconds 60
const Catalog = preload("res://scripts/core/catalog.gd")
const Run = preload("res://scripts/rules/run.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate", "nine_bend", "lantern_market"])
	for id: String in Catalog.disciple_ids():
		run.join(id)
	run.stones = 400
	run.training = 2
	for work: String in ["garden", "quarters"]:
		run.works.append(work)
	run.buildings.forge = 1
	main.run = run
	main.show_sect()
	await seconds(1.0)
	var sect: Node = main.screens.current
	sect.view.master_at = sect.view.PLACES.yard[2]
	sect.view.master_dir = Vector2(-1, 0)
	sect.view.yaw = 1.0
	await seconds(0.8)
	await shot("sect_yard")
	sect.use_place("yard")
	await seconds(0.5)
	await shot("sect_yard_page")
	sect.panel.pair = ["su", "yulan"]
	sect.panel.refresh()
	await seconds(0.3)
	await shot("sect_yard_no_form")
	sect.panel.pair = ["lian", "hong"]
	sect.panel.refresh()
	sect.panel._trade()
	await seconds(0.7)
	await shot("sect_yard_bow")
	await seconds(1.35)
	await shot("sect_yard_bout")
	sect._skip_lesson()
	await seconds(0.9)
	await shot("sect_yard_rank")
