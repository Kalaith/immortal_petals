extends "res://scripts/presentation/sect/panel.gd"
## The training yard: two disciples are chosen to trade pointers, and the
## soldiers who watch them gain a rank. Shows the price, what the soldiers are
## now and what the next rank makes of them.
const Training = preload("res://scripts/rules/training.gd")
## More teachers than this, and they stand closer, by their short names.
const ON_A_PAGE: int = 4

## A lesson was paid for: the soldiers have their rank, the bout may be shown.
## `form` is what one of them taught with it, or "".
signal taught(pair: Array, form: String)
## The two are to spar, `leader` in the player's hands.
signal sparring(leader: String, foe: String)
## The same for a lesson just paid for: the player steps in as `leader`.
signal stepped_in(leader: String, foe: String)

## To the page of the juniors, who train here as well.
signal to_juniors

## The two chosen, the one chosen longest ago first.
var pair: Array = []
## The form to be learned, one that the pair can teach, or "".
var form: String = ""


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("place_yard")
	wide = Vector2(1480, 880)
	pair = Training.teachers(run).slice(0, Training.SIDES)


func fill() -> void:
	body.add_child(note(Text.label("yard_text"), Style.palette.muted, 23))
	var cards: HBoxContainer = Style.ui.hbox(24 if Training.teachers(run).size() <= ON_A_PAGE else 12)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for id: String in Training.teachers(run):
		cards.add_child(_card(id))
	body.add_child(cards)
	body.add_child(_tally())
	var now: Dictionary = Training.worth(run.training)
	body.add_child(Style.ui.label(Text.format("yard_now", _shares(now)), 24))
	if run.training < Training.most():
		body.add_child(Style.ui.label(Text.format("yard_next", _shares(Training.worth(run.training + 1))), 24, Style.palette.good))
	_offer_forms()
	_offer()
	_offer_spar()
	if run.juniors.is_empty():
		close_button()
		return
	body.add_child(Style.ui.spacer())
	var row: HBoxContainer = Style.ui.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Style.ui.button(Text.label("juniors_title"), func() -> void: to_juniors.emit()))
	row.add_child(Style.ui.button(Text.label("close"), close))
	body.add_child(row)


static func _shares(worth: Dictionary) -> Dictionary:
	return {"damage": roundi((float(worth.damage) - 1.0) * 100.0), "health": roundi((float(worth.health) - 1.0) * 100.0)}


func _card(id: String) -> Control:
	var column: VBoxContainer = Style.ui.vbox(8)
	var count: int = Training.teachers(run).size()
	var many: bool = count > ON_A_PAGE
	# Everyone in one row, smaller the more there are.
	var across: float = minf(230.0 if _choosing() else 300.0, floorf((wide.x - 64.0) / count) - 12.0 if many else 300.0)
	var face: Control = portrait(id, Vector2.ONE * across, true)
	# Plain to see even while the button has the focus.
	face.modulate = Color.WHITE if pair.has(id) else Color(0.42, 0.42, 0.5)
	column.add_child(face)
	var button: Button = Style.ui.button(Catalog.disciple(id).get("short", Catalog.name_of(id)) if many else Catalog.name_of(id), _choose.bind(id), false, 20 if many else -1)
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


## Whether there is a form to choose: one they have trained for already, or one
## that comes with the next lesson.
func _choosing() -> bool:
	return Training.owed(run) > 0 or (run.training < Training.most() and Training.owed(run, run.training + 1) > 0)


## The forms the soldiers know, and the choice of the next one.
func _offer_forms() -> void:
	if not run.forms.is_empty():
		body.add_child(note(Text.format("yard_forms", {"forms": ", ".join(run.forms.map(func(id: String) -> String: return Text.label("form_%s_name" % id)))}), Color("8fb8ff"), 23))
	if not _choosing():
		form = ""
		return
	var able: Array[String] = Training.teachable(run, pair)
	if not able.has(form):
		form = "" if able.is_empty() else able[0]
	var ready: bool = Training.owed(run) > 0
	if able.is_empty():
		body.add_child(note(Text.label("yard_no_form"), Style.palette.warn, 23))
		return
	body.add_child(note(Text.label("yard_form_ready" if ready else "yard_form_next"), Style.palette.accent, 23))
	var row: HBoxContainer = Style.ui.hbox(16)
	for id: String in able:
		var button: Button = Style.ui.button(Text.format("yard_form", {"who": Catalog.name_of(Training.forms()[id].by), "form": Text.label("form_%s_name" % id)}), _pick.bind(id), false, 22)
		button.toggle_mode = true
		button.button_pressed = form == id
		if form == id:
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		row.add_child(button)
	if ready:
		row.add_child(Style.ui.button(Text.label("yard_learn"), _learn, true, 22))
	body.add_child(row)
	body.add_child(note(Text.label("form_%s_note" % form), Style.palette.text, 22))


func _pick(id: String) -> void:
	main.sound.cue("click")
	form = id
	refresh()


## Learns a form they had already trained for: no bout and no price.
func _learn() -> void:
	if Training.teach(run, pair, form):
		main.sound.cue("bell", 1.2, -6.0)
		changed.emit()
		refresh()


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
	if pair.all(func(id: String) -> bool: return run.roster.has(id)):
		for id: String in pair:
			var step_in: Button = Style.ui.button(Text.format("yard_step_in", {"name": Catalog.disciple(id).short}), _trade.bind(id), false, 22)
			step_in.disabled = button.disabled
			row.add_child(step_in)
	row.add_child(Style.ui.label(Text.format("cost_line", {"cost": cost_words(cost)}), 23, Style.palette.text if block.is_empty() else Style.palette.bad))
	body.add_child(row)


## Practice between the two chosen: the player takes either.
func _offer_spar() -> void:
	if pair.size() < Training.SIDES or not pair.all(func(id: String) -> bool: return run.roster.has(id)):
		return
	var row: HBoxContainer = Style.ui.hbox(16)
	for index in Training.SIDES:
		row.add_child(Style.ui.button(Text.format("yard_spar_as", {"name": Catalog.name_of(pair[index])}), sparring.emit.bind(pair[index], pair[1 - index]), false, 22))
	row.add_child(Style.ui.label(Text.label("yard_spar"), 22, Style.palette.muted))
	body.add_child(row)


## Pays for the lesson. It is learned from then on, whoever wins the bout:
## watched, or fought by the player as `playing`.
func _trade(playing: String = "") -> void:
	var known: int = run.forms.size()
	if Training.trade(run, pair, form):
		changed.emit()
		if not playing.is_empty():
			stepped_in.emit(playing, pair[1 - pair.find(playing)])
			return
		taught.emit(pair, form if run.forms.size() > known else "")
