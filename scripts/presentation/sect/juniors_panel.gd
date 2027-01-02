extends "res://scripts/presentation/sect/panel.gd"
## The juniors, each on a line of her own: how far she has come, whom she learns
## from and whether she goes along. Opened from the training yard.
const Juniors = preload("res://scripts/rules/juniors.gd")
## A junior has another mentor, whose colour she wears from now on.
signal reassigned(id: String)

## More than this, and the lines roll.
const ON_A_PAGE: int = 3
## Mentors side by side.
const ACROSS: int = 5


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("juniors_title")
	wide = Vector2(1360, 860)


func fill() -> void:
	body.add_child(note(Text.label("juniors_text"), Style.palette.muted, 23))
	var lines: Container = long_list(body, run.juniors.size() > ON_A_PAGE, 22)
	for id: String in run.juniors:
		lines.add_child(_line(id))
	close_button()


func _line(id: String) -> Control:
	var info: Dictionary = Catalog.junior(id)
	var mentor: Dictionary = Catalog.disciple(Juniors.mentor(run, id))
	var row: HBoxContainer = Style.ui.hbox(22)
	row.add_child(portrait(id, Vector2(150, 170), true))
	var about: VBoxContainer = Style.ui.vbox(6)
	about.custom_minimum_size.x = 520
	row.add_child(about)
	about.add_child(Style.ui.heading(info.name, 30))
	about.add_child(Style.ui.label(Juniors.grade_name(run, id), 24, Style.palette.accent))
	about.add_child(note(Text.label("junior_role_" + info.role), null, 21))
	about.add_child(note(_progress(id, mentor), Style.palette.muted, 21))
	var choice: VBoxContainer = Style.ui.vbox(8)
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(choice)
	choice.add_child(Style.ui.label(Text.label("junior_mentor"), 22, Style.palette.accent))
	var names := GridContainer.new()
	names.columns = ACROSS
	names.add_theme_constant_override("h_separation", 8)
	names.add_theme_constant_override("v_separation", 8)
	choice.add_child(names)
	for who: String in run.roster:
		names.add_child(_toggle("Mentor_%s_%s" % [id, who], Catalog.disciple(who).short, who == mentor.id, func() -> bool: return _give(id, who)))
	var goes: bool = run.juniors[id].active
	var along: HBoxContainer = Style.ui.hbox(14)
	choice.add_child(along)
	var room: bool = goes or Juniors.has_room(run, mentor.id)
	var send: Button = _toggle("Goes_" + id, Text.label("junior_goes" if goes else "junior_stays"), goes, func() -> bool: return Juniors.send(run, id, not goes))
	send.disabled = not room
	along.add_child(send)
	if not room:
		along.add_child(Style.ui.label(Text.format("junior_no_room", {"mentor": mentor.short, "most": Juniors.most()}), 21, Style.palette.warn))
	return row


func _give(id: String, to: String) -> bool:
	var given: bool = Juniors.assign(run, id, to)
	if given:
		reassigned.emit(id)
	return given


func _progress(id: String, mentor: Dictionary) -> String:
	if Juniors.held_back(run, id) and Juniors.ceiling(run, id) < Catalog.realms().size() - 1:
		return Text.format("junior_held_back", {"mentor": mentor.short, "realm": Catalog.realms()[run.realm_of(mentor.id)].name})
	var at: int = Juniors.grade(run, id)
	if int(run.juniors[id].served) >= Juniors.needed(at) and at < Juniors.ceiling(run, id):
		return Text.label("junior_ready")
	return Text.format("junior_progress_last" if at == Catalog.realms().size() - 1 else "junior_progress", {"served": int(run.juniors[id].served), "need": Juniors.needed(at)})


## A button that stays down while `on`, and keeps the hand where it was.
func _toggle(called: String, words: String, on: bool, does: Callable) -> Button:
	var button: Button = Style.ui.button(words, Callable(), false, 21)
	button.name = called
	button.toggle_mode = true
	button.button_pressed = on
	if on:
		button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
	button.pressed.connect(func() -> void:
		main.sound.cue("click")
		if does.call():
			changed.emit()
		refresh()
		_back_to.call_deferred(called))
	return button


func _back_to(called: String) -> void:
	var button: Button = body.find_child(called, true, false)
	if button != null and not button.disabled:
		button.grab_focus()
