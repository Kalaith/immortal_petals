extends "res://addons/hatchery/testing/capture_runner.gd"
## A junior won by a fair duel: what the field says before it, the bow, the camp
## laying down its arms, and the news at home.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_honour.gd -TimeoutSeconds 55
const Companies_ = preload("res://tools/checks/checks_companies.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Companies_.sect(["hong", "su"])
	run.captured.append("lotus_marsh")
	run.first_time("intro")
	run.battles = 9
	for id: String in run.roster:
		run.roster[id].merge({"realm": 2, "stage": 1}, true)
	main.run = run
	main.start_battle("lotus_marsh", "lian")
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	var barn: int = sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == "barn")
	var captain: RefCounted = sim.camps[barn].captain
	await seconds(0.3)
	sim.camps[barn].awake = true
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.hero.pos = captain.pos + Vector2(0, 7)
	sim.hero.dir = Vector2(0, -1)
	screen.hud.hush()
	sim.tick()
	captain.awake = true
	captain.rest = 9.0
	screen._react({"kind": "challenge", "who": captain})
	while not screen.hud._lines.is_empty() and screen.hud._lines[0][0] != "Wei Sang":
		screen.hud._lines.pop_front()
	await seconds(0.5)
	await shot("honour_cue")
	sim.hero.enter("free")
	captain.enter("free")
	Challenge.bow(sim)
	await seconds(1.4)
	await shot("honour_duel")
	sim._wound_officer(captain, 999999.0)
	await seconds(0.3)
	while not screen.hud._lines.is_empty() and screen.hud._lines[0][0] != "Wei Sang":
		screen.hud._lines.pop_front()
	await seconds(0.3)
	await shot("honour_won")
	sim.outcome = "won"
	var result: Dictionary = sim.result()
	result.merge({"kos": 290, "seconds": 201.0, "best_streak": 61, "officers": 3}, true)
	main.battle_over(result)
	await seconds(0.6)
	await shot("honour_gains")
