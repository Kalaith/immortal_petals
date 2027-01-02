extends "res://addons/hatchery/testing/check_module.gd"
## The edge chosen at a weapon's third tempering: what it costs, what it keeps to
## itself, and what each of them does to the same crowd.
const Run = preload("res://scripts/rules/run.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Reactions = preload("res://scripts/rules/battle/reactions.gd")


func _run_of(id: String) -> RefCounted:
	var run: RefCounted = Run.new_game(6)
	if id != "lian":
		run.join(id)
	run.buildings.forge = 1
	run.captured.assign(["willow_ford", "mist_vale", "crimson_gate"])
	run.roster[id].temper = 3
	run.roster[id].realm = 1
	return run


func check_edges():
	for id: String in Catalog.disciple_ids():
		var run: RefCounted = _run_of(id)
		var two: Array = Edges.of(id).map(func(edge: Dictionary) -> String: return edge.id)
		if two.is_empty():
			continue
		run.iron = 10
		run.roster[id].temper = 2
		_check("%s: not before the third tempering" % id, not Edges.choose(run, id, two[0]) and Edges.chosen(run, id).is_empty())
		run.roster[id].temper = 3
		_check("%s: the first is free" % id, Edges.choose(run, id, two[0]) and run.iron == 10 and Edges.chosen(run, id) == two[0])
		_check("%s: chosen twice costs nothing" % id, not Edges.choose(run, id, two[0]) and run.iron == 10)
		_check("%s: the other costs iron, once, and takes its place" % id, Edges.choose(run, id, two[1]) and run.iron == 10 - Balance.integer("temper.regrind") and Edges.chosen(run, id) == two[1])
		_check("%s: not again without iron" % id, not Edges.choose(run, id, two[0]) and Edges.chosen(run, id) == two[1])
		run.roster[id].temper = 9
		_check("%s: later steel keeps it" % id, Run.from_snapshot(run.snapshot()).roster[id].edge == two[1] and SaveGame.valid(_saved(run)))
		for other: String in Catalog.disciple_ids():
			if other != id:
				_check("%s: nobody else can have it" % id, Edges.find(other, two[0]).is_empty())
		var info: Dictionary = Catalog.disciple(id)
		_check("%s: without an edge nothing changes" % id, Edges.sharpen(info, "") == info)
		for edge: String in two:
			var made: Dictionary = Edges.sharpen(info, edge)
			_check("%s, %s: techniques and the book are as they were" % [id, edge], made.art == info.art and made.secret == info.secret and made.finish == info.finish and info == Catalog.disciple(id) and not info.lights[0].hits[0].has("back"))
			for kind: String in ["lights", "heavies"]:
				for index in info[kind].size():
					for hit in info[kind][index].hits.size():
						_check("%s, %s: no harder a blow" % [id, edge], made[kind][index].hits[hit].dmg == info[kind][index].hits[hit].dmg)
	return verdict()


func _saved(run: RefCounted) -> Dictionary:
	var data: Dictionary = run.snapshot()
	data[SaveGame.KEY] = SaveGame.VERSION
	return data


func check_edges_old_save():
	var run: RefCounted = _run_of("lian")
	run.iron = 0
	var old: Dictionary = run.snapshot()
	old.roster.lian.erase("edge")
	old[SaveGame.KEY] = 11
	var now: Dictionary = SaveGame._migrate(old)
	_check("an older save loads without an edge", SaveGame.valid(now) and now.roster.lian.edge == "")
	var loaded: RefCounted = Run.from_snapshot(now)
	_check("and she may choose one for nothing", Edges.choose(loaded, "lian", "long") and loaded.iron == 0)
	now.roster.lian.edge = "wide"
	_check("another's is refused", not SaveGame.valid(now))
	now.roster.lian.edge = "long"
	now.roster.lian.temper = 2
	_check("and one too early", not SaveGame.valid(now))
	return verdict()


## `id` with this edge before twenty-five soldiers in rows and the camp's captain.
func _field(id: String, edge: String) -> RefCounted:
	var run: RefCounted = _run_of(id)
	run.roster[id].edge = edge
	var sim := BattleSim.new(run.battle_setup("crimson_gate", id, ["alone"]))
	sim.hero.pos = sim.camps[0].pos
	sim.hero.dir = Vector2(0, -1)
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.props.clear()
	sim.rng.seed = 9
	sim.camps[0].awake = true
	var index: int = 0
	var kept: Array[Trooper] = []
	for one: Trooper in sim.troops:
		if one.team == 1 and one.camp == 0 and one.kind == Trooper.FOOT and index < 25:
			one.pos = sim.hero.pos + Vector2((index % 5 - 2) * 0.7, -1.2 - 0.6 * (index / 5))
			one.hp = 9999.0
			index += 1
			kept.append(one)
	sim.troops = kept
	sim.camps[0].captain.pos = sim.hero.pos + Vector2(40, 0)
	return sim


func _crowd(sim: RefCounted) -> Array:
	return sim.troops.filter(func(one: RefCounted) -> bool: return one.hp > 5000.0)


func check_edges_on_a_crowd():
	# Lian: as far again, and as hard on a guard.
	var hits: Dictionary = {}
	for edge: String in ["", "long", "weighted"]:
		var sim: RefCounted = _field("lian", edge)
		sim._strike(sim.hero, sim.hero.info.lights[0].hits[0], 1.0)
		var struck: int = _crowd(sim).filter(func(one: RefCounted) -> bool: return one.hp < 9999.0).size()
		var captain: RefCounted = sim.camps[0].captain
		captain.pos = sim.hero.pos + Vector2(0, -2)
		captain.shielded = false
		var poise: float = captain.poise
		sim._strike(sim.hero, sim.hero.info.lights[0].hits[0], 1.0)
		hits[edge] = [struck, poise - captain.poise]
		sim.release()
	_check("the long edge reaches more of them", hits.long[0] > hits[""][0] and hits.weighted[0] == hits[""][0], str(hits))
	_check("the weighted one wears a guard down", is_equal_approx(hits.weighted[1], hits[""][1] * 1.6) and is_equal_approx(hits.long[1], hits[""][1]), str(hits))
	# Hong: more at full force, or further.
	hits.clear()
	for edge: String in ["", "wide", "throwing"]:
		var sim: RefCounted = _field("hong", edge)
		sim.hero.move_kind = "light"
		sim._strike(sim.hero, sim.hero.info.lights[0].hits[0], 1.0)
		var whole: float = 0.0
		for one: RefCounted in _crowd(sim):
			whole = maxf(whole, 9999.0 - one.hp)
		var full: int = _crowd(sim).filter(func(one: RefCounted) -> bool: return 9999.0 - one.hp > whole * 0.9).size()
		var fastest: float = 0.0
		for one: RefCounted in _crowd(sim):
			fastest = maxf(fastest, one.velocity.length())
		hits[edge] = [full, fastest]
		sim.release()
	_check("the wide edge strikes six more in full", hits.wide[0] == hits[""][0] + 6 and hits.throwing[0] == hits[""][0], str(hits))
	_check("the throwing one throws further", hits.throwing[1] > hits[""][1] * 1.4 and is_equal_approx(hits.wide[1], hits[""][1]), str(hits))
	return verdict()


func check_edges_of_fans_and_thunder():
	# Su: one blow there and at most one back, or a crowd drawn together.
	var found: Dictionary = {}
	for edge: String in ["", "returning", "drawing"]:
		var sim: RefCounted = _field("su", edge)
		sim.begin_move(sim.hero, sim.hero.info.lights[0], "light")
		var blows: Dictionary = {}
		var drift: float = 0.0
		for tick in 100:
			var before: Dictionary = {}
			for one: RefCounted in _crowd(sim):
				before[one] = one.hp
			sim.tick()
			for one: RefCounted in before:
				if one.hp < before[one]:
					blows[one] = blows.get(one, []) + [before[one] - one.hp]
					drift = maxf(drift, one.velocity.length()) if edge == "drawing" else drift
		found[edge] = {"most": 0, "first": 0.0, "last": 0.0, "shots": sim.shots.filter(func(shot: Dictionary) -> bool: return not shot.arrow).size(), "drift": drift}
		for one: RefCounted in blows:
			if blows[one].size() > found[edge].most:
				found[edge].most = blows[one].size()
				found[edge].first = blows[one][0]
				found[edge].last = blows[one][-1]
		sim.release()
	_check("a fan strikes once", found[""].most == 1 and found.drawing.most == 1, str(found))
	_check("with the returning edge once more, half as hard", found.returning.most == 2 and found.returning.last < found.returning.first * 0.65, str(found.returning))
	_check("and is caught", found.returning.shots == 0)
	var sim: RefCounted = _field("su", "drawing")
	var hit: Dictionary = sim.hero.info.lights[0].hits[0]
	var one: RefCounted = _crowd(sim)[0]
	one.pos = sim.hero.pos + Vector2(1.0, -4)
	sim.hurt_trooper(one, sim.hero, hit, sim.hero.pos + Vector2(0, -4))
	_check("the drawing edge pulls in, and not too fast", one.velocity.x < -1.0 and one.velocity.length() <= 2.81, str(one.velocity))
	sim.release()
	# Yulan: a longer leap of the same number, or soldiers who forget to strike.
	var leaps: Dictionary = {}
	for edge: String in ["", "leaping", "heavy"]:
		var field: RefCounted = _field("yulan", edge)
		var line: Array = _crowd(field)
		# Twice, as they are looked up where they stood at the end of a tick.
		for time in 2:
			for index in line.size():
				line[index].pos = field.hero.pos + Vector2(0, -3.0 - 8.0 * index)
			if time == 0:
				field.tick()
				field.take_events()
		Reactions.set_off(field, "frost", field.hero, line[0].pos)
		Reactions.tick(field)
		var path: int = 0
		for event: Dictionary in field.take_events():
			if event.kind == "reaction":
				path = event.path.size()
		var struck: RefCounted = line[3]
		struck.rest = 0.0
		field.hurt_trooper(struck, field.hero, field.hero.info.lights[0].hits[0], field.hero.pos)
		leaps[edge] = [path, struck.rest]
		field.release()
	_check("the leaping edge goes from one to one eight metres on", leaps.leaping[0] > leaps[""][0] and leaps.heavy[0] == leaps[""][0], str(leaps))
	_check("no more often than thunder may", leaps.leaping[0] <= 1 + int(Balance.integer("battle.reactions.leap.leaps")), str(leaps))
	_check("the heavy edge leaves them dazed", leaps.heavy[1] >= 2.0 and leaps.leaping[1] < 1.0, str(leaps))
	return verdict()
