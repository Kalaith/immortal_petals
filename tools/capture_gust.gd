extends "res://addons/hatchery/testing/capture_runner.gd"
## The wind on Cloud Stair: still, coming, blowing, and the stair from above.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_gust.gd
const Sects = preload("res://tools/checks/checks_battle.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("cloud_stair", 21)
	main.start_battle("cloud_stair", "su")
	await seconds(1.2)
	await shot("gust_start")
	var sim: RefCounted = main.screens.current.sim
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.hero.pos = Vector2(-2, 82)
	sim.air.clock = float(sim.rules.gusts.every) - 0.02
	await seconds(1.5)
	await shot("gust_coming")
	await seconds(0.9)
	await shot("gust_blowing")
	sim.hero.pos = Vector2(-52, 16)
	sim.air.clock = 0.0
	await seconds(1.0)
	await shot("gust_bridge")
	sim.hero.pos = sim.commander.pos + Vector2(1, 9)
	await seconds(1.0)
	await shot("gust_top")
	var high := Camera3D.new()
	high.far = 400.0
	main.add_child(high)
	high.position = Vector3(30, 95, 135)
	high.look_at(Vector3(0, 0, 0))
	high.current = true
	await seconds(0.3)
	await shot("gust_above")
