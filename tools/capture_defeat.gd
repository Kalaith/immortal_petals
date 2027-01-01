extends "res://addons/hatchery/testing/capture_runner.gd"
## What a defeat says. Run: .\tools\Capture.ps1 -Tour res://tools/capture_defeat.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.run.seen = ["intro"]
	main.start_battle("crimson_gate", "lian")
	var sim: RefCounted = main.screens.current.sim
	sim.kos = 148
	sim.hurt_hero(90.0, Vector2.UP, 1.0, "foot")
	sim.hurt_hero(9999.0, Vector2.UP, 1.0, "gate_twin")
	main.battle_over(sim.result())
	await seconds(0.7)
	await shot("defeat_page")
