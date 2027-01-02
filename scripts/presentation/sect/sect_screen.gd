extends Control
## The sanctuary as it is played: the master walks it, talks to the disciples
## and uses its halls. Pages, conversations and breakthroughs take turns over
## the same view; only one of them is open at a time.
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const Training = preload("res://scripts/rules/training.gd")
const Aims = preload("res://scripts/rules/aims.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const Panel_ = preload("res://scripts/presentation/sect/panel.gd")
const AscensionPanel = preload("res://scripts/presentation/sect/ascension_panel.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")
const AnnalsPanel = preload("res://scripts/presentation/sect/annals_panel.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")
const CultivationPanel = preload("res://scripts/presentation/sect/cultivation_panel.gd")
const WorkshopPanel = preload("res://scripts/presentation/sect/workshop_panel.gd")
const DicePanel = preload("res://scripts/presentation/sect/dice_panel.gd")
const GroundsPanel = preload("res://scripts/presentation/sect/grounds_panel.gd")
const TeaPanel = preload("res://scripts/presentation/sect/tea_panel.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const JuniorsPanel = preload("res://scripts/presentation/sect/juniors_panel.gd")
const YardPanel = preload("res://scripts/presentation/sect/yard_panel.gd")
const GainsPanel = preload("res://scripts/presentation/sect/gains_panel.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

const Joining = preload("res://scripts/presentation/sect/joining.gd")

const ALTAR := Vector2(0, -8.2)
## Seconds a finished work is looked at.
const SHOWN: float = 3.6
## Seconds the rank gained is shown once a lesson is over.
const TAUGHT: float = 2.6
const STORES: Array[String] = ["stones", "herbs", "iron", "pills"]

var main: Node
var run: RefCounted
var view: SectView
var panel: Panel_ = null
## Conversation under way: lines left, and what follows it.
var _lines: Array = []
var _then: Callable = Callable()
var _speaker: String = ""
## Seconds into a breakthrough, or -1.
var _rite: float = -1.0
var _rite_who: String = ""
var _rite_turned: bool = false

## Seconds into a lesson in the yard, or -1, and when its blows are over.
var _lesson: float = -1.0
var _lesson_over: float = 0.0

## Those who have joined and are still to be shown, and the scene under way.
var _newcomers: Array[Dictionary] = []
var _joining: Joining = null

## Seconds left of the look at a work just finished.
var _shown: float = 0.0

var _gains: Dictionary
var _header: PanelContainer
var _stores: Label
var _aim: Label
var _prompt: Label
var _talk: PanelContainer
var _talk_name: Label
var _talk_words: Label
var _talk_hint: Label
var _flash: ColorRect
var _card: VBoxContainer
var _card_title: Label
var _card_note: Label


func _init(owner_main: Node, gains: Dictionary) -> void:
	main = owner_main
	run = owner_main.run
	_gains = gains
	name = "SectScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	view = SectView.new(run)
	add_child(view)
	view.folk.heard.connect(_hear)
	_build_overlay()
	_refresh()
	main.sound.set_mood("calm")
	_open_day.call_deferred()


func _exit_tree() -> void:
	# Freed a moment after the next screen has started: only the title wants the
	# mouse back, a battle or the sanctuary has taken it already.
	if main.run == null:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## What greets the master: the story's start, or the last battle's news.
func _open_day() -> void:
	if not _gains.is_empty():
		open(GainsPanel.new(main, _gains))
		panel.closed.connect(_tell_news)
	elif not Ascension.waiting(run).is_empty():
		_ask_heaven()
	elif run.first_time("intro"):
		view.summon(run.roster.keys()[0], Vector2(1.2, 12.2), "talk", Vector2(-0.4, 1))
		play_scene("intro")


## Everyone who has joined is seen first, one after another, and then the rest is told.
func _tell_news() -> void:
	_newcomers = Joining.of(run, _gains)
	_next_news()


func _next_news() -> void:
	if not _newcomers.is_empty():
		_show_joining(_newcomers.pop_front(), _next_news)
	elif not Ascension.waiting(run).is_empty():
		_ask_heaven()
	elif _gains.get("first", false) and not Catalog.scene("after_" + _gains.land).is_empty() and run.first_time("after_" + _gains.land):
		play_scene("after_" + _gains.land, _tell_ending)
	else:
		_tell_ending()


## Somebody joins (joining.gd), and then says what she has to. `then` follows.
func _show_joining(one: Dictionary, then: Callable = Callable(), healed: bool = false) -> void:
	shut()
	run.first_time(Joining.key(one.id, one.kind))
	# As good as told: nobody says twice how she came.
	var words: String = Joining.words_of(one)
	run.first_time(words if not words.is_empty() else Joining.key(one.id, one.kind))
	main.save()
	_joining = Joining.new(self, one, healed)
	_then = func() -> void: play_scene(words, then) if not words.is_empty() else _end_joining(then)


func _end_joining(then: Callable) -> void:
	_then = then
	_end_talk()


## Once more, from the annals: only to be seen.
func _watch_again(one: Dictionary) -> void:
	shut()
	_joining = Joining.new(self, one)
	_then = _end_joining.bind(Callable())


func _run_joining(delta: float) -> void:
	_joining.run_on(delta)
	if _joining.over:
		_joining = null
		var then: Callable = _then
		_then = Callable()
		then.call()


func _open_annals() -> void:
	var page := AnnalsPanel.new(main)
	page.watch.connect(_watch_again)
	open(page)


## The end of a chapter, if the last battle was it.
func _tell_ending() -> void:
	var over: Dictionary = Chapters.untold(run)
	if not over.is_empty() and run.first_time(over.ending):
		play_scene(over.ending, func() -> void: open(GainsPanel.new(main, {}, true)))


## She has been answered and asks what the master thinks.
func _ask_heaven() -> void:
	var page := AscensionPanel.new(main, Ascension.waiting(run))
	page.chosen.connect(func(who: String, goes: bool) -> void:
		shut()
		view.summon(who, view.master_at + Vector2(0.9, -2.2), "talk", Vector2(-0.4, 1))
		view.master_dir = Vector2(0, -1)
		if not goes:
			Ascension.stay(run, who)
			play_scene("stay_" + who)
			return
		play_scene("ascend_" + who, func() -> void: _let_go(who)))
	open(page)


## She is gone: a light where she stood, how the sect stands, and the sect
## as it is without her.
func _let_go(who: String) -> void:
	if view.people.has(who):
		view.fx.pillar(view.people[who].pos, Color(Catalog.disciple(who).look.glow), 1.6, 3.0)
	Ascension.go(run, who)
	main.save()
	main.sound.cue("bell", 0.7)
	open(GainsPanel.new(main, {}, true))
	panel.closed.connect(main.show_sect)


# --- Overlay ------------------------------------------------------------------

func _build_overlay() -> void:
	var top: PanelContainer = Style.ui.panel(0.8, 18)
	top.position = Vector2(40, 34)
	var column: VBoxContainer = Style.ui.vbox(4)
	top.add_child(column)
	column.add_child(Style.ui.heading(Text.label("sect_name"), 34))
	_stores = Style.ui.label("", 24)
	column.add_child(_stores)
	_aim = Style.ui.label("", 22, Style.palette.accent)
	column.add_child(_aim)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_header = top
	_prompt = Style.ui.label("", 30)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -170
	_prompt.add_theme_constant_override("outline_size", 10)
	_prompt.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12, 0.85))
	add_child(_prompt)
	_talk = Style.ui.panel(0.94, 26)
	# A click on the words turns the page, as a click beside them does.
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.custom_minimum_size = Vector2(1180, 190)
	_talk.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_talk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_talk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_talk.offset_bottom = -60
	var words: VBoxContainer = Style.ui.vbox(8)
	_talk.add_child(words)
	_talk_name = Style.ui.heading("", 32)
	words.add_child(_talk_name)
	_talk_words = Style.ui.wrapped("", 28, Style.palette.text)
	words.add_child(_talk_words)
	_talk_hint = Style.ui.label("", 19, Style.palette.muted)
	_talk_hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	words.add_child(_talk_hint)
	_talk.visible = false
	add_child(_talk)
	_card = Style.ui.vbox(6)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.offset_top = 150
	_card_title = Style.ui.heading("", 72)
	_card_note = Style.ui.label("", 30)
	for label: Label in [_card_title, _card_note]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 12)
		label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12, 0.85))
		_card.add_child(label)
	_card.modulate.a = 0.0
	add_child(_card)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.98, 0.92, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _refresh() -> void:
	var words: PackedStringArray = []
	for key in STORES:
		words.append("%s %d" % [Text.label("store_" + key), run.get(key)])
	_stores.text = "     ".join(words)
	_aim.text = aim_words(run)


## The line under the sect's name, and under it what the nearest of them lacks.
static func aim_words(campaign: RefCounted) -> String:
	var aim: Dictionary = Aims.next(campaign)
	var words: String = Text.format("aim_" + aim.id, {
		"land": Catalog.territory(aim.land).name if aim.has("land") else "",
		"who": Catalog.disciple(aim.who).name if aim.has("who") else "",
		"realm": Catalog.realms()[aim.realm].name if aim.has("realm") else ""})
	return words + ("\n" + Panel_.lack_words(aim.who, aim.lack) if aim.has("lack") else "")


func _changed() -> void:
	main.save()
	_refresh()


# --- Pages --------------------------------------------------------------------

func open(page: Panel_) -> void:
	shut()
	panel = page
	panel.closed.connect(shut)
	panel.changed.connect(_changed)
	add_child(panel)


func shut() -> void:
	if panel != null:
		panel.queue_free()
		panel = null


func use_place(id: String) -> void:
	main.sound.cue("click")
	match id:
		"map":
			var page := MapPanel.new(main)
			page.to_annals.connect(_open_annals)
			open(page)
		"pagoda":
			_open_annals()
		"dice":
			open(DicePanel.new(main))
		"grounds":
			var page := GroundsPanel.new(main)
			page.finished.connect(_show_work)
			open(page)
		"yard":
			var page := YardPanel.new(main)
			page.taught.connect(_begin_lesson)
			page.to_juniors.connect(func() -> void:
				var juniors := JuniorsPanel.new(main)
				juniors.reassigned.connect(view.folk.rearm)
				open(juniors))
			page.sparring.connect(func(who: String, foe: String) -> void: main.start_spar(who, foe))
			page.stepped_in.connect(func(who: String, foe: String) -> void: main.start_spar(who, foe, run.training))
			open(page)
		"meditation":
			var page := CultivationPanel.new(main)
			page.breaking.connect(_begin_rite)
			open(page)
		_:
			var page := WorkshopPanel.new(main, id)
			page.raised.connect(func(place: String) -> void:
				shut()
				view.raise(place, true))
			page.regraded.connect(view.folk.rearm)
			page.healed.connect(func(who: String) -> void:
				_show_joining({"id": who, "kind": "disciple"}, Callable(), true))
			open(page)


## The two meet in the ring. Their lesson is already paid for, learned and
## saved: what follows is only to be seen.
func _begin_lesson(pair: Array, form: String) -> void:
	shut()
	_lesson = 0.0
	view.master_dir = view.master_at.direction_to(view.folk.ring_middle())
	_lesson_over = view.folk.trade_pointers(pair)
	_card_title.text = Text.format("yard_gained", {"rank": run.training})
	_card_note.text = Text.format("yard_gained_note", {"one": Catalog.name_of(pair[0]), "other": Catalog.name_of(pair[1])})
	if not form.is_empty():
		_card_note.text = Text.format("yard_gained_form", {"who": Catalog.name_of(Training.forms()[form].by), "form": Text.label("form_%s_name" % form)})
	_watch_lesson()
	view._eye = view.gaze.from


## From under the plum, coming slowly round.
func _watch_lesson() -> void:
	var middle: Vector2 = view.folk.ring_middle()
	var side: Vector2 = Vector2.RIGHT.rotated(0.5 - _lesson * 0.045) * 4.5
	view.gaze = {"from": Vector3(middle.x + side.x, 1.9, middle.y + side.y), "at": Vector3(middle.x - 0.4, 1.05, middle.y)}


func _run_lesson(delta: float) -> void:
	var before: float = _lesson
	_lesson += delta
	_watch_lesson()
	if before < _lesson_over and _lesson >= _lesson_over:
		main.sound.cue("bell", 1.2, -6.0)
		if CompanyLook.of(run.training) != CompanyLook.of(run.training - 1):
			view.folk.change_sashes()
	_card.modulate.a = smoothstep(_lesson_over, _lesson_over + 0.4, _lesson) * (1.0 - smoothstep(_lesson_over + TAUGHT - 0.4, _lesson_over + TAUGHT, _lesson))
	if _lesson >= _lesson_over + TAUGHT:
		_end_lesson()


## Once to see what was learned, and once more to be done with it.
func _skip_lesson() -> void:
	if _lesson < _lesson_over:
		_lesson = _lesson_over - 0.001
	else:
		_end_lesson()


func _end_lesson() -> void:
	_lesson = -1.0
	_card.modulate.a = 0.0
	view.gaze = {}
	view.folk.end_lesson()
	_refresh()


## Steps back to look at a work on the grounds as it is finished.
func _show_work(id: String) -> void:
	shut()
	view.finish_work(id)
	main.sound.cue("bell", 1.2, -6.0)
	_shown = SHOWN


# --- Conversation -------------------------------------------------------------

## Who sits down at a table: the master, or two who are asked to it.
func _offer_tea(seat: int) -> void:
	var chairs: Array = view.table_of(seat)
	if chairs.is_empty() or not Bonds.may_ask(run):
		view.sit_down(seat)
		return
	var page := TeaPanel.new(main)
	page.alone.connect(func() -> void:
		shut()
		view.sit_down(seat))
	page.asked.connect(_pour.bind(chairs))
	open(page)


## Two have their tea and their talk. It counts once they have finished.
func _pour(pair: String, chairs: Array) -> void:
	var words: String = Bonds.next_scene(run, pair)
	shut()
	if words.is_empty():
		return
	view.serve(Bonds.of(pair), chairs)
	play_scene(words, func() -> void:
		Bonds.finish(run, pair)
		_changed(), true)


## `seated`: those who speak stay where they are.
func play_scene(id: String, then: Callable = Callable(), seated: bool = false) -> void:
	_then = then
	_lines = Catalog.scene(id).duplicate()
	if _lines.is_empty():
		_end_talk()
		return
	# Everyone with something to say gathers by the master.
	var cast: Array = []
	for line: Array in _lines:
		if line[0] != "master" and not cast.has(line[0]) and view.people.has(line[0]):
			cast.append(line[0])
	if cast.size() > 1 and not seated:
		for index in cast.size():
			var at: Vector2 = view.master_at + Vector2((index - (cast.size() - 1) * 0.5) * 1.9, -2.4)
			# A guest is not well enough to stand.
			view.summon(cast[index], at, "sit" if run.guests.has(cast[index]) else "talk", at.direction_to(view.master_at))
		view.master_dir = Vector2(0, -1)
	_next_line()


func talk_to(id: String) -> void:
	view.face(id)
	var held: int = run.captured.size()
	while held > 0 and Catalog.scene("talk_%s_%d" % [id, held]).is_empty():
		held -= 1
	# What she says of the last land taken, where the order is hers to choose.
	var latest: String = "talk_%s_%s" % [id, "" if run.captured.is_empty() else run.captured.back()]
	if not Catalog.scene(id + "_meet").is_empty() and run.first_time(id + "_meet"):
		play_scene(id + "_meet")
	elif run.guests.has(id):
		play_scene(id + "_guest")
	elif run.heaven.get(id, "") == Ascension.STAYED:
		play_scene("talk_%s_stayed" % id)
	else:
		play_scene("talk_%s_%d" % [id, held] if Catalog.scene(latest).is_empty() else latest)


## "Yue An, gardener": those who came to work here say what they do.
func _calling(id: String) -> String:
	if run.juniors.has(id):
		var junior: Dictionary = Catalog.junior(id)
		return Text.format("junior_calling_hurt" if int(run.juniors[id].hurt) > 0 else "junior_calling", {"name": junior.name, "title": junior.title, "mentor": Catalog.disciple(run.juniors[id].mentor).short})
	var who: Dictionary = Catalog.attendant(id)
	return Catalog.name_of(id) if who.is_empty() else "%s, %s" % [who.name, who.title]


func _next_line() -> void:
	if _lines.is_empty():
		_end_talk()
		return
	var line: Array = _lines.pop_front()
	_speaker = line[0]
	_talk.visible = true
	_talk_name.text = Text.label("speaker_master") if _speaker == "master" else _calling(_speaker)
	_talk_words.text = line[1]
	_talk_hint.text = Text.label("prompt_next")
	main.sound.cue("click", 0.8, -4.0)
	if view.people.has(_speaker):
		view.look_at_person(_speaker)
	else:
		var at := Vector3(view.master_at.x, view.ground_under(view.master_at) + 1.4, view.master_at.y)
		view.gaze = {"from": at + Vector3(view.master_dir.x, 0.15, view.master_dir.y).rotated(Vector3.UP, 0.5) * 2.9, "at": at}


func _end_talk() -> void:
	_talk.visible = false
	_speaker = ""
	view.gaze = {}
	for id: String in view.people:
		view.dismiss(id)
	_changed()
	var then: Callable = _then
	_then = Callable()
	if then.is_valid():
		then.call()


# --- Breakthrough -------------------------------------------------------------

func _begin_rite(id: String, dao: String) -> void:
	if not run.breakthrough(id, dao):
		return
	shut()
	main.save()
	_rite = 0.0
	_rite_who = id
	_rite_turned = false
	view.summon(id, ALTAR, "sit")
	view.people[id].figure.position = Vector3(ALTAR.x, 0, ALTAR.y)
	main.sound.cue("cast")


## Qi gathers for four seconds, breaks in a white flash, and she rises changed.
func _run_rite(delta: float) -> void:
	var before: float = _rite
	_rite += delta
	var info: Dictionary = Catalog.disciple(_rite_who)
	var glow := Color(info.look.glow)
	# Comes round to her face as she rises.
	var turn: float = -1.35 + _rite * 0.3
	var far: float = lerpf(6.4, 3.4, smoothstep(0.0, 4.0, _rite)) if _rite < 4.2 else 4.3
	var at := Vector3(ALTAR.x, 0.9 if _rite < 4.2 else 1.25, ALTAR.y)
	view.gaze = {"from": at + Vector3(sin(turn) * far, 0.7, cos(turn) * far), "at": at}
	if int(before / 0.55) != int(_rite / 0.55) and _rite < 4.0:
		view.fx.ring(ALTAR, 1.6 + _rite * 1.3, glow, 0.7)
		main.sound.strings.cue("string_%d" % mini(int(_rite / 0.45), 9), 1.0, 4.0)
	if int(before / 1.3) != int(_rite / 1.3) and _rite < 4.0:
		view.fx.burst(ALTAR, 2.6 + _rite * 0.6, info.element)
	if _rite >= 4.0 and not _rite_turned:
		_rite_turned = true
		view.transform_disciple(_rite_who)
		view.summon(_rite_who, ALTAR, "stand")
		var disciple: Node3D = view.people[_rite_who].figure
		if disciple.actor != null:
			disciple.actor.celebrate("breakthrough")
		view.fx.pillar(ALTAR, glow, 3.0, 3.2)
		view.fx.burst(ALTAR, 7.5, info.element)
		view.fx.ring(ALTAR, 14.0, glow, 1.3)
		main.sound.cue("bell", 0.9)
		main.sound.cue(info.element)
		_card_title.text = Catalog.realms()[run.realm_of(_rite_who)].name
		_card_note.text = Text.format("broke_through_note", {"name": info.name})
	_flash.color.a = clampf(1.0 - absf(_rite - 4.0) * 2.6, 0.0, 1.0)
	_card.modulate.a = smoothstep(4.3, 4.9, _rite) * (1.0 - smoothstep(7.4, 7.9, _rite))
	if _rite > 8.0:
		_rite = -1.0
		_flash.color.a = 0.0
		_refresh()
		var scene: String = ["", "foundation_" + _rite_who, "core", "nascent_" + _rite_who][run.realm_of(_rite_who)]
		view.master_at = ALTAR + Vector2(0.6, 2.4)
		if run.first_time(scene):
			view.face(_rite_who)
			play_scene(scene)
		else:
			_end_talk()


## Blades and hammers about the grounds, fainter with distance.
func _hear(key: String, at: Vector2, pitch: float) -> void:
	var far: float = at.distance_to(view.master_at)
	if (_walking() or _lesson >= 0.0) and far < 20.0:
		main.sound.cue(key, pitch, -9.0 - far * 0.9)


# --- Every frame --------------------------------------------------------------

func _walking() -> bool:
	return panel == null and _speaker.is_empty() and _rite < 0.0 and _lesson < 0.0 and _joining == null


func _process(delta: float) -> void:
	var push := Vector2.ZERO
	if _shown > 0.0:
		_shown -= delta
		if _shown <= 0.0:
			view.gaze = {}
	elif _walking():
		push = view.to_field(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
		var look: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
		var rate: float = (1.4 + 3.2 * float(main.settings.store.values.camera_speed)) * delta
		view.yaw -= look.x * rate
		view.pitch = clampf(view.pitch - look.y * rate * 0.6, -0.9, 0.1)
	elif _rite >= 0.0:
		_run_rite(delta)
	elif _lesson >= 0.0:
		_run_lesson(delta)
	elif _joining != null:
		_run_joining(delta)
	view.advance(delta, push, _speaker == "master")
	_show_prompt()
	if not main.scripted:
		var want: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if _walking() else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != want:
			Input.mouse_mode = want


func _show_prompt() -> void:
	# The wide pages cover the header, and a breakthrough has the screen to itself.
	_header.visible = _rite < 0.0 and _lesson < 0.0 and _joining == null and (panel == null or panel is WorkshopPanel)
	var near: Dictionary = view.within_reach() if _walking() and _shown <= 0.0 else {}
	_prompt.visible = not near.is_empty() or _lesson >= 0.0 or _joining != null
	if _lesson >= 0.0:
		_prompt.text = Text.label("prompt_skip" if _lesson < _lesson_over else "prompt_next")
	# Within the lower bar while somebody joins, off her robe.
	_prompt.offset_top = -170.0 if _joining == null else -62.0
	if _joining != null:
		_prompt.text = Text.label("prompt_skip")
	if near.is_empty():
		return
	_prompt.text = Text.format("prompt_talk", {"name": Catalog.name_of(near.id)}) if near.kind == "person" else Text.format("prompt_use", {"name": Text.label("place_" + near.id)})


func _unhandled_input(event: InputEvent) -> void:
	if not _speaker.is_empty():
		var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or clicked:
			get_viewport().set_input_as_handled()
			_next_line()
		return
	if _joining != null:
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or click:
			get_viewport().set_input_as_handled()
			_joining.finish()
		return
	if _lesson >= 0.0:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_skip_lesson()
		return
	if not _walking() or _shown > 0.0:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rate: float = 0.0012 + 0.0042 * float(main.settings.store.values.camera_speed)
		view.yaw -= event.relative.x * rate
		view.pitch = clampf(view.pitch - event.relative.y * rate, -0.9, 0.1)
	elif event.is_action_pressed("interact"):
		var near: Dictionary = view.within_reach()
		if not near.is_empty():
			get_viewport().set_input_as_handled()
			if near.kind == "person":
				talk_to(near.id)
			elif near.id == "seat":
				_offer_tea(near.seat)
			elif near.id == "stand":
				view.stand_up()
			else:
				use_place(near.id)
