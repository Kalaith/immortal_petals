extends Control
## The title: Continue (when there is a save), New game (pressed twice when it
## would replace a save), Settings, Credits and Quit (not on the web). Broken
## game data is listed here and keeps play shut. The screen only asks; `main`
## does the work.
const Confirm = preload("res://addons/hatchery/ui/confirm.gd")
const CreditsPage = preload("res://addons/hatchery/ui/credits_page.gd")
const TitleBackdrop = preload("res://addons/hatchery/ui/title_backdrop.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const Run = preload("res://scripts/rules/run.gd")
const Display = preload("res://addons/hatchery/settings/display.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")

## Lines for the credits page, before Godot's licence.
const CREDITS: Array[String] = [
	"Immortal Petals", "A WebHatchery game.", "Made with the Godot Engine.",
	"Fonts: Shippori Mincho B1 and Zen Kaku Gothic New, SIL Open Font License 1.1.",
]

var main: Node
var errors: Array[String] = []
## The sanctuary behind the menu: the player's own, or how it might be.
var _view: SectView = null
var _clock: float = 0.0


func _init(owner_main: Node, data_errors: Array[String]) -> void:
	main = owner_main
	errors = data_errors
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	if errors.is_empty():
		_show_mountain()
	else:
		Style.ui.backdrop(self)
	# Dark behind the menu, clear over the mountain.
	var veil := TextureRect.new()
	veil.texture = TitleBackdrop.shade_texture()
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var column: VBoxContainer = Style.ui.vbox(18)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.anchor_right = 0.42
	column.offset_right = 0.0
	add_child(column)
	var title: Label = Style.ui.heading(Text.label("game_title"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var tagline: Label = Style.ui.label(Text.label("game_tagline"))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tagline)
	var gap := Control.new()
	gap.custom_minimum_size.y = 48.0
	column.add_child(gap)
	var playable: bool = errors.is_empty()
	if not playable:
		var report: Label = Style.ui.wrapped(Text.label("title_data_errors") + "\n" + "\n".join(errors.slice(0, 12)), -1, Style.palette.bad)
		report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(report)
	var can_continue: bool = playable and SaveGame.exists()
	var continue_button: Button = _button(column, "title_continue", main.continue_game)
	continue_button.disabled = not can_continue
	var new_button: Button = _button(column, "title_new_game", Callable())
	new_button.disabled = not playable
	if can_continue:
		Confirm.press_twice(new_button, Text.label("title_new_confirm"), main.new_game)
	else:
		new_button.pressed.connect(main.new_game)
	_button(column, "title_settings", main.open_settings)
	_button(column, "title_credits", func() -> void: CreditsPage.open(self, Style.ui, CREDITS))
	if Display.can_quit():
		_button(column, "title_quit", func() -> void: get_tree().quit())
	var version: Label = Style.ui.utility(Text.format("title_version", {"version": str(ProjectSettings.get_setting("application/config/version"))}))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(version)
	(continue_button if can_continue else new_button).grab_focus.call_deferred()


func _show_mountain() -> void:
	var run: RefCounted = SaveGame.load_run() if SaveGame.exists() else null
	if run == null:
		run = Run.new_game(1)
	_view = SectView.new(run)
	add_child(_view)
	_view.master.visible = false
	_view.summon("lian", Vector2(-3.4, 8.6), "stand", Vector2(0.25, 1))
	_view.people.lian.figure.position = Vector3(-3.4, 0, 8.6)


func _process(delta: float) -> void:
	_clock += delta
	if _view == null:
		return
	var sway: float = sin(_clock * 0.12) * 0.7
	_view.gaze = {"from": Vector3(-4.6 + sway, 1.75, 14.6), "at": Vector3(-5.6 + sway * 0.3, 2.1, 6.0)}
	_view.advance(delta, Vector2.ZERO)


func _button(column: VBoxContainer, key: String, action: Callable) -> Button:
	var button: Button = Style.ui.button(Text.label(key), action)
	button.custom_minimum_size.x = 380.0
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	return button
