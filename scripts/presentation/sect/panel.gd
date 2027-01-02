extends Control
## The frame every page in the sanctuary shares: a shade, a titled panel and a
## Close button, with helpers for the words and portraits they all show.
## Esc or B closes it; `closed` tells the screen.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const ModelStage = preload("res://addons/hatchery/ui/model_stage.gd")
const Focus = preload("res://addons/hatchery/ui/focus.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const Cultivation = preload("res://scripts/rules/cultivation.gd")
const JuniorView = preload("res://scripts/presentation/battle/junior_view.gd")

signal closed
## Something in the sect changed: save and refresh.
signal changed

var main: Node
var run: RefCounted
var body: VBoxContainer
var title: String = ""
var wide := Vector2(1100, 760)
var _figures: Array = []


func _init(owner_main: Node) -> void:
	main = owner_main
	run = owner_main.run
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	add_child(Style.ui.shade(0.45))
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var frame: PanelContainer = Style.ui.panel(0.97, 32)
	frame.custom_minimum_size = wide
	centre.add_child(frame)
	var column: VBoxContainer = Style.ui.vbox(18)
	frame.add_child(column)
	if not title.is_empty():
		column.add_child(Style.ui.heading(title, 44))
	body = Style.ui.vbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	refresh()


func _process(delta: float) -> void:
	for one: Node3D in _figures:
		if is_instance_valid(one) and one.is_inside_tree():
			one.hold_walk(0.0, delta)
			one.advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()


## Rebuilds the page from the sect as it stands. Focus stays on the same place
## in the page where it can.
func refresh() -> void:
	var at: int = -1
	var before: Control = get_viewport().gui_get_focus_owner()
	var spots: Array[Node] = body.find_children("*", "Button", true, false)
	at = spots.find(before)
	_figures.clear()
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	fill()
	_refocus.call_deferred(at)


func _refocus(at: int) -> void:
	var spots: Array = body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.disabled and b.focus_mode != Control.FOCUS_NONE)
	if spots.is_empty():
		return
	(spots[clampi(at, 0, spots.size() - 1)] as Button).grab_focus()


## Override: the page's own controls, added to `body`.
func fill() -> void:
	pass


## "With it comes ..." for whoever a hall or a work brings, or "".
func brings(what: String, level: int = 1) -> String:
	var names: PackedStringArray = []
	for who: Dictionary in Catalog.attendants():
		if who["with"] == what and int(who.get("level", 1)) == level:
			names.append("%s, %s" % [who.name, who.title])
	if names.is_empty():
		return ""
	if names.size() > 2:
		return Text.format("brings_many", {"first": names[0], "count": names.size() - 1})
	return Text.format("brings", {"names": "; ".join(names)})


## Room for a long list: a column of its own that rolls, and follows the hand on
## a pad. Lists short enough for the page go straight into `into`.
func long_list(into: Container, long: bool, gap: int) -> Container:
	if not long:
		return into
	var roll := ScrollContainer.new()
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.follow_focus = true
	roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# All the room there is, before any spacer on the page.
	roll.size_flags_stretch_ratio = 100.0
	into.add_child(roll)
	var column: VBoxContainer = Style.ui.vbox(gap)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll.add_child(column)
	return column


func close_button(words: String = "") -> void:
	body.add_child(Style.ui.spacer())
	var button: Button = Style.ui.button(Text.label("close") if words.is_empty() else words, close)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size.x = 220
	body.add_child(button)


static func cost_words(cost: Dictionary) -> String:
	var words: PackedStringArray = []
	for key: String in ["stones", "herbs", "iron", "pills"]:
		if int(cost.get(key, 0)) > 0:
			words.append(Text.format("cost_" + key, {"count": int(cost[key])}))
	return ", ".join(words)


## What someone still lacks for her next realm, as Aims.lack gives it.
static func lack_words(who: String, lack: Dictionary) -> String:
	return Text.format("lack_" + lack.id, {"who": Catalog.disciple(who).name, "count": lack.count, "realm": Catalog.realms()[lack.realm].name})


func note(words: String, colour: Variant = null, size_px: int = 24) -> Label:
	var label: Label = Style.ui.wrapped(words, size_px, Style.palette.text if colour == null else colour)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## What she wears and her own face: a junior's are made up (junior_view.gd), also
## of one who has died and is only remembered.
static func look_of(run: RefCounted, id: String) -> Dictionary:
	for kept: Dictionary in [run.juniors, run.fallen]:
		if kept.has(id):
			return JuniorView.look_of(id, kept[id].mentor)
	return Catalog.person(id).look


## Someone of the sect as they stand now, in a small world of her own.
func portrait(id: String, across: Vector2, near: bool = false) -> Control:
	var info: Dictionary = Catalog.person(id)
	var stage := ModelStage.new(across, 26.0)
	stage.ambient(Color("c3c9e6"), 0.5)
	stage.lamp(Vector3(-35, 30, 0), Color("fff0d8"), 0.58)
	var look: Dictionary = look_of(run, id)
	var figure := Figure.new(look, info.weapon, run.realm_of(id), run.grade_of(int(run.roster[id].temper)) if run.roster.has(id) else 0, Cultivation.cue(run.realm_of(id), run.stage_of(id)), Edges.place(id, Edges.chosen(run, id)))
	stage.show_model(figure)
	if near:
		stage.aim(Vector3(0.35, 1.62, 1.75), Vector3(0, 1.48, 0))
	else:
		stage.aim(Vector3(0.9, 1.35, 4.7), Vector3(0, 1.02, 0))
	_figures.append(figure)
	return stage
