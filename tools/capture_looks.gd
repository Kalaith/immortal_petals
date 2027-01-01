extends "res://addons/hatchery/testing/capture_runner.gd"
## A theme with a crowd on it, on the test land: soldiers at 20 m, and the
## ground between places. `--land` shows a real land's look instead.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_looks.gd -GameArgs '--theme=night'
const Sects = preload("res://tools/checks/checks_battle.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const LOOKS: Dictionary = {
	"night": {"cloth": "3f9478", "trim": "ecd07a", "roof": "3c5a5c", "storeys": 2},
	"salt": {"cloth": "8c4630", "trim": "f0e4c8", "roof": "9c8458", "storeys": 1},
}


func tour() -> void:
	var theme: String = LaunchArgs.value("theme", "night")
	Grounds.stand_in(LaunchArgs.value("shut", "cliff"), theme)
	Catalog.territory("willow_ford").look = LOOKS.get(theme, Catalog.territory("willow_ford").look)
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	main.start_battle("willow_ford", "lian")
	await seconds(3.5)
	var screen: Node = main.screens.current
	await shot("look_%s_start" % theme)
	for row: Array in [["crowd", Vector2(-27, 38), 1.15], ["river", Vector2(36, 18), 0.0], ["fort", Vector2(20, -50), 0.45]]:
		screen.sim.hero.pos = row[1]
		screen.view.yaw = row[2]
		await seconds(0.9)
		await shot("look_%s_%s" % [theme, row[0]])
