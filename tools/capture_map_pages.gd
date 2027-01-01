extends "res://addons/hatchery/testing/capture_runner.gd"
## The map table's pages: Chapter One, one of four lands, and one not reached.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_map_pages.gd
const Run = preload("res://scripts/rules/run.gd")
const Stands = preload("res://tools/checks/checks_chapters.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.seen = ["intro", "ending"]
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.join("hong")
	run.roster.lian.realm = 1
	main.run = run
	Stands.stand_in()
	main.show_sect()
	await seconds(0.3)
	main.screens.current.open(MapPanel.new(main))
	await seconds(0.4)
	await shot("map_page_two")
	await press_pad(JOY_BUTTON_LEFT_SHOULDER)
	await seconds(0.3)
	await shot("map_page_one")
	await press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await seconds(0.3)
	await shot("map_page_three")
