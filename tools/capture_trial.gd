extends "res://addons/hatchery/testing/capture_runner.gd"
## The tribulation: the road to it on the map table, the storm, the heart and
## a shade. Run: .\tools\Capture.ps1 -Tour res://tools/capture_trial.gd
const Trial = preload("res://tools/checks/checks_trial.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")
const Tribulation = preload("res://scripts/rules/battle/tribulation.gd")

var screen: Node


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Trial.ready_sect()
	main.run.seen = ["intro", "ending"]
	main.show_sect()
	await seconds(0.5)
	main.screens.current.open(MapPanel.new(main))
	await seconds(0.6)
	await shot("trial_map")
	main.start_battle("heaven_step", "lian")
	screen = main.screens.current
	screen.set_physics_process(false)
	await seconds(0.3)
	_play_on(200)
	Tribulation.sweep(screen.sim, Vector2(0.6, 0.8))
	_play_on(92)
	await seconds(0.06)
	await shot("trial_storm")
	# On until a row of them lands.
	var landed: int = 0
	while landed < 4:
		screen.sim.tick()
		landed = 0
		for event: Dictionary in screen.sim.take_events():
			landed += 1 if event.kind == "bolt" else 0
			screen._react(event)
	screen.hud._banner_left = 0.0
	await seconds(0.02)
	await shot("trial_bolts")
	_until("ford_captain", 70)
	await seconds(0.4)
	await shot("trial_shade")
	screen.sim._wound_officer(screen.sim.trial.shade, 99999.0)
	_until("heart", 50)
	screen.hud._banner_left = 0.0
	await seconds(1.0)
	await shot("trial_heart")


func _play_on(ticks: int) -> void:
	for step in ticks:
		screen.sim.hero.hp = screen.sim.hero.max_hp
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			if step > ticks - 12 or event.kind not in ["bolt", "hurt"]:
				screen._react(event)


func _until(kind: String, more: int) -> void:
	while str(screen.sim.trial.kind) != kind:
		_play_on(1)
	_play_on(more)
