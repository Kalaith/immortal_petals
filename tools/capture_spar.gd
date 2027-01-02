extends "res://addons/hatchery/testing/capture_runner.gd"
## A bout for practice from the yard's page: the ring, blows traded, a broken
## guard, and the sect again with nothing changed.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_spar.gd -TimeoutSeconds 55
const Catalog = preload("res://scripts/core/catalog.gd")
const Run = preload("res://scripts/rules/run.gd")
const Bot = preload("res://tools/battle_bot.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	for id: String in Catalog.disciple_ids():
		run.join(id)
	run.stones = 400
	run.training = 2
	main.run = run
	main.show_sect()
	await seconds(0.8)
	main.screens.current.use_place("yard")
	await seconds(0.4)
	await shot("spar_page")
	var before: String = JSON.stringify(run.snapshot())
	main.screens.current.panel.sparring.emit("lian", "hong")
	await seconds(1.6)
	await shot("spar_bow")
	var screen: Node = main.screens.current
	screen.autopilot = Bot.new(3)
	screen.skip(5.0)
	await seconds(1.0)
	await shot("spar_bout")
	while screen.sim.outcome.is_empty() and screen.sim.clock < 120.0:
		screen.skip(0.5)
	await seconds(1.5)
	await shot("spar_over")
	await seconds(6.5)
	await shot("spar_back")
	var same: bool = JSON.stringify(run.snapshot()) == before
	main.start_spar("su", "yulan")
	screen = main.screens.current
	screen.autopilot = Bot.new(3)
	await seconds(0.6)
	screen.skip(4.0)
	await seconds(0.8)
	await shot("spar_su_yulan")
	main.show_sect()
	await seconds(0.4)
	main.screens.current.use_place("yard")
	main.screens.current.panel._trade("lian")
	await seconds(0.3)
	screen = main.screens.current
	while screen.sim.outcome.is_empty() and screen.sim.clock < 120.0:
		screen.autopilot = Bot.new(3) if screen.autopilot == null else screen.autopilot
		screen.skip(0.5)
	await seconds(1.0)
	await shot("spar_lesson")
	print("the run is %s, the sect is %s" % ["as it was" if same else "CHANGED", main.screens.current.name])
