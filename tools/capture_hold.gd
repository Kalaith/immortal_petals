extends "res://addons/hatchery/testing/capture_runner.gd"
## Foot of the Mountain: the road marked before the horn, the line with home
## behind it, a company coming down, and a captain who came over.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_hold.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("mountain_foot", 21)
	main.run.bowed = ["ford_captain"]
	main.run.add_work("garden")
	main.start_battle("mountain_foot", "lian")
	await seconds(2.5)
	var sim: RefCounted = main.screens.current.sim
	var view: Node = main.screens.current.view
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	await shot("hold_start")
	view.yaw += PI
	await seconds(0.8)
	await shot("hold_home")
	view.yaw -= PI
	sim.hero.pos = Vector2(-16, 43)
	view.yaw = 0.75
	Hold.set_down(sim)
	await seconds(1.5)
	await shot("hold_road")
	sim.front.left = 0.01
	await seconds(12.0)
	await shot("hold_company")
	sim.hero.pos = Vector2(0, 66)
	view.yaw = 0.0
	await seconds(6.0)
	await shot("hold_passed")
