extends RefCounted
## Somebody joins: the short scene at the sect, after the news of the battle, that
## shows who has come. She comes up the road to the gate, is met inside it, and is
## looked at with her name beside her. What she has to say follows in the talk
## (sect_screen.gd). Nothing of the campaign depends on it: what happened is
## settled and saved before, and whoever skips it misses only the sight.
##
## Four kinds: "rescue" and "honour" are juniors, met by whoever found them; the
## one won by honour comes of her own choice, and bows first. "disciple" is met by
## the master and shows what she can do. "guest" is brought in hurt by a sister.
##
## Each is seen once in a campaign: run.seen has "joining_<id>", or "brought_<id>"
## for a guest. Those who joined before there were such scenes have none.
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")

## Where she stops, between two pairs of the path's lanterns, and which way she
## came: through the gate, or out of the lodge
## when she has been healed there.
const GATE: Dictionary = {"spot": Vector2(0, 17.65), "way": Vector2(0, -1), "road": 16.0}
const LODGE: Dictionary = {"spot": Vector2(8.6, 8.4), "way": Vector2(-1, 0), "road": 3.6}
## Where a guest sits down, and looks out from.
const MAT := Vector2(5.6, 2.5)
## Seconds walking, met, and looked at.
const COMES: float = 3.2
const MET: Dictionary = {"rescue": 2.8, "honour": 3.8, "disciple": 2.8, "guest": 0.0}
const NAMED: Dictionary = {"rescue": 3.6, "honour": 3.6, "disciple": 4.6, "guest": 4.2}
## Metres between her and whoever meets her.
const APART: float = 1.9
## Nobody else is seen within this far of her.
const STAGE: float = 7.5
const BAR: float = 84.0
## A little light from the camera, for whoever has the sun behind her.
const FILL: float = 1.1

var id: String
var kind: String
var time: float = 0.0
var over: bool = false
## Whoever meets or brings her, or "" for the master.
var by: String = ""

var _screen: Control
var _view: Node3D
var _place: Dictionary
var _bars: Array[ColorRect] = []
var _fill := OmniLight3D.new()
var _shot: int = -1


# --- Who is to be seen ---------------------------------------------------------

## Who has just joined, in the order they are shown: [{id, kind}]. Whoever has
## been seen already is left out.
static func of(run: RefCounted, gains: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not gains.get("won", false):
		return found
	for entry: Array in [[gains.get("guest", ""), "guest"], [gains.get("recruit", ""), "disciple"]]:
		if not str(entry[0]).is_empty():
			found.append({"id": entry[0], "kind": entry[1]})
	for junior: String in gains.get("juniors", []):
		found.append({"id": junior, "kind": Catalog.junior(junior).how})
	return found.filter(func(one: Dictionary) -> bool: return not run.seen.has(key(one.id, one.kind)))


static func key(who: String, as_kind: String) -> String:
	return ("brought_" if as_kind == "guest" else "joining_") + who


## What is said when it is over, or "".
static func words_of(one: Dictionary) -> String:
	var scene: String = one.id + {"guest": "_guest", "disciple": "_joined"}.get(one.kind, "_meet")
	return "" if Catalog.scene(scene).is_empty() else scene


## Those of a land who can be watched again: [{id, kind}].
static func again(run: RefCounted, land: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var met: String = Catalog.territory(land).get("recruit", {}).get("id", "")
	for as_kind: String in ["guest", "disciple"]:
		if run.roster.has(met) and run.seen.has(key(met, as_kind)):
			found.append({"id": met, "kind": as_kind})
	for one: Dictionary in Catalog.juniors():
		if one.land == land and run.juniors.has(one.id) and run.seen.has(key(one.id, one.how)):
			found.append({"id": one.id, "kind": one.how})
	return found


# --- On the grounds ------------------------------------------------------------

## `healed`: she comes out of the lodge and not up the road.
func _init(screen: Control, one: Dictionary, healed: bool = false) -> void:
	_screen = screen
	_view = screen.view
	id = one.id
	kind = one.kind
	_place = LODGE if healed else GATE
	_view.folk.all_here()
	_view.welcome(id)
	var run: RefCounted = screen.run
	if run.juniors.has(id):
		by = run.juniors[id].mentor
	elif kind == "guest":
		by = run.roster.keys()[0]
	if not by.is_empty() and not _view.people.has(by):
		by = ""
	for index in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.04, 0.03, 0.06)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(bar)
		# Behind all that is written.
		screen.move_child(bar, screen._header.get_index())
		_bars.append(bar)
	_fill.omni_range = 9.0
	_fill.omni_attenuation = 0.6
	_fill.light_energy = FILL
	_fill.light_specular = 0.0
	_view.add_child(_fill)
	screen._card_title.text = Catalog.name_of(id)
	screen._card_note.text = _what_she_is(run)
	if _view.seat >= 0:
		_view.stand_up()
	run_on(0.0)


func _what_she_is(run: RefCounted) -> String:
	if kind == "guest":
		return Text.label("joining_guest")
	if not run.juniors.has(id):
		return Text.label("joining_disciple")
	return Text.format("joining_junior" if run.juniors[id].active else "joining_waits", {"title": Catalog.junior(id).title, "mentor": Catalog.disciple(run.juniors[id].mentor).name})


func length() -> float:
	return COMES + MET[kind] + NAMED[kind]


## The next moment of it. Each of its three parts is set out as it begins.
func run_on(delta: float) -> void:
	if over:
		return
	time += delta
	if time >= length():
		finish()
		return
	var part: int = 0 if time < COMES else 1 if time < COMES + MET[kind] else 2
	if part != _shot:
		_shot = part
		[_comes, _is_met, _is_named][part].call()
		_look(part)
		# Cut to, not flown to.
		_view._eye = _view.gaze.from
	_act(part, delta)
	_look(part)
	_fill.position = _view.gaze.from
	_clear_the_stage()
	var wide: Vector2 = _screen.get_viewport_rect().size
	var deep: float = BAR * smoothstep(0.0, 0.5, time) * (1.0 - smoothstep(length() - 0.4, length(), time))
	_bars[0].position = Vector2.ZERO
	_bars[1].position = Vector2(0, wide.y - deep)
	for bar: ColorRect in _bars:
		bar.size = Vector2(wide.x, deep)
	var named: float = time - COMES - MET[kind]
	_screen._card.modulate.a = smoothstep(0.3, 0.9, named) * (1.0 - smoothstep(NAMED[kind] - 0.4, NAMED[kind], named))


## All is as it will be from now on, wherever it was broken off.
func finish() -> void:
	if over:
		return
	over = true
	for bar: ColorRect in _bars:
		bar.queue_free()
	_fill.queue_free()
	_screen._card.modulate.a = 0.0
	for who: String in _view.people:
		_view.people[who].figure.visible = true
	_view.master.visible = true
	_view.gaze = {}
	if kind == "guest":
		_view.summon(id, MAT, "sit")
		# From here those who talk leave her the place on the mat (`play_scene`).
		_view.master_at = MAT + Vector2(1.9, 2.4)
	else:
		_view.summon(id, _place.spot, "talk", _place.way)
		_view.master_at = _met_at() + (Vector2.ZERO if by.is_empty() else (_place.way as Vector2).orthogonal() * 1.7)
		if not by.is_empty():
			_view.summon(by, _met_at(), "talk", -_place.way)
	_view.master_dir = _view.master_at.direction_to(_view.people[id].pos)


func _met_at() -> Vector2:
	return _place.spot + _place.way * APART


func _send(who: String, from: Vector2, to: Vector2) -> void:
	_view.summon(who, from, "stroll", from.direction_to(to))
	_view.people[who].spot = to


func _comes() -> void:
	var way: Vector2 = _place.way
	var from: Vector2 = _place.spot - way * float(_place.road)
	_send(id, from, _place.spot + (way * 2.0 if kind == "guest" else Vector2.ZERO))
	_view.master_at = _met_at()
	_view.master_dir = -way
	if kind == "guest":
		_send(by, from + way.orthogonal() * 0.8, _place.spot + way * 2.0 + way.orthogonal() * 0.8)
	elif not by.is_empty():
		_view.summon(by, _met_at(), "stroll", -way)


func _is_met() -> void:
	var way: Vector2 = _place.way
	_send(id, _place.spot - way * 1.6, _place.spot)
	if not by.is_empty():
		_view.summon(by, _met_at(), "stroll", -way)


func _is_named() -> void:
	_screen.main.sound.cue("bell", 1.1, -4.0)
	if kind == "guest":
		_view.summon(id, MAT, "sit")
		_view.summon(by, MAT + Vector2(-1.3, -0.9), "talk", Vector2(1, 0.6).normalized())
		# The sun is on her here.
		_fill.visible = false
		return
	_view.summon(id, _place.spot, "show" if kind == "disciple" else "stroll", _place.way)
	if kind == "disciple":
		var info: Dictionary = Catalog.disciple(id)
		_view.fx.ring(_place.spot, 6.0, Color(info.look.glow), 1.1)
		_view.fx.burst(_place.spot, 3.4, info.element)
		_screen.main.sound.cue(info.element)


## Who bows, and when.
func _act(part: int, _delta: float) -> void:
	if part != 1:
		return
	var at: float = time - COMES
	var she: Dictionary = _view.people[id]
	match kind:
		"honour":
			# She bows first and for longer, and is bowed to.
			she.doing = "bow" if at > 1.0 and at < 2.9 else "stroll"
			if not by.is_empty():
				_view.people[by].doing = "bow" if at > 2.0 and at < 3.2 else "stroll"
		"rescue":
			if not by.is_empty():
				_view.people[by].doing = "talk" if at > 0.7 else "stroll"
			she.doing = "bow" if at > 1.7 else "stroll"
		"disciple":
			she.doing = "bow" if at > 1.0 and at < 2.3 else "stroll"


func _look(part: int) -> void:
	var way: Vector2 = _place.way
	var side: Vector2 = way.orthogonal()
	match part:
		0:
			# Ahead of her on the road, going back before her.
			var she: Vector2 = _view.people[id].pos
			if kind == "guest":
				she += side * 0.4
			var from: Vector2 = she + way * 3.3 + side * (1.5 - time * 0.3)
			_view.gaze = {"from": Vector3(from.x, 1.5, from.y), "at": Vector3(she.x, 1.2, she.y)}
		1:
			var middle: Vector2 = _place.spot + way * APART * 0.5
			var from: Vector2 = middle + side.rotated((time - COMES) * 0.05) * 4.2
			_view.gaze = {"from": Vector3(from.x, 1.45, from.y), "at": Vector3(middle.x, 1.2, middle.y)}
		2:
			var at: Vector2 = _place.spot
			var near: float = 2.7
			var high: float = 1.42
			if kind == "guest":
				at = MAT
				way = Vector2(0, 1)
				high = 0.85
			elif kind == "disciple":
				near = 3.9
				high = 1.15
			var slow: float = time - COMES - MET[kind]
			var from: Vector2 = at + way.rotated(0.42 - slow * 0.05) * (near - slow * 0.08)
			# She stands below the middle, clear of her name.
			_view.gaze = {"from": Vector3(from.x, high + 0.12, from.y), "at": Vector3(at.x, high + near * 0.09, at.y)}


## Whoever happens to pass is not seen: this is her moment.
func _clear_the_stage() -> void:
	var middle: Vector2 = _view.people[id].pos
	for who: String in _view.people:
		if who != id and who != by:
			var far: bool = (_view.people[who].pos as Vector2).distance_to(middle) > STAGE
			_view.people[who].figure.visible = far
	# The master meets those whom nobody else does.
	_view.master.visible = by.is_empty() and _shot < 2 or _view.master_at.distance_to(middle) > STAGE
	if not by.is_empty():
		_view.people[by].figure.visible = kind == "guest" or _shot < 2
