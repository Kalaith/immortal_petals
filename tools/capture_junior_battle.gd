extends "res://addons/hatchery/testing/capture_runner.gd"
## Juniors in the field: one at the moment of a stroke beside her mentor, and one who
## has had enough and goes down on a knee.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_junior_battle.gd -TimeoutSeconds 55
const Juniors_ = preload("res://tools/checks/checks_juniors.gd")
const Run = preload("res://scripts/rules/run.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Bot = preload("res://tools/battle_bot.gd")


func tour() -> void:
	Juniors_.stand_in(2)
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.join("hong")
	run.Juniors.join(run, "xiaoyu", "lian")
	run.Juniors.join(run, "junior_0", "hong")
	main.run = run
	main.start_battle("willow_ford", "lian")
	var sim: RefCounted = main.screens.current.sim
	main.screens.current.hud.learned("move")
	await seconds(1.2)
	main.screens.current.hud.hush()
	await shot("junior_battle_start")
	var she: Trooper = sim.novices[0]
	var bot := Bot.new(3)
	for step in 6000:
		bot.act(sim)
		sim.tick()
		if step % 20 == 0:
			await process_frame
		if she.state == Trooper.WINDUP and she.time > 0.6 and she.pos.distance_to(sim.hero.pos) < 5.0:
			break
	while she.state == Trooper.WINDUP:
		await process_frame
	await process_frame
	await shot("junior_battle_strike")
	she.hp = 1.0
	sim.Camps.Crowd.wound(sim, she, 9999.0, Vector2(1, 0), 0.0, null)
	await seconds(0.8)
	await shot("junior_battle_down")
