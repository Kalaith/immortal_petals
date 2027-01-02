extends "res://addons/hatchery/testing/capture_runner.gd"
## The two edges of each weapon: the forge's page, and all four disciples with
## the first (mortal steel) and with the second (spirit steel) in hand.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_edges.gd -TimeoutSeconds 55
const Run = preload("res://scripts/rules/run.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const WorkshopPanel = preload("res://scripts/presentation/sect/workshop_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate", "lantern_market"])
	for id: String in ["hong", "su", "yulan"]:
		run.join(id)
	run.stones = 2000
	run.build("forge")
	run.iron = 30
	for id: String in run.roster:
		run.roster[id].temper = 3
	run.roster.hong.edge = "wide"
	run.roster.su.edge = "drawing"
	run.roster.yulan.edge = "heavy"
	run.roster.yulan.temper = 5
	main.run = run
	main.show_sect()
	await seconds(0.6)
	var sect: Node = main.screens.current
	sect.open(WorkshopPanel.new(main, "forge"))
	await seconds(0.5)
	await shot("edges_forge")
	sect.shut()
	# The people of the sect put their weapons away: these hold them ready.
	sect.view.gaze = {"from": Vector3(0, 1.7, 12.0), "at": Vector3(0, 1.1, 8)}
	sect.view._eye = sect.view.gaze.from
	sect._header.visible = false
	for place in 2:
		var made: Array = []
		for id: String in Catalog.disciple_ids():
			var info: Dictionary = Catalog.disciple(id)
			var one := Figure.new(info.look, info.weapon, 1, place, 0, place + 1)
			one.position = Vector3(made.size() * 1.5 - 2.2, 0.0, 8.0)
			one.rotation.y = 0.9
			sect.view.add_child(one)
			made.append(one)
		for step in 40:
			for one: Figure in made:
				one.hold_walk(0.0, 0.016)
				one.advance(0.016)
			await process_frame
		await shot("edges_worn_%d" % (place + 1))
		for one: Figure in made:
			one.queue_free()
