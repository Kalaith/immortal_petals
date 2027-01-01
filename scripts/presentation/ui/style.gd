extends RefCounted
## The game's look: one toolkit Palette and the UiKit's builders over it.
## Change the colours, sizes and fonts here; screens build their controls
## with `Style.ui` and never set colours of their own. `apply` makes the
## kit's theme the default for every control.
##
## There is one layout: 1920x1080. project.godot scales it uniformly to any
## window (`canvas_items`, aspect `keep`), with bars where the window is not
## 16:9, so every screen is laid out and captured at that one size.
const Palette = preload("res://addons/hatchery/ui/palette.gd")
const UiKit = preload("res://addons/hatchery/ui/ui_kit.gd")

static var palette: Palette = _palette()
static var ui: UiKit = UiKit.new(palette)
static var _applied: bool = false


static func _palette() -> Palette:
	var result := Palette.new()
	result.background = Color("14121f")
	result.panel = Color("201c30")
	result.panel_light = Color("2e2843")
	result.line = Color("6b5a6e")
	result.text = Color("fdf3e4")
	result.muted = Color("c3b6c6")
	result.accent = Color("f3c56b")
	result.button_fill = Color("322b49")
	result.button_primary = Color("7a2f4c")
	result.button_pressed = Color("93405f")
	result.button_disabled = Color("242034")
	result.body_size = 24
	result.heading_size = 64
	result.control_height = 56
	result.display_font = preload("res://assets/fonts/Courgette-Regular.ttf")
	result.body_font = preload("res://assets/fonts/Philosopher-Bold.ttf")
	result.utility_font = result.body_font
	return result


## Once per launch, from the first screen.
static func apply(_node: Node) -> void:
	if _applied:
		return
	_applied = true
	var theme: Theme = ui.theme()
	# Buttons are brushed like the headings; running text keeps the plainer face.
	theme.set_font("font", "Button", palette.display_font)
	ThemeDB.get_default_theme().merge_with(theme)
