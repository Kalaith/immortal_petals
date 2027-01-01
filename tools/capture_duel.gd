extends "res://addons/hatchery/testing/capture_runner.gd"
## The offer of a duel, the bow, the ring of watchers, and the ring broken.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_duel.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")


func _fight_on(screen: Node, ticks: int) -> void:
	for step in ticks:
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			screen._react(event)


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.run.battles = 5
	main.start_battle("crimson_gate", "lian")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	var captain: RefCounted = sim.camps[0].captain
	sim.hero.pos = captain.pos + Vector2(0, 7)
	sim.hero.prev = sim.hero.pos
	sim.hero.max_hp = 9999.0
	sim.hero.hp = 9999.0
	screen.view._focus = Vector3(sim.hero.pos.x, 1.5, sim.hero.pos.y)
	screen.view.yaw = 0.0
	_fight_on(screen, 90)
	sim.hero.enter("free")
	captain.enter("free")
	captain.rest = 5.0
	sim.hero.dir = sim.hero.pos.direction_to(captain.pos)
	screen.hud._banner_left = 0.0
	await seconds(0.6)
	await shot("duel_offer")
	Challenge.bow(sim)
	_fight_on(screen, 36)
	await seconds(0.5)
	await shot("duel_bow")
	captain.rest = 9.0
	_fight_on(screen, 240)
	screen.hud._lines.clear()
	screen.view.pitch = -0.7
	await seconds(0.6)
	await shot("duel_ring")
	sim.steer(captain.pos.direction_to(sim.hero.pos))
	_fight_on(screen, 130)
	await seconds(0.6)
	await shot("duel_broken")
