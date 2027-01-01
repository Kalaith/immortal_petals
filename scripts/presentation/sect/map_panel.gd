extends "res://scripts/presentation/sect/panel.gd"
## The map table: choose a land, choose who leads, set out.
const RegionMap = preload("res://scripts/presentation/sect/region_map.gd")

var land: String = ""
var leader: String = ""
var _side: VBoxContainer
var _map: RegionMap
var _go: Button


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("map_title")
	wide = Vector2(1560, 880)
	land = Catalog.territories()[0].id
	for entry: Dictionary in Catalog.territories():
		if run.territory_block(entry.id) != "land":
			land = entry.id
	# The strongest disciple, as a start.
	for id: String in run.roster:
		if leader.is_empty() or run.stats(id).power * run.stats(id).hp > run.stats(leader).power * run.stats(leader).hp:
			leader = id


func fill() -> void:
	var row: HBoxContainer = Style.ui.hbox(32)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	_map = RegionMap.new(run, land)
	_map.settled.connect(func() -> void: (_leader_button() if _go.disabled else _go).grab_focus())
	_map.chosen.connect(func(id: String) -> void:
		land = id
		_tell())
	row.add_child(_map)
	_side = Style.ui.vbox(12)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_side)
	_tell()


func _tell() -> void:
	for child in _side.get_children():
		_side.remove_child(child)
		child.queue_free()
	var info: Dictionary = Catalog.territory(land)
	var held: bool = run.captured.has(land)
	_side.add_child(Style.ui.heading(info.name, 36))
	_side.add_child(note(Text.label("map_held") if held else Text.format("map_rival", {"rival": info.rival}), Color("8fb8ff") if held else Style.palette.warn, 22))
	_side.add_child(note(info.blurb))
	var spoils: Dictionary = {}
	for key in ["stones", "herbs", "iron"]:
		spoils[key] = roundi(float(info.rewards[key]) * (Balance.number("replay_share") if held else 1.0))
	_side.add_child(note(Text.format("map_spoils", {"cost": cost_words(spoils)}), Style.palette.muted, 22))
	if held and run.has_unfinished_business(land):
		_side.add_child(note(Text.label("map_business"), Style.palette.accent, 22))
	for hold: Dictionary in info.strongholds:
		_side.add_child(note("%s:  %s" % [hold.name, Text.label("holds_%s_%s" % [land, hold.id])], Style.palette.muted, 19))
	_side.add_child(Style.ui.spacer())
	_side.add_child(Style.ui.label(Text.label("map_leader"), 26, Style.palette.accent))
	var group := ButtonGroup.new()
	for id: String in run.roster:
		var who: Dictionary = Catalog.disciple(id)
		var button: Button = Style.ui.button("%s,  %s" % [who.name, Catalog.realms()[run.realm_of(id)].name], Callable(), false, 24)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = id == leader
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = who.style
		if id == leader:
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.pressed.connect(func() -> void:
			leader = id
			_tell()
			_focus_leader.call_deferred())
		_side.add_child(button)
	_side.add_child(note(Catalog.disciple(leader).style, Style.palette.muted, 21))
	if run.roster.size() > 1:
		_side.add_child(note(Text.label("map_companions"), Style.palette.muted, 21))
	var block: String = run.territory_block(land, leader)
	if not block.is_empty():
		_side.add_child(note(Text.format("map_need_" + block, {"name": Catalog.disciple(leader).name}), Style.palette.bad, 22))
	var row: HBoxContainer = Style.ui.hbox(14)
	var go: Button = Style.ui.button(Text.label("map_again" if held else "map_depart"), _depart, true)
	go.disabled = not block.is_empty()
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	_go = go
	row.add_child(Style.ui.button(Text.label("close"), close))
	_side.add_child(row)
	_map.lead_to(_leader_button())
	go.focus_neighbor_left = go.get_path_to(_map.button_for(land))


## The page opens on the land it suggests, not on the first one.
func _refocus(_at: int) -> void:
	_map.button_for(land).grab_focus()


func _leader_button() -> Button:
	for button: Node in _side.get_children():
		if button is Button and button.button_pressed:
			return button
	return _go


func _focus_leader() -> void:
	_leader_button().grab_focus()


func _depart() -> void:
	main.sound.cue("gong")
	main.start_battle(land, leader)
