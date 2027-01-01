extends "res://addons/hatchery/testing/capture_runner.gd"
## What the strongholds hold, on the map table and by their names in battle.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_holdings.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.run.battles = 5
	main.show_sect()
	await seconds(0.5)
	main.screens.current.open(MapPanel.new(main))
	await seconds(0.6)
	await shot("holdings_map")
	main.start_battle("crimson_gate", "lian")
	var screen: Node = main.screens.current
	await seconds(0.5)
	screen.sim.Camps.take(screen.sim, 0)
	await seconds(0.7)
	await shot("holdings_taken")
