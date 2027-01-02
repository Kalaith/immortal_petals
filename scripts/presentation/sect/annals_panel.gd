extends "res://scripts/presentation/sect/panel.gd"
## The annals lying open: a land's sheet on the left, what was written of it on
## the right. Opened from the map table, and in the scripture pagoda. The shoulder
## buttons and the page keys turn the pages.
const Annals = preload("res://scripts/rules/annals.gd")
const Joining = preload("res://scripts/presentation/sect/joining.gd")
const LandSheet = preload("res://scripts/presentation/ui/land_sheet.gd")

## To see again how somebody from a land came to the sect: {id, kind}.
signal watch(one: Dictionary)

const PAPER := Color("eadcbc")
const INK := Color("4a3a3c")
const PICTURE := Vector2(520, 560)

var at: int = 0
var _pages: Array[Dictionary] = []


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("annals_title")
	wide = Vector2(1400, 860)
	_pages = Annals.pages(run)


func fill() -> void:
	if _pages.is_empty():
		body.add_child(note(Text.label("annals_empty"), Style.palette.muted))
		close_button()
		return
	var page: Dictionary = _pages[at]
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", Style.ui.box(PAPER, INK, 6, 30))
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sheet)
	var halves: HBoxContainer = Style.ui.hbox(44)
	sheet.add_child(halves)
	var left := CenterContainer.new()
	left.custom_minimum_size = PICTURE
	halves.add_child(left)
	if page.land.is_empty():
		left.add_child(portrait(page.who, Vector2(PICTURE.x - 60, PICTURE.y - 20)))
	else:
		var land := LandSheet.new(Catalog.territory(page.land), null, false)
		land.fit(PICTURE - Vector2(20, 20))
		land.custom_minimum_size = land.size
		left.add_child(land)
	var words: VBoxContainer = Style.ui.vbox(16)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(words)
	if not page.heading.is_empty():
		words.add_child(_written(page.heading, 23, INK.lightened(0.2)))
	var name_of: Label = Style.ui.heading(page.title, 44)
	_plain(name_of, INK)
	words.add_child(name_of)
	words.add_child(_written(page.text, 26, INK))
	for one: Dictionary in Joining.again(run, page.land) if not page.land.is_empty() else []:
		var see: Button = Style.ui.button(Text.format("annals_watch" + ("_guest" if one.kind == "guest" else ""), {"name": Catalog.name_of(one.id)}), func() -> void: watch.emit(one), false, 22)
		see.name = "Watch_%s_%s" % [one.kind, one.id]
		see.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		words.add_child(see)
	var row: HBoxContainer = Style.ui.hbox(14)
	for by: int in [-1, 1]:
		var leaf: Button = Style.ui.button("<" if by < 0 else ">", turn.bind(by), false, 26)
		leaf.custom_minimum_size = Vector2(70, 50)
		leaf.disabled = at + by < 0 or at + by >= _pages.size()
		leaf.tooltip_text = Text.label("annals_before" if by < 0 else "annals_after")
		row.add_child(leaf)
	var count: Label = Style.ui.label(Text.format("annals_page", {"page": at + 1, "all": _pages.size()}), 22, Style.palette.muted)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(count)
	row.add_child(Style.ui.button(Text.label("close"), close, false))
	body.add_child(row)


func _written(text: String, size_px: int, colour: Color) -> Label:
	var label: Label = note(text, colour, size_px)
	_plain(label, colour)
	return label


## Ink on paper has no outline or shadow.
static func _plain(label: Label, colour: Color) -> void:
	label.add_theme_color_override("font_color", colour)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))


func turn(by: int) -> void:
	if at + by < 0 or at + by >= _pages.size():
		return
	at += by
	main.sound.cue("click", 1.2)
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	var by: int = 0
	if event is InputEventJoypadButton and event.pressed:
		by = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = int(event.keycode == KEY_PAGEDOWN) - int(event.keycode == KEY_PAGEUP)
	if by == 0:
		super(event)
		return
	get_viewport().set_input_as_handled()
	turn(by)
