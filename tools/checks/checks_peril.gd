extends "res://addons/hatchery/testing/check_module.gd"
## Juniors in danger: how one who is hurt leaves the fight, and where she goes.
const Run = preload("res://scripts/rules/run.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Bot = preload("res://tools/battle_bot.gd")


## A battle with one junior for each role, all with Lian.
static func battle(land: String, ids: Array = ["xiaoyu"], others: Array = [], companies: int = 1) -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	for id: String in others:
		run.join(id)
	for index in ids.size():
		Juniors.join(run, ids[index], run.roster.keys()[index / 2 if companies == 1 else index % run.roster.size()])
	run.captured.assign(Catalog.territories().map(func(one: Dictionary) -> String: return one.id))
	return BattleSim.new(run.battle_setup(land, "lian", [], companies))


static func strike(sim: RefCounted, one: Trooper, down_to: float) -> void:
	while one.hp > one.full * down_to:
		Crowd.wound(sim, one, one.full * 0.05, Vector2(0.1, 0), 0.0, null)


## Ticks with the leader kept alive; what was said of the juniors meanwhile.
static func wait(sim: RefCounted, seconds: float, bot: RefCounted = null, until: Callable = func() -> bool: return false) -> Array:
	var heard: Array = []
	for tick in int(seconds * 60.0):
		if bot != null:
			bot.act(sim)
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind.begins_with("junior_"):
				heard.append(event)
		if until.call() or not sim.outcome.is_empty():
			break
	return heard


static func kinds(heard: Array, id: String = "") -> Array:
	return heard.filter(func(event: Dictionary) -> bool: return id.is_empty() or event.id == id).map(func(event: Dictionary) -> String: return event.kind)


func check_junior_withdrawal():
	var sim: RefCounted = battle("nine_bend", ["xiaoyu", "ping", "zhen"], ["hong"])
	_check("one of each role", sim.novices.map(func(one: Trooper) -> String: return one.role) == ["sword", "guard", "bow"])
	var bot := Bot.new(3)
	# Into the thick of it, with all of them well.
	for tick in 60 * 25:
		bot.act(sim)
		sim.hero.hp = sim.hero.max_hp
		for one: Trooper in sim.novices:
			one.hp = one.full
		sim.tick()
	_check("nobody leaves while she is well", sim.novices.all(func(one: Trooper) -> bool: return one.plight.is_empty()) and not sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "junior_leaves"))
	for one: Trooper in sim.novices:
		strike(sim, one, 0.3)
	_check("nor at a little over the mark", sim.novices.all(func(one: Trooper) -> bool: return one.plight.is_empty()))
	for one: Trooper in sim.novices:
		strike(sim, one, 0.24)
	var heard: Array = wait(sim, 0.1, bot)
	_check("under it each says so, once", kinds(heard).count("junior_leaves") == 3, str(kinds(heard)))
	# Nothing may hurt them for this: what is asked is where they go.
	var blows: int = 0
	var sought: int = 0
	var jumps: int = 0
	for tick in 60 * 60:
		bot.act(sim)
		sim.hero.hp = sim.hero.max_hp
		for one: Trooper in sim.novices:
			one.hp = maxf(one.hp, one.full * 0.2)
		sim.tick()
		for one: Trooper in sim.novices:
			blows += int(one.state in [Trooper.WINDUP, Trooper.STRIKE])
			jumps += int(one.pos.distance_to(one.prev) > 0.6)
		sought += sim.troops.filter(func(one: Trooper) -> bool: return one.target is Trooper and one.state != Trooper.DEAD and not one.target.junior.is_empty()).size()
		heard.append_array(sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind.begins_with("junior_")))
	_check("they strike at nobody", blows == 0, str(blows))
	_check("and nobody seeks them", sought == 0, str(sought))
	_check("each is safe, and on her feet all the way", kinds(heard).count("junior_safe") == 3 and jumps == 0, str([kinds(heard), jumps]))
	_check("where it is ours", sim.novices.all(func(one: Trooper) -> bool: return one.plight == "safe" and one.since < 60.0 and (one.rally_by < 0 or sim.camps[one.rally_by].taken)), str(sim.novices.map(func(one: Trooper) -> Array: return [one.plight, one.since, one.pos, one.rally])))
	_check("and she left only once", kinds(heard).count("junior_leaves") == 3)
	var she: Trooper = sim.novices[0]
	var at: Vector2 = she.pos
	she.hp = she.full
	wait(sim, 5.0, bot)
	_check("she does not come back into it", she.plight == "safe" and she.pos == at)
	Crowd.wound(sim, she, 9999.0, Vector2(9, 0), 4.0, null)
	_check("nor can anything reach her there", she.hp == she.full)
	sim.release()
	return verdict()


## From wherever she is hurt, on every land juniors go to.
func check_junior_way_back():
	for land: Dictionary in Catalog.territories():
		if not Juniors.travelling(_sect(), "lian", land.id).is_empty():
			_way_back(land.id)
	return verdict()


static func _sect() -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	Juniors.join(run, "xiaoyu", "lian")
	return run


func _way_back(land: String) -> void:
	var sim: RefCounted = battle(land)
	var she: Trooper = sim.novices[0]
	# As far as they get once every gate has been opened, whose way she was not told.
	for gate: Dictionary in sim.gates:
		sim.Posts.open_gate(sim, gate)
	var road_home: RefCounted = null if sim.ground == null else sim.ways.lay(sim.hero.pos)
	var from: Vector2 = she.pos
	var far: float = 0.0
	for camp: Dictionary in sim.camps:
		var at: Vector2 = camp.pos + Vector2(0, float(camp.radius) + 3.0)
		var road: float = at.distance_to(sim.hero.pos) if sim.ground == null else sim.ways.far(road_home, at)
		if road > far and road < INF:
			far = road
			from = sim.keep_clear(at, 0.4)
	she.pos = from
	she.prev = from
	she.hp = she.full * 0.2
	# Only she moves: the rest would take a while, and is asked above.
	sim.troops.assign([she])
	sim.fighters.assign([sim.hero])
	for tick in 60 * 89:
		sim.ticks += 1
		Crowd.tick(sim)
		if she.plight == "safe":
			break
	_check("%s: back from %d m" % [land, roundi(far)], she.plight == "safe" and she.since < 85.0 and far > 15.0, str([far, from, she.pos, she.rally, she.since]))
	sim.release()
