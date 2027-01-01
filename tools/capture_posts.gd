extends "res://addons/hatchery/testing/capture_runner.gd"
## An outpost and the gate it holds, before it falls and after.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_posts.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Checks = preload("res://tools/checks/checks_posts.gd")

var _screen: Node


func tour() -> void:
	Grounds.stand_in()
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	main.start_battle("willow_ford", "lian")
	await frames(10)
	_screen = main.screens.current
	_screen.set_physics_process(false)
	await seconds(4.5)
	await _look("post_standing", Vector2(-34, -24), -1.9)
	await _look("band_on_the_road", Vector2(-3, 49), 1.15)
	await _look("gate_shut", Vector2(11.5, -36.5), -0.62)
	var sim: RefCounted = _screen.sim
	Checks._fell(sim, Checks._find(sim, "toll"))
	_screen.set_physics_process(true)
	await seconds(1.9)
	_screen.set_physics_process(false)
	await shot("gate_open")
	await _look("post_taken", Vector2(-34, -24), -1.9)


func _look(name: String, at: Vector2, yaw: float) -> void:
	_screen.sim.hero.pos = at
	_screen.sim.hero.prev = at
	_screen.view.yaw = yaw
	await seconds(0.7)
	await shot(name)
