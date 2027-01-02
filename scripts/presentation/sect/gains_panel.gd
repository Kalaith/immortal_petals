extends "res://scripts/presentation/sect/panel.gd"
## What an expedition brought home; or, once the last gate is open, how the
## sect stands at the end of its story.
const Chapters = preload("res://scripts/rules/chapters.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Wounds = preload("res://scripts/rules/battle/wounds.gd")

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
		_tell_wounds(facts)
		_ways_on()
		return
	facts.add_child(note(Text.format("gains_kos", {"kos": gains.kos, "streak": gains.best_streak, "minutes": int(gains.seconds) / 60, "seconds": int(gains.seconds) % 60})))
	facts.add_child(note(Text.format("gains_qi", {"name": Catalog.disciple(gains.leader).name, "qi": gains.qi, "share": roundi(gains.qi * Balance.number("qi.sister_share"))})))
	var risen: PackedStringArray = []
	for id: String in gains.get("stages", {}):
		risen.append(Text.format("gains_stage", {"name": Catalog.disciple(id).name, "stage": Cultivation.stage_name(run.realm_of(id), int(gains.stages[id])), "realm": Catalog.realms()[run.realm_of(id)].name}))
	if not risen.is_empty():
		facts.add_child(note("   ".join(risen), Style.palette.accent))
	for id: String in gains.get("stages", {}):
		if run.realm_of(id) == Catalog.realms().size() - 1 and int(gains.stages[id]) == Catalog.realms()[-1].marks.size():
			facts.add_child(note(Text.format("gains_perfect", {"name": Catalog.disciple(id).name}), Style.palette.accent, 28))
	if not gains.won:
		_tell_wounds(facts)
		facts.add_child(note(Text.label("gains_lost_note"), Style.palette.muted))
	else:
		facts.add_child(note(Text.format("gains_store", {"cost": cost_words(gains)}), Style.palette.good))
	if gains.has("cache") and gains.cache is Dictionary:
		facts.add_child(note(Text.format("gains_cache", {"cost": cost_words(gains.cache)}), Style.palette.good))
	if gains.won and not gains.get("found", {}).is_empty():
		facts.add_child(note(Text.format("gains_found", {"cost": cost_words(gains.found)}), Style.palette.good))
	if gains.won and not gains.get("vows", []).is_empty():
		facts.add_child(note(Text.format("gains_vows", {"vows": ", ".join(gains.vows.map(func(vow: String) -> String: return Text.label("vow_" + vow)))}), Style.palette.accent))
	if gains.won and int(gains.honour) > 0:
		facts.add_child(note(Text.format(("gains_honour_mirror" if Catalog.territory(gains.land).has("mirror") else "gains_honour_climb") if Catalog.territory(gains.get("land", "")).get("job", "") == "ladder" else "gains_honour", {"count": gains.honour}), Style.palette.accent))
	for id: String in gains.treasures if gains.won else []:
		var found: Dictionary = Catalog.treasure(id)
		facts.add_child(note(Text.format("gains_treasure", {"name": found.name, "text": found.text}), Style.palette.accent))
	for id: String in gains.get("lost", {}):
		facts.add_child(note(Text.format("gains_junior_lost", {"name": Catalog.junior(id).name, "land": Catalog.territory(gains.lost[id].land).name, "mentor": Catalog.disciple(gains.lost[id].mentor).name}), Style.palette.bad, 28))
	for id: String in gains.get("hurt", {}):
		facts.add_child(note(Text.format("gains_junior_" + gains.hurt[id], {"name": Catalog.junior(id).name, "short": Catalog.junior(id).short}), Style.palette.warn))
	for id: String in gains.get("well", []):
		facts.add_child(note(Text.format("gains_junior_well", {"name": Catalog.junior(id).name}), Style.palette.good))
	for id: String in gains.get("grown", {}):
		facts.add_child(note(Text.format("gains_junior_through" if gains.grown[id] else "gains_junior_step", {"name": Catalog.junior(id).name, "grade": Juniors.grade_name(run, id)}), Style.palette.accent))
	for id: String in gains.get("juniors", []) if gains.won else []:
		facts.add_child(note(_found(id), Style.palette.accent, 28))
	for key in ["recruit", "guest"]:
		if not str(gains[key]).is_empty() and gains.won:
			facts.add_child(note(Text.format("gains_" + key, {"name": Catalog.disciple(gains[key]).name}), Style.palette.accent, 28))
	_ways_on()


## After a defeat: what felled her, and what answers it.
## Who of them found a junior, and where: it need not be whoever led.
func _found(id: String) -> String:
	var entry: Dictionary = run.juniors[id]
	return Text.format("gains_junior" if entry.active else "gains_junior_home", {"name": Catalog.junior(id).name, "mentor": Catalog.disciple(entry.mentor).name, "camp": Juniors.camp_of(id).name, "did": Text.label("junior_did_" + Catalog.junior(id).how)})


func _tell_wounds(facts: Container) -> void:
	var worst: Dictionary = Wounds.worst(gains.get("wounds", {}))
	if gains.won or worst.is_empty():
		return
	if worst.source == "ward":
		facts.add_child(note(Text.label("wounds_ward"), Style.palette.warn, 26))
		facts.add_child(note(Text.label("answer_ward"), null, 25))
		return
	facts.add_child(note(Text.format("gains_felled_most" if worst.share > 0.5 else "gains_felled_worst", {"what": Text.label("wounds_" + worst.source)}), Style.palette.warn, 26))
	facts.add_child(note(Text.label("answer_" + worst.source), null, 25))


func _ways_on() -> void:
	if gains.won:
		close_button(Text.label("gains_go_on"))
		return
	body.add_child(Style.ui.spacer())
	var row: HBoxContainer = Style.ui.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(row)
	row.add_child(Style.ui.button(Text.label("gains_again"), func() -> void: main.start_battle(gains.territory, gains.leader, gains.get("vows", []), int(gains.get("companies", 1))), true))
	row.add_child(Style.ui.button(Text.label("gains_go_on"), close))


func _tell_ending() -> void:
	body.add_child(note(Text.label("ending_text"), null, 26))
	var chapters: Array = Chapters.all()
	var over: int = Chapters.behind(run)
	if over > 0:
		var words: String = Text.format("ending_over", {"name": chapters[over - 1].name})
		if over < chapters.size():
			words += "  " + Text.format("ending_to_come" if Chapters.lands(chapters[over].id).is_empty() else "ending_next", chapters[over])
		body.add_child(note(words, Style.palette.accent, 26))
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
