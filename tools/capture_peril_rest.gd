extends "res://tools/capture_peril.gd"
## A junior who was hurt, at rest: what she says to whoever comes by, and back
## beside her mentor.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_peril_rest.gd -TimeoutSeconds 55


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Peril_.Run.new_game(21)
	run.battles = 9
	run.Juniors.join(run, "xiaoyu", "lian")
	run.captured.append("willow_ford")
	main.run = run
	main.start_battle("willow_ford", "lian")
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	var she: Trooper = sim.novices[0]
	await seconds(0.4)
	Peril_.strike(sim, she, 0.24)
	await _still(screen, 3.0)
	screen.hud.hush()
	sim.hero.pos = she.pos + Vector2(2.5, 1.5)
	she.quiet = 0.0
	screen.hud._banner_left = 0.0
	await _still(screen, 1.5)
	await shot("peril_rest")
	she.hp = she.full * (float(sim.rules.peril.again) - 0.01)
	sim.hero.pos = sim.keep_clear(she.pos + Vector2(0, -12), 0.6)
	await _still(screen, 2.2)
	await shot("peril_returns")
