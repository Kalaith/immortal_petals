extends "res://addons/hatchery/settings/settings_bundle.gd"
## The player's preferences in user://settings.json, apart from the save,
## through the toolkit's settings bundle: volume, mute, full screen, the
## anonymous play stats opt-out, and key, mouse and gamepad bindings. There is no
## interface size: the layout is always 1920x1080 (see ui/style.gd). `start` reads the file (defaults with saving off under a check
## or capture) and pushes it to the engine; `make_page(Style.ui)` builds the
## page. Every word comes from data/text_ui.json.
const KeyBindings = preload("res://addons/hatchery/input/key_bindings.gd")
const MouseBindings = preload("res://addons/hatchery/input/mouse_bindings.gd")
const PadBindings = preload("res://addons/hatchery/input/pad_bindings.gd")
const SignalsClient = preload("res://addons/hatchery/telemetry/signals_client.gd")
const Detail = preload("res://scripts/presentation/world/detail.gd")
const Text = preload("res://scripts/core/text.gd")

const DEFAULTS: Dictionary = {
	"master": 0.8, "music": 0.7, "effects": 0.8, "muted": false, "fullscreen": false,
	"camera_speed": 0.4, "shake": true, "damage_numbers": true, "simple_graphics": false,
	SignalsClient.SETTING_KEY: true,
}
const BUSES: Dictionary = {"Master": "master", "Music": "music", "Effects": "effects"}
const SECTIONS: Array = [
	{"title": "settings_sound", "sliders": ["master", "music", "effects"], "toggles": ["muted"]},
	{"title": "settings_display", "toggles": ["fullscreen", "simple_graphics", "shake", "damage_numbers"]},
	{"title": "settings_camera", "sliders": ["camera_speed"]},
	{"title": "settings_privacy", "toggles": [SignalsClient.SETTING_KEY]},
]
## Rebindable keyboard and mouse actions in page order; each has default keys in
## project.godot, and the attacks and facing an officer a mouse button too. Labels are fallbacks: the page reads action_<id> first.
const KEY_ACTIONS: Dictionary = {
	"move_up": "Move up", "move_down": "Move down", "move_left": "Move left", "move_right": "Move right",
	"interact": "Interact", "attack_light": "Light attack", "attack_heavy": "Heavy attack", "dodge": "Dodge",
	"art": "Technique", "secret_art": "Secret art", "lock_on": "Face an officer", "call_sister": "Call a sister",
	"field_map": "Hold to see the land", "rally": "Call the companies back",
}
## Rebindable gamepad buttons. Start (settings) and B (back) stay fixed, and so
## does A for Interact in the sanctuary, where nothing else uses it. In battle A
## dodges, so a bow, Interact on the keyboard, has a button of its own.
const PAD_ACTIONS: Dictionary = {
	"attack_light": "Light attack", "attack_heavy": "Heavy attack", "dodge": "Dodge",
	"art": "Technique", "secret_art": "Secret art", "lock_on": "Face an officer", "call_sister": "Call a sister",
	"bow": "Bow to a captain", "field_map": "Hold to see the land",
	"rally": "Call the companies back",
}


func _init(scene_tree: SceneTree, path: String = "user://settings.json") -> void:
	super(DEFAULTS, scene_tree, BUSES, path)
	store.keys = KeyBindings.new(KEY_ACTIONS)
	# Tab faces an officer by default; kept reserved, no settings file would save.
	store.keys.reserved.erase(KEY_TAB)
	store.mouse = MouseBindings.new(KEY_ACTIONS)
	store.pad = PadBindings.new(PAD_ACTIONS, [JOY_BUTTON_START, JOY_BUTTON_B])
	sections = SECTIONS
	panel_size = Vector2(1120, 860)
	text = _word
	engine.extra = _show_plainly.bind(weakref(store), scene_tree)


## The engine keeps this, so it holds the store only weakly.
static func _show_plainly(key: String, values_of: WeakRef, scene_tree: SceneTree) -> void:
	if key == "simple_graphics" and scene_tree != null and values_of.get_ref() != null:
		Detail.apply(scene_tree, bool(values_of.get_ref().values.simple_graphics))


## Whether the player lets anonymous play stats go out.
func sharing() -> bool:
	return bool(store.values.get(SignalsClient.SETTING_KEY, true))


func _word(key: String, english: String) -> String:
	if Text.has(key):
		return Text.label(key)
	if Text.has("setting_" + key):
		return Text.label("setting_" + key)
	return english
