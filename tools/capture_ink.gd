extends "res://addons/hatchery/testing/capture_runner.gd"
## Archivist Yao's brush: the mark before it lands, and the ink it leaves.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_ink.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("drowned_library", 21)
	main.start_battle("drowned_library", "su")
	await seconds(0.5)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	sim.troops = sim.troops.filter(func(one: RefCounted) -> bool: return one.camp != sim.camps.size() - 1 and one.pos.distance_to(sim.commander.pos) > 20.0)
	sim.hero.hp = 99999.0
	sim.commander.shielded = false
	sim.commander.awake = true
	sim.hero.pos = sim.commander.pos + Vector2(0, 7)
	sim.locked = sim.commander
	for index in 2:
		await seconds(2.6)
		await shot("ink_%d" % (index + 1))
