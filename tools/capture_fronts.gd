extends "res://addons/hatchery/testing/capture_runner.gd"
## Moonlit Tombs: one side and the meters, the call from the other, going over,
## and the tombs between from above.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_fronts.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("moonlit_tombs", 21)
	main.run.seen = ["props_met"]
	main.start_battle("moonlit_tombs", "yulan")
	await seconds(4.5)
	var sim: RefCounted = main.screens.current.sim
	var view: Node = main.screens.current.view
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	await shot("fronts_start")
	sim.hero.pos = Vector2(-44, 36)
	await seconds(3.0)
	await shot("fronts_names")
	sim.sides[1].steady = 0.505
	sim.sides[1].next = 0.0
	for step in 40:
		await seconds(0.5)
		if sim.sides[1].warned:
			break
	await seconds(0.6)
	await shot("fronts_calls")
	Calls.change_places(sim)
	await seconds(0.9)
	await shot("fronts_over")
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.hero.pos = Vector2(4, -62)
	sim.hero.pos = Vector2(33, -48)
	await seconds(1.5)
	await shot("fronts_gate")
