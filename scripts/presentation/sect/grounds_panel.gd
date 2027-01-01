extends "res://scripts/presentation/sect/panel.gd"
## The plans for the grounds: each work that makes the sect lovelier, its price
## and whether it is done. Begun from here, it is shown outside at once.

signal finished(id: String)


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("place_grounds")
	wide = Vector2(1240, 860)


func fill() -> void:
	body.add_child(note(Text.label("grounds_text"), Style.palette.muted, 23))
	for work: Dictionary in Catalog.works():
		_row(work)
	close_button()


func _row(work: Dictionary) -> void:
	var id: String = work.id
	var block: String = run.work_block(id)
	var row: HBoxContainer = Style.ui.hbox(24)
	var words: VBoxContainer = Style.ui.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Style.ui.label(Text.label("work_" + id), 27, Style.palette.muted if block == "land" else Style.palette.accent))
	words.add_child(note(Text.label("work_%s_text" % id) + " " + brings(id), null if block != "land" else Style.palette.muted, 21))
	row.add_child(words)
	var state: Label
	match block:
		"done":
			state = Style.ui.label(Text.label("grounds_done"), 24, Style.palette.good)
		"land":
			state = Style.ui.label(Text.format("grounds_need", {"have": run.captured.size(), "need": int(work.captured)}), 21, Style.palette.muted)
		_:
			state = Style.ui.label(cost_words(work.cost), 22, Style.palette.text if block.is_empty() else Style.palette.bad)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(state)
	if block in ["", "cost"]:
		var button: Button = Style.ui.button(Text.label("grounds_begin"), func() -> void:
			if run.add_work(id):
				main.sound.cue("build")
				changed.emit()
				finished.emit(id), true)
		button.custom_minimum_size.x = 150
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = not block.is_empty()
		row.add_child(button)
	body.add_child(row)
