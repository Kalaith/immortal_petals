extends "res://scripts/presentation/sect/panel.gd"
## The alchemy pavilion, the forge and the guest lodge: a ruin to rebuild
## first, then the one thing each is for.

const Flasks = preload("res://scripts/rules/flasks.gd")
const Armoury = preload("res://scripts/presentation/world/armoury.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
## The marks of a tempering, by grade of steel.
const GRADE_COLORS: Array[Color] = [Color("ff9a4c"), Color("8fd6ff"), Color("ffe08a")]
## How far along each weapon the page looks, and from how far away.
const ON_THE_REST: Dictionary = {"axe": Vector2(0.52, 0.87), "jian": Vector2(0.45, 0.82), "glaive": Vector2(0.95, 1.05), "fans": Vector2(0.44, 1.5), "greatsabre": Vector2(0.5, 1.0)}
## More weapons than this, and the page rolls.
const ON_A_PAGE: int = 5

signal raised(id: String)
signal healed(id: String)
## Her weapon has become a finer steel.
signal regraded(id: String)

var place: String


func _init(owner_main: Node, place_id: String) -> void:
	super(owner_main)
	place = place_id
	title = Text.label("place_" + place)
	wide = Vector2(1500, 860) if place == "forge" else Vector2(1180, 860) if place == "alchemy" and int(run.buildings.alchemy) > 0 else Vector2(980, 620)


func fill() -> void:
	if int(run.buildings[place]) == 0:
		var cost: Dictionary = run.building_cost(place)
		body.add_child(note(Text.label(place + "_shut") + " " + brings(place)))
		_deal(Text.label("build"), cost, func() -> void:
			if run.build(place):
				main.sound.cue("build")
				changed.emit()
				raised.emit(place))
	else:
		body.add_child(note(Text.label(place + "_text")))
		match place:
			"alchemy":
				body.add_child(Style.ui.label(Text.format("alchemy_have", {"count": run.pills}), 28, Style.palette.accent))
				_deal(Text.label("alchemy_brew"), {"herbs": Balance.integer("pill_herbs")}, func() -> void:
					if run.brew_pill():
						main.sound.cue("cast")
						_done())
				_shelf()
			"forge":
				var long: bool = run.roster.size() > ON_A_PAGE
				if long:
					body.get_parent().get_parent().custom_minimum_size.y = 940
				body.add_child(note(Text.label("forge_edge"), Style.palette.muted, 21))
				var list: Container = long_list(body, long, 16)
				for id: String in run.roster:
					_weapon(id, list)
			"lodge":
				_beds()
	close_button()


## The flasks, each with how many stand ready and what it does.
func _shelf() -> void:
	body.add_child(Style.ui.spacer())
	body.add_child(note(Text.label("flask_shelf"), Style.palette.muted, 22))
	for id: String in Flasks.ids():
		_deal(Text.format("flask_brew", {"name": Text.label("flask_" + id), "count": Flasks.have(run, id)}), Flasks.cost(id), func() -> void:
			if Flasks.brew(run, id):
				main.sound.cue("cast")
				_done())
		var row: HBoxContainer = body.get_child(-1)
		(row.get_child(0) as Button).disabled = not Flasks.can_brew(run, id)
		row.add_child(note(flask_words(id), Style.palette.good, 20))


static func flask_words(id: String) -> String:
	var rule: Dictionary = Balance.dict("flasks." + id)
	return Text.format("flask_%s_note" % id, {"at": roundi(float(rule.get("at", 0.0)) * 100.0), "heals": roundi(float(rule.get("heals", 0.0)) * 100.0), "spirit": int(rule.get("spirit", 0)), "element_time": roundi((float(rule.get("element_time", 1.0)) - 1.0) * 100.0)})


func _done() -> void:
	changed.emit()
	refresh()


## A button with its price beside it, shut while it cannot be paid.
func _deal(words: String, cost: Dictionary, action: Callable) -> void:
	var row: HBoxContainer = Style.ui.hbox(20)
	var button: Button = Style.ui.button(words, action, true)
	button.custom_minimum_size.x = 340
	button.disabled = not run.can_pay(cost)
	row.add_child(button)
	row.add_child(Style.ui.label(Text.format("cost_line", {"cost": cost_words(cost)}), 23, Style.palette.text if run.can_pay(cost) else Style.palette.bad))
	body.add_child(row)


## A disciple's weapon as it is now, brighter with every tempering, and the
## next tempering beside it.
func _weapon(id: String, list: Container) -> void:
	var cost: Dictionary = run.temper_cost(id)
	var level: int = int(run.roster[id].temper)
	var most: int = Balance.integer("temper.max")
	var per_grade: int = Balance.integer("temper.grade")
	var row: HBoxContainer = Style.ui.hbox(28)
	var rest := PanelContainer.new()
	rest.add_theme_stylebox_override("panel", Style.ui.box(Color("3a2024"), Color("8a5a3a"), 10, 6))
	rest.add_child(_on_the_rest(id, level))
	row.add_child(rest)
	var words: VBoxContainer = Style.ui.vbox(8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: HBoxContainer = Style.ui.hbox(18)
	head.add_child(Style.ui.label(Catalog.disciple(id).name, 28, Style.palette.accent))
	var steel: Label = Style.ui.label(Text.label("forge_untempered") if level == 0 else Text.format("forge_level", {"grade": Text.label("forge_grade_%d" % ((level - 1) / per_grade)), "level": level, "most": most}), 21)
	steel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(steel)
	words.add_child(head)
	var tally: HBoxContainer = Style.ui.hbox(8)
	for step in most:
		if step > 0 and step % per_grade == 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 8
			tally.add_child(gap)
		var tone: Color = GRADE_COLORS[step / per_grade]
		var mark := Panel.new()
		mark.custom_minimum_size = Vector2(20, 20)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.add_theme_stylebox_override("panel", Style.ui.box(tone if step < level else Color("15121f"), tone.darkened(0.25), 9, 0))
		tally.add_child(mark)
	words.add_child(tally)
	if not Edges.of(id).is_empty() and level >= Balance.integer("temper.edge"):
		_edges(id, words)
	row.add_child(words)
	var offer: VBoxContainer = Style.ui.vbox(6)
	offer.alignment = BoxContainer.ALIGNMENT_CENTER
	offer.custom_minimum_size.x = 330
	if cost.is_empty():
		offer.add_child(Style.ui.label(Text.label("forge_done"), 26, Style.palette.good))
	else:
		var button: Button = Style.ui.button(Text.label("forge_temper"), func() -> void:
			if run.temper(id):
				main.sound.cue("clash")
				if run.grade_of(level + 1) != run.grade_of(level):
					regraded.emit(id)
				_done(), true)
		var block: String = run.temper_block(id)
		button.disabled = not block.is_empty()
		offer.add_child(button)
		var gain: int = roundi(float(Balance.list("temper.power")[level]) * 100.0)
		offer.add_child(Style.ui.label(Text.format("forge_land", {"count": run.temper_lands(id)}) if block == "land" else Text.format("forge_gain", {"gain": gain}), 21, Style.palette.accent if block == "land" else Style.palette.good))
		offer.add_child(Style.ui.label(Text.format("cost_line", {"cost": cost_words(cost)}), 21, Style.palette.text if run.can_pay(cost) else Style.palette.bad))
	row.add_child(offer)
	list.add_child(row)


## Her two edges side by side, and what the one in hand or looked at does.
func _edges(id: String, into: Container) -> void:
	var chosen: String = Edges.chosen(run, id)
	var at_rest: String = Text.label("forge_edge_first") if chosen.is_empty() else Edges.find(id, chosen).text
	var told: Label = note(at_rest, Style.palette.good if chosen.is_empty() else Style.palette.muted, 19)
	var price: Dictionary = Edges.cost(run, id)
	var row: HBoxContainer = Style.ui.hbox(10)
	for edge: Dictionary in Edges.of(id):
		var button: Button = Style.ui.button(edge.name, func() -> void:
			if Edges.choose(run, id, edge.id):
				main.sound.cue("clash", 1.3)
				regraded.emit(id)
				_done(), false, 20)
		var block: String = Edges.block(run, id, edge.id)
		button.disabled = block == "cost"
		if block == "same":
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var meaning: String = edge.text + ("" if price.is_empty() or block == "same" else "  " + Text.format("cost_line", {"cost": cost_words(price)}))
		button.tooltip_text = meaning
		for looked: Signal in [button.focus_entered, button.mouse_entered]:
			looked.connect(func() -> void: told.text = meaning)
		for left: Signal in [button.focus_exited, button.mouse_exited]:
			left.connect(func() -> void: told.text = at_rest)
		row.add_child(button)
	into.add_child(row)
	into.add_child(told)


## The weapon laid on its side in firelight.
func _on_the_rest(id: String, level: int) -> Control:
	var info: Dictionary = Catalog.disciple(id)
	var stage := ModelStage.new(Vector2(430, 124), 26.0)
	stage.ambient(Color("c9b4b8"), 0.55)
	stage.lamp(Vector3(-0.7, 0.5, 0), Color("ffd9a8"), 0.6)
	var made: Node3D = Buildings.node(Armoury.piece(info.weapon, Color(info.look.glow), Color(info.look.trim), 0.02 + 0.045 * level, run.grade_of(level), Edges.place(id, Edges.chosen(run, id))), false)
	made.rotation.y = PI * 0.5
	stage.show_model(made)
	if info.weapon == "fans":
		var other: Node3D = made.duplicate()
		other.position.x = 0.5
		stage.pivot.add_child(other)
	var view: Vector2 = ON_THE_REST[info.weapon]
	stage.aim(Vector3(view.x - 0.1 * view.y, 0.12 * view.y, view.y), Vector3(view.x, 0.0, 0))
	return stage


func _beds() -> void:
	if run.guests.is_empty():
		body.add_child(note(Text.label("lodge_empty"), Style.palette.muted))
	for id: String in run.guests:
		var who: String = Catalog.disciple(id).name
		body.add_child(note(Text.format("lodge_guest", {"name": who})))
		_deal(Text.format("lodge_heal", {"name": who}), {"herbs": Balance.integer("heal_herbs")}, func() -> void:
			if run.heal(id):
				main.sound.cue("bell")
				changed.emit()
				healed.emit(id))
