extends "res://addons/hatchery/testing/capture_runner.gd"
## Jiang Yulan: her thunder leaping through a chilled crowd, and the pages of
## the sect that must hold four disciples.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_yulan.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Sects.sect_for("crimson_gate", 21)
	run.join("yulan")
	run.roster.yulan.merge({"realm": 1, "dao": "answering_thunder", "temper": 1}, true)
	for place: String in ["alchemy", "forge", "lodge"]:
		run.buildings[place] = 1
	run.first_time("intro")
	main.run = run
	main.show_sect()
	await seconds(1.0)
	var sect: Node = main.screens.current
	sect.shut()
	for place: String in ["meditation", "forge", "map"]:
		sect.use_place(place)
		await seconds(0.6)
		if place == "meditation":
			sect.panel.who = "yulan"
			sect.panel.refresh()
			await seconds(0.3)
		await shot("yulan_" + place)
		sect.shut()
	main.start_battle("crimson_gate", "yulan")
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	var at: Vector2 = sim.camps[0].pos + Vector2(0, 2)
	for one: RefCounted in sim.fighters:
		if one.team == 0:
			one.pos = at + Vector2({"yulan": 0.0, "lian": -2.5, "hong": 3.0, "su": -6.0}[one.id], 2.0 if one.id != "yulan" else 0.0)
			one.prev = one.pos
	screen.view._focus = Vector3(at.x, 1.5, at.y)
	screen.view.pitch = -0.5
	screen.hud._banner_left = 0.0
	screen.hud._lines.clear()
	await _play(screen, 120)
	await shot("yulan_battle")
	var hero: RefCounted = sim.hero
	hero.dir = Vector2(0, -1)
	var lian: RefCounted = sim.fighters.filter(func(one: RefCounted) -> bool: return one.id == "lian")[0]
	var blow: Dictionary = {"shape": "circle", "radius": 5.0, "ahead": 4.0, "dmg": 0.05, "push": 0.0, "element": true}
	lian.pos = hero.pos
	lian.dir = hero.dir
	sim._strike(lian, blow, 1.0)
	await _play(screen, 10)
	hero.enter("free")
	hero.spirit = 50.0
	sim.press("art")
	for step in 60:
		await _play(screen, 1)
		if hero.state == "attack" and hero.time > 0.5:
			break
	await shot("yulan_leap")


func _play(screen: Node, ticks: int) -> void:
	for step in ticks:
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			screen._react(event)
		await frames(1)
