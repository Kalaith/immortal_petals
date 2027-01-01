extends "res://addons/hatchery/testing/check_module.gd"
## She runs in curves, and can steer through a blow and a dodge.
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const MainScene = preload("res://scenes/main.tscn")


func _alone() -> RefCounted:
	var sim: RefCounted = Grounds.battle()
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	sim.hero.pos = Vector2(0, 80)
	return sim


func _run(sim: RefCounted, ticks: int, way: Vector2) -> void:
	for step in ticks:
		sim.steer(way)
		sim.tick()


func check_running_curves():
	var sim: RefCounted = _alone()
	_run(sim, 20, Vector2.UP)
	_check("soon at full pace", absf(sim.hero.velocity.length() - sim.hero.speed) < 0.1, str(sim.hero.velocity))
	_run(sim, 5, Vector2.RIGHT)
	var way: Vector2 = sim.hero.velocity.normalized()
	_check("she sweeps through the turn", way.x > 0.3 and way.y < -0.3, str(way))
	_check("without losing pace", sim.hero.velocity.length() > sim.hero.speed * 0.95, str(sim.hero.velocity.length()))
	_run(sim, 10, Vector2.RIGHT)
	_check("and is round in a quarter of a second", sim.hero.velocity.normalized().x > 0.99, str(sim.hero.velocity))
	_run(sim, 15, Vector2.LEFT)
	_check("an about-turn is as quick", sim.hero.velocity.normalized().x < -0.99, str(sim.hero.velocity))
	_run(sim, 12, Vector2.ZERO)
	_check("let go, she stops", sim.hero.velocity == Vector2.ZERO, str(sim.hero.velocity))
	sim.release()
	return verdict()


func check_steers_through_blow_and_dodge():
	var ends: Array[Vector2] = []
	for side: Vector2 in [Vector2.ZERO, Vector2.RIGHT]:
		var sim: RefCounted = _alone()
		_run(sim, 20, Vector2.UP)
		sim.press("light")
		_run(sim, 1, Vector2.UP)
		var from: Vector2 = sim.hero.pos
		_run(sim, 10, side)
		ends.append(sim.hero.pos - from)
		sim.release()
	_check("a blow can be steered aside", ends[1].x - ends[0].x > 0.25, str(ends))
	var sim: RefCounted = _alone()
	_run(sim, 5, Vector2.UP)
	sim.press("dodge")
	_run(sim, 1, Vector2.UP)
	_run(sim, 15, Vector2.RIGHT)
	_check("a dodge bends", sim.hero.state == "dodge" and sim.hero.dir.x > 0.5 and sim.hero.dir.y < -0.2, str(sim.hero.dir))
	sim.release()
	return verdict()


func check_camera_comes_round():
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var main: Control = MainScene.instantiate()
	root.add_child(main)
	main.new_game()
	main.start_battle("willow_ford", "lian")
	var screen: Control = main.screens.current
	var before: float = screen.view.yaw
	Input.action_press("move_right")
	for step in 60:
		screen._steer(1.0 / 60.0)
	_check("running right, the camera turns right", screen.view.yaw < before - 0.4, str(screen.view.yaw - before))
	screen._unlooked = 0.0
	screen._swing = 0.0
	before = screen.view.yaw
	for step in 30:
		screen._steer(1.0 / 60.0)
	_check("but not just after the player turned it", screen.view.yaw == before, str(screen.view.yaw - before))
	Input.action_release("move_right")
	main.queue_free()
	return verdict()
