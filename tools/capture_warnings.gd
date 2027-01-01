extends "res://addons/hatchery/testing/capture_runner.gd"
## The marks that tell of a blow: the Sovereign's double slam winding up and
## between its two hits, then Oracle Bai and an archer striking from behind her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_warnings.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

var _sim: RefCounted


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.start_battle("crimson_gate", "lian")
	var screen: Node = main.screens.current
	await seconds(3.2)
	screen.set_physics_process(false)
	_sim = screen.sim
	_sim.hero.hp = 99999.0
	var lord: RefCounted = _sim.commander
	_stand(screen, lord.pos + Vector2(0, 7.5), 0.0)
	_start(lord, 3)
	_fight_on(1.0)
	await frames(4)
	await shot("warning_sovereign_windup")
	_fight_on(0.62)
	await frames(4)
	await shot("warning_sovereign_between")
	lord.enter("free")
	lord.rest = 99.0
	var oracle: RefCounted = _sim.fighters.filter(func(one: RefCounted) -> bool: return one.id == "gate_twin")[0]
	_stand(screen, oracle.pos + Vector2(0, -12.0), 0.0)
	_start(oracle, 0)
	for one: Trooper in _sim.troops:
		if one.kind == Trooper.ARCHER and one.camp == oracle.camp:
			one.pos = _sim.hero.pos + Vector2(13, 6)
			one.target = _sim.hero
			one.state = Trooper.WINDUP
			one.time = 0.0
			break
	_fight_on(0.55)
	await frames(4)
	await shot("warning_from_behind")


func _stand(screen: Node, at: Vector2, yaw: float) -> void:
	_sim.hero.pos = at
	_sim.hero.prev = at
	screen.view.yaw = yaw
	screen.view._focus = Vector3(at.x, 1.5, at.y)


func _start(one: RefCounted, move: int) -> void:
	one.awake = true
	one.move = one.info.moves[move]
	one.enter("windup")


func _fight_on(time: float) -> void:
	for step in int(time * 60.0):
		_sim.tick()
	_sim.take_events()
