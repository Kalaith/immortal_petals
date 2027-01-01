extends "res://addons/hatchery/testing/capture_runner.gd"
## The sanctuary's halls and grounds: bare at the start, then with every hall
## raised and every work done, each seen close and the whole from above. Also
## buys a work from the plans by hand and times laying the grounds out again.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_grounds.gd
const Run = preload("res://scripts/rules/run.gd")
const Text = preload("res://scripts/core/text.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
## name -> [from, at]
const VIEWS: Dictionary = {
	"whole": [Vector3(0, 24, 40), Vector3(0, 0, -4)],
	"meditation": [Vector3(6, 4.5, -5), Vector3(0, 3.2, -18)],
	"alchemy": [Vector3(13, 3.0, -3), Vector3(20, 2.4, -7)],
	"forge": [Vector3(-13, 3.0, -3), Vector3(-20, 2.6, -7)],
	"lodge": [Vector3(9.5, 3.2, 8.5), Vector3(18, 2.0, 11)],
}


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	main.run = run
	main.show_sect()
	await seconds(0.5)
	await _look(main.screens.current.view, "whole", "grounds_bare")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.join("hong")
	run.join("su")
	run.stones = 2000
	for id: String in ["meditation", "alchemy", "forge", "lodge"]:
		run.build(id)
	main.show_sect()
	await seconds(0.5)
	var sect: Node = main.screens.current
	sect.use_place("grounds")
	await seconds(0.3)
	await shot("grounds_plans")
	for work: Dictionary in Catalog.works():
		sect.use_place("grounds")
		await seconds(0.1)
		var began: int = Time.get_ticks_usec()
		for button: Button in sect.panel.find_children("*", "Button", true, false):
			if button.text == Text.label("grounds_begin") and not button.disabled:
				button.pressed.emit()
				break
		assert(run.works.has(work.id))
		print("%s: laid out in %d ms" % [work.id, (Time.get_ticks_usec() - began) / 1000])
		await seconds(1.3)
		await shot("grounds_" + work.id)
	sect._shown = 0.0
	for name: String in VIEWS:
		await _look(sect.view, name, "grounds_" + name)
	sect.view.gaze = {}
	await seconds(0.8)
	await shot("sect_full")
	print("%d k triangles, %d draws" % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _look(view: Node, name: String, label: String) -> void:
	view.gaze = {"from": VIEWS[name][0], "at": VIEWS[name][1]}
	view._eye = VIEWS[name][0]
	await seconds(0.25)
	await shot(label)
