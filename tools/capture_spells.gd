extends "res://addons/hatchery/testing/capture_runner.gd"
## Every attack of one disciple on a sheet, a row for each: as its first blow
## lands, in the middle of it, and after its last. Then one whole picture of the
## technique and of the secret art. An officer's or a pair's moves are asked for by id.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_spells.gd -GameArgs '--who=lian' -TimeoutSeconds 55
## [--land=crimson_gate] [--pair=hong+lian] [--foe=sovereign]
const Growth = preload("res://tools/growth.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const TILE := Vector2i(640, 360)
## What is cut from the middle of each picture for its tile.
const CUT := Vector2i(1280, 720)

var _screen: Node
var _at := Vector2.ZERO
var _foes: Array = []


func tour() -> void:
	var who: String = LaunchArgs.value("who", "lian")
	var main: Node = await open_scene("res://scenes/main.tscn")
	var land := LaunchArgs.value("land", "crimson_gate")
	var foe := LaunchArgs.value("foe", "")
	# A hired disciple leaves her post once recruited.
	var recruit: String = Catalog.territory(land).get("recruit", {}).get("id", "")
	var hired: bool = not foe.is_empty() and not recruit.is_empty() and Catalog.officer(foe).get("disciple", "") == recruit
	main.run = Growth.sect_before(land if hired else "white_jade_registry", "lian", 3)
	main.start_battle(land, who)
	_screen = main.screens.current
	_screen.set_physics_process(false)
	_screen.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var sim: RefCounted = _screen.sim
	_at = sim.camps[0].pos + Vector2(0, 3)
	_foes = sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1).slice(0, 46)
	sim.troops.assign(_foes)
	var caster: RefCounted = sim.hero
	for one: RefCounted in sim.fighters:
		if one.id == foe:
			caster = one
	sim.fighters.assign([sim.hero])
	for prop: Dictionary in sim.props:
		prop.used = true
	for body: Node3D in _screen.view._figures.values():
		body.visible = body == _screen.view.figure_of(sim.hero)
	_screen.hud.visible = false
	var rows: Array = []
	var pair: String = LaunchArgs.value("pair", "")
	if not foe.is_empty():
		if caster == sim.hero:
			push_error("Officer absent: " + foe)
			failed = true
			return
		sim.fighters.append(caster)
		_screen.view.figure_of(caster).visible = true
		for index in caster.info.moves.size():
			rows.append(["foe", caster.info.moves[index]])
	elif not pair.is_empty():
		rows = [["art", Catalog.pair(pair)]]
	else:
		for kind: String in ["lights", "heavies"]:
			for move: Dictionary in sim.hero.info[kind]:
				rows.append(["light" if kind == "lights" else "heavy", move])
		for kind: String in ["dash", "finish", "art", "secret"]:
			rows.append([kind, sim.hero.info[kind]])
	var tag: String = foe if not foe.is_empty() else pair.replace("+", "_") if not pair.is_empty() else who
	var sheets: int = ceili(rows.size() / 4.0)
	for sheet in sheets:
		var here: Array = rows.slice(sheet * 4, sheet * 4 + 4)
		var page := Image.create(TILE.x * 3, TILE.y * here.size(), false, Image.FORMAT_RGB8)
		for index in here.size():
			await _row(caster, here[index][0], here[index][1], page, index, tag)
		var path: String = out_dir.path_join("spells_%s_%d.png" % [tag, sheet + 1])
		failed = page.save_png(path) != OK or failed
		shots.append(path)


func _row(caster: RefCounted, kind: String, move: Dictionary, page: Image, row: int, tag: String) -> void:
	_set_out(caster)
	# The last move plays itself out unseen, to keep the tour short.
	_play(caster, 50, false)
	_set_out(caster)
	var sim: RefCounted = _screen.sim
	sim.begin_move(caster, move, kind)
	caster.dir = Vector2(0, -1)
	var hits: Array = move.hits
	var first: int = int(float(hits[0].at) * 60.0)
	var last: int = int(float(hits[hits.size() - 1].at) * 60.0)
	var moments: Array = [first + 3, first + 8, first + 16] if hits.size() == 1 else [first + 6, (first + last) / 2 + 6, last + 8]
	if kind == "secret":
		# Its coming is part of it.
		moments[0] = first - 7
	var now: int = 0
	for index in 3:
		await _play(caster, int(moments[index]) - now, true)
		now = moments[index]
		await RenderingServer.frame_post_draw
		var seen: Image = root.get_texture().get_image()
		if index == 2 and kind in ["art", "secret"]:
			await shot("spell_%s_%s" % [tag, kind])
		seen.convert(Image.FORMAT_RGB8)
		var tile: Image = seen.get_region(Rect2i((seen.get_size() - CUT) / 2, CUT))
		tile.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
		page.blit_rect(tile, Rect2i(Vector2i.ZERO, TILE), Vector2i(index * TILE.x, row * TILE.y))


## Everyone back in place, whole and held where they stand.
func _set_out(caster: RefCounted) -> void:
	var sim: RefCounted = _screen.sim
	caster.pos = _at
	caster.prev = _at
	caster.dir = Vector2(0, -1)
	if caster != sim.hero:
		sim.hero.pos = _at + Vector2(1.5, 3.4)
		sim.hero.prev = sim.hero.pos
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.shots.clear()
	sim.patches.clear()
	for index in _foes.size():
		var one: RefCounted = _foes[index]
		var turn: float = index * 2.39996
		one.pos = _at + Vector2(0, -4.5) + Vector2(sin(turn), cos(turn)) * 1.35 * sqrt(index + 1.0)
		if one.pos.distance_to(_at) < 1.8:
			one.pos = _at + Vector2(-9 - index * 0.1, -3)
		one.prev = one.pos
		one.velocity = Vector2.ZERO
		one.hp = 99999.0
		one.state = Trooper.WALK
		one.time = 0.0
		one.height = 0.0
		one.rise = 0.0
		one.chill = 0.0
		one.burn = 0.0
	_screen.view._focus = Vector3(_at.x, 1.5, _at.y)
	_screen.view.yaw = 0.35
	_screen.view.pitch = -0.4


func _play(caster: RefCounted, ticks: int, moves: bool) -> void:
	var sim: RefCounted = _screen.sim
	for step in ticks:
		sim.tick()
		for event: Dictionary in sim.take_events():
			_screen._react(event)
		if caster != sim.hero and not moves:
			caster.enter("free")
			caster.rest = 9.0
		_screen.view.draw_state(1.0, 1.0 / 60.0)
	# Only what is pictured is drawn: the view itself advances a tick at a time.
	if moves:
		await frames(2)
