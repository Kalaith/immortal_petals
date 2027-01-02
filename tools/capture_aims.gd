extends "res://addons/hatchery/testing/capture_runner.gd"
## What is next, where nobody is ready: in the sect, and on the map for a land
## nobody can lead to and one whose road is shut.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_aims.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("snow_crane", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "ending_four", "mei_meet"]:
		run.first_time(id)
	for id: String in run.roster:
		run.roster[id].realm = 1
		run.roster[id].qi = 400
	run.roster.lian.qi = 880
	main.run = run
	main.show_sect()
	await seconds(1.0)
	await shot("aims_sect")
	var sect: Node = main.screens.current
	sect.use_place("map")
	await seconds(0.4)
	await shot("aims_map_realm")
	sect.shut()
	run.captured.erase("salt_flats")
	sect.use_place("map")
	await seconds(0.3)
	sect.panel._map.pick("snow_crane")
	await seconds(0.3)
	await shot("aims_map_road")
