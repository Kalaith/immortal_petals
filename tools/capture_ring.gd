extends "res://addons/hatchery/testing/capture_runner.gd"
## The encirclement, seen as the player sees it: she walks into the court and
## the ring closes. Fails unless a hundred soldiers are in the picture with
## some on every side of her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_ring.gd -GameArgs '--land=willow_ford'
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	var land: String = LaunchArgs.value("land", "willow_ford")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.start_battle(land, "lian")
	await frames(10)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	var camp: Dictionary = sim.camps.filter(func(one: Dictionary) -> bool: return one.ring)[0]
	for one: RefCounted in sim.fighters:
		if one.team == 0:
			one.pos = camp.pos + Vector2(0, float(camp.radius) * 1.2 + 9.0) + (one.pos - sim.hero.pos) * 0.5
	await seconds(1.0)
	await shot("battle_%s_ring_waiting" % land)
	while not camp.sprung and sim.hero.pos.y > camp.pos.y:
		await stick(JOY_AXIS_LEFT_Y, -1.0, 0.2)
	await seconds(4.5)
	_count(screen, land)
	await shot("battle_%s_ring_closed" % land)
	screen.autopilot = Bot.new(3)
	await seconds(3.0)
	await shot("battle_%s_ring_fight" % land)
	var began: float = sim.clock
	while not camp.taken and int(camp.hold) > 0 and sim.outcome.is_empty() and sim.clock < began + 60.0:
		screen.skip(0.5)
		await frames(1)
	print("%s ring: broken %d s after she began to fight back, health %d, %s" % [land, sim.clock - began + 3.0, sim.hero.hp, sim.outcome])


func _count(screen: Node, land: String) -> void:
	var seen: int = 0
	var sides: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	var camera: Camera3D = screen.view.camera
	for one: RefCounted in screen.sim.troops:
		var at := Vector3(one.pos.x, 1.0, one.pos.y)
		if one.team == 1 and one.state != 4 and camera.is_position_in_frustum(at) and one.pos.distance_to(screen.sim.hero.pos) < 25.0:
			seen += 1
			sides[int(fposmod((one.pos - screen.sim.hero.pos).angle(), TAU) / TAU * 8.0) % 8] += 1
	print("%s ring: %d in the picture, by side %s, health %d" % [land, seen, sides, screen.sim.hero.hp])
	# Her sisters may have cut one gap in it by now, no more.
	if seen < 100 or sides.filter(func(side: int) -> bool: return side < 8).size() > 1:
		push_error("The ring does not surround her with a hundred in view")
		failed = true
