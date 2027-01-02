extends "res://scripts/presentation/sect/panel.gd"
## The meditation hall: each disciple's realm, her qi and her own path. A
## breakthrough leaves the page: the screen shows it in the courtyard.

const Chapters = preload("res://scripts/rules/chapters.gd")
## More names than this, and the list rolls.
const ON_A_PAGE: int = 8

signal breaking(id: String, dao: String)

var who: String = ""


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("place_meditation")
	wide = Vector2(1480, 880)
	who = run.roster.keys()[0]
	for id: String in run.roster:
		if run.breakthrough_block(id).is_empty():
			who = id


func fill() -> void:
	var row: HBoxContainer = Style.ui.hbox(30)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var names: VBoxContainer = Style.ui.vbox(10)
	names.custom_minimum_size.x = 260
	row.add_child(names)
	var list: Container = long_list(names, run.roster.size() > ON_A_PAGE, 10)
	for id: String in run.roster:
		var button: Button = Style.ui.button(Catalog.disciple(id).name, func() -> void:
			who = id
			refresh(), id == who)
		list.add_child(button)
	if list == names:
		names.add_child(Style.ui.spacer())
	_hall(names)
	row.add_child(portrait(who, Vector2(400, 640)))
	var facts: VBoxContainer = Style.ui.vbox(12)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(facts)
	_facts(facts)


func _hall(column: VBoxContainer) -> void:
	if int(run.buildings.meditation) >= 2:
		column.add_child(note(Text.label("meditation_improved"), Style.palette.muted, 20))
	else:
		var cost: Dictionary = run.building_cost("meditation")
		column.add_child(note(Text.label("meditation_improve"), Style.palette.muted, 20))
		column.add_child(note(Text.format("cost_line", {"cost": cost_words(cost)}), null, 20))
		var button: Button = Style.ui.button(Text.label("improve"), func() -> void:
			if run.build("meditation"):
				main.sound.cue("build")
				changed.emit()
				refresh())
		button.disabled = not run.can_pay(cost)
		column.add_child(button)
	column.add_child(Style.ui.button(Text.label("close"), close))


func _facts(column: VBoxContainer) -> void:
	var info: Dictionary = Catalog.disciple(who)
	var mine: Dictionary = run.roster[who]
	var stats: Dictionary = run.stats(who)
	column.add_child(Style.ui.heading(info.name, 38))
	column.add_child(note(Text.format("age_line", {"title": info.title, "age": int(info.age)}), Style.palette.muted, 22))
	column.add_child(note(info.story, null, 22))
	column.add_child(Style.ui.label(Text.format("realm_now", {"realm": Catalog.realms()[int(mine.realm)].name, "stage": Cultivation.stage_name(int(mine.realm), run.stage_of(who))}), 30, Color(info.look.glow)))
	column.add_child(note(Text.format("stats_line", {"hp": roundi(stats.hp), "power": roundi(stats.power), "kos": int(mine.kos)}), null, 22))
	if not str(mine.dao).is_empty():
		var dao: Dictionary = Catalog.dao(who, mine.dao)
		column.add_child(note(Text.format("dao_have", {"name": dao.name, "text": dao.text}), Style.palette.accent, 22))
	var next: Dictionary = run.next_realm(who)
	if next.is_empty():
		column.add_child(note(Text.label("qi_peak"), Style.palette.muted))
		column.add_child(Style.ui.label(Text.format("qi_now", {"now": int(mine.qi)}), 22))
		_next_stage(column, stats)
		return
	column.add_child(Style.ui.label(Text.format("qi_line", {"now": int(mine.qi), "need": int(next.qi)}), 22))
	column.add_child(Style.ui.meter(float(mine.qi), float(next.qi), 400.0, Color(info.look.glow)))
	_next_stage(column, stats)
	var block: String = run.breakthrough_block(who)
	if block == "land" and Cultivation.lands_for_next(run, who) > 0 and int(mine.qi) >= int(next.qi):
		# Said already, of the next step.
		return
	if not block.is_empty():
		column.add_child(note(Text.format("need_" + block, {"count": int(next.captured) if block == "land" else int(next.pills), "realm": next.name, "name": _next_road()}), Style.palette.warn, 22))
		return
	if int(mine.realm) == 0:
		column.add_child(note(Text.format("breakthrough_opens", {"name": info.secret.name}), Style.palette.accent, 22))
	if str(mine.dao).is_empty():
		column.add_child(note(Text.label("dao_choose"), null, 22))
		for dao: Dictionary in info.daos:
			column.add_child(note(dao.text, Style.palette.muted, 21))
			column.add_child(Style.ui.button(Text.format("breakthrough_dao", {"name": dao.name}), func() -> void: breaking.emit(who, dao.id), true))
	else:
		column.add_child(Style.ui.button(Text.format("breakthrough", {"realm": next.name}), func() -> void: breaking.emit(who, ""), true))


## The land that could be taken next.
func _next_road() -> String:
	var ahead: Array = Chapters.open_lands(run)
	return "" if ahead.is_empty() else ahead[0].name


## What the next stage of her realm will bring, and when.
func _next_stage(column: VBoxContainer, stats: Dictionary) -> void:
	var stage: int = run.stage_of(who)
	var marks: Array = Cultivation.marks(run, who)
	if marks.is_empty():
		return
	if stage >= marks.size():
		column.add_child(note(Text.label("stage_last" if run.next_realm(who).is_empty() else "stage_full"), Style.palette.muted, 21))
		return
	var lands: int = Cultivation.lands_for_next(run, who)
	if lands > 0 and int(run.roster[who].qi) >= int(marks[stage]):
		column.add_child(note(Text.format("stage_lands", {"stage": Cultivation.stage_name(run.realm_of(who), stage + 1), "need": lands, "name": _next_road()}), Style.palette.warn, 21))
		return
	var then: Dictionary = run.stats_at(who, stage + 1)
	column.add_child(note(Text.format("stage_next", {"need": int(marks[stage]), "stage": Cultivation.stage_name(run.realm_of(who), stage + 1), "hp": roundi((then.hp / stats.hp - 1.0) * 100.0), "power": roundi((then.power / stats.power - 1.0) * 100.0)}), Style.palette.muted, 21))
