extends "res://addons/hatchery/testing/capture_runner.gd"
## The jars and braziers of the Fang Camp from ten metres, and one bursting.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_props.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Props = preload("res://scripts/rules/battle/props.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	main.run.battles = 5
	main.start_battle("willow_ford", "lian")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	var jar: Dictionary = sim.props.filter(func(one: Dictionary) -> bool: return one.kind == "jar")[-2]
	sim.hero.max_hp = 9999.0
	sim.hero.hp = 9999.0
	sim.hero.pos = jar.pos + Vector2(-1, 9)
	sim.hero.prev = sim.hero.pos
	screen.view._focus = Vector3(sim.hero.pos.x, 1.5, sim.hero.pos.y)
	screen.view.yaw = 0.0
	screen.hud._lines.clear()
	screen.hud._banner_left = 0.0
	await seconds(0.3)
	await shot("props_before")
	sim.hero.pos = jar.pos + Vector2(-2, 5.5)
	for step in 90:
		sim.tick()
	sim.take_events()
	Props.touch(sim, sim.hero, jar.pos, 1.0)
	for step in 8:
		sim.tick()
		for event: Dictionary in sim.take_events():
			screen._react(event)
	screen.hud._banner_left = 0.0
	await seconds(0.12)
	await shot("props_burst")
