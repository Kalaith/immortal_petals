extends "res://addons/hatchery/testing/capture_runner.gd"
## The map table for a land already held: no vow taken, then two, chosen by the
## buttons themselves, and a captain from another land in the optional camp.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_vows.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.run.treasures = ["willow_pendant", "heron_scroll"]
	main.run.returns = {"willow_ford": "bell_warden"}
	main.run.vows_kept = {"willow_ford": ["archers", "wounded"]}
	main.show_sect()
	await seconds(0.6)
	var panel: Control = MapPanel.new(main)
	panel.land = "willow_ford"
	main.screens.current.open(panel)
	await seconds(0.6)
	await shot("vows_none")
	for vow: String in ["unhealed", "archers"]:
		panel._vow_buttons[vow].pressed.emit()
		await seconds(0.2)
	await shot("vows_two")
