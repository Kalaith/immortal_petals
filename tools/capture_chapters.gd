extends "res://addons/hatchery/testing/capture_runner.gd"
## The end of Chapter One, and the court with every chapter behind it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_chapters.gd
const Run = preload("res://scripts/rules/run.gd")
const Stands = preload("res://tools/checks/checks_chapters.gd")
const GainsPanel = preload("res://scripts/presentation/sect/gains_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.seen = ["intro", "ending", "ending_two", "ending_three", "ending_four"]
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.join("hong")
	run.join("su")
	main.run = run
	main.show_sect()
	await seconds(0.4)
	main.screens.current.open(GainsPanel.new(main, {}, true))
	await seconds(0.5)
	await shot("chapter_one_over")
	for land: Dictionary in Stands.stand_in():
		run.captured.append(land.id)
	main.show_sect()
	await seconds(0.4)
	var view: Node = main.screens.current.view
	for row: Array in [["court", Vector3(0, 9, 12), Vector3(0, 0, -11)], ["bell", Vector3(-4.5, 2.6, -7), Vector3(-9.2, 1.7, -12.6)], ["stele", Vector3(5.5, 2.4, -8), Vector3(9.2, 1.6, -12.6)], ["lions", Vector3(1, 2.6, 34), Vector3(0, 1.6, 24)]]:
		view.gaze = {"from": row[1], "at": row[2]}
		view._eye = row[1]
		await seconds(0.3)
		await shot("chapters_" + row[0])
