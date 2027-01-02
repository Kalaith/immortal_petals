extends "res://addons/hatchery/testing/capture_runner.gd"
## An expedition split between companies: the choice at the map table, three on the
## field with their marks, the whole land, a camp another has taken, and before
## and after changing over to her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_companies.gd -TimeoutSeconds 55
const Companies_ = preload("res://tools/checks/checks_companies.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Companies_.sect(["hong", "su"])
	run.first_time("intro")
	run.battles = 9
	run.Juniors.join(run, "xiaoyu", "hong")
	main.run = run
	main.show_sect()
	await seconds(0.5)
	var sect: Node = main.screens.current
	sect.use_place("map")
	sect.panel.land = "mist_vale"
	sect.panel.companies = 3
	sect.panel._tell()
	await seconds(0.4)
	await shot("companies_map")
	main.start_battle("mist_vale", "lian", [], 3)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	await seconds(0.6)
	screen.hud.hush()
	await shot("companies_start")
	screen.autopilot = Bot.new(3)
	var by: RefCounted = null
	while sim.clock < 24.0:
		screen.skip(0.5)
		await process_frame
	await seconds(0.4)
	await shot("companies_apart")
	screen.hud.open_map(true)
	await seconds(0.3)
	await shot("companies_land")
	screen.hud.open_map(false)
	while by == null and sim.outcome.is_empty() and sim.clock < 120.0:
		screen.autopilot.act(sim)
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			screen._react(event)
			if event.kind == "captured" and event.by != sim.hero:
				by = event.by
		if sim.ticks % 30 == 0:
			await process_frame
	await seconds(0.5)
	await shot("companies_taken")
	screen.autopilot = null
	sim.hero.enter("free")
	while sim.hero != by:
		sim.hero.enter("free")
		Calls.change_places(sim)
	await seconds(0.8)
	await shot("companies_changed")
