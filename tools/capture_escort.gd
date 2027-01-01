extends "res://addons/hatchery/testing/capture_runner.gd"
## The one brought across: walking beside her, hiding, and struck down.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_escort.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Escort = preload("res://scripts/rules/battle/escort.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("salt_flats", 21)
	main.start_battle("salt_flats", "lian")
	await seconds(0.5)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	sim.hero.pos = sim.ward.pos + Vector2(-2.5, 1.0)
	await seconds(1.0)
	await shot("escort_walks")
	sim.hero.pos = sim.ward.pos + Vector2(-1.5, 4.0)
	for index in 6:
		sim.troops[index].pos = sim.ward.pos + Vector2(2.0 + index, -3.0)
		sim.troops[index].camp = 0
	sim.camps[0].awake = true
	await seconds(0.7)
	await shot("escort_hides")
	sim.way.safe = 0.0
	Escort.hurt(sim, 9999.0)
	await seconds(0.9)
	await shot("escort_down")
