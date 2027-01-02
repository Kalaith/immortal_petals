extends "res://addons/hatchery/testing/capture_runner.gd"
## A junior in danger, in the field: badly hurt and falling back.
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
