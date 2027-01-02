extends "res://scripts/presentation/sect/panel.gd"
## The juniors, each on a line of her own: what she carries, how far she has come, whom she learns
## from and whether she goes along. Opened from the training yard.
const Juniors = preload("res://scripts/rules/juniors.gd")
## A junior has another mentor, whose colour she wears from now on.
signal reassigned(id: String)

## More than this, and the lines roll.
const ON_A_PAGE: int = 6
## Mentors side by side.
const ACROSS: int = 5


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("juniors_title")
	wide = Vector2(1360, 860)


func fill() -> void:
	body.add_child(note(Text.label("juniors_text"), Style.palette.muted, 21))
	var lines: Container = long_list(body, run.juniors.size() > (ON_A_PAGE if run.roster.size() <= ACROSS else ON_A_PAGE - 2), 12)
	for id: String in run.juniors:
		lines.add_child(_line(id))
	close_button()


func _line(id: String) -> Control:
	var info: Dictionary = Catalog.junior(id)
	var mentor: Dictionary = Catalog.disciple(Juniors.mentor(run, id))
	var row: HBoxContainer = Style.ui.hbox(20)
	row.add_child(portrait(id, Vector2(92, 96), true))
	var about: VBoxContainer = Style.ui.vbox(2)
	about.custom_minimum_size.x = 590
	row.add_child(about)
	var called: HBoxContainer = Style.ui.hbox(16)
	about.add_child(called)
	called.add_child(Style.ui.heading(info.name, 27))
	var grade: Label = Style.ui.label(Juniors.grade_name(run, id), 21, Style.palette.accent)
	grade.size_flags_vertical = Control.SIZE_SHRINK_END
	called.add_child(grade)
	about.add_child(note(Text.label("junior_role_" + info.role), null, 19))
	var far: HBoxContainer = Style.ui.hbox(12)
	about.add_child(far)
	far.add_child(_steps(id))
	var hurt: bool = Juniors.is_hurt(run, id)
	var stands: Label = Style.ui.label(Text.format("junior_resting", {"count": int(run.juniors[id].hurt)}) if hurt else _progress(id, mentor), 19, Style.palette.warn if hurt else Style.palette.muted)
	# A long one takes a second line, and leaves the mentors under each other.
	stands.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	far.add_child(stands)
	var choice: VBoxContainer = Style.ui.vbox(6)
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(choice)
	var names := GridContainer.new()
	names.columns = ACROSS
	names.add_theme_constant_override("h_separation", 8)
	names.add_theme_constant_override("v_separation", 6)
	choice.add_child(names)
	for who: String in run.roster:
		names.add_child(_toggle("Mentor_%s_%s" % [id, who], Catalog.disciple(who).short, who == mentor.id, func() -> bool: return _give(id, who)))
	var goes: bool = run.juniors[id].active
	var along: HBoxContainer = Style.ui.hbox(14)
	choice.add_child(along)
	var room: bool = goes or Juniors.has_room(run, mentor.id)
	var send: Button = _toggle("Goes_" + id, Text.label(("junior_goes_later" if hurt else "junior_goes") if goes else "junior_stays"), goes, func() -> bool: return Juniors.send(run, id, not goes))
	# Hurt, she may give up her place to another, and takes it again when she is well.
	send.disabled = not room or (hurt and not goes)
	along.add_child(send)
	if not room:
		along.add_child(Style.ui.label(Text.format("junior_no_room", {"mentor": mentor.short, "most": Juniors.most()}), 20, Style.palette.warn))
	return row


## One mark for each expedition her grade takes, filled for those behind her.
func _steps(id: String) -> Control:
	var marks: HBoxContainer = Style.ui.hbox(4)
	marks.name = "Steps_" + id
	var need: int = Juniors.needed(Juniors.grade(run, id))
	for index in need:
		var one := ColorRect.new()
		one.custom_minimum_size = Vector2(maxf(96.0 / need - 4.0, 6.0), 10)
		one.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		one.color = Style.palette.accent if index < int(run.juniors[id].served) else Color(Style.palette.muted, 0.3)
		marks.add_child(one)
	return marks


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
		# Under the hand it still shows that it is the one chosen.
		var held: StyleBoxFlat = Style.ui.button_box("pressed", true)
		held.set_border_width_all(3)
		held.border_color = Style.palette.accent
		button.add_theme_stylebox_override("focus", held)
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
