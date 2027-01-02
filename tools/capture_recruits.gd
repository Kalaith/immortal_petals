extends "res://addons/hatchery/testing/capture_runner.gd"
## Juniors found by others than the player: the word of one on the map, the camp
## falling to a sister's company, and the news at home.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_recruits.gd -TimeoutSeconds 55
const Companies_ = preload("res://tools/checks/checks_companies.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Companies_.sect(["hong", "su"])
	run.first_time("intro")
	run.battles = 9
	main.run = run
	main.show_sect()
	await seconds(0.4)
	var sect: Node = main.screens.current
	sect.use_place("map")
	sect.panel.land = "mist_vale"
	sect.panel.companies = 2
	sect.panel._tell()
	await seconds(0.4)
	await shot("recruit_map")
	main.start_battle("mist_vale", "lian", [], 2)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	var archive: int = sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == "archive")
	while not sim.camps[archive].taken and sim.clock < 200.0:
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind == "captured":
				screen._react(event)
		if sim.ticks % 60 == 0:
			await process_frame
	await seconds(0.6)
	await shot("recruit_by_company")
	sim.outcome = "won"
	var result: Dictionary = sim.result()
	result.merge({"kos": 310, "seconds": 171.0, "best_streak": 48, "officers": 3}, true)
	main.battle_over(result)
	await seconds(0.6)
	await shot("recruit_gains")
	main.show_sect()
	await seconds(0.8)
	main.screens.current.talk_to("zhen")
	await seconds(1.2)
	await shot("recruit_talk")
