extends "res://scripts/presentation/sect/panel.gd"
## The alchemy pavilion, the forge and the guest lodge: a ruin to rebuild
## first, then the one thing each is for.

signal raised(id: String)
signal healed(id: String)

var place: String


func _init(owner_main: Node, place_id: String) -> void:
	super(owner_main)
	place = place_id
	title = Text.label("place_" + place)
	wide = Vector2(980, 620)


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
			"forge":
				for id: String in run.roster:
					_weapon(id)
			"lodge":
				_beds()
	close_button()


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


func _weapon(id: String) -> void:
	var cost: Dictionary = run.temper_cost(id)
	var level: Dictionary = {"level": int(run.roster[id].temper), "most": Balance.integer("temper.max")}
	body.add_child(Style.ui.label("%s:  %s" % [Catalog.disciple(id).name, Text.format("forge_level", level)], 25))
	if cost.is_empty():
		body.add_child(note(Text.label("forge_done"), Style.palette.good, 22))
		return
	_deal(Text.label("forge_temper"), cost, func() -> void:
		if run.temper(id):
			main.sound.cue("clash")
			_done())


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
