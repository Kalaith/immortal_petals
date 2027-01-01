extends "res://addons/hatchery/testing/capture_runner.gd"
## A commander's second half: the mark on the bar, the change, and what is new.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_second.gd -GameArgs '--land=willow_ford'
const Sects = preload("res://tools/checks/checks_battle.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func _fight_on(screen: Node, ticks: int) -> void:
	for step in ticks:
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			screen._react(event)
		if step % 4 == 0:
			screen.view.draw_state(1.0, 4.0 / 60.0)


func tour() -> void:
	var land: String = LaunchArgs.value("land", "willow_ford")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.run.battles = 5
	main.start_battle(land, "lian")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	var chief: RefCounted = sim.commander
	sim.camps[sim.camps.size() - 1].awake = true
	chief.shielded = false
	sim.hero.pos = chief.pos + Vector2(0, 5)
	sim.hero.prev = sim.hero.pos
	sim.hero.max_hp = 9999.0
	sim.hero.hp = 9999.0
	screen.view._focus = Vector3(sim.hero.pos.x, 1.5, sim.hero.pos.y)
	screen.view.yaw = 0.0
	chief.hp = chief.max_hp * 0.55
	_fight_on(screen, 30)
	chief.enter("free")
	chief.hp = chief.max_hp * 0.55
	screen.hud._banner_left = 0.0
	await seconds(0.3)
	await shot("second_%s_before" % land)
	chief.hp = chief.max_hp * 0.49
	_fight_on(screen, 46)
	await seconds(0.1)
	await shot("second_%s_change" % land)
	for index in int(LaunchArgs.value("more", "1")):
		_fight_on(screen, int(LaunchArgs.value("wait", "95")))
		await seconds(0.05)
		await shot("second_%s_%d" % [land, index + 1])
