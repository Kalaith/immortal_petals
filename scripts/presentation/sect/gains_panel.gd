extends "res://scripts/presentation/sect/panel.gd"
## What an expedition brought home; or, once the last gate is open, how the
## sect stands at the end of its story.

var gains: Dictionary
var ending: bool


func _init(owner_main: Node, result: Dictionary, last: bool = false) -> void:
	super(owner_main)
	gains = result
	ending = last
	wide = Vector2(1000, 700)
	if ending:
		title = Text.label("ending_title")
	elif gains.has("trial"):
		title = Text.label("gains_trial_won" if gains.won else "gains_trial_lost")
	else:
		title = Text.format("gains_won" if gains.won else "gains_lost", {"land": Catalog.territory(gains.territory).name})


func fill() -> void:
	if ending:
		_tell_ending()
		close_button(Text.label("ending_stay"))
		return
	var row: HBoxContainer = Style.ui.hbox(30)
	body.add_child(row)
	row.add_child(portrait(gains.leader, Vector2(300, 420), false))
	var facts: VBoxContainer = Style.ui.vbox(14)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(facts)
	if gains.has("trial"):
		facts.add_child(note(Text.format("gains_trial_%s_note" % ("won" if gains.won else "lost"), {"name": Catalog.disciple(gains.leader).name}), null, 27))
		close_button(Text.label("gains_go_on"))
		return
	facts.add_child(note(Text.format("gains_kos", {"kos": gains.kos, "streak": gains.best_streak, "minutes": int(gains.seconds) / 60, "seconds": int(gains.seconds) % 60})))
	facts.add_child(note(Text.format("gains_qi", {"name": Catalog.disciple(gains.leader).name, "qi": gains.qi, "share": roundi(gains.qi * Balance.number("qi.sister_share"))})))
	if not gains.won:
		facts.add_child(note(Text.label("gains_lost_note"), Style.palette.muted))
	else:
		facts.add_child(note(Text.format("gains_store", {"cost": cost_words(gains)}), Style.palette.good))
	if gains.has("cache") and gains.cache is Dictionary:
		facts.add_child(note(Text.format("gains_cache", {"cost": cost_words(gains.cache)}), Style.palette.good))
	if gains.won and not gains.get("vows", []).is_empty():
		facts.add_child(note(Text.format("gains_vows", {"vows": ", ".join(gains.vows.map(func(vow: String) -> String: return Text.label("vow_" + vow)))}), Style.palette.accent))
	if gains.won and int(gains.honour) > 0:
		facts.add_child(note(Text.format("gains_honour", {"count": gains.honour}), Style.palette.accent))
	for id: String in gains.treasures if gains.won else []:
		var found: Dictionary = Catalog.treasure(id)
		facts.add_child(note(Text.format("gains_treasure", {"name": found.name, "text": found.text}), Style.palette.accent))
	for key in ["recruit", "guest"]:
		if not str(gains[key]).is_empty() and gains.won:
			facts.add_child(note(Text.format("gains_" + key, {"name": Catalog.disciple(gains[key]).name}), Style.palette.accent, 28))
	close_button(Text.label("gains_go_on"))


func _tell_ending() -> void:
	body.add_child(note(Text.label("ending_text"), null, 26))
	var row: HBoxContainer = Style.ui.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(row)
	for id: String in run.roster:
		row.add_child(portrait(id, Vector2(280, 330)))
	for id: String in run.roster:
		body.add_child(note(Text.format("ending_line", {"name": Catalog.disciple(id).name, "realm": Catalog.realms()[run.realm_of(id)].name, "kos": int(run.roster[id].kos)}), null, 23))
	for id: String in run.Ascension.gone(run):
		body.add_child(note(Text.format("ending_gone", {"name": Catalog.disciple(id).name}), Style.palette.accent, 23))
	body.add_child(note(Text.format("ending_battles", {"count": run.battles}), Style.palette.muted, 23))
