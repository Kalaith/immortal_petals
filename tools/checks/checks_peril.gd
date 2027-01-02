extends "res://addons/hatchery/testing/check_module.gd"
## Juniors in danger: how one who is hurt leaves the fight, and where she goes.
const Run = preload("res://scripts/rules/run.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Peril = preload("res://scripts/rules/battle/peril.gd")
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


## A quiet spot: nobody about who could strike, and she is down in it.
func _fallen(others: Array = [], mentor: int = 0) -> RefCounted:
	var sim: RefCounted = battle("willow_ford", ["xiaoyu"], others)
	var she: Trooper = sim.novices[0]
	if mentor > 0:
		she.mentor = sim.fighters.filter(func(one: Fighter) -> bool: return one.team == Fighter.OURS)[mentor]
		she.lead = she.mentor
	strike(sim, she, 0.01)
	for more in 9:
		Crowd.wound(sim, she, 9999.0, Vector2(1, 0), 0.0, null)
	return sim


func check_junior_rescue():
	var window: float = 0.0
	# The player comes for her.
	var sim: RefCounted = _fallen()
	var she: Trooper = sim.novices[0]
	window = float(sim.rules.peril.window)
	_check("down, and said so", she.plight == "down" and kinds(sim.take_events()).count("junior_down") == 1)
	var many: int = sim.troops.size()
	var result: Dictionary = sim.result()
	sim.hero.pos = she.pos + Vector2(20, 0)
	var heard: Array = wait(sim, 6.0)
	_check("the time runs", absf(window - 6.0 - Peril.left(sim, she)) < 0.1 and heard.is_empty(), str(Peril.left(sim, she)))
	_check("nothing more can be done to her", she.hp == 0.0)
	sim.hero.pos = she.pos + Vector2(2, 0)
	heard = wait(sim, 3.0)
	_check("helped up, once", kinds(heard).count("junior_rescued") == 1 and heard[0].by == "lian" and she.plight in ["away", "safe"], str(heard))
	Crowd.wound(sim, she, 9999.0, Vector2(1, 0), 0.0, null)
	_check("and out of harm's way from then on", she.hp > 0.0 and she.plight in ["away", "safe"])
	heard.append_array(wait(sim, 20.0))
	_check("she goes back, and does not fight again", she.plight == "safe" and kinds(heard) == ["junior_rescued", "junior_safe"], str(heard))
	_check("nobody was added and nothing was won by it", sim.novices.size() == 1 and sim.troops.size() <= many and sim.troops.count(she) == 1 and ["treasures", "recruit", "juniors", "officers", "honour", "found", "cache", "served"].all(func(key: String) -> bool: return sim.result()[key] == result[key]))
	sim.release()
	# Her mentor does, when somebody else is played, and goes no further for it than she should.
	sim = _fallen(["hong"], 1)
	sim.take_events()
	she = sim.novices[0]
	var hong: Fighter = she.mentor
	_check("her mentor is not who is played", hong.id == "hong" and sim.hero.id == "lian")
	hong.pos = she.pos + Vector2(0, -10)
	sim.hero.pos = she.pos + Vector2(0, 8)
	heard = wait(sim, 6.0)
	_check("a mentor near by goes to her", kinds(heard).count("junior_rescued") == 1 and heard[0].by == "hong", str(heard))
	sim.release()
	sim = _fallen(["hong"], 1)
	sim.take_events()
	she = sim.novices[0]
	hong = she.mentor
	she.pos = Vector2(0, 80)
	sim.hero.pos = she.pos + Vector2(0, -24)
	hong.pos = sim.hero.pos
	heard = wait(sim, window + 1.0)
	_check("one further off stays where she is needed", hong.pos.distance_to(sim.hero.pos) < 14.0 and kinds(heard) == ["junior_missed"], str([hong.pos, heard]))
	_check("and the alarm ends with the time", she.plight == "left" and kinds(wait(sim, 20.0)).is_empty())
	sim.hero.pos = she.pos
	_check("too late is too late", kinds(wait(sim, 3.0)).is_empty() and she.plight == "left")
	sim.release()
	# In a duel nobody could come.
	sim = _fallen()
	she = sim.novices[0]
	sim.duel = {"middle": sim.hero.pos, "radius": 9.0, "who": null}
	for tick in 600:
		Peril.tick(sim)
	_check("the time stands still in a duel", Peril.left(sim, she) == window)
	sim.duel = {}
	sim.release()
	return verdict()


## The result of an expedition to Willow Ford in which each fared as told:
## id -> how, as outcomes() has it, or "well".
static func fared(run: RefCounted, how: Dictionary, outcome: String = "won") -> Dictionary:
	var sim := BattleSim.new(run.battle_setup("willow_ford", "lian"))
	for one: Trooper in sim.novices:
		match how.get(one.junior, "well"):
			"back":
				one.hp = one.full * 0.2
				Peril.leaves(sim, one)
			"helped":
				Peril.fall(sim, one)
				Peril._raise(sim, one, sim.hero)
			"cut":
				Peril.fall(sim, one)
			"missed":
				Peril.fall(sim, one)
				one.pos = Vector2(500, 500)
				one.since = float(sim.rules.peril.window)
				Peril.tick(sim)
	sim.outcome = outcome
	var result: Dictionary = sim.result()
	sim.release()
	return result


func check_junior_recovery():
	for how: String in ["back", "helped", "cut"]:
		for outcome: String in ["won", "lost"]:
			var run: RefCounted = Run.new_game(5)
			run.join("hong")
			Juniors.join(run, "xiaoyu", "lian")
			Juniors.join(run, "zhen", "hong")
			Juniors.join(run, "ping", "hong")
			Juniors.send(run, "ping", false)
			run.juniors.xiaoyu.merge({"served": 1}, true)
			var before: Dictionary = run.juniors.duplicate(true)
			var result: Dictionary = fared(run, {"xiaoyu": how}, outcome)
			_check("%s: told by the battle" % how, result.hurt == {"xiaoyu": how}, str(result.hurt))
			_check("%s: nothing before it is settled" % how, run.juniors == before)
			var gains: Dictionary = run.finish_battle(result)
			_check("%s, %s: hurt, and it is said" % [how, outcome], gains.hurt == {"xiaoyu": how} and run.juniors.xiaoyu.hurt == 1, str(run.juniors))
			_check("%s: with the service of a win" % how, run.juniors.xiaoyu.served == (2 if outcome == "won" else 1) and run.juniors.xiaoyu.mentor == "lian" and run.juniors.xiaoyu.grade == 0)
			_check("nobody else is", run.juniors.zhen.hurt == 0 and run.juniors.ping.hurt == 0)
			_check("she does not travel", Juniors.travelling(run, "lian", "willow_ford").map(func(one: Dictionary) -> String: return one.id) == ["zhen"] and Juniors.at_home_hurt(run, "lian") == ["xiaoyu"])
			var data: Dictionary = run.snapshot()
			data[SaveGame.KEY] = SaveGame.VERSION
			var back: RefCounted = Run.from_snapshot(JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(data))))
			_check("kept in a save", SaveGame.valid(data) and back.juniors == run.juniors)
			var served: int = run.juniors.xiaoyu.served
			gains = run.finish_battle(fared(run, {}))
			_check("one expedition later she is well", gains.well == ["xiaoyu"] and gains.hurt.is_empty() and run.juniors.xiaoyu.hurt == 0)
			_check("and had nothing from it", run.juniors.xiaoyu.served == served and not gains.grown.has("xiaoyu"))
			_check("she goes again", Juniors.travelling(run, "lian", "willow_ford").size() == 2)
	# Her place while she rests.
	var run: RefCounted = Run.new_game(5)
	for id: String in ["xiaoyu", "zhen", "ping"]:
		Juniors.join(run, id, "lian")
	run.juniors.xiaoyu.hurt = 1
	_check("kept for her", not run.juniors.ping.active and not Juniors.send(run, "ping", true))
	_check("or given to another, until she is well", Juniors.send(run, "xiaoyu", false) and not Juniors.send(run, "xiaoyu", true) and Juniors.send(run, "ping", true))
	# One found in the very battle is well.
	var result: Dictionary = fared(run, {"zhen": "back"})
	result.juniors = {"sang": "lian"}
	result.hurt["sang"] = "back"
	result.territory = "lotus_marsh"
	run.finish_battle(result)
	_check("whoever was not on the road is not hurt by it", run.juniors.sang.hurt == 0 and run.juniors.zhen.hurt == 1 and run.juniors.ping.hurt == 0, str(run.juniors))
	# A bout in the yard and a climb settle nothing.
	run.finish_battle({"territory": Catalog.trial().id, "won": false, "leader": "lian"})
	_check("heaven is no expedition", run.juniors.zhen.hurt == 1)
	# Older saves.
	var old: Dictionary = run.snapshot()
	for id: String in old.juniors:
		old.juniors[id].erase("hurt")
	old[SaveGame.KEY] = 14
	var now: Dictionary = SaveGame._migrate(old)
	_check("everyone in an older save is well", SaveGame.valid(now) and now.juniors.values().all(func(one: Dictionary) -> bool: return one.hurt == 0))
	for wrong: Variant in [-1, 9, "yes", null]:
		now.juniors.zhen.hurt = wrong
		_check("refused: %s" % str(wrong), not SaveGame.valid(now))
	return verdict()
