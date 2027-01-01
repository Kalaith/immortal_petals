extends "res://addons/hatchery/testing/capture_runner.gd"
## The test land of checks_ground.gd as it is seen: from the road, at a bend, by
## the river, at a fork and from above.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_lie.gd [-GameArgs '--shut=thicket','--theme=bamboo']
const Sects = preload("res://tools/checks/checks_battle.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	Grounds.stand_in(LaunchArgs.value("shut", "cliff"), LaunchArgs.value("theme", "willow"))
	var land: Dictionary = Catalog.territory("willow_ford")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	var began: int = Time.get_ticks_usec()
	main.start_battle("willow_ford", "lian")
	print("built in %d ms" % ((Time.get_ticks_usec() - began) / 1000))
	await frames(10)
	var screen: Node = main.screens.current
	screen.hud.visible = false
	screen.set_physics_process(false)
	for row: Array in [["road", Vector2(0, 62), 0.0], ["bend", Vector2(-16, 43), 1.2], ["river", Vector2(36, 18), 0.0], ["fork", Vector2(-20, -28), 0.9], ["edge", Vector2(5.5, 66), -1.57]]:
		screen.sim.hero.pos = row[1]
		screen.sim.hero.prev = row[1]
		screen.view.yaw = row[2]
		await seconds(0.6)
		await shot("lie_%s_%s" % [land.shut, row[0]])
	screen.view.set_process(false)
	screen.set_process(false)
	var eye := Camera3D.new()
	eye.far = 400.0
	screen.view.add_child(eye)
	eye.look_at_from_position(Vector3(0, 105, 128), Vector3(0, 0, 14))
	eye.current = true
	await frames(4)
	await shot("lie_%s_above" % land.shut)
	quit()
