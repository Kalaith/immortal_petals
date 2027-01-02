extends "res://addons/hatchery/testing/capture_runner.gd"
## The third trailer's takes: every attack in its element, the lands, the juniors
## and what becomes of them, listed in shots_third.json. Prints `MARK <name> <frame>`
## as shots.gd does, for the cut. Nothing is saved.
##
##   --stage=spell   she stands in a ring of soldiers and does as she is told
##           boss    the land's commander, fought by the bot; --hp= the share it has left
##           trial   Heaven's Step
##           lands   --lands=a,b,c: a look up the road of each, `--long` seconds apiece
##           join    --who=: somebody comes up the road, is met and named
##           junior  --who= fights beside her mentor, seen from close by
##           down    Xiaoyu falls and is helped up; with --missed nobody comes
##           fates   the news that she is dead, and her page in the annals
##           rite    a breakthrough; spar, tea: two of the sect; master: face to face
##   --land= --leader=  --warm=<seconds before filming>  --long=<seconds filmed>
##   --do=<seconds>:<light|heavy|art|secret|call|finish>;...
##   --with=<sister>  the one who is there to be called
##   --lens=turn,far,high,look_high,fov,drift,closer   (degrees, metres, a second), or `play`
const Growth = preload("res://tools/growth.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Trial = preload("res://tools/checks/checks_trial.gd")
const Peril_ = preload("res://tools/checks/checks_peril.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Tribulation = preload("res://scripts/rules/battle/tribulation.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Hud = preload("res://scripts/presentation/battle/hud.gd")
const JuniorMarks = preload("res://scripts/presentation/battle/junior_marks.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")

var main: Node
var screen: Node
var sim: RefCounted
var bot := Bot.new(3)
var _began: int = -1
var _focus := Vector3.ZERO
## Where the camera looks: a callable that gives a place on the field.
var _watch: Callable
var _orders: Array = []
var _swings: int = 0


## Hands each tick of the battle to the take.
class Pilot extends RefCounted:
	var _act: Callable

	func _init(how: Callable) -> void:
		_act = how

	func act(battle: RefCounted) -> void:
		_act.call(battle)


## Of all the instruments, only what is said of the juniors.
class Marks extends Hud:
	## Puts the camera where the take has it: what is drawn hangs over somebody.
	var aim: Callable

	func announce(words: String, small: String = "") -> void:
		if words.contains("Xiaoyu"):
			super(words, small)

	func _draw() -> void:
		if aim.is_valid():
			aim.call()
		JuniorMarks.draw(self, sim, _plain)
		_draw_banner()


func tour() -> void:
	main = await open_scene("res://scenes/main.tscn", 3)
	# The movie writer's own driver is called Dummy, for which the toolkit keeps quiet.
	for one: Node in [main.sound.cues, main.sound.voice]:
		one.output_enabled = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	for order: String in LaunchArgs.value("do", "").split(";", false):
		_orders.append([float(order.get_slice(":", 0)), order.get_slice(":", 1)])
	match LaunchArgs.value("stage", "spell"):
		"spell":
			await _spell()
		"boss":
			await _boss()
		"trial":
			await _heaven()
		"lands":
			await _lands()
		"join":
			await _join()
		"junior":
			await _junior()
		"down":
			await _down()
		"fates":
			await _fates()
		"rite":
			await _rite()
		"spar":
			await _spar()
		"tea":
			await _tea()
		"master":
			await _master()


## A sect that holds all but the last land, everyone in it, all of them close.
func _grown() -> RefCounted:
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	for id: String in Catalog.disciple_ids():
		# Four set out at most: the fifth only where she is asked for.
		if id == "shan" and not "shan" in [LaunchArgs.value("leader"), LaunchArgs.value("with"), LaunchArgs.value("who")]:
			continue
		run.join(id)
		run.roster[id].realm = run.roster.lian.realm
		run.roster[id].dao = Catalog.disciple(id).daos[0].id
		run.roster[id].temper = 8
	for id: String in ["intro", "ending", "ending_two", "ending_three", "mei_meet", "call_sister"]:
		run.first_time(id)
	for land: String in run.captured:
		run.first_time("after_" + land)
	for known in Bonds.pairs(run):
		run.bonds[known] = Bonds.written(known)
	# Of a sect of five, whoever is to be called has to come along.
	if not LaunchArgs.value("with").is_empty():
		run.party = [LaunchArgs.value("with")]
	run.battles = 30
	return run


func _fight(land: String, companies: int = 1) -> void:
	main.start_battle(land, LaunchArgs.value("leader", "lian"), [], companies)
	screen = main.screens.current
	sim = screen.sim
	for quiet: String in ["drum", "rim"]:
		main.sound.cues.add(quiet, AudioStreamWAV.new(), -80.0)


func _bot(_sim: RefCounted) -> void:
	sim.hero.hp = sim.hero.max_hp
	bot.act(sim)


# --- Battle -------------------------------------------------------------------

func _spell() -> void:
	main.run = _grown()
	_fight(LaunchArgs.value("land", "crimson_gate"))
	var at: Vector2 = sim.camps[int(LaunchArgs.value("camp", "0"))].pos + Vector2(0, 3)
	var called: String = LaunchArgs.value("with", "")
	sim.hero.pos = at
	sim.hero.prev = at
	sim.hero.dir = Vector2(0, -1)
	var there: Array = [sim.hero]
	for one: RefCounted in Calls.sisters(sim):
		if one.disciple == called:
			one.pos = at + Vector2(3, 2)
			one.prev = one.pos
			one.call_rest = 0.0
			there.append(one)
	var officer: RefCounted = null
	if LaunchArgs.has("officer"):
		officer = sim.camps[int(LaunchArgs.value("camp", "0"))].captain
		officer.awake = true
		officer.pos = at + Vector2(0, -3.4)
		officer.prev = officer.pos
		there.append(officer)
	for one: RefCounted in sim.fighters:
		screen.view.figure_of(one).visible = there.has(one)
	sim.fighters.assign(there)
	# Packed about her like the seeds of a sunflower, the nearest just out of reach.
	var foes: Array = sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1 and one.kind == Trooper.FOOT).slice(0, int(LaunchArgs.value("foes", "130")))
	sim.troops.assign(foes)
	for index in foes.size():
		var turn: float = index * 2.39996
		foes[index].pos = sim.keep_clear(at + Vector2(sin(turn), cos(turn)) * (2.9 + 0.82 * sqrt(index + 1.0)), 0.4)
		foes[index].prev = foes[index].pos
	for camp: Dictionary in sim.camps:
		camp.awake = true
		camp.hold = 99999
	# Her own element alone: no oil jar of theirs goes up with it.
	for prop: Dictionary in sim.props:
		prop.used = true
	_watch = func() -> Vector2: return sim.hero.pos if LaunchArgs.has("follow") else at
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		sim.hero.hp = sim.hero.max_hp
		sim.hero.spirit = 100.0
		sim.steer(Vector2.ZERO)
		if officer != null and officer.hp > 0.0 and sim.hero.victim == null and not officer.state in ["thrown"]:
			officer.hp = officer.max_hp
			officer.enter("stunned")
		_obey())
	await _take()


## What the take asks for, at its time. A press that is too early is pressed again.
func _obey() -> void:
	if _began < 0:
		return
	if sim.hero.swings != _swings:
		_swings = sim.hero.swings
		mark("%s%d" % [sim.hero.move_kind, _swings])
	if _orders.is_empty() or (Engine.get_process_frames() - _began) / 60.0 < _orders[0][0]:
		return
	var what: String = _orders[0][1]
	if what == "call":
		if Calls.call_sister(sim):
			mark("call")
			_orders.pop_front()
	elif what == "finish":
		sim.press("heavy")
		_orders.pop_front()
	else:
		sim.press(what)
		_orders.pop_front()


## The storm at its height, the summit kept in the picture.
func _heaven() -> void:
	main.run = Trial.ready_sect()
	_fight("heaven_step")
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		_bot(_sim)
		sim.hero.pos = sim.hero.pos.limit_length(6.0)
		if _began >= 0 and sim.ticks % 75 == 0:
			if sim.ticks % 150 == 0:
				Tribulation.rings(sim, true)
			else:
				Tribulation.sweep(sim, Vector2(0.6, 0.8)))
	_watch = func() -> Vector2: return sim.hero.pos * 0.6
	await _take()


func _boss() -> void:
	main.run = _grown()
	_fight(LaunchArgs.value("land", "white_jade_registry"))
	var foe: RefCounted = sim.commander
	for camp: Dictionary in sim.camps:
		camp.hold = 99999
	sim.camps[sim.camps.size() - 1].awake = true
	foe.shielded = false
	sim.hero.pos = foe.pos + Vector2(0, 7)
	sim.hero.prev = sim.hero.pos
	sim.fighters.assign([sim.hero, foe])
	sim.troops.assign(sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1 and one.pos.distance_to(foe.pos) < 16.0).slice(0, 36))
	var share: float = float(LaunchArgs.value("hp", "0.45"))
	foe.hp = foe.max_hp * share
	_watch = func() -> Vector2: return sim.hero.pos.lerp(foe.pos, 0.4)
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		foe.hp = maxf(foe.hp, foe.max_hp * (share - 0.1))
		_bot(_sim))
	await _take()


func _lands() -> void:
	var long: float = float(LaunchArgs.value("long", "1.2"))
	_watch = func() -> Vector2: return sim.hero.pos + _ahead() * 12.0
	for land: String in LaunchArgs.value("lands", "willow_ford").split(","):
		main.run = _grown()
		_began = -1
		_fight(land)
		screen.hud.visible = false
		var ahead: Vector2 = _ahead()
		if not RenderingServer.frame_pre_draw.is_connected(_aim):
			RenderingServer.frame_pre_draw.connect(_aim)
		_turn = rad_to_deg(atan2(-ahead.x, -ahead.y))
		_focus = _flat(_watch.call())
		await frames(20)
		_began = Engine.get_process_frames()
		mark(land)
		await frames(int(long * 60.0))
	mark("ready")
	mark("end")


func _ahead() -> Vector2:
	var first: Dictionary = sim.camps[0] if not sim.camps.is_empty() else {}
	return Vector2(0, -1) if first.is_empty() else sim.hero.pos.direction_to(first.pos)


# --- Juniors ------------------------------------------------------------------

func _with_juniors() -> RefCounted:
	var run: RefCounted = Peril_.Run.new_game(21)
	run.join("hong")
	run.first_time("call_sister")
	run.battles = 9
	run.Juniors.join(run, "xiaoyu", "lian")
	run.Juniors.join(run, "ping", "hong")
	run.Juniors.join(run, "zhen", "hong")
	for id: String in run.roster:
		run.roster[id].realm = 1
		run.roster[id].dao = Catalog.disciple(id).daos[0].id
	run.captured.append("willow_ford")
	return run


func _junior() -> void:
	main.run = _with_juniors()
	_fight(LaunchArgs.value("land", "willow_ford"))
	var who: String = LaunchArgs.value("who", "xiaoyu")
	var she: Trooper = sim.novices.filter(func(one: Trooper) -> bool: return one.junior == who)[0]
	# A small fight in the clearing: the two of them, and some to spare.
	var at: Vector2 = sim.camps[0].pos
	sim.camps[0].hold = 99999
	sim.camps[0].awake = true
	for one: RefCounted in sim.fighters:
		screen.view.figure_of(one).visible = one == she.mentor
	sim.hero = she.mentor
	sim.hero.is_hero = true
	sim.fighters.assign([sim.hero])
	sim.novices.assign([she])
	for prop: Dictionary in sim.props:
		prop.used = true
	var foes: Array = sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1 and one.kind == Trooper.FOOT).slice(0, 16)
	sim.troops.assign([she] + foes)
	sim.hero.pos = at + Vector2(-1.9, 0.6)
	she.pos = at + Vector2(1.3, 0.0)
	for index in foes.size():
		foes[index].pos = at + Vector2(0, -3.6 - 1.4 * (index / 6)) + Vector2((index % 6 - 2.5) * 1.5, 0)
	for one: RefCounted in [sim.hero, she] + foes:
		one.prev = one.pos
		one.dir = Vector2(0, -1 if one.team == 0 else 1)
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		she.hp = she.full
		sim.hero.hp = sim.hero.max_hp
		sim.hero.spirit = 0.0
		for one: RefCounted in foes:
			if one.pos.distance_to(she.pos) > 2.2:
				one.hp = maxf(one.hp, 400.0)
			else:
				one.hp = minf(one.hp, 30.0)
		sim.steer(Vector2.ZERO)
		if sim.ticks % 45 == 0:
			sim.press("light")
		if she.state == Trooper.STRIKE and she.time < 0.01:
			mark("stroke%d" % Engine.get_process_frames()))
	_watch = func() -> Vector2: return she.pos.lerp(at, 0.3)
	await _take()


## Everyone of ours before the first stronghold.
func _into_the_fight() -> void:
	var camp: Dictionary = sim.camps[0]
	camp.hold = 99999
	var moved: Vector2 = camp.pos + Vector2(0, 7) - sim.hero.pos
	for one: RefCounted in sim.fighters + sim.troops:
		if one.team == 0:
			one.pos = sim.keep_clear(one.pos + moved, 0.4)
			one.prev = one.pos


func _down() -> void:
	main.run = _with_juniors()
	_fight("willow_ford")
	var she: Trooper = sim.novices.filter(func(one: Trooper) -> bool: return one.junior == "xiaoyu")[0]
	_into_the_fight()
	if LaunchArgs.has("missed"):
		await _missed(she)
		return
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		if she.plight.is_empty():
			she.hp = she.full
		_bot(_sim)
		if _began < 0:
			return
		var at: float = (Engine.get_process_frames() - _began) / 60.0
		if at > 0.7 and she.plight.is_empty():
			_strike_down(she)
			mark("fell")
			# Room to see her, and some way for whoever comes.
			sim.hero.pos = sim.keep_clear(she.pos + Vector2(9, 5), 0.5)
			sim.hero.prev = sim.hero.pos
			sim.troops.assign(sim.troops.filter(func(one: RefCounted) -> bool: return one == she or one.pos.distance_to(she.pos) > 5.5))
		elif she.plight == "down" and at > 2.2:
			var apart: float = sim.hero.pos.distance_to(she.pos)
			sim.steer(sim.hero.pos.direction_to(she.pos) if apart > 1.4 else Vector2.ZERO)
		elif she.saved and not _told:
			_told = true
			mark("saved"))
	_watch = func() -> Vector2: return she.pos
	await _take()


func _strike_down(she: Trooper) -> void:
	while she.plight != "down":
		sim.Camps.Crowd.wound(sim, she, 9999.0, Vector2(0.6, 0.2), 0.0, null)


## Alone on the road, with the battle going on without her behind.
func _missed(she: Trooper) -> void:
	var camp: Dictionary = sim.camps[0]
	var start := Vector2(float(sim.land.start[0]), float(sim.land.start[1]))
	var back: Vector2 = camp.pos.direction_to(start)
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		_bot(_sim)
		# They stay at it, all of them: nobody comes.
		for one: RefCounted in sim.fighters:
			if one.team == 0 and one.pos.distance_to(camp.pos) > 14.0:
				one.pos = camp.pos
		if _began >= 0 and she.plight == "left" and not _told:
			_told = true
			mark("missed"))
	screen.skip(float(LaunchArgs.value("warm", "2")))
	sim.novices.assign([she])
	she.pos = Vector2(float(LaunchArgs.value("spot", "0,0").get_slice(",", 0)), float(LaunchArgs.value("spot", "0,0").get_slice(",", 1)))
	back = camp.pos.direction_to(she.pos)
	she.prev = she.pos
	she.dir = back
	she.hp = 1.0
	_strike_down(she)
	she.pos = she.prev
	she.dir = back
	she.since = float(sim.rules.peril.window) - float(LaunchArgs.value("left", "6"))
	_turn = rad_to_deg(atan2(back.x, back.y))
	_watch = func() -> Vector2: return she.pos
	await _take(false)


var _told: bool = false


func _fates() -> void:
	var run: RefCounted = _with_juniors()
	run.first_time("intro")
	main.run = run
	var result: Dictionary = Peril_.fared(run, {"xiaoyu": "lost", "ping": "back"})
	result.merge({"kos": 212, "seconds": 171.0, "best_streak": 48, "officers": 3}, true)
	main.battle_over(result)
	await frames(50)
	_began = Engine.get_process_frames()
	mark("ready")
	await frames(240)
	var sect: Node = main.screens.current
	sect.shut()
	sect.use_place("map")
	sect.panel.to_annals.emit()
	for page in 30:
		if str(_all_words(sect.panel)).contains("swept"):
			break
		sect.panel.turn(1)
	await frames(12)
	mark("annals")
	await frames(330)
	mark("end")


func _all_words(from: Node) -> Array:
	return from.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text)


# --- At the sect --------------------------------------------------------------

func _sect() -> RefCounted:
	var run: RefCounted = _grown()
	for hall: String in Catalog.BUILDINGS:
		run.buildings[hall] = maxi(1, int(run.buildings[hall]))
	for work: Dictionary in Catalog.works():
		if not run.works.has(work.id):
			run.works.append(work.id)
	return run


func _join() -> void:
	var who: String = LaunchArgs.value("who", "xiaoyu")
	var junior: bool = not Catalog.junior(who).is_empty()
	var run: RefCounted = _sect()
	if junior and not run.juniors.has(who):
		run.Juniors.join(run, who, "lian")
	if junior:
		run.juniors[who].mentor = "lian"
		run.juniors[who].active = true
	main.run = run
	main.show_sect()
	screen = main.screens.current
	await frames(40)
	screen._show_joining({"id": who, "kind": Catalog.junior(who).how if junior else "disciple"}, Callable(), false)
	_hide([screen._prompt, screen._header])
	var scene: RefCounted = screen._joining
	mark("ready")
	var shot_now: int = -1
	while screen._joining != null and not scene.over:
		if scene._shot != shot_now:
			shot_now = scene._shot
			mark(["comes", "met", "named"][shot_now])
		await process_frame
	mark("end")


func _rite() -> void:
	var run: RefCounted = _sect()
	var who: String = LaunchArgs.value("leader", "lian")
	run.roster[who].realm = 2
	main.run = run
	main.show_sect()
	screen = main.screens.current
	await frames(40)
	_hide([screen._prompt, screen._header])
	# What it would ask of her is beside the point here.
	for more in 1:
		run.pills = 9
		run.roster[who].qi = 99999
	print("rite: ", run.breakthrough_block(who))
	screen._begin_rite(who, Catalog.disciple(who).daos[0].id)
	mark("ready")
	await frames(460)
	mark("end")


func _spar() -> void:
	main.run = _sect()
	main.start_spar(LaunchArgs.value("leader", "lian"), LaunchArgs.value("with", "hong"))
	screen = main.screens.current
	sim = screen.sim
	screen.autopilot = Pilot.new(func(_sim: RefCounted) -> void:
		for one: RefCounted in sim.fighters:
			one.hp = one.max_hp
		_bot(_sim))
	_watch = func() -> Vector2: return sim.hero.pos.lerp(sim.commander.pos, 0.5)
	await _take()


func _tea() -> void:
	main.run = _sect()
	# Close friends have said it all: these still have something to say.
	main.run.bonds = {}
	main.show_sect()
	screen = main.screens.current
	await frames(30)
	_hide([screen._prompt, screen._header])
	var place: String = LaunchArgs.value("place", "pond")
	var seat: int = screen.view._seats.find_custom(func(one: Dictionary) -> bool: return one.home == place and not screen.view.folk.sits_at(one.at))
	screen.view.master_at = screen.view._seats[seat].rise
	await frames(20)
	screen._offer_tea(seat)
	await frames(10)
	screen.panel.asked.emit(LaunchArgs.value("pair", "hong+su"))
	# Seen by whoever films it, not over the Master's shoulder.
	screen.view.master.visible = false
	await frames(40)
	mark("ready")
	await frames(150)
	screen._next_line()
	mark("answer")
	await frames(150)
	mark("end")


func _master() -> void:
	main.run = _sect()
	main.show_sect()
	screen = main.screens.current
	await frames(30)
	_hide([screen._prompt, screen._header])
	var view: Node3D = screen.view
	var at := Vector2(0, 17.65)
	view.master_at = at
	view.master_dir = Vector2(0, 1)
	for step in 260:
		var turn: float = 0.5 - step * 0.0022
		view.gaze = {"from": Vector3(at.x + sin(turn) * 2.5, 1.55, at.y + cos(turn) * 2.5), "at": Vector3(at.x, 1.33, at.y)}
		if step < 2:
			view._eye = view.gaze.from
		if step == 50:
			mark("ready")
		await process_frame
	mark("end")


# --- The camera ---------------------------------------------------------------

func mark(name: String) -> void:
	print("MARK %s %d" % [name, Engine.get_process_frames()])


func _hide(parts: Array) -> void:
	for part: CanvasItem in parts:
		part.modulate.a = 0.0


## Runs on unseen for `--warm`, then films for `--long`.
func _take(run_on: bool = true) -> void:
	var warm: float = float(LaunchArgs.value("warm", "0")) if run_on else 0.0
	if warm > 0.0:
		screen.skip(warm)
	await frames(12)
	_focus = _flat(_watch.call())
	screen.hud._banner_left = 0.0
	screen.hud.hush()
	if LaunchArgs.has("marks"):
		var marks := Marks.new(sim, screen.view.camera, false)
		for part: Node in marks.get_children():
			part.modulate.a = 0.0
		screen.hud.queue_free()
		screen.hud = marks
		screen.add_child(marks)
	screen.hud.visible = LaunchArgs.has("marks") or LaunchArgs.value("lens", "play") == "play"
	_began = Engine.get_process_frames()
	RenderingServer.frame_pre_draw.connect(_aim)
	if screen.hud is Marks:
		screen.hud.aim = _aim
	mark("ready")
	await frames(int(float(LaunchArgs.value("long", "5")) * 60.0))
	mark("end")


var _turn: float = 0.0


static func _flat(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, at.y)


func _aim() -> void:
	var lens: String = LaunchArgs.value("lens", "play")
	if lens == "play" or screen == null or not "view" in screen:
		return
	var n: PackedFloat64Array = lens.split_floats(",")
	var t: float = 0.0 if _began < 0 else (Engine.get_process_frames() - _began) / 60.0
	_focus = _focus.lerp(_flat(_watch.call()), 0.14)
	var turn: float = deg_to_rad(_turn + n[0] + n[5] * t)
	var camera: Camera3D = screen.view.camera
	camera.fov = n[4]
	camera.position = _focus + Vector3(sin(turn), 0, cos(turn)) * (n[1] - n[6] * t) + Vector3(0, n[2], 0)
	camera.look_at(_focus + Vector3(0, n[3], 0))
	# Banners and lamps on the camera's side of her would cross the picture.
	for thing: Dictionary in screen.view.clear._blockers:
		if thing.node != null and (thing.at - Vector2(_focus.x, _focus.z)).dot(Vector2(sin(turn), cos(turn))) > 1.5:
			thing.node.visible = false
	# The frame is about to be drawn: too late for the move to go out by itself.
	camera.force_update_transform()
	if screen.view.get("_sun") != null:
		screen.view._sun.directional_shadow_max_distance = 45.0 + n[1]
