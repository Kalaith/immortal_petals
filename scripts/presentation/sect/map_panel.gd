extends "res://scripts/presentation/sect/panel.gd"
## The map table: choose a land, choose who leads, set out.
const Aims = preload("res://scripts/rules/aims.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const RegionMap = preload("res://scripts/presentation/sect/region_map.gd")
const Returns = preload("res://scripts/rules/returns.gd")
const Friends = preload("res://scripts/rules/battle/friends.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Flasks = preload("res://scripts/rules/flasks.gd")
const WorkshopPanel = preload("res://scripts/presentation/sect/workshop_panel.gd")
const Party = preload("res://scripts/rules/party.gd")
const Training = preload("res://scripts/rules/training.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")

## To the annals, which lie by the map.
signal to_annals

var land: String = ""
var leader: String = ""
## Taken for the next expedition to a land already held.
var vows: Array = []
## Into how many companies they split on a land that allows it.
var companies: int = 1
var _leaders: Array[Button] = []
var _vow_buttons: Dictionary = {}
var _side: VBoxContainer
var _foot: VBoxContainer
var _map: RegionMap
var _go: Button
## Names side by side once there are too many for a line each.
const ACROSS: int = 5
## With more than these to lead, they stand in a grid by their short names.
const ROOM: int = 3
## The width of what stands beside the map.
const SIDE: float = 640.0


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("map_title")
	wide = Vector2(1560, 1000)
	land = Catalog.territories()[0].id
	# The newest road; one still to be won before one already held.
	for entry: Dictionary in Catalog.territories():
		if run.territory_block(entry.id) != "land" and (not run.captured.has(entry.id) or run.captured.has(land)):
			land = entry.id
	if run.territory_block(Catalog.trial().id).is_empty():
		land = Catalog.trial().id
	_propose()


## The strongest disciple the land would admit, or whoever is nearest to it when it
## admits nobody. One already chosen stays if she may lead there.
func _propose() -> void:
	if not leader.is_empty() and (land.is_empty() or run.territory_block(land, leader) != "realm"):
		return
	var all: Array = run.roster.keys()
	var fit: Array = all.filter(func(id: String) -> bool: return land.is_empty() or run.territory_block(land, id) != "realm")
	var best: String = Aims.nearest(run) if fit.is_empty() else ""
	for id: String in fit:
		if best.is_empty() or run.stats(id).power * run.stats(id).hp > run.stats(best).power * run.stats(best).hp:
			best = id
	leader = best


func fill() -> void:
	var row: HBoxContainer = Style.ui.hbox(32)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	_map = RegionMap.new(run, land)
	_map.settled.connect(func() -> void: (_leader_button() if _go.disabled else _go).grab_focus())
	_map.chosen.connect(func(id: String) -> void:
		land = id
		vows = []
		_propose()
		_tell())
	_map.turned.connect(func() -> void:
		land = _map.picked
		vows = []
		_propose()
		_tell())
	row.add_child(_map)
	var beside: VBoxContainer = Style.ui.vbox(12)
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	beside.custom_minimum_size.x = SIDE
	row.add_child(beside)
	# What is to be settled may be more than the page holds; setting out never rolls away.
	_side = long_list(beside, true, 10)
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_foot = Style.ui.vbox(12)
	beside.add_child(_foot)
	_tell()


func _tell() -> void:
	for child in _side.get_children() + _foot.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	if land.is_empty():
		_tell_nothing()
		return
	var info: Dictionary = Catalog.territory(land)
	var held: bool = run.captured.has(land)
	var climb: bool = info.has("trial")
	_side.add_child(Style.ui.heading(info.name, 36))
	_side.add_child(note(Text.label("map_trial") if climb else Text.label("map_held") if held else Text.format("map_rival", {"rival": info.rival}), Color("8fb8ff") if held else Style.palette.warn, 22))
	if not held:
		_side.add_child(note(info.blurb))
	var spoils: Dictionary = {}
	for key in ["stones", "herbs", "iron"]:
		spoils[key] = roundi(float(info.rewards[key]) * Returns.share(held, vows))
	_side.add_child(note(Text.label("map_trial_note") if climb else Text.format("map_spoils", {"cost": cost_words(spoils)}), Style.palette.muted, 22))
	if held and run.has_unfinished_business(land):
		_side.add_child(note(Text.label("map_business"), Style.palette.accent, 22))
	var returns: String = Returns.waiting(run, land)
	var many: bool = Party.has_choice(run)
	var named: Dictionary = Catalog.officer(returns)
	if named.is_empty():
		named = Catalog.officer(info.get("commander", {}).get("officer", ""))
	for hold: Dictionary in info.strongholds:
		# With so many names below, a land won before tells only what is new there.
		if many and held and not hold.get("optional", false):
			continue
		var key: String = Holdings.words(land, hold, returns)
		var words: String = Text.format(key, {"name": named.get("name", "")}) if not key.is_empty() else ""
		words = ".  ".join([words, Juniors.rumour(run, land, hold.id)].filter(func(part: String) -> bool: return not part.is_empty()))
		if words.is_empty():
			continue
		_side.add_child(note("%s:  %s" % [hold.name, words], Style.palette.muted, 19))
	if held:
		_offer_vows()
	_side.add_child(Style.ui.spacer())
	_side.add_child(Style.ui.label(Text.label("map_leader"), 26, Style.palette.accent))
	var group := ButtonGroup.new()
	_leaders.clear()
	# A land already held has vows to show: the names stand side by side.
	var short: bool = many or run.roster.size() > ROOM
	var names: Container = _rows() if short else Style.ui.hbox(10) if held else Style.ui.vbox(12)
	_side.add_child(names)
	for id: String in run.roster:
		var who: Dictionary = Catalog.disciple(id)
		var button: Button = Style.ui.button(who.short if short else who.name if held else "%s,  %s" % [who.name, Catalog.realms()[run.realm_of(id)].name], Callable(), false, 21 if held or short else 24)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = id == leader
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = who.style
		if id == leader:
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.pressed.connect(func() -> void:
			leader = id
			_tell()
			_focus_leader.call_deferred())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_child(button)
		_leaders.append(button)
	var lead: Dictionary = Catalog.disciple(leader)
	_side.add_child(note(Text.format("map_party_leads", {"name": lead.name, "realm": Catalog.realms()[run.realm_of(leader)].name, "style": lead.style}) if short else lead.style, Style.palette.muted, 21))
	if many and not vows.has("alone"):
		_offer_party()
	_tell_joint(vows.has("alone") or info.get("job", "") == "ladder")
	if info.get("job", "") == "ladder":
		_side.add_child(note(Text.label("map_climbers"), Color("8fb8ff"), 21))
	elif not climb:
		var lands: int = Friends.of(run, info).size()
		_side.add_child(note(Text.format(("map_friend" if lands == 1 else "map_friends") if lands > 0 else "map_chosen" if many and not vows.has("alone") else "map_companions" if run.roster.size() > 1 and not held else "map_company", {"count": run.company(), "lands": lands, "rank": run.training, "most": Training.most()}), Color("8fb8ff"), 21))
	_offer_companies()
	var along: Array = Juniors.travelling(run, leader, land, vows)
	if not along.is_empty():
		_side.add_child(note(Text.format("map_juniors", {"names": ", ".join(along.map(func(one: Dictionary) -> String: return Text.format("junior_with", {"name": Catalog.junior(one.id).short, "role": Text.label("junior_short_" + one.role), "mentor": Catalog.disciple(one.mentor).short})))}), Color("8fb8ff"), 21))
	var resting: Array = [] if climb or vows.has("alone") else Juniors.at_home_hurt(run, leader)
	if not resting.is_empty():
		_side.add_child(note(Text.format("map_juniors_hurt", {"names": ", ".join(resting.map(func(id: String) -> String: return Catalog.junior(id).short))}), Style.palette.warn, 21))
	if not run.flasks.is_empty() and not climb:
		_offer_flask()
	var block: String = run.territory_block(land, leader)
	if not block.is_empty():
		var between: PackedStringArray = []
		for id: String in info.get("needs", {}).get("captured", []):
			if not run.captured.has(id):
				between.append(Catalog.territory(id).name)
		_side.add_child(note(Text.format("map_need_" + ("peak" if climb else block), {"lands": ", ".join(between), "name": Catalog.disciple(leader).name, "realm": Catalog.realms()[Catalog.highest_realm() if climb else int(Catalog.territory(land).needs.realm)].name}), Style.palette.bad, 22))
		if block == "realm":
			_side.add_child(note(lack_words(leader, Aims.lack(run, leader)), Style.palette.accent, 21))
	if not along.is_empty():
		# By the button, where it cannot roll out of sight.
		_foot.add_child(note(_danger(), Style.palette.warn, 21))
	var row: HBoxContainer = Style.ui.hbox(14)
	var go: Button = Style.ui.button(Text.format("map_again" if held else "map_climb" if climb else "map_depart", {"share": roundi(Returns.share(held, vows) * 100.0)}), _depart, true)
	go.disabled = not block.is_empty()
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	_go = go
	row.add_child(Style.ui.button(Text.label("map_annals"), func() -> void: to_annals.emit()))
	row.add_child(Style.ui.button(Text.label("close"), close))
	_foot.add_child(row)
	_map.lead_to(_leader_button())
	go.focus_neighbor_left = go.get_path_to(_map.button_for(land))


## What the juniors who go along risk, told before they do.
static func _danger() -> String:
	var rule: Dictionary = Balance.dict("battle.peril")
	return Text.format("map_juniors_danger", {"seconds": roundi(float(rule.window)), "share": roundi(float(rule.fatal) * 100.0)})


func _rows() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = ACROSS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	return grid


## What she and those going with her can cast together, where sisters answer.
func _tell_joint(alone: bool) -> void:
	var names: PackedStringArray = []
	for id: String in Party.of(run, leader) if not alone else []:
		var pair: String = Bonds.key(leader, id)
		if Bonds.close(run, pair) and not Catalog.pair(pair).is_empty():
			names.append("%s (%s)" % [Catalog.pair(pair).name, Catalog.disciple(id).short])
	if not names.is_empty():
		_side.add_child(note(Text.format("map_joint", {"names": ", ".join(names)}), Style.palette.good, 21))


## Together, or by two or three roads at once; or why there is no choice.
func _offer_companies() -> void:
	var most: int = Companies.most(run, land, leader, vows)
	if most < 2:
		var why: String = Companies.why_not(run, land, leader, vows)
		# Somebody by herself has nobody to part from, and a climb says who goes.
		if run.roster.size() > 1 and why not in ["", "ladder"]:
			_side.add_child(note(Text.format("map_together_" + why, {"realm": Catalog.realms()[int(Catalog.territory(land).needs.realm)].name}), Style.palette.muted, 21))
		return
	var row: HBoxContainer = Style.ui.hbox(8)
	_side.add_child(row)
	var taken: int = mini(companies, most)
	for count in range(1, most + 1):
		var button: Button = Style.ui.button(Text.label("map_split_%d" % count), func() -> void:
			companies = count
			_tell()
			_side.find_child("Split_%d" % count, true, false).grab_focus.call_deferred(), false, 19)
		button.name = "Split_%d" % count
		button.toggle_mode = true
		button.button_pressed = taken == count
		if taken == count:
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	if taken > 1:
		var roads: Array = Catalog.territory(land).companies
		var who: Array = [leader] + Companies.others(run, land, leader)
		_side.add_child(note(Text.format("map_split", {"roads": ", ".join(range(taken).map(func(at: int) -> String: return Text.format("map_split_road", {"name": Catalog.disciple(who[at]).short, "road": roads[at].road})))}), Color("8fb8ff"), 20))


## Which of the flasks goes along: pressed again, it stays at home.
func _offer_flask() -> void:
	var row: HBoxContainer = Style.ui.hbox(8)
	row.add_child(Style.ui.label(Text.label("flask_title"), 22, Style.palette.accent))
	_side.add_child(row)
	for id: String in Flasks.ids():
		if Flasks.have(run, id) < 1:
			continue
		var block: String = Flasks.block(run, land, vows, id)
		var taken: bool = run.flask == id and block.is_empty()
		var button: Button = Style.ui.button(Text.format("flask_brew", {"name": Text.label("flask_" + id), "count": Flasks.have(run, id)}), func() -> void:
			Flasks.pack(run, "" if run.flask == id else id)
			main.save()
			_tell()
			_side.find_child("Flask_" + id, true, false).grab_focus.call_deferred(), false, 19)
		button.name = "Flask_" + id
		button.toggle_mode = true
		button.button_pressed = taken
		button.disabled = not block.is_empty()
		button.tooltip_text = WorkshopPanel.flask_words(id) if block.is_empty() else Text.label("flask_block_" + block)
		if taken:
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)


## Whoever goes with the leader, when not everyone can: one more chosen takes
## the place of whoever was chosen longest ago.
func _offer_party() -> void:
	_side.add_child(Style.ui.label(Text.format("map_party", {"count": Party.most()}), 24, Style.palette.accent))
	var names: GridContainer = _rows()
	_side.add_child(names)
	var going: Array = Party.of(run, leader)
	for id: String in run.roster:
		if id == leader:
			continue
		var button: Button = Style.ui.button(Catalog.disciple(id).short, Callable(), false, 21)
		button.name = "Goes_" + id
		button.toggle_mode = true
		button.button_pressed = going.has(id)
		if going.has(id):
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = "%s, %s" % [Catalog.disciple(id).name, Catalog.realms()[run.realm_of(id)].name]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			Party.choose(run, leader, id)
			main.save()
			_tell()
			_side.find_child("Goes_" + id, true, false).grab_focus.call_deferred())
		names.add_child(button)


## Beside a page with no land on it yet.
func _tell_nothing() -> void:
	var chapter: Dictionary = Chapters.all().filter(func(one: Dictionary) -> bool: return one.id == _map.page)[0]
	_side.add_child(Style.ui.heading(chapter.title, 36))
	_side.add_child(note(Text.label("map_to_come" if Chapters.reached(run, chapter.id) else "map_not_reached"), Style.palette.muted))
	_side.add_child(Style.ui.spacer())
	_leaders.clear()
	_go = Style.ui.button(Text.label("close"), close)
	_foot.add_child(_go)
	_map.lead_to(_go)


## The shoulder buttons and the page keys turn the pages.
func _unhandled_input(event: InputEvent) -> void:
	var by: int = 0
	if event is InputEventJoypadButton and event.pressed:
		by = int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(event.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = int(event.keycode == KEY_PAGEDOWN) - int(event.keycode == KEY_PAGEUP)
	if by == 0:
		super(event)
		return
	get_viewport().set_input_as_handled()
	_map.turn(by)
	_refocus(0)


## The vows, each a button that stays down, and what the one
## under the hand means.
func _offer_vows() -> void:
	_side.add_child(Style.ui.label(Text.label("map_vows"), 24, Style.palette.accent))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_side.add_child(grid)
	var told: Label = note("", Style.palette.muted, 19)
	var kept: Array = run.vows_kept.get(land, [])
	var at_rest: String = "" if kept.is_empty() else Text.format("map_vows_kept", {"vows": ", ".join(kept.map(func(vow: String) -> String: return Text.label("vow_" + vow)))})
	told.text = at_rest
	told.custom_minimum_size.y = 26
	_vow_buttons.clear()
	for vow: String in Returns.vow_ids():
		if not Returns.offered(run, land, vow):
			continue
		var button: Button = Style.ui.button("%s  +%d%%" % [Text.label("vow_" + vow), roundi(Returns.worth([vow]) * 100.0)], Callable(), false, 19)
		button.toggle_mode = true
		button.button_pressed = vows.has(vow)
		if vows.has(vow):
			button.add_theme_stylebox_override("normal", Style.ui.button_box("pressed", true))
		button.disabled = vows.size() >= Returns.MOST and not vows.has(vow)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var meaning: String = Text.label("vow_%s_note" % vow)
		button.tooltip_text = meaning
		button.focus_entered.connect(func() -> void: told.text = meaning)
		button.mouse_entered.connect(func() -> void: told.text = meaning)
		button.mouse_exited.connect(func() -> void: told.text = at_rest)
		button.pressed.connect(func() -> void:
			if vows.has(vow):
				vows.erase(vow)
			else:
				vows.append(vow)
			_tell()
			_vow_buttons[vow].grab_focus.call_deferred())
		grid.add_child(button)
		_vow_buttons[vow] = button
	_side.add_child(told)


## The page opens on the land it suggests, not on the first one.
func _refocus(_at: int) -> void:
	var button: Button = _go if land.is_empty() else _map.button_for(land)
	# Shut again before its turn came.
	if button != null:
		button.grab_focus()


func _leader_button() -> Button:
	for button in _leaders:
		if button.button_pressed:
			return button
	return _go


func _focus_leader() -> void:
	_leader_button().grab_focus()


func _depart() -> void:
	main.sound.cue("gong")
	main.start_battle(land, leader, vows, mini(companies, Companies.most(run, land, leader, vows)))
