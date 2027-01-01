extends "res://addons/hatchery/testing/capture_runner.gd"
## The wall of shields before the Herb Terrace, from fifteen metres and up
## close, and the drums of War Drum Court with those who march to them.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_ranks.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	for view: Array in [["mist_vale", 0, Trooper.SHIELD, 12.0, 30, "ranks_shields_far"], ["mist_vale", 0, Trooper.SHIELD, 3.0, 150, "ranks_shields"], ["crimson_gate", 2, Trooper.DRUMMER, 4.5, 200, "ranks_drums"]]:
		main.run = Sects.sect_for(view[0], 21)
		main.run.battles = 5
		main.start_battle(view[0], "lian")
		var screen: Node = main.screens.current
		screen.set_physics_process(false)
		var sim: RefCounted = screen.sim
		var one: Trooper = sim.troops.filter(func(soldier: Trooper) -> bool: return soldier.kind == view[2] and soldier.camp == view[1])[0]
		sim.hero.pos = one.pos + Vector2(0, view[3])
		sim.hero.prev = sim.hero.pos
		sim.hero.max_hp = 9999.0
		sim.hero.hp = 9999.0
		screen.view._focus = Vector3(sim.hero.pos.x, 1.5, sim.hero.pos.y)
		screen.view.yaw = 0.0
		for step in view[4]:
			sim.tick()
		sim.take_events()
		screen.hud._banner_left = 0.0
		screen.hud._lines.clear()
		await seconds(0.5)
		await shot(view[5])
