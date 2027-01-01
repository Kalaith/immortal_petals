extends RefCounted
## Player-facing text from data/text*.json through the toolkit's TextCatalog.
## An unknown key shows itself on screen and the data check reports it.
## `{key:<action>}` in a label shows the key bound to that action now, so a
## rebinding never leaves a hint naming the wrong key; `{press:<action>}` shows
## its mouse button as well. Once a gamepad is the
## last thing used, it shows the pad's button instead.
const TextCatalog = preload("res://addons/hatchery/core/text_catalog.gd")
const KeyBindings = preload("res://addons/hatchery/input/key_bindings.gd")
const MouseBindings = preload("res://addons/hatchery/input/mouse_bindings.gd")
const PadBindings = preload("res://addons/hatchery/input/pad_bindings.gd")

const FILES: Array[String] = ["res://data/text_ui.json", "res://data/text_battle.json", "res://data/text_sect.json"]

## True while the player's last input came from a gamepad (main keeps it).
static var on_pad: bool = false
static var catalog: TextCatalog = TextCatalog.new(FILES)


static func has(key: String) -> bool:
	return catalog.has(key)


static func label(key: String) -> String:
	return _with_hints(catalog.label(key))


static func format(key: String, args: Dictionary) -> String:
	return _with_hints(catalog.format(key, args))


static func _with_hints(words: String) -> String:
	if on_pad:
		for action in InputMap.get_actions():
			if words.contains("{key:%s}" % action):
				for event in InputMap.action_get_events(action):
					if event is InputEventJoypadButton:
						words = words.replace("{key:%s}" % action, PadBindings.button_name(event.button_index))
						break
	return KeyBindings.fill_hints(MouseBindings.fill_hints(words))


## Missing or malformed catalog files and keys defined twice.
static func problems() -> Array[String]:
	return catalog.problems()
