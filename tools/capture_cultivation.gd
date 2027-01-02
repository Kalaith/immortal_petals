extends "res://addons/hatchery/testing/capture_runner.gd"
## The meditation hall's page at chosen steps of a realm, and the page after a
## battle that brought some.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_cultivation.gd
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const GainsPanel = preload("res://scripts/presentation/sect/gains_panel.gd")
## name -> [lands held, realm, step]
const VIEWS: Dictionary = {
	"cultivation_layer_5": [1, 0, 4],
	"cultivation_core_perfection": [9, 2, 3],
}


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	for name: String in VIEWS:
		await _sect(main, VIEWS[name])
		main.screens.current.use_place("meditation")
		await seconds(0.5)
		await shot(name)
	await _sect(main, [0, 0, 0])
	var won: Dictionary = {"territory": "willow_ford", "leader": "lian", "won": true, "kos": 142, "officers": 3, "treasures": ["willow_pendant"], "recruit": "hong", "seconds": 263.0, "best_streak": 61}
	won.merge(main.run.finish_battle(won), true)
	main.screens.current.open(GainsPanel.new(main, won))
	await seconds(0.5)
	await shot("cultivation_gains")


func _sect(main: Node, view: Array) -> void:
	var run: RefCounted = Run.new_game(4)
	for key: String in ["intro", "ending", "ending_two", "ending_three"]:
		run.first_time(key)
	for land: Dictionary in Catalog.territories().slice(0, view[0]):
		run.captured.append(land.id)
		run.first_time("after_" + land.id)
	if view[0] > 0:
		run.join("hong")
	var marks: Array = Catalog.realms()[view[1]].marks
	run.roster.lian.merge({"realm": view[1], "stage": view[2], "qi": int(marks[view[2] - 1]) + 3 if view[2] > 0 else 0, "dao": "still_lake" if view[1] > 0 else ""}, true)
	main.run = run
	main.show_sect()
	await seconds(0.6)
