extends "res://addons/hatchery/testing/capture_runner.gd"
## What waits at the ends of blind roads, before and as it is taken.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_finds.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")


func tour() -> void:
	Grounds.stand_in()
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	main.start_battle("willow_ford", "lian")
	await seconds(3.6)
	var screen: Node = main.screens.current
	screen.sim.troops.clear()
	for index in screen.sim.finds.size():
		var find: Dictionary = screen.sim.finds[index]
		var off: Vector2 = [Vector2(4, -1), Vector2(-4, -1.5), Vector2(2.5, 4), Vector2(0.5, 5)][index]
		screen.sim.hero.pos = find.pos + off
		screen.view.yaw = atan2(off.x, off.y)
		screen.view.distance = 5.5
		await seconds(0.7)
		if find.kind == "traveller":
			screen.sim.hero.pos = find.pos + off * 0.45
			await seconds(0.9)
		await shot("find_%s" % find.kind)
