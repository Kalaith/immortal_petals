extends "res://addons/hatchery/testing/capture_runner.gd"
## A bell village of Lotus Marsh: its people on their feet, fallen, rising at the
## toll, and sitting down once the bell is broken.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_bells.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("lotus_marsh", 21)
	main.start_battle("lotus_marsh", "yulan")
	await seconds(0.5)
	var sim: RefCounted = main.screens.current.sim
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	var bell: Dictionary = sim.bells[0]
	sim.hero.pos = bell.pos + Vector2(2, 9)
	await seconds(3.0)
	await shot("bells_village")
	for one: Trooper in sim.troops:
		if one.kind == Trooper.VILLAGER and one.pos.distance_to(bell.pos) < 16.0:
			Crowd.wound(sim, one, 999.0, Vector2(2, 0).rotated(one.slot), 3.0, sim.hero)
	await seconds(1.8)
	await shot("bells_fallen")
	bell.clock = float(sim.rules.bells.beat) - 0.05
	await seconds(0.75)
	await shot("bells_toll")
	Bells._ring(sim, bell, sim.hero, {"dmg": 9999.0})
	await seconds(4.5)
	await shot("bells_broken")
