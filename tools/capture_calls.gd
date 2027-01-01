extends "res://addons/hatchery/testing/capture_runner.gd"
## Lian calls Hong in the thick of a crowd, they change places, and each pair of
## elements meets on the soldiers about her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_calls.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.start_battle("crimson_gate", "lian")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	var at: Vector2 = sim.camps[0].pos + Vector2(0, 2)
	for one: RefCounted in sim.fighters:
		if one.team == 0:
			one.pos = at + Vector2({"lian": 0.0, "hong": 3.0, "su": -6.0}[one.id], 2.0 if one.id != "lian" else 0.0)
			one.prev = one.pos
	screen.view._focus = Vector3(at.x, 1.5, at.y)
	screen.hud._banner_left = 0.0
	screen.hud._lines.clear()
	sim.hero.hp = 400.0
	await _play(screen, 150)
	sim.hero.dir = Vector2(0, -1)
	Calls.call_sister(sim)
	for step in 60:
		await _play(screen, 1)
		if Calls.sisters(sim).any(func(one: RefCounted) -> bool: return one.move_kind == "art" and one.state == "attack" and one.time > 0.38):
			break
	await shot("call_hong")
	await _play(screen, 60)
	sim.hero.enter("free")
	await shot("change_before")
	Calls.change_places(sim)
	await _play(screen, 20)
	await shot("change_after")
	for pair: Array in [["lian", "hong", "steam"], ["hong", "su", "spread"], ["lian", "su", "shatter"]]:
		var ours: Dictionary = {}
		for one: RefCounted in sim.fighters:
			if one.team == 0:
				ours[one.disciple] = one
		screen.view.pitch = -0.5
		for who: String in [pair[0], pair[1]]:
			var one: RefCounted = ours[who]
			one.pos = sim.hero.pos + Vector2(0, -0.5) if one != sim.hero else one.pos
			one.dir = Vector2(0, -1)
			sim._strike(one, {"shape": "circle", "radius": 4.5, "ahead": 4.0, "dmg": 0.1, "push": 0.0, "element": true}, 1.0)
			await _play(screen, 9)
		await shot("reaction_%s" % pair[2])
		await _play(screen, 70)


func _play(screen: Node, ticks: int) -> void:
	for step in ticks:
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			screen._react(event)
		await frames(1)
