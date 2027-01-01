extends "res://addons/hatchery/testing/capture_runner.gd"
## The vents of Ember Quarry under Forewoman Shi: marked, then bursting.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_vents.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("ember_quarry", 21)
	main.start_battle("ember_quarry", "hong")
	await seconds(0.5)
	var sim: RefCounted = main.screens.current.sim
	sim.hero.hp = 99999.0
	sim.commander.shielded = false
	sim.commander.awake = true
	sim.camps[sim.commander.camp].awake = true
	sim.hero.pos = sim.commander.pos + Vector2(1, 7)
	sim.locked = sim.commander
	await seconds(0.6)
	for vent: Dictionary in sim.vents:
		vent.clock = float(sim.rules.vents.beat) - 0.9
	await seconds(0.6)
	await shot("vents_marked")
	await seconds(0.45)
	await shot("vents_burst")
