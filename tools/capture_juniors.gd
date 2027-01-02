extends "res://addons/hatchery/testing/capture_runner.gd"
## A junior disciple: the word of her on the map, the camp that held her, the
## news at home, and the yard without her and with her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_juniors.gd -TimeoutSeconds 55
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


func _yard(main: Node, name_of: String) -> void:
	main.show_sect()
	var view: Node = main.screens.current.view
	view.master_at = Vector2(-8.4, 2.4)
	view.master_dir = Vector2(-1, 0)
	view.yaw = 1.2
	await seconds(1.2)
	await shot(name_of)
