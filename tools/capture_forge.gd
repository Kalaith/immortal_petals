extends "res://addons/hatchery/testing/capture_runner.gd"
## The sword forge: from the yard, before the fire, its tools and stores, the
## smith at the anvil as the hammer falls, and the page where weapons are
## tempered.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_forge.gd
const Run = preload("res://scripts/rules/run.gd")
## name -> [from, at]
const VIEWS: Dictionary = {
	"forge": [Vector3(-13, 3.0, -3), Vector3(-20, 2.6, -7)],
	"forge_yard": [Vector3(-7.5, 3.6, -5.5), Vector3(-20, 2.8, -7)],
	"forge_fire": [Vector3(-16.4, 2.1, -6.6), Vector3(-21.6, 1.5, -7)],
	"forge_stores": [Vector3(-16.6, 2.5, -8.2), Vector3(-21.2, 1.3, -5.2)],
	"forge_blades": [Vector3(-17.0, 2.5, -6.2), Vector3(-21.6, 1.5, -8.9)],
}


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.join("hong")
	run.join("su")
	run.stones = 2000
	run.build("forge")
	run.join("yulan")
	run.captured.append("lantern_market")
	run.iron = 6
	run.roster.lian.temper = 4
	run.roster.hong.temper = 3
	run.roster.su.temper = 1
	main.run = run
	main.show_sect()
	await seconds(1.0)
	var sect: Node = main.screens.current
	for name: String in VIEWS:
		await _look(sect.view, VIEWS[name])
		await shot("grounds_" + name)
	# The smith at work, just after a blow.
	var smith: Dictionary = sect.view.people.gu
	await _look(sect.view, [Vector3(-16.2, 2.3, -5.6), Vector3(-19.6, 1.3, -7.3)])
	for step in 1500:
		if smith.doing == "work" and smith.get("struck", false):
			break
		await process_frame
	await seconds(0.06)
	await shot("grounds_forge_smith")
	sect.use_place("forge")
	await seconds(0.5)
	await shot("sect_forge")


func _look(view: Node, where: Array) -> void:
	view.gaze = {"from": where[0], "at": where[1]}
	view._eye = where[0]
	await seconds(0.25)
