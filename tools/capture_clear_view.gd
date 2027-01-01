extends "res://addons/hatchery/testing/capture_runner.gd"
## She stays in sight: behind the commander's hall, a tent and the trees at a
## corner of the land, and through the crowd with the camera at its lowest.
## Each place is taken half a second after she comes to it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_clear_view.gd -GameArgs '--land=willow_ford'
const Sects = preload("res://tools/checks/checks_battle.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")

var _screen: Node


func tour() -> void:
	var land: String = LaunchArgs.value("land", "willow_ford")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.start_battle(land, "lian")
	await frames(10)
	_screen = main.screens.current
	_screen.set_physics_process(false)
	var sim: RefCounted = _screen.sim
	var seat: Dictionary = sim.camps[-1]
	var back: Vector2 = seat.pos + Vector2(0, -float(seat.radius) - 6.5)
	await _look("%s_hall" % land, back + Vector2(1.0, -4.6), 0.0)
	await _look("%s_tent" % land, seat.pos + Vector2(float(seat.radius) + 3.0, -float(seat.radius) * 0.35 - 2.8), 0.0)
	await _look("%s_corner" % land, Vector2(-sim.half.x, sim.half.y) + Vector2(1, -1), -PI * 0.25)
	await _look("%s_edge" % land, Vector2(sim.half.x - 0.7, 0), PI * 0.5)
	# The ring, closed about her, from the ground.
	var mill: Array = sim.camps.filter(func(one: Dictionary) -> bool: return one.ring)
	if not mill.is_empty():
		sim.hero.pos = mill[0].pos
		sim.hero.hp = 99999.0
		for step in 420:
			sim.tick()
		sim.take_events()
		# The captain beyond her, or he would stand where the soldiers do.
		var apart: Vector2 = mill[0].captain.pos - sim.hero.pos if mill[0].captain != null else Vector2.UP
		await _look("%s_low" % land, sim.hero.pos, atan2(-apart.x, -apart.y), 0.25)


func _look(name: String, at: Vector2, yaw: float, pitch: float = -0.3) -> void:
	_screen.sim.hero.pos = at
	_screen.sim.hero.prev = at
	_screen.view.yaw = yaw
	_screen.view.pitch = pitch
	_screen.view._focus = Vector3(at.x, 1.5, at.y)
	await seconds(0.5)
	await shot("clear_view_%s" % name)
