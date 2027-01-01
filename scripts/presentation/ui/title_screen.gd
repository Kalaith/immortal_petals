extends Control
## The title: Continue (when there is a save), New game (pressed twice when it
## would replace a save), Settings, Credits and Quit (not on the web). Broken
## game data is listed here and keeps play shut. The screen only asks; `main`
## does the work.
const Confirm = preload("res://addons/hatchery/ui/confirm.gd")
const CreditsPage = preload("res://addons/hatchery/ui/credits_page.gd")
const Art = preload("res://scripts/presentation/ui/title_art.gd")
const Display = preload("res://addons/hatchery/settings/display.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")

## Lines for the credits page, before Godot's licence.
const CREDITS: Array[String] = [
	"Immortal Petals", "A WebHatchery game.", "Made with the Godot Engine.",
	"Fonts: Kaushan Script, Ma Shan Zheng,",
	"Courgette and Philosopher, SIL Open Font License 1.1.",
	"Recordings: Cici Fyre, StarNinjas, TinyWorlds",
	"and bart, from OpenGameArt (CC0).",
]

var main: Node
var errors: Array[String] = []


func _init(owner_main: Node, data_errors: Array[String]) -> void:
	main = owner_main
	errors = data_errors
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var art := Art.new()
	add_child(art)
	var column: VBoxContainer = Style.ui.vbox(10)
	column.position = Vector2(49, 470)
	column.size = Vector2(700, 385)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var playable: bool = errors.is_empty()
	if not playable:
		art.visible = false
		Style.ui.backdrop(self)
		move_child(column, -1)
		column.position.y = 40
		var report: Label = Style.ui.wrapped(Text.label("title_data_errors") + "\n" + "\n".join(errors.slice(0, 12)), -1, Style.palette.bad)
		report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(report)
	var can_continue: bool = playable and SaveGame.exists()
	var continue_button: Button = _button(column, "title_continue", main.load_behind_cover.bind(main.continue_game))
	continue_button.disabled = not can_continue
	var new_button: Button = _button(column, "title_new_game", Callable())
	new_button.disabled = not playable
	var start_new: Callable = main.load_behind_cover.bind(main.new_game)
	if can_continue:
		Confirm.press_twice(new_button, Text.label("title_new_confirm"), start_new)
	else:
		new_button.pressed.connect(start_new)
	_button(column, "title_settings", main.open_settings)
	_button(column, "title_credits", func() -> void: CreditsPage.open(self, Style.ui, CREDITS))
	if Display.can_quit():
		_button(column, "title_quit", func() -> void: get_tree().quit())
	var version: Label = Style.ui.utility(Text.format("title_version", {"version": str(ProjectSettings.get_setting("application/config/version"))}))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_color_override("font_color", Art.INK)
	version.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	version.position = Vector2(49, 985)
	version.size.x = 700
	art.add_child(version)
	(continue_button if can_continue else new_button).grab_focus.call_deferred()


func _button(column: VBoxContainer, key: String, action: Callable) -> Button:
	var button: Button = Style.ui.button(Text.label(key), action)
	button.custom_minimum_size.x = 510.0
	if errors.is_empty():
		button.add_theme_font_override("font", Art.SCRIPT)
		button.add_theme_font_size_override("font_size", 38)
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_color_override("font_color", Art.INK)
		button.add_theme_color_override("font_disabled_color", Color("807974"))
		for state: String in ["hover", "pressed", "focus", "hover_pressed"]:
			button.add_theme_color_override("font_" + state + "_color", Art.RED)
		button.draw.connect(func() -> void:
			if button.has_focus():
				for side: int in [-1, 1]:
					var span: float = Art.SCRIPT.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
					var center: Vector2 = button.size * 0.5 + Vector2(side * (span * 0.5 + 31), 0)
					for petal: int in 5:
						var offset := Vector2.UP.rotated(TAU * petal / 5) * 6
						button.draw_circle(center + offset, 4.5, Art.RED, true, -1, true)
		)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	return button
