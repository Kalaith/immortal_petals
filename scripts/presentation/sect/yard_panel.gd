extends "res://scripts/presentation/sect/panel.gd"
## The training yard: two disciples are chosen to trade pointers, and the
## soldiers who watch them gain a rank. Shows the price, what the soldiers are
## now and what the next rank makes of them.
const Training = preload("res://scripts/rules/training.gd")

## A lesson was paid for: the soldiers have their rank, the bout may be shown.
signal taught(pair: Array)

## The two chosen, the one chosen longest ago first.
var pair: Array = []


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("place_yard")
	wide = Vector2(1480, 880)
	pair = Training.teachers(run).slice(0, Training.SIDES)


func fill() -> void:
	body.add_child(note(Text.label("yard_text"), Style.palette.muted, 23))
	var cards: HBoxContainer = Style.ui.hbox(24)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for id: String in Training.teachers(run):
		cards.add_child(_card(id))
	body.add_child(cards)
	body.add_child(_tally())
	var now: Dictionary = Training.worth(run.training)
	body.add_child(Style.ui.label(Text.format("yard_now", _shares(now)), 24))
	if run.training < Training.most():
		body.add_child(Style.ui.label(Text.format("yard_next", _shares(Training.worth(run.training + 1))), 24, Style.palette.good))
	_offer()
	close_button()


static func _shares(worth: Dictionary) -> Dictionary:
	return {"damage": roundi((float(worth.damage) - 1.0) * 100.0), "health": roundi((float(worth.health) - 1.0) * 100.0)}


func _card(id: String) -> Control:
	var column: VBoxContainer = Style.ui.vbox(8)
	var face: Control = portrait(id, Vector2(300, 300), true)
	# Plain to see even while the button has the focus.
	face.modulate = Color.WHITE if pair.has(id) else Color(0.42, 0.42, 0.5)
	column.add_child(face)
	var button: Button = Style.ui.button(Catalog.name_of(id), _choose.bind(id))
	button.toggle_mode = true
	button.button_pressed = pair.has(id)
	if pair.has(id):
		button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
	column.add_child(button)
	return column


## A third one chosen takes the place of whoever was chosen first.
func _choose(id: String) -> void:
	main.sound.cue("click")
	if pair.has(id):
		pair.erase(id)
	else:
		pair.append(id)
		if pair.size() > Training.SIDES:
			pair.pop_front()
	refresh()


func _tally() -> Control:
	var row: HBoxContainer = Style.ui.hbox(8)
	for step in Training.most():
		var mark := Panel.new()
		mark.custom_minimum_size = Vector2(24, 24)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.add_theme_stylebox_override("panel", Style.ui.box(Color("7fb0e8") if step < run.training else Color("15121f"), Color("8fb8ff"), 11, 0))
		row.add_child(mark)
	row.add_child(Style.ui.label(Text.format("yard_rank", {"rank": run.training, "most": Training.most()}), 24, Style.palette.accent))
	return row


func _offer() -> void:
	var block: String = Training.block(run, pair)
	match block:
		"done":
			body.add_child(note(Text.label("yard_done"), Style.palette.good))
			return
		"land":
			body.add_child(note(Text.format("yard_need_land", {"have": run.captured.size(), "need": run.training + 1}), Style.palette.warn))
			return
		"pair":
			body.add_child(note(Text.label("yard_need_two" if Training.teachers(run).size() < Training.SIDES else "yard_need_pair"), Style.palette.warn))
			return
	var cost: Dictionary = Training.cost(run)
	var row: HBoxContainer = Style.ui.hbox(20)
	var button: Button = Style.ui.button(Text.label("yard_trade"), _trade, true)
	button.custom_minimum_size.x = 340
	button.disabled = not block.is_empty()
	row.add_child(button)
	row.add_child(Style.ui.label(Text.format("cost_line", {"cost": cost_words(cost)}), 23, Style.palette.text if block.is_empty() else Style.palette.bad))
	body.add_child(row)


func _trade() -> void:
	if Training.trade(run, pair):
		changed.emit()
		taught.emit(pair)
