extends "res://addons/hatchery/testing/capture_runner.gd"
## What becomes of juniors who were in danger, at home: the news after the battle,
## their page, the map table, and the yard.
## With --lost, one of them has died, and the annals lie open at her page.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_junior_fates.gd -TimeoutSeconds 55
const Peril_ = preload("res://tools/checks/checks_peril.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Peril_.Run.new_game(21)
	run.join("hong")
	run.first_time("intro")
	run.battles = 9
	run.captured.assign(["willow_ford", "mist_vale"])
	run.Juniors.join(run, "xiaoyu", "lian")
	run.Juniors.join(run, "zhen", "lian")
	run.Juniors.join(run, "ping", "hong")
	main.run = run
	var result: Dictionary = Peril_.fared(run, {"xiaoyu": "helped", "ping": "back"} if not OS.get_cmdline_user_args().has("--lost") else {"xiaoyu": "lost", "ping": "back"})
	result.merge({"kos": 212, "seconds": 171.0, "best_streak": 48, "officers": 3}, true)
	main.battle_over(result)
	await seconds(0.6)
	var lost: bool = not run.fallen.is_empty()
	await shot("fates_lost" if lost else "fates_gains")
	var sect: Node = main.screens.current
	sect.shut()
	sect.use_place("yard")
	sect.panel.to_juniors.emit()
	await seconds(0.5)
	await shot("fates_page")
	sect.use_place("map")
	sect.panel.land = "mist_vale"
	sect.panel._tell()
	await seconds(0.4)
	await shot("fates_map")
	if lost:
		sect.panel.to_annals.emit()
		for page in 5:
			sect.panel.turn(1)
		await seconds(0.4)
		await shot("fates_annals")
