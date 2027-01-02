extends "res://addons/hatchery/testing/capture_runner.gd"
## Flasks: brewing them, packing one for a new land and for one held, and the
## mending flask at work.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_flasks.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")
const WorkshopPanel = preload("res://scripts/presentation/sect/workshop_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "mei_meet"]:
		run.first_time(id)
	run.bonds = {"hong+lian": 3, "lian+su": 3, "lian+yulan": 3, "hong+su": 3, "hong+yulan": 3, "su+yulan": 3}
	run.flasks = {"mending": 2, "spirit": 1, "element": 1}
	run.flask = "mending"
	main.run = run
	main.show_sect()
	await seconds(0.3)
	var sect: Node = main.screens.current
	sect.open(WorkshopPanel.new(main, "alchemy"))
	await seconds(0.3)
	await shot("flask_brew")
	sect.shut()
	sect.open(MapPanel.new(main))
	await seconds(0.3)
	await shot("flask_map_new")
	sect.panel.land = "mirror_lake"
	sect.panel._tell()
	await seconds(0.3)
	await shot("flask_map_held")
	main.start_battle("crimson_gate", "lian")
	var screen: Node = main.screens.current
	await seconds(3.5)
	screen.sim.hero.hp = screen.sim.hero.max_hp * 0.2
	await seconds(0.35)
	await shot("flask_mends")
