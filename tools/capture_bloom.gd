extends "res://addons/hatchery/testing/capture_runner.gd"
## Petals gathering round her, the full bloom, and the technique it pays for.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_bloom.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	main.run.battles = 5
	main.start_battle("willow_ford", "lian")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	sim.hero.max_hp = 9999.0
	sim.hero.hp = 9999.0
	sim.hero.pos = sim.camps[0].pos + Vector2(0, 6)
	sim.hero.prev = sim.hero.pos
	screen.view._focus = Vector3(sim.hero.pos.x, 1.5, sim.hero.pos.y)
	screen.view.yaw = 0.0
	screen.hud._lines.clear()
	screen.hud._banner_left = 0.0
	sim.hero.move_kind = "heavy"
	for index in 22:
		sim.count_ko(sim.hero, sim.hero.pos)
	sim.take_events()
	await seconds(0.9)
	await shot("bloom_gathering")
	for index in 18:
		sim.count_ko(sim.hero, sim.hero.pos)
	for event: Dictionary in sim.take_events():
		if event.kind != "ko":
			screen._react(event)
	await seconds(0.9)
	await shot("bloom_full")
