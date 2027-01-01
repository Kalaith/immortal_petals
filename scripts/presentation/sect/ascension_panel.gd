extends "res://scripts/presentation/sect/panel.gd"
## She has been answered: does she go on, or stay? Both are spelled out first.
const Ascension = preload("res://scripts/rules/ascension.gd")

signal chosen(who: String, goes: bool)

var who: String


func _init(owner_main: Node, id: String) -> void:
	super(owner_main)
	who = id
	wide = Vector2(1180, 660)
	title = Text.format("ascend_title", {"name": Catalog.disciple(id).name})


func fill() -> void:
	var info: Dictionary = Catalog.disciple(who)
	var row: HBoxContainer = Style.ui.hbox(30)
	body.add_child(row)
	row.add_child(portrait(who, Vector2(300, 440), false))
	var column: VBoxContainer = Style.ui.vbox(14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(note(Text.label("ascend_ask"), null, 26))
	column.add_child(Style.ui.spacer())
	# What can be taken back comes first, and is what a hasty press chooses.
	column.add_child(note(Text.label("ascend_stay_note"), Style.palette.accent, 23))
	column.add_child(Style.ui.button(Text.label("ascend_stay"), func() -> void: chosen.emit(who, false), false))
	column.add_child(Style.ui.spacer())
	var may: bool = Ascension.may_go(run, who)
	column.add_child(note(Text.format("ascend_go_note", {"gift": info.gift.name, "text": info.gift.text}) if may else Text.label("ascend_last"), Style.palette.accent if may else Style.palette.warn, 23))
	var go: Button = Style.ui.button(Text.label("ascend_go"), func() -> void: chosen.emit(who, true), false)
	go.disabled = not may
	column.add_child(go)
