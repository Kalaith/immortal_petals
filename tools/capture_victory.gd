extends "res://addons/hatchery/testing/capture_runner.gd"
## The dance after a won battle, with all three disciples on the field: the
## commander falls at once, and the dance is caught at moments through it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_victory.gd
const Sects = preload("res://tools/checks/checks_battle.gd")
const MOMENTS: Array = [0.5, 1.4, 1.9, 2.5, 3.3, 4.1, 5.2, 6.1]


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate", 21)
	main.start_battle("crimson_gate", "lian")
	await frames(20)
	var screen: Node = main.screens.current
	screen.skip(1.0)
	screen.sim._finish("won")
	var shown: int = 0
	while shown < MOMENTS.size() and is_instance_valid(screen):
		await process_frame
		if screen.view.ending >= MOMENTS[shown]:
			shown += 1
			await shot("victory_dance_%d" % shown)
	if shown < MOMENTS.size() or screen.view.dancers.size() != 3:
		push_error("The dance was cut short, or someone sat it out")
		failed = true
