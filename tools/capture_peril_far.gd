extends "res://tools/capture_peril.gd"
## A junior down in a company the player does not lead: the warning that says
## where, her line in the list of companies, and the change that leads to her.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_peril_far.gd -TimeoutSeconds 55
const Calls = preload("res://scripts/rules/battle/calls.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Peril_.Run.new_game(21)
	for id: String in ["hong", "su"]:
		run.join(id)
	run.battles = 9
	run.Juniors.join(run, "xiaoyu", "lian")
	run.Juniors.join(run, "ping", "hong")
	run.Juniors.join(run, "zhen", "su")
	run.captured.append_array(["willow_ford", "mist_vale"])
	main.run = run
	main.start_battle("mist_vale", "lian", [], 3)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	var she: Trooper = sim.novices[2]
	await seconds(0.4)
	await _still(screen, 9.0)
	var began: Vector2 = she.mentor.pos
	await _still(screen, 3.0)
	screen.hud.hush()
	she.pos = began
	Peril_.Peril.fall(sim, she)
	await _still(screen, 1.0)
	await shot("peril_remote")
	sim.hero.enter("free")
	Calls.change_places(sim)
	await _still(screen, 5.0)
	await shot("peril_remote_led")
