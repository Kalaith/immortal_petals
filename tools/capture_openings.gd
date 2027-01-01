extends "res://addons/hatchery/testing/capture_runner.gd"
## Each disciple's finishing blow on Gate Captain Rong: the guard broken and the
## button offered, the blow falling, the captain thrown. Then her strike out of
## a dodge.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_openings.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	for id: String in ["lian", "hong", "su"]:
		main.run = Sects.sect_for("crimson_gate", 21)
		main.run.battles = 5
		main.start_battle("crimson_gate", id)
		var screen: Node = main.screens.current
		screen.set_physics_process(false)
		var sim: RefCounted = screen.sim
		var foe: RefCounted = sim.fighters.filter(func(one: RefCounted) -> bool: return one.id == "gate_guard")[0]
		foe.awake = true
		_stand(screen, foe.pos + Vector2(0, 3.6))
		for step in 90:
			sim.tick()
		foe.enter("stunned")
		sim.hero.pos = foe.pos + Vector2(0, 3.6)
		sim.hero.dir = Vector2(0, -1)
		screen.view.yaw = 0.5
		screen.hud._lines.clear()
		screen.hud._banner_left = 0.0
		await frames(12)
		if id == "lian":
			await shot("finish_offered")
		sim.press("heavy")
		await _play(screen, 27 if id != "hong" else 33)
		await shot("finish_%s" % id)
		await _play(screen, 14)
		if id == "lian":
			await shot("finish_thrown")
		await _play(screen, 60)
		sim.press("dodge")
		await _play(screen, 10)
		sim.press("light")
		await _play(screen, 15)
		await shot("dash_%s" % id)


func _stand(screen: Node, at: Vector2) -> void:
	screen.sim.hero.pos = at
	screen.sim.hero.prev = at
	screen.view._focus = Vector3(at.x, 1.5, at.y)


## Ticks at the pace of the picture, so the camera and the effects keep up.
func _play(screen: Node, ticks: int) -> void:
	for step in ticks:
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			screen._react(event)
		await frames(1)
