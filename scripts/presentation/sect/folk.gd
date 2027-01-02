extends Node3D
## Everyone at the sanctuary but the master: the disciples, those who came
## with a hall or a work on its grounds (data/attendants.json), and the tea
## house's host. Attendants divide their days between their posts and what
## disciples do all day: spar, train, sit, talk, walk about and go for tea.
##
## Each is an entry of `people`: {figure, pos, dir, doing, left, beat, spot,
## door, out, high, route, goal}. `spot` is where they are bound; a post up
## some steps or a chair has a `door`, the last open ground before it, and
## `out` is the door they will leave by while they are past it.

## A blow or a hammer fell: what it sounds like, where, and its pitch.
signal heard(cue: String, at: Vector2, pitch: float)

const Figure = preload("res://scripts/presentation/world/figure.gd")
const Cultivation = preload("res://scripts/rules/cultivation.gd")
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const TeaHouse = preload("res://scripts/presentation/world/tea_house.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const JuniorView = preload("res://scripts/presentation/battle/junior_view.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")

const PACE: float = 2.1
## The side of a square of the map that ways are found on.
const CELL: float = 0.5
## Seconds past which someone is held by a scene, not busy.
const HELD: float = 900.0
const NOWHERE := Vector2.INF
const MOVES: Array[String] = ["slash_r", "slash_l", "thrust", "spin", "overhead"]
const DRILL: Array[String] = ["slash_r", "slash_l", "thrust", "overhead"]
const DRILL_BEAT: float = 1.5
const BOUT_BEAT: float = 1.35
## The blows in a lesson, how far off it is watched from, and by how many.
const LESSON_BLOWS: int = 5
const WATCH_FROM: float = 3.5
const WATCHERS: int = 8
## Where two may spar.
const RINGS: Array = [[Vector2(-7, -1.0), Vector2(-7, 1.2)], [Vector2(7.4, -2.2), Vector2(7.4, 0.0)], [Vector2(-2.2, 34.0), Vector2(-2.2, 31.8)]]
## Each attendant's task and posts. `hall` puts a post in that hall's own space;
## `door` and `high` are for posts up on a floor.
const POSTS: Dictionary = {
	"bai": {"task": "offer", "at": [{"at": Vector2(5.0, -11.3), "face": Vector2(-1, -0.25)}, {"at": Vector2(-5.0, -11.3), "face": Vector2(1, -0.25)}]},
	"ning": {"task": "read", "at": [{"at": Vector2(-7.8, -11.4), "face": Vector2(0.4, 1)}, {"at": Vector2(8.2, -11.2), "face": Vector2(-0.4, 1)}]},
	"tao": {"task": "stir", "at": [{"hall": "alchemy", "at": Vector2(1.35, 0.35), "face": Vector2(-1, -0.25), "door": Vector2(1.5, 5.1), "high": 0.5}]},
	"gu": {"task": "hammer", "at": [{"hall": "forge", "at": Vector2(0.95, 0.95), "face": Vector2(-1, 0), "door": Vector2(2.4, 5.1), "high": 0.44}]},
	"wen": {"task": "serve", "at": [{"hall": "lodge", "at": Vector2(0.9, 2.1), "face": Vector2(0, 1), "door": Vector2(0.9, 5.2), "high": 0.47}, {"at": Vector2(7.0, 3.4), "face": Vector2(-1, -0.5)}, {"at": Vector2(3.4, -7.8), "face": Vector2(0, -1)}]},
	"shan": {"task": "sweep", "at": [{"at": Vector2(1.5, 18.4), "face": Vector2(-1, -0.4)}, {"at": Vector2(-1.6, 11.6), "face": Vector2(1, -0.5)}, {"at": Vector2(3.6, -4.4), "face": Vector2(-1, 0.3)}, {"at": Vector2(1.4, 29.5), "face": Vector2(-1, 0.3)}]},
	"yue": {"task": "rake", "at": [{"at": Vector2(-21.2, 18.6), "face": Vector2(0.6, 1)}, {"at": Vector2(-16.9, 19.6), "face": Vector2(-0.5, 1)}]},
	"deng": {"task": "light", "at": [{"at": Vector2(5.4, 20.6), "face": Vector2(-1, 0)}, {"at": Vector2(9.7, 5.0), "face": Vector2(1, 0.4)}, {"at": Vector2(-5.4, 14.6), "face": Vector2(1, 0)}, {"at": Vector2(-9.7, -3.2), "face": Vector2(-1, -0.4)}]},
	"lan": {"task": "feed", "at": [{"at": Vector2(20.4, -13.2), "face": Vector2(0, -1)}, {"at": Vector2(23.6, -13.4), "face": Vector2(-0.3, -1)}]},
	"qin": {"task": "drill", "at": [{"at": Vector2(-10.6, 7.5), "face": Vector2(-1, 0)}]},
	"fang": {"task": "drill", "at": [{"at": Vector2(-13.6, 6.1), "face": Vector2(1, 0)}]},
	"luo": {"task": "drill", "at": [{"at": Vector2(-13.6, 8.9), "face": Vector2(1, 0)}]},
	"pei": {"task": "drill", "at": [{"at": Vector2(-16.2, 6.1), "face": Vector2(1, 0)}]},
	"xu": {"task": "drill", "at": [{"at": Vector2(-16.2, 8.9), "face": Vector2(1, 0)}]},
	"kong": {"task": "read", "at": [{"at": Vector2(-15.4, -14.4), "face": Vector2(1, 0.8)}, {"at": Vector2(-14.6, -12.4), "face": Vector2(1, 0.3)}]},
}
## Where the juniors practise, by their place in the catalogue, round and round:
## west of the ring, clear of the quarters' rows.
const PRACTICE: Array[Vector2] = [Vector2(-11.6, 0.9), Vector2(-13.4, 2.4), Vector2(-11.0, -1.4), Vector2(-13.2, -0.4)]

var people: Dictionary = {}
## The ways about the grounds, drawn up again after this is set to null.
var ways: AStarGrid2D = null

var _view: Node3D
## Those still to be dressed: one a frame, so that no frame waits for all.
var _coming: Array[String] = []
## Those who have yet to put on the sash of a new look, one a frame as well.
var _changing: Array[String] = []
## Each ring's bout: {sides: [id, id], time}, or {}.
var _bouts: Array[Dictionary] = [{}, {}, {}]
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(sect_view: Node3D) -> void:
	_view = sect_view
	name = "Folk"


func _ready() -> void:
	_rng.randomize()
	for id: String in _view.run.roster.keys() + _view.run.guests:
		welcome(id)
	for id: String in Catalog.hosts():
		_enter(id, Figure.new(Catalog.host(id).look), _view.tea_spot(TeaHouse.POST))
		_tend(people[id])
	gather()


# --- Coming and going ---------------------------------------------------------

func welcome(id: String) -> void:
	if not people.has(id):
		_enter(id, _body(id), _view.SPOTS.stroll[people.size() % _view.SPOTS.stroll.size()])


## Brings in at once whoever is still on the way.
func all_here() -> void:
	gather()
	while not _coming.is_empty():
		_arrive()


## Sends for everyone the halls and works call for and who isn't here.
func gather() -> void:
	for id: String in _view.run.attendants() + _view.run.juniors.keys():
		if not people.has(id) and not _coming.has(id):
			_coming.append(id)


func _enter(id: String, body: Figure, at: Vector2) -> void:
	body.scale = Vector3.ONE * 1.05
	add_child(body)
	people[id] = {"figure": body, "pos": at, "dir": Vector2(0, 1), "doing": "stroll", "left": 1.0 + people.size(), "beat": 0.0, "spot": at, "door": NOWHERE, "out": NOWHERE, "high": 0.0, "route": [], "goal": at, "post": 0, "stints": 1}


## The next of those sent for, found already at work.
func _arrive() -> void:
	var id: String = _coming.pop_front()
	_enter(id, _outer_body(id), Vector2.ZERO)
	var who: Dictionary = people[id]
	if _resting(id):
		_rest(id, who, "sit")
	else:
		_work(id, who)
	_put_there(who)
	who.left = _rng.randf_range(5.0, 22.0)
	# The first bout is under way when everyone is in.
	if _coming.is_empty() and _bouts[0].is_empty():
		_first_bout()


func _first_bout() -> void:
	var free: Array = people.keys().filter(func(id: String) -> bool: return _may_spar(id) and post_of(id).get("task", "drill") != "drill" and people[id].out == NOWHERE)
	if free.size() < 4:
		return
	var one: String = free.pop_at(_rng.randi() % free.size())
	_start_bout(0, one, free[_rng.randi() % free.size()])
	for id: String in _bouts[0].sides:
		_put_there(people[id])


func _put_there(who: Dictionary) -> void:
	who.pos = who.spot
	who.out = who.door
	who.goal = who.spot
	who.route = []


func _body(id: String) -> Figure:
	var info: Dictionary = Catalog.disciple(id)
	var steps: int = int(_view.run.roster[id].temper) if _view.run.roster.has(id) else 0
	return Figure.new(info.look, info.weapon, _view.run.realm_of(id), _view.run.grade_of(steps), Cultivation.cue(_view.run.realm_of(id), _view.run.stage_of(id)), Edges.place(id, Edges.chosen(_view.run, id)))


## The daily work of whoever has any: {task, at}, or {} for the disciples.
static func post_of(id: String) -> Dictionary:
	if Catalog.junior(id).is_empty():
		return POSTS.get(id, {})
	var place: int = Catalog.juniors().find(Catalog.junior(id))
	return {"task": "drill", "at": [{"at": PRACTICE[place % PRACTICE.size()], "face": Vector2(1, 0)}]}


## An outer disciple with the tools of the trade and the sash of the training, or
## a junior with a sash in her mentor's colour.
func _outer_body(id: String) -> Figure:
	if _view.run.juniors.has(id):
		return JuniorView.body(id, Juniors.mentor(_view.run, id), Juniors.grade(_view.run, id))
	var info: Dictionary = Catalog.attendant(id)
	var body := Figure.new(CompanyLook.sashed(info.look, _view.run.training), info.weapon)
	if POSTS[id].task != "drill":
		body.equip(POSTS[id].task)
	return body


## The soldiers have been taught enough for a new look: everyone changes sashes.
func change_sashes() -> void:
	for id: String in people:
		if POSTS.has(id) and not _changing.has(id):
			_changing.append(id)


## Her weapon is of a finer steel now.
func rearm(id: String) -> void:
	if people.has(id) and not _changing.has(id):
		_changing.append(id)


func _change_one() -> void:
	var who: Dictionary = people[_changing[0]]
	var old: Figure = who.figure
	var id: String = _changing.pop_front()
	var body: Figure = _body(id) if post_of(id).is_empty() else _outer_body(id)
	body.transform = old.transform
	add_child(body)
	who.figure = body
	old.queue_free()


## Her body again, as her new realm dresses it.
func transform_disciple(id: String) -> void:
	people[id].figure.queue_free()
	var body: Figure = _body(id)
	body.scale = Vector3.ONE * 1.05
	add_child(body)
	people[id].figure = body


# --- Called upon --------------------------------------------------------------

## Sits her before the hall for a breakthrough, or calls her to a talk.
func summon(id: String, at: Vector2, doing: String, towards := Vector2(0, 1)) -> void:
	people[id].merge({"pos": at, "spot": at, "goal": at, "door": NOWHERE, "out": NOWHERE, "high": 0.0, "route": [], "doing": doing, "beat": 0.0, "left": 9999.0, "dir": towards}, true)


## Puts someone on a chair, held there until `dismiss`; then they get up and go
## about their day again.
func seat(id: String, chair: Dictionary, high: float) -> void:
	var who: Dictionary = people[id]
	who.out = NOWHERE
	_send(who, "tea", chair.at, (chair.at as Vector2).direction_to(chair.table), chair.get("door", chair.rise), high)
	_put_there(who)
	who.dir = who.face
	who.left = 9999.0


## Stops someone where they are, turned to whoever spoke.
func hail(id: String, from: Vector2) -> void:
	var who: Dictionary = people[id]
	who.merge({"spot": who.pos, "goal": who.pos, "route": [], "doing": "talk", "left": 9999.0, "dir": (who.pos as Vector2).direction_to(from)}, true)


## Lets go of someone a scene was holding.
func dismiss(id: String) -> void:
	if float(people[id].left) > HELD:
		people[id].left = 0.5


func sits_at(at: Vector2) -> bool:
	for id: String in people:
		if people[id].doing == "tea" and (people[id].spot as Vector2).distance_to(at) < 0.3:
			return true
	return false


## How far someone is to speak to. Those at work on a floor above are spoken
## to from its door, and passers-by are not to be caught from across the court.
func away_from(id: String, at: Vector2) -> float:
	var who: Dictionary = people[id]
	if who.out != NOWHERE:
		return at.distance_to(who.out) + 0.4
	return at.distance_to(who.pos) + (0.0 if post_of(id).is_empty() else 0.7)


# --- Every frame --------------------------------------------------------------

func advance(delta: float) -> void:
	_clock += delta
	if not _coming.is_empty():
		_arrive()
	elif not _changing.is_empty():
		_change_one()
	if int(_clock / DRILL_BEAT + 0.72) != int((_clock - delta) / DRILL_BEAT + 0.72) and people.has("qin") and people.qin.doing == "work" and _there(people.qin):
		heard.emit("fan", people.qin.pos, _rng.randf_range(0.8, 0.95))
	for id: String in people:
		_live(id, people[id], delta)
	for ring in _bouts.size():
		if not _bouts[ring].is_empty():
			_fight(ring, delta)


func _there(who: Dictionary) -> bool:
	return (who.pos as Vector2).distance_to(who.spot) <= 0.15


func _live(id: String, who: Dictionary, delta: float) -> void:
	var body: Figure = who.figure
	if who.goal != who.spot:
		who.goal = who.spot
		who.route = _route(who)
	if not _there(who):
		_walk(who, delta)
		body.hold_walk(PACE, delta, true, who.doing == "work")
	else:
		who.left -= delta
		who.beat += delta
		if who.doing != "spar":
			_settle(id, who, body, delta)
		if who.left <= 0.0:
			_plan(id, who)
	var high: float = _view.ground_under(who.pos)
	if who.out != NOWHERE and float(who.high) > 0.0:
		high = float(who.high) * clampf((who.pos as Vector2).distance_to(who.out) / 1.6, 0.0, 1.0)
		# The pond's bridge rises higher than either end of it.
		high = maxf(high, _view.ground_under(who.pos))
	if who.doing == "sit" and _there(who):
		high = 0.06
	body.position = Vector3(who.pos.x, high, who.pos.y)
	body.rotation.y = lerp_angle(body.rotation.y, atan2(who.dir.x, who.dir.y), 1.0 - exp(-9.0 * delta))
	body.advance(delta)


func _walk(who: Dictionary, delta: float) -> void:
	var next: Vector2 = who.route[0] if not who.route.is_empty() else who.spot
	# Past the door there is nothing to go round.
	if who.route.size() <= 1 and who.door != NOWHERE and next == who.spot:
		who.out = who.door
	var step: float = PACE * delta
	var to: Vector2 = next - who.pos
	if to.length() > 0.01:
		who.dir = to.normalized()
	var at: Vector2 = (who.pos as Vector2).move_toward(next, step)
	if who.out == NOWHERE:
		at = _view._clear(at)
		# Something solid in the way after all: here will do.
		who.stuck = float(who.get("stuck", 0.0)) + delta if at.distance_to(who.pos) < step * 0.3 else 0.0
		if float(who.stuck) > 1.5:
			who.stuck = 0.0
			who.spot = at
			who.goal = at
			who.route = []
			who.doing = "stroll"
			who.left = 1.0
	who.pos = at
	if at.distance_to(next) < 0.12 and not who.route.is_empty():
		if next == who.out and next != who.spot:
			who.out = NOWHERE
			who.high = who.rise if who.has("rise") else 0.0
		who.route.pop_front()


func _settle(id: String, who: Dictionary, body: Figure, delta: float) -> void:
	match who.doing:
		"sit":
			who.dir = Vector2(0, 1)
			body.hold_sit()
		"tea":
			who.dir = who.face
			body.hold_chair()
		"work":
			who.dir = who.face
			if post_of(id).task == "drill":
				body._unarmed = false
				var beat: float = fmod(_clock, DRILL_BEAT)
				if beat < 0.95:
					body.strike(DRILL[int(_clock / DRILL_BEAT) % DRILL.size()], beat, 0.42, 0.95)
				else:
					body.hold_walk(0.0, delta)
			else:
				var second: bool = body.hold_task(who.beat)
				if second and not who.get("struck", false) and post_of(id).task == "hammer":
					_view.smithy.strike()
					heard.emit("clash", who.pos, _rng.randf_range(0.62, 0.7))
				who.struck = second
		"train":
			var beat: float = fmod(who.beat, 1.25)
			if beat < 0.8:
				body._unarmed = false
				body.strike(MOVES[int(who.beat / 1.25) % MOVES.size()], beat, 0.28, 0.8)
			else:
				body.hold_walk(0.0, delta)
		"bow":
			body._unarmed = true
			body.hold(body.Poses.BOW, 6.0)
		"show":
			# Three blows at the air, and she stands with her weapon in hand.
			body._unarmed = false
			if who.beat < 2.7:
				body.strike(["slash_r", "spin", "overhead"][int(who.beat / 0.9)], fmod(who.beat, 0.9), 0.28, 0.9)
			else:
				body.hold(body.Poses.idle(body.weapon), 7.0)
		"talk":
			body._unarmed = true
			body.hold(body.Poses.TALK if sin(_clock * 1.3 + who.pos.x) > 0.0 else body.Poses.idle("none"), 5.0)
		_:
			body.hold_walk(0.0, delta, true)


# --- What to do next ----------------------------------------------------------

func _tend(who: Dictionary) -> void:
	who.merge({"doing": "tend", "left": 9999.0, "dir": Vector2(0, 1).rotated(-_view.TEA_TURN)}, true)


## Sends someone somewhere: `door` and `rise` when it is up some steps.
func _send(who: Dictionary, doing: String, at: Vector2, face := Vector2(0, 1), door := NOWHERE, rise: float = 0.0) -> void:
	who.doing = doing
	who.spot = at
	who.face = face.normalized()
	who.door = door
	who.rise = rise
	if who.out == NOWHERE:
		who.high = rise
	who.beat = 0.0
	who.left = _rng.randf_range(9.0, 18.0)


## To the next of their posts.
func _work(id: String, who: Dictionary) -> void:
	var posts: Array = post_of(id).at
	who.post = (int(who.post) + 1) % posts.size()
	var post: Dictionary = posts[who.post]
	if post.has("hall"):
		var turn: float = -_view.PLACES[post.hall][1]
		_send(who, "work", _view.hall_spot(post.hall, post.at), (post.face as Vector2).rotated(turn), _view.hall_spot(post.hall, post.door), post.high)
	else:
		_send(who, "work", post.at, post.face)
	who.left = _rng.randf_range(16.0, 32.0)


func _plan(id: String, who: Dictionary) -> void:
	if Catalog.hosts().has(id):
		_tend(who)
		return
	# Work and leisure by turns, never more than two stints together.
	if not post_of(id).is_empty() and not _resting(id) and (who.doing != "work" or (int(who.stints) < 2 and _rng.randf() < 0.55)):
		who.stints = int(who.stints) + 1 if who.doing == "work" else 1
		_work(id, who)
		return
	if _resting(id):
		_rest(id, who, "sit" if _rng.randf() < 0.5 else "stroll")
		return
	var roll: float = _rng.randf()
	if roll < 0.34 and _seek_bout(id):
		return
	if roll < 0.5 and _seek_talk(id, who):
		return
	# Whoever has just had tea gets up for something else.
	if roll < 0.6 and who.doing != "tea" and _seek_tea(who):
		return
	_rest(id, who, ["stroll", "sit", "train"][_rng.randi() % 3])


func _rest(id: String, who: Dictionary, doing: String) -> void:
	var spots: Array = _view.SPOTS[doing].filter(func(spot: Vector2) -> bool:
		for other: String in people:
			if other != id and (people[other].spot as Vector2).distance_to(spot) < 1.2:
				return false
		return true)
	if spots.is_empty():
		_send(who, "stroll", who.pos if who.out == NOWHERE else who.out)
	else:
		_send(who, doing, spots[_rng.randi() % spots.size()])


func _seek_talk(id: String, who: Dictionary) -> bool:
	var others: Array = people.keys().filter(func(other: String) -> bool: return other != id and people[other].doing == "stroll" and _there(people[other]) and people[other].out == NOWHERE)
	if others.is_empty():
		return false
	var other: Dictionary = people[others[_rng.randi() % others.size()]]
	var from: Vector2 = who.pos if who.out == NOWHERE else who.out
	_send(who, "talk", _view._clear(other.pos + (other.pos as Vector2).direction_to(from) * 1.5))
	who.dir = (who.spot as Vector2).direction_to(other.pos)
	# The other waits for as long as it takes to get there.
	other.doing = "talk"
	other.dir = -who.dir
	other.left = who.left + from.distance_to(other.pos) / PACE
	return true


## To a free chair at the tea house.
func _seek_tea(who: Dictionary) -> bool:
	for index in _view._seats.size():
		var seat: Dictionary = _view._seats[index]
		if seat.home == "tea" and index != _view.seat and not sits_at(seat.at):
			_send(who, "tea", seat.at, (seat.at as Vector2).direction_to(seat.table), seat.rise, TeaHouse.FLOOR)
			who.left = _rng.randf_range(25.0, 45.0)
			return true
	return false


# --- Sparring -----------------------------------------------------------------

## Not well enough yet to work or practise.
func _resting(id: String) -> bool:
	return _view.run.guests.has(id) or (_view.run.juniors.has(id) and Juniors.is_hurt(_view.run, id))


func _may_spar(id: String) -> bool:
	return not Catalog.hosts().has(id) and not _resting(id) and people[id].doing != "spar" and float(people[id].left) < HELD


func _seek_bout(id: String) -> bool:
	var ring: int = _bouts.find({})
	var others: Array = people.keys().filter(func(other: String) -> bool: return other != id and _may_spar(other) and people[other].doing in ["stroll", "sit", "train"])
	if ring < 0 or others.is_empty():
		return false
	_start_bout(ring, id, others[_rng.randi() % others.size()])
	return true


func _start_bout(ring: int, one: String, other: String) -> void:
	_bouts[ring] = {"sides": [one, other], "time": 0.0, "long": BOUT_BEAT * _rng.randi_range(9, 16), "waited": 0.0}
	for side in 2:
		var who: Dictionary = people[_bouts[ring].sides[side]]
		_send(who, "spar", RINGS[ring][side], (RINGS[ring][1 - side] as Vector2) - RINGS[ring][side])
		who.left = HELD * 0.5


## A bow, blow for blow by turns, and a bow.
func _fight(ring: int, delta: float) -> void:
	var bout: Dictionary = _bouts[ring]
	var pair: Array = bout.sides.map(func(id: String) -> Dictionary: return people[id])
	# Called away by a scene, or never came.
	bout.waited += delta
	if pair[0].doing != "spar" or pair[1].doing != "spar" or (bout.time == 0.0 and bout.waited > 45.0):
		_end_bout(ring)
		return
	if not _there(pair[0]) or not _there(pair[1]):
		for who: Dictionary in pair:
			if _there(who):
				who.dir = who.face
				who.figure.hold_walk(0.0, delta)
		return
	var before: float = bout.time
	bout.time += delta
	var time: float = bout.time - 1.4
	var over: bool = time > float(bout.long)
	for side in 2:
		var who: Dictionary = pair[side]
		var body: Figure = who.figure
		who.dir = who.face
		body._unarmed = false
		if time < 0.0 or over:
			body._unarmed = true
			body.hold(body.Poses.BOW if (time < -0.4 or (over and time < bout.long + 1.0)) else body.Poses.idle("none"), 6.0)
			continue
		var beat: float = fmod(time, BOUT_BEAT)
		var turn: int = int(time / BOUT_BEAT)
		var swing: float = sin(clampf((beat - 0.2) / 0.7, 0.0, 1.0) * PI)
		if turn % 2 == side:
			body.strike(MOVES[(turn * 7 + ring) % MOVES.size()], beat, 0.42, 0.95)
			body.position += Vector3(who.face.x, 0, who.face.y) * swing * 0.45
		else:
			if beat > 0.22 and beat < 0.85:
				body.hold(body.Poses.PARRY, 20.0)
			else:
				body.hold(body.Poses.idle(body.weapon), 10.0)
			body.position -= Vector3(who.face.x, 0, who.face.y) * swing * 0.25
	if time > 0.0 and not over and fmod(time, BOUT_BEAT) >= 0.42 and fmod(maxf(before - 1.4, 0.0), BOUT_BEAT) < 0.42:
		var middle: Vector2 = ((pair[0].pos as Vector2) + pair[1].pos) * 0.5
		_view.fx.spark(middle, "none", false)
		heard.emit("clash", middle, _rng.randf_range(0.95, 1.25))
	if time > float(bout.long) + 1.5:
		_end_bout(ring)


func _end_bout(ring: int) -> void:
	var sides: Array = _bouts[ring].sides
	_bouts[ring] = {}
	for id: String in sides:
		if people[id].doing == "spar":
			people[id].doing = "stroll"
			people[id].left = _rng.randf_range(0.5, 4.0)


# --- A lesson ------------------------------------------------------------------

## Two trade pointers in the first ring, in their places at once, whoever was
## sparring there before, with all who are free standing round to learn.
## Returns how many seconds it takes.
func trade_pointers(pair: Array) -> float:
	all_here()
	for ring in _bouts.size():
		if not _bouts[ring].is_empty() and (ring == 0 or _bouts[ring].sides.any(func(id: String) -> bool: return pair.has(id))):
			_end_bout(ring)
	_start_bout(0, pair[0], pair[1])
	_bouts[0].long = BOUT_BEAT * LESSON_BLOWS
	for id: String in pair:
		_put_there(people[id])
		people[id].dir = people[id].face
	_gather_round(pair)
	return 1.4 + BOUT_BEAT * LESSON_BLOWS + 1.5


## Those who drill come first, then whoever is out on the grounds, then those
## who must leave their work. The side towards the plum is left open to see from.
func _gather_round(pair: Array) -> void:
	var middle: Vector2 = ring_middle()
	var free: Array = people.keys().filter(func(id: String) -> bool: return not pair.has(id) and not Catalog.hosts().has(id) and not _view.run.guests.has(id) and float(people[id].left) < HELD and people[id].doing != "spar")
	var rank: Callable = func(id: String) -> int: return 0 if post_of(id).get("task", "") == "drill" else 1 if people[id].out == NOWHERE else 2
	free.sort_custom(func(a: String, b: String) -> bool: return rank.call(a) < rank.call(b))
	# From the middle of the arc outwards, so that a few still stand together.
	for step in WATCHERS * 2:
		if free.is_empty():
			return
		var turn: float = ceili(step * 0.5) * 0.3 * (1.0 if step % 2 else -1.0)
		var at: Vector2 = middle + Vector2.LEFT.rotated(turn) * WATCH_FROM
		if absf(turn) > 1.3 or at.distance_to(_view.master_at) < 1.0 or _view._clear(at).distance_to(at) > 0.05:
			continue
		var who: Dictionary = people[free.pop_front()]
		_send(who, "watch", at, at.direction_to(middle))
		_put_there(who)
		who.dir = who.face
		who.left = HELD * 0.5


## The lesson is over or has been cut short: everyone back to their day.
func end_lesson() -> void:
	if not _bouts[0].is_empty():
		_end_bout(0)
	for id: String in people:
		if people[id].doing == "watch":
			people[id].doing = "stroll"
			people[id].left = _rng.randf_range(0.5, 4.0)


static func ring_middle() -> Vector2:
	return ((RINGS[0][0] as Vector2) + RINGS[0][1]) * 0.5


# --- Finding the way ----------------------------------------------------------

func _route(who: Dictionary) -> Array:
	var found: Array = []
	var from: Vector2 = who.pos
	if who.out != NOWHERE:
		# Already past the door of the place they are bound for.
		if who.out == who.door:
			return [who.spot]
		found.append(who.out)
		from = who.out
	found.append_array(way(from, who.spot if who.door == NOWHERE else who.door))
	if who.door != NOWHERE:
		found.append(who.spot)
	return found


## The corners to walk by from one open spot to another, ending at `to`.
func way(from: Vector2, to: Vector2) -> Array:
	if ways == null:
		_draw_ways()
	var start: Vector2i = _open_cell(from)
	var finish: Vector2i = _open_cell(to)
	var points: PackedVector2Array = ways.get_point_path(start, finish, true)
	var found: Array = []
	var at: Vector2 = from
	for index in range(1, points.size()):
		# Cuts every corner that can be.
		if not _straight(at, points[index]):
			at = points[index - 1]
			found.append(at)
	found.append(to)
	return found


func _straight(from: Vector2, to: Vector2) -> bool:
	var steps: int = ceili(from.distance_to(to) / (CELL * 0.6))
	for step in range(1, steps + 1):
		if ways.is_point_solid(_cell(from.lerp(to, float(step) / steps))):
			return false
	return true


func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).round()).clamp(ways.region.position, ways.region.end - Vector2i.ONE)


func _open_cell(at: Vector2) -> Vector2i:
	var middle: Vector2i = _cell(at)
	var best: Vector2i = middle
	var least: float = INF
	for x in range(-3, 4):
		for y in range(-3, 4):
			var cell: Vector2i = middle + Vector2i(x, y)
			var far: float = (Vector2(cell) * CELL).distance_to(at)
			if far < least and ways.is_in_boundsv(cell) and not ways.is_point_solid(cell):
				least = far
				best = cell
	return best


func _draw_ways() -> void:
	ways = AStarGrid2D.new()
	var all: Rect2 = _view.YARD.merge(_view.GATEWAY).merge(_view.ROAD)
	ways.region = Rect2i(Vector2i((all.position / CELL).floor()), Vector2i((all.size / CELL).ceil()) + Vector2i.ONE)
	ways.cell_size = Vector2.ONE * CELL
	ways.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	ways.update()
	ways.fill_solid_region(ways.region, true)
	for place: Rect2 in [_view.YARD, _view.GATEWAY, _view.ROAD]:
		var first := Vector2i((place.position / CELL).ceil())
		ways.fill_solid_region(Rect2i(first, Vector2i((place.end / CELL).floor()) - first + Vector2i.ONE), false)
	var solid: Array = _view._blocks.duplicate()
	for id: String in _view._hall_blocks:
		solid.append_array(_view._hall_blocks[id])
	for spot: Vector3 in solid:
		var middle := Vector2(spot.x, spot.y)
		var far: float = spot.z + 0.45
		for x in range(ceili((middle.x - far) / CELL), floori((middle.x + far) / CELL) + 1):
			for y in range(ceili((middle.y - far) / CELL), floori((middle.y + far) / CELL) + 1):
				var cell := Vector2i(x, y)
				if ways.is_in_boundsv(cell) and (Vector2(cell) * CELL).distance_to(middle) < far:
					ways.set_point_solid(cell)
