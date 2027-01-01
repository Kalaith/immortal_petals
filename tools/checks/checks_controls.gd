extends "res://addons/hatchery/testing/check_module.gd"
## The mouse reaches play through everything drawn over it, and the controls
## the player starts with can be saved and rebound.
const GameSettings = preload("res://scripts/presentation/game_settings.gd")
const InputFeed = preload("res://addons/hatchery/testing/input_feed.gd")
const Text = preload("res://scripts/core/text.gd")


func _click(main: Control, button: MouseButton, share: Vector2 = Vector2(0.5, 0.5)) -> void:
	# No frame passes in a check, so the screen just left is still over the new one.
	for child in main.get_children():
		if child is Control and child.is_queued_for_deletion():
			child.visible = false
	# In window pixels: a headless window is far smaller than the layout.
	var at: Vector2 = main.get_viewport().get_screen_transform() * (main.size * share)
	for pressed: bool in [true, false]:
		InputFeed.send(InputFeed.mouse_button(at, pressed, button))
		Input.flush_buffered_events()


func check_the_mouse_fights_and_turns_pages():
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.new_game()
	var sect: Control = main.screens.current
	sect.play_scene("intro")
	var left: int = sect._lines.size()
	_click(main, MOUSE_BUTTON_LEFT, Vector2(0.5, 0.85))
	_check("a click on the words turns the page", sect._lines.size() == left - 1, "%d lines, then %d" % [left, sect._lines.size()])
	main.start_battle("willow_ford", "lian")
	var hero: RefCounted = main.screens.current.sim.hero
	_click(main, MOUSE_BUTTON_LEFT)
	_check("left click strikes", hero.wanted == "light", hero.wanted)
	hero.wanted = ""
	_click(main, MOUSE_BUTTON_RIGHT)
	_check("right click strikes hard", hero.wanted == "heavy", hero.wanted)
	hero.wanted = ""
	main.settings.store.rebind_mouse("dodge", MOUSE_BUTTON_XBUTTON1)
	_click(main, MOUSE_BUTTON_XBUTTON1)
	_check("a rebound button does its new work", hero.wanted == "dodge", hero.wanted)
	main.settings.store.reset_mouse()
	main.queue_free()
	return verdict()


func check_default_controls_can_be_saved():
	var settings := GameSettings.new(null, "user://checks/controls.json")
	settings.store.use_defaults()
	settings.store.apply_bindings()
	_check("the default keys are valid", settings.store.keys.valid(settings.store.key_bindings))
	_check("the default mouse buttons are valid", settings.store.mouse.valid(settings.store.mouse_bindings))
	_check("settings save", settings.store.save_settings(), settings.store.last_error)
	_check("hints name the mouse and the key", Text.label("battle_controls").contains("Left click / J "), Text.label("battle_controls"))
	settings.release()
	return verdict()
