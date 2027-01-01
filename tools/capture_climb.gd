extends "res://addons/hatchery/testing/capture_runner.gd"
## A climb: tea offered in a court already won, and the one who waits at the top.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_climb.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("snow_crane", 21)
	main.start_battle("snow_crane", "lian")
	await seconds(0.5)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	sim.hero.pos = sim.camps[0].pos + Vector2(0, 5)
	await seconds(0.5)
	sim.hero.hp = sim.hero.max_hp * 0.4
	sim._wound_officer(sim.camps[0].captain, 99999.0)
	await seconds(3.2)
	await shot("climb_tea")
	for index in [1, 2]:
		sim.camps[index].captain.hp = 0.0
		sim.camps[index].captain.enter("down")
		sim.camps[index].taken = true
	sim.hero.pos = sim.commander.pos + Vector2(0, 4.5)
	await seconds(1.0)
	await shot("climb_top")
	sim._wound_officer(sim.commander, 99999.0)
	await seconds(1.2)
	await shot("climb_won")
