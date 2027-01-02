extends "res://addons/hatchery/testing/capture_runner.gd"
## Medicine lying in a camp that fell, then the moment she takes it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_remedies.gd -TimeoutSeconds 55
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.start_battle("mist_vale", "lian")
	await seconds(3.6)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	sim.troops.clear()
	var index: int = sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.get("gives", "") == "healing")
	sim.Camps.take(sim, index)
	sim.hero.hp = sim.hero.max_hp * 0.4
	sim.hero.since_hurt = 0.0
	sim.hero.pos = sim.camps[index].pos + Vector2(0, 7.5)
	screen.view.yaw = 0.0
	screen.view.distance = 9.0
	await seconds(1.0)
	await shot("remedy_lying")
	sim.hero.pos = sim.remedies[0].pos
	await seconds(0.25)
	await shot("remedy_taken")
