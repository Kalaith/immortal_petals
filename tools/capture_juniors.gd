extends "res://addons/hatchery/testing/capture_runner.gd"
## A junior disciple: the word of her on the map, the camp that held her, the
## news at home, and the yard without her and with her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_juniors.gd -TimeoutSeconds 55
const Juniors_ = preload("res://tools/checks/checks_juniors.gd")
const Run = preload("res://scripts/rules/run.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	main.run = run
	await _yard(main, "junior_yard_before")
	main.screens.current.use_place("map")
	await seconds(0.4)
	await shot("junior_map")
	main.start_battle("willow_ford", "lian")
	var screen: Node = main.screens.current
	await seconds(0.4)
	screen.sim.Camps.take(screen.sim, 2)
	await seconds(0.7)
	await shot("junior_freed")
	screen.sim.outcome = "won"
	var result: Dictionary = screen.sim.result()
	result.merge({"kos": 212, "seconds": 171.0, "best_streak": 48, "officers": 3}, true)
	main.battle_over(result)
	await seconds(0.6)
	await shot("junior_gains")
	await _yard(main, "junior_yard")
	var sect: Node = main.screens.current
	sect.talk_to("xiaoyu")
	await seconds(1.2)
	await shot("junior_talk")
	# A bigger sect: several of them, two mentors, and one who breaks through.
	Juniors_.stand_in(2)
	for id: String in ["hong", "su", "yulan"]:
		run.join(id)
	run.captured.append("mist_vale")
	run.roster.lian.merge({"realm": 2, "stage": 0}, true)
	run.juniors.xiaoyu.merge({"grade": 0, "served": 3}, true)
	run.Juniors.join(run, "junior_0", "hong")
	run.Juniors.join(run, "junior_1", "lian")
	run.juniors.junior_0.served = 2
	main.show_sect()
	sect = main.screens.current
	sect.use_place("yard")
	await seconds(0.5)
	await shot("junior_yard_page")
	sect.panel.to_juniors.emit()
	await seconds(0.5)
	await shot("junior_assignment")
	sect.use_place("map")
	sect.panel.land = "mist_vale"
	sect.panel._tell()
	await seconds(0.3)
	await shot("junior_map_party")
	main.start_battle("mist_vale", "lian")
	screen = main.screens.current
	screen.sim.outcome = "won"
	result = screen.sim.result()
	result.merge({"kos": 180, "seconds": 190.0, "best_streak": 40, "officers": 3}, true)
	main.battle_over(result)
	await seconds(0.6)
	await shot("junior_growth")


func _yard(main: Node, name_of: String) -> void:
	main.show_sect()
	var view: Node = main.screens.current.view
	view.master_at = Vector2(-8.4, 2.4)
	view.master_dir = Vector2(-1, 0)
	view.yaw = 1.2
	await seconds(1.2)
	await shot(name_of)
