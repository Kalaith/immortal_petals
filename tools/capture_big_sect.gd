extends "res://addons/hatchery/testing/capture_runner.gd"
## A sect with six juniors: the yard, their page, three roads at once with all of
## them on the field, and one who breaks through.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_big_sect.gd -TimeoutSeconds 55
const Companies_ = preload("res://tools/checks/checks_companies.gd")
const Juniors_ = preload("res://tools/checks/checks_juniors.gd")
const Bot = preload("res://tools/battle_bot.gd")


func tour() -> void:
	Juniors_.stand_in(2)
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Companies_.sect(["hong", "su"])
	run.first_time("intro")
	run.battles = 9
	for id: String in run.roster:
		run.roster[id].merge({"realm": 2, "stage": 1}, true)
	var ids: Array = ["xiaoyu", "zhen", "ping", "sang", "junior_0", "junior_1"]
	for index in ids.size():
		run.Juniors.join(run, ids[index], ["lian", "hong", "su"][index % 3])
	run.juniors.xiaoyu.merge({"grade": 1, "served": 4}, true)
	run.juniors.zhen.merge({"grade": 0, "served": 2}, true)
	run.works.append("quarters")
	main.run = run
	main.show_sect()
	var view: Node = main.screens.current.view
	view.master_at = Vector2(-7.0, 1.4)
	view.master_dir = Vector2(-1, 0)
	view.yaw = 1.45
	await seconds(1.6)
	await shot("big_sect_yard")
	main.screens.current.use_place("yard")
	await seconds(0.3)
	main.screens.current.panel.to_juniors.emit()
	await seconds(0.5)
	await shot("big_sect_page")
	main.start_battle("mist_vale", "lian", [], 3)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	screen.autopilot = Bot.new(3)
	while sim.clock < 16.0:
		screen.skip(0.5)
		await process_frame
	screen.hud.hush()
	await seconds(0.8)
	await shot("big_sect_fronts")
	sim.outcome = "won"
	var result: Dictionary = sim.result()
	result.merge({"kos": 420, "seconds": 190.0, "best_streak": 66, "officers": 3}, true)
	main.battle_over(result)
	await seconds(0.6)
	await shot("big_sect_gains")
