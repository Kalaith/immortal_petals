extends "res://addons/hatchery/testing/capture_runner.gd"
## A junior in danger, in the field: badly hurt and falling back, down with the
## time running out, far from her and beside her, helped up, and not reached.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_peril.gd -TimeoutSeconds 55
const Peril_ = preload("res://tools/checks/checks_peril.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Bot = preload("res://tools/battle_bot.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Peril_.Run.new_game(21)
	run.join("hong")
	run.battles = 9
	run.Juniors.join(run, "xiaoyu", "lian")
	run.Juniors.join(run, "ping", "hong")
	run.captured.append("willow_ford")
	main.run = run
	main.start_battle("willow_ford", "lian")
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	var she: Trooper = sim.novices[0]
	await seconds(0.4)
	var bot := Bot.new(3)
	await _until(screen, bot, func() -> bool: return she.state == Trooper.WINDUP and she.pos.distance_to(sim.hero.pos) < 4.0)
	Peril_.strike(sim, she, 0.24)
	screen.hud.hush()
	await _until(screen, bot, func() -> bool: return she.plight == "away" and she.since > 0.7)
	await shot("peril_away")
	# Struck down on the way, with the leader some way off.
	for more in 9:
		sim.Camps.Crowd.wound(sim, she, 9999.0, Vector2(1, 0), 0.0, null)
	screen.hud.hush()
	sim.hero.pos = she.pos + Vector2(-5, 9)
	await _still(screen, 0.9)
	await shot("peril_down")
	sim.hero.pos = she.pos + Vector2(30, 6)
	await _still(screen, 4.5)
	await shot("peril_far")
	sim.hero.pos = she.pos + Vector2(1.5, 1.5)
	await _still(screen, 0.8)
	await shot("peril_helped")
	await _still(screen, 1.0)
	await shot("peril_rescued")


## Lets time pass with nobody near who could strike.
func _still(screen: Node, seconds_on: float) -> void:
	var sim: RefCounted = screen.sim
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.team == 0 or one.pos.distance_to(sim.hero.pos) > 25.0)
	for step in int(seconds_on * 60.0):
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind.begins_with("junior_"):
				screen._react(event)
		if step % 3 == 0:
			await process_frame


## Plays on without drawing all of it.
func _until(screen: Node, bot: RefCounted, there: Callable) -> void:
	for step in 60 * 60:
		if there.call():
			break
		bot.act(screen.sim)
		screen.sim.hero.hp = screen.sim.hero.max_hp
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			if event.kind != "captured":
				screen._react(event)
		if step % 10 == 0:
			await process_frame
	await process_frame
