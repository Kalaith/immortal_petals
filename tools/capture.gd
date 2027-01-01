extends "res://addons/hatchery/testing/capture_runner.gd"
## Screens tour, played with a gamepad: the title, the first talk, the map
## table, the pause menu and settings. Then a new
## game is taken to the battlefield and fought by hand. The sanctuary's other pages are in
## capture_sect.gd and the fights in capture_battle.gd. Saving is off for the
## run (main turns it off under a script).
## Run: .\tools\Capture.ps1


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	await seconds(1.0)
	await shot("title")
	# No save yet, so focus starts on New game: A presses it.
	await press_pad(JOY_BUTTON_A, 1, 4)
	await seconds(1.2)
	await shot("sect_talk")
	for line in 5:
		await press_pad(JOY_BUTTON_A, 1, 4)
	await seconds(1.0)
	await shot("sect_start")
	var sect: Node = main.screens.current
	sect.view.master_at = sect.view.PLACES.map[2]
	await seconds(0.6)
	await shot("sect_prompt")
	await press_pad(JOY_BUTTON_A, 1, 4)
	await seconds(0.3)
	if sect.panel == null:
		push_error("A did not open the map table")
		failed = true
	await shot("sect_map")
	await press_pad(JOY_BUTTON_B, 1, 4)
	if sect.panel != null or main.pause.is_open():
		push_error("B should close the page and nothing else")
		failed = true
	await press_pad(JOY_BUTTON_START, 1, 6)
	await shot("settings")
	await press_pad(JOY_BUTTON_START, 1, 4)
	if not main.pause.is_open():
		push_error("Settings in play should leave the pause menu up")
		failed = true
	await shot("pause")
	await press_pad(JOY_BUTTON_DPAD_DOWN, 1, 2)
	await press_pad(JOY_BUTTON_DPAD_DOWN, 1, 2)
	await press_pad(JOY_BUTTON_A, 1, 6)
	if main.run != null:
		push_error("Save and quit did not leave the sanctuary")
		failed = true
		return
	# A new game all the way to the battlefield, by pad alone.
	await seconds(0.3)
	await press_pad(JOY_BUTTON_A, 1, 4)
	await seconds(0.3)
	sect = main.screens.current
	while not sect._speaker.is_empty():
		await press_pad(JOY_BUTTON_A, 1, 3)
	sect.view.master_at = sect.view.PLACES.map[2] + Vector2(0, 2.4)
	var from: Vector2 = sect.view.master_at
	await stick(JOY_AXIS_LEFT_Y, -1.0, 0.5)
	if sect.view.master_at.y > from.y - 1.0:
		push_error("The stick did not walk the master up the courtyard")
		failed = true
	await press_pad(JOY_BUTTON_A, 1, 6)
	for step: JoyButton in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
		if sect.panel != null and _focus_words(main) != "Set out":
			await press_pad(step, 1, 3)
	if _focus_words(main) != "Set out":
		push_error("The pad could not reach Set out, it is on: " + _focus_words(main))
		failed = true
		return
	await press_pad(JOY_BUTTON_A, 1, 10)
	var battle: Node = main.screens.current
	var hero: RefCounted = battle.sim.hero
	var start: Vector2 = hero.pos
	var ahead: Vector2 = battle.view.to_field(Vector2(0, -1))
	await stick(JOY_AXIS_LEFT_Y, -1.0, 1.0)
	if (hero.pos - start).dot(ahead) < 3.0:
		push_error("Stick forward did not take her away from the camera")
		failed = true
	var facing: float = battle.view.yaw
	await stick(JOY_AXIS_RIGHT_X, 1.0, 0.3)
	if is_equal_approx(facing, battle.view.yaw):
		push_error("The right stick did not turn the camera")
		failed = true
	await press_pad(JOY_BUTTON_X, 2, 6)
	await shot("battle_by_pad")


func _focus_words(main: Node) -> String:
	var owner: Control = main.get_viewport().gui_get_focus_owner()
	return owner.text if owner is Button else str(owner)
