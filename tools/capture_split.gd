extends "res://addons/hatchery/testing/capture_runner.gd"
## A land split between companies: the choice at the map table and a moment with
## everyone on her own road, on the field and on the map of the whole land.
## With --why, the map's word for lands where everybody goes together instead.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_split.gd -GameArgs '--land=crimson_gate' -TimeoutSeconds 55
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const Roads = preload("res://tools/split_roads.gd")
const Bot = preload("res://tools/battle_bot.gd")


func tour() -> void:
	var land: String = LaunchArgs.value("land", "crimson_gate")
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Roads.sect(land, 21)
	run.party.assign(["hong", "su"])
	run.first_time("intro")
	run.battles = 9
	main.run = run
	main.show_sect()
	await seconds(0.5)
	var sect: Node = main.screens.current
	sect.use_place("map")
	sect.panel.leader = "lian"
	if LaunchArgs.has("why"):
		for place: String in ["willow_ford", "salt_flats", land]:
			if place == land:
				run.captured.erase(land)
			sect.panel.land = place
			sect.panel._tell()
			await seconds(0.3)
			await shot("split_why_" + place)
		return
	sect.panel.land = land
	sect.panel.companies = 3
	sect.panel._tell()
	await seconds(0.4)
	await shot("split_map_" + land)
	main.start_battle(land, "lian", [], 3)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	await seconds(0.4)
	screen.hud.hush()
	screen.autopilot = Bot.new(3)
	while sim.clock < 26.0 and sim.outcome.is_empty():
		screen.skip(0.5)
		await process_frame
	await seconds(0.4)
	await shot("split_field_" + land)
	screen.hud.open_map(true)
	await seconds(0.3)
	await shot("split_land_" + land)
