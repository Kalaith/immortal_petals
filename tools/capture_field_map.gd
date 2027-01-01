extends "res://addons/hatchery/testing/capture_runner.gd"
## Both maps of a battle, and the sheet on the map table.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_field_map.gd [-GameArgs '--land=crimson_gate']
const Sects = preload("res://tools/checks/checks_battle.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Checks = preload("res://tools/checks/checks_posts.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	var land: String = LaunchArgs.value("land", "test")
	var title: String = land
	if land == "test":
		Grounds.stand_in()
		land = "willow_ford"
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.show_sect()
	await seconds(0.4)
	var panel: Control = MapPanel.new(main)
	panel.land = land
	main.screens.current.open(panel)
	await seconds(0.4)
	await shot("map_table_%s" % title)
	main.start_battle(land, main.run.roster.keys()[0])
	await seconds(3.5)
	var screen: Node = main.screens.current
	if title == "test":
		screen.hud.open_map(true)
		await seconds(0.2)
		await shot("field_map_shut")
		screen.hud.open_map(false)
		Checks._fell(screen.sim, Checks._find(screen.sim, "toll"))
		screen.sim.camps[1].awake = true
		screen.sim.hero.pos = Vector2(-20, -24)
		await seconds(3.4)
	await shot("field_map_corner_%s" % title)
	screen.hud.open_map(true)
	await seconds(0.2)
	await shot("field_map_%s" % title)
