extends "res://addons/hatchery/testing/check_module.gd"
## Juniors in danger: how one who is hurt leaves the fight, and where she goes.
const Run = preload("res://scripts/rules/run.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Annals = preload("res://scripts/rules/annals.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Peril = preload("res://scripts/rules/battle/peril.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Marks = preload("res://scripts/presentation/battle/junior_marks.gd")
const Text = preload("res://scripts/core/text.gd")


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
	# Where they go is asked here; that they come back, in check_junior_return.
	sim.rules.peril = sim.rules.peril.duplicate()
	sim.rules.peril.recover = 0.0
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
	var health: float = she.hp
	wait(sim, 5.0, bot)
	_check("she stays there while she is no better", she.plight == "safe" and she.pos == at)
	Crowd.wound(sim, she, 9999.0, Vector2(9, 0), 4.0, null)
	_check("nor can anything reach her there", she.hp == health)
	sim.release()
	return verdict()


## At rest she gets better, speaks to whoever comes by, and goes back once.
func check_junior_return():
	var sim: RefCounted = battle("willow_ford")
	var she: Trooper = sim.novices[0]
	var rule: Dictionary = sim.rules.peril
	strike(sim, she, 0.24)
	var heard: Array = wait(sim, 10.0, null, func() -> bool: return she.plight == "safe")
	_check("she rests where it is ours", she.plight == "safe", str(she.plight))
	var from: float = she.hp
	sim.hero.pos = she.pos + Vector2(Peril.SPEAKS + 12.0, 0)
	wait(sim, 2.0)
	_check("with nobody near she says nothing", she.said == 0 and she.speaking == 0.0)
	_check("slowly better", absf(she.hp - from - she.full * float(rule.recover) * 2.0) < 0.05 * she.full and she.hp > from, str([from, she.hp]))
	sim.hero.pos = she.pos + Vector2(3, 0)
	wait(sim, 1.0)
	_check("she speaks to one who comes by", she.said == 1 and she.speaking > 0.0)
	var words: String = Marks.line(she)
	wait(sim, Peril.WORDS + 1.0)
	_check("and is quiet for a while", she.said == 1 and she.speaking == 0.0)
	wait(sim, Peril.QUIET)
	_check("then something else", she.said == 2 and Marks.line(she) != words)
	_check("hurt, if it ended now", sim.result().hurt.get("xiaoyu") == "back")
	# A duel is not the moment to come back.
	she.hp = she.full * float(rule.again)
	sim.duel = {"middle": sim.hero.pos, "radius": 9.0, "who": null}
	_check("not in the middle of a duel", Peril.leaves(sim, she) and she.plight == "safe")
	sim.duel = {}
	she.hp = she.full * (float(rule.again) - 0.05)
	sim.hero.pos = sim.keep_clear(she.pos + Vector2(0, -25), 0.6)
	heard = wait(sim, 15.0, null, func() -> bool: return she.plight.is_empty() and she.pos.distance_to(sim.hero.pos) < 6.0)
	_check("well enough, she says so and goes to her mentor", kinds(heard) == ["junior_returns"] and she.pos.distance_to(sim.hero.pos) < 6.0, str([kinds(heard), she.pos, sim.hero.pos]))
	_check("and is not hurt any more", sim.result().hurt.is_empty() and not Peril.beyond_harm(she))
	strike(sim, she, 0.24)
	heard = wait(sim, 30.0, null, func() -> bool: return she.plight == "safe")
	_check("hurt again, she leaves again", kinds(heard) == ["junior_leaves", "junior_safe"], str(kinds(heard)))
	she.hp = she.full
	heard = wait(sim, 5.0)
	_check("and that was all for today", she.plight == "safe" and heard.is_empty() and sim.result().hurt.get("xiaoyu") == "back")
	sim.release()
	for kind: String in Marks.LINES:
		for index in int(Marks.LINES[kind]):
			_check("%s%d is written" % [kind, index + 1], Text.has(kind + str(index + 1)))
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
	she.hp = she.full
	heard.append_array(wait(sim, 3.0))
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
## id -> how, as outcomes() has it, or "well". Whether one who was missed dies of
## it is told with "lost" and "missed", instead of left to the dice.
static func fared(run: RefCounted, how: Dictionary, outcome: String = "won", land: String = "willow_ford") -> Dictionary:
	var sim := BattleSim.new(run.battle_setup(land, "lian"))
	sim.rules.peril = sim.rules.peril.duplicate()
	sim.rules.peril.fatal = 1.0 if how.values().has("lost") else 0.0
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
			"missed", "lost":
				Peril.fall(sim, one)
				one.fair = true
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


func check_junior_casualties():
	# The dice: some die, more do not, and asking again changes nothing.
	var died: int = 0
	for number in 200:
		var run: RefCounted = Run.new_game(number)
		Juniors.join(run, "xiaoyu", "lian")
		var setup: Dictionary = run.battle_setup("willow_ford", "lian")
		setup.seed = number * 7919
		if number >= 8:
			# The battle itself is not needed to know it.
			var she := Trooper.new()
			she.junior = "xiaoyu"
			var dice := RandomNumberGenerator.new()
			dice.seed = setup.seed
			died += int(Peril.dies(Stub.new(dice), she))
			continue
		var sim := BattleSim.new(setup)
		var one: Trooper = sim.novices[0]
		Peril.fall(sim, one)
		one.fair = true
		one.pos = Vector2(500, 500)
		one.since = float(sim.rules.peril.window)
		var before: int = sim.rng.state
		Peril.tick(sim)
		sim.outcome = "won"
		var first: Dictionary = sim.result().hurt
		for step in 30:
			sim.rng.randf()
		_check("seed %d: the same however often it is asked" % number, sim.result().hurt == first and first.xiaoyu in ["lost", "missed"] and before != 0)
		died += int(first.xiaoyu == "lost")
		sim.release()
	_check("about as often as they are told", absf(died / 200.0 - float(BattleSim.Balance.number("battle.peril.fatal"))) < 0.1, str(died))
	for outcome: String in ["won", "lost"]:
		for how: String in ["back", "helped", "cut", "well", "missed", "lost"]:
			var run: RefCounted = Run.new_game(5)
			run.join("hong")
			Juniors.join(run, "xiaoyu", "lian")
			Juniors.join(run, "zhen", "lian")
			Juniors.join(run, "ping", "lian")
			var everyone: Array = run.roster.keys()
			# Left to the dice, one who was reached, or who turned back, is safe however they fall.
			var result: Dictionary = fared(run, {"xiaoyu": how}, outcome)
			_check("before it is settled she is alive", run.juniors.has("xiaoyu") and run.fallen.is_empty())
			var gains: Dictionary = run.finish_battle(result)
			_check("%s, %s: only she whom nobody reached" % [how, outcome], run.fallen.has("xiaoyu") == (how == "lost") and run.juniors.has("xiaoyu") != (how == "lost") and gains.lost.has("xiaoyu") == (how == "lost"), str([run.fallen, run.juniors]))
			_check("no disciple of the sect ever is", run.roster.keys() == everyone)
			if how != "lost":
				continue
			_check("who, where and whose", run.fallen.xiaoyu == {"mentor": "lian", "land": "willow_ford", "grade": 0, "battle": 1}, str(run.fallen))
			_check("nobody grows by being dead", not gains.get("grown", {}).has("xiaoyu") and not gains.hurt.has("xiaoyu"))
			var kept: Dictionary = run.juniors.duplicate(true)
			gains = run.finish_battle(result)
			_check("told twice, she dies once", run.fallen.size() == 1 and run.fallen.xiaoyu.battle == 1 and gains.lost.is_empty() and run.juniors.keys() == kept.keys())
			_check("her place is free", Juniors.has_room(run, "lian") and Juniors.send(run, "ping", true) and not Juniors.squad(run, "lian").has("xiaoyu"))
			_check("nothing can be asked of her", not Juniors.assign(run, "xiaoyu", "hong") and not Juniors.send(run, "xiaoyu", true))
			var data: Dictionary = run.snapshot()
			data[SaveGame.KEY] = SaveGame.VERSION
			var back: RefCounted = Run.from_snapshot(JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(data))))
			_check("kept in a save", SaveGame.valid(data) and back.fallen == run.fallen and not back.juniors.has("xiaoyu"))
			var page: Dictionary = Annals.pages(back)[-1]
			_check("the annals remember her", page.text.contains("Mo Xiaoyu") and page.text.contains("Lian Ruoxue") and page.text.contains("Willow Ford") and page.who == "xiaoyu", page.text)
			for wrong: Variant in [{"lian": {"mentor": "lian", "land": "willow_ford", "grade": 0, "battle": 1}}, {"zhen": {"mentor": "lian", "land": "willow_ford", "grade": 0, "battle": 1}}, {"xiaoyu": {"mentor": "nobody", "land": "willow_ford", "grade": 0, "battle": 1}}, {"xiaoyu": {"mentor": "lian", "land": "nowhere", "grade": 0, "battle": 1}}, {"xiaoyu": {}}, {"xiaoyu": 3}, []]:
				data.fallen = wrong
				_check("refused: %s" % str(wrong), not SaveGame.valid(data))
			data = run.snapshot()
			data.erase("fallen")
			data[SaveGame.KEY] = 15
			data = SaveGame._migrate(data)
			_check("an older save has nobody to mourn", SaveGame.valid(data) and data.fallen.is_empty())
	return verdict()


## As much of a battle as the dice look at.
class Stub:
	extends RefCounted
	var rng: RandomNumberGenerator
	var rules: Dictionary = {"peril": BattleSim.Balance.dict("battle.peril")}
	func _init(dice: RandomNumberGenerator) -> void:
		rng = dice


func check_junior_no_rerecruit():
	var run: RefCounted = Run.new_game(5)
	var never: RefCounted = Run.new_game(5)
	Juniors.join(run, "xiaoyu", "lian")
	run.finish_battle(fared(run, {"xiaoyu": "lost"}))
	never.finish_battle(fared(never, {}))
	_check("gone", run.fallen.has("xiaoyu"))
	_check("no word of her at the camp", Juniors.rumour(run, "willow_ford", "barge").is_empty() and Juniors.waiting(run, "willow_ford").is_empty() and run.battle_setup("willow_ford", "lian").juniors.is_empty())
	for who: RefCounted in [run, never]:
		who.join("hong")
		who.treasures.assign(Catalog.treasure_ids())
	_check("and nothing left to do there, but where she lives there is", never.has_unfinished_business("willow_ford") and not run.has_unfinished_business("willow_ford"))
	var result: Dictionary = fared(run, {})
	result.juniors = {"xiaoyu": "lian"}
	_check("the camp taken again finds nobody", run.finish_battle(result).juniors.is_empty() and run.juniors.is_empty())
	Juniors.join(run, "xiaoyu", "lian")
	_check("nor in any other way", run.juniors.is_empty())
	# Everything the campaign holds goes on without any of them.
	for one: Dictionary in Catalog.juniors():
		run.fallen[one.id] = {"mentor": "lian", "land": one.land, "grade": 0, "battle": 1}
	for of: RefCounted in [run, never]:
		for id: String in Catalog.disciple_ids():
			of.join(id)
			of.roster[id].merge({"realm": Catalog.highest_realm(), "stage": 0}, true)
	var left: Array = Catalog.territories().filter(func(land: Dictionary) -> bool: return not run.captured.has(land.id))
	while not left.is_empty():
		var open: Array = left.filter(func(land: Dictionary) -> bool: return run.territory_block(land.id, "lian").is_empty())
		_check("the same lands are open", open == left.filter(func(land: Dictionary) -> bool: return never.territory_block(land.id, "lian").is_empty()) and not open.is_empty(), str(left.map(func(land: Dictionary) -> String: return land.id)))
		if open.is_empty():
			break
		for of: RefCounted in [run, never]:
			var setup: Dictionary = of.battle_setup(open[0].id, "lian")
			_check("%s can be set out for" % open[0].id, setup.squad.is_empty())
			of.finish_battle({"territory": open[0].id, "leader": "lian", "won": true, "kos": 10, "officers": 1, "treasures": [], "recruit": ""})
		left.erase(open[0])
	_check("every land won, and the story told", run.captured.size() == Catalog.territories().size() and Chapters.behind(run) == Chapters.behind(never) and run.territory_block(Catalog.trial().id, "lian") == never.territory_block(Catalog.trial().id, "lian"))
	_check("with room in the annals for all four", Annals.pages(run).size() == Annals.pages(never).size() + 1)
	return verdict()


## Whatever befalls the disciples themselves, they are never lost.
func check_disciples_always_survive():
	var run: RefCounted = Run.new_game(5)
	run.join("hong")
	Juniors.join(run, "xiaoyu", "lian")
	var before: Dictionary = run.roster.duplicate(true)
	var sim := BattleSim.new(run.battle_setup("mountain_foot", "lian"))
	var hong: Fighter = sim.fighters.filter(func(one: Fighter) -> bool: return one.id == "hong")[0]
	var officer: Fighter = sim.fighters.filter(func(one: Fighter) -> bool: return one.team == Fighter.THEIRS)[0]
	sim.hurt_fighter(hong, officer, {"dmg": 9999.0, "push": 9.0}, officer.pos)
	_check("nothing hurts a sister", hong.standing() and hong.hp == hong.max_hp)
	sim.risen = true
	for blow in 30:
		sim.hurt_hero(99999.0, Vector2(1, 0), 9.0, officer.id)
	_check("the leader falls, and the battle is lost", sim.outcome == "lost" and not sim.hero.standing())
	var result: Dictionary = sim.result()
	_check("none of them is among the hurt", result.hurt.is_empty(), str(result.hurt))
	sim.release()
	# Not even if somebody said so.
	result.hurt = {"lian": "lost", "hong": "lost", "xiaoyu": "back"}
	result.served = ["lian", "hong", "xiaoyu"]
	run.finish_battle(result)
	_check("both come home, and lead again", run.roster.keys() == before.keys() and run.fallen.is_empty() and run.battle_setup("willow_ford", "lian").leader == "lian" and run.battle_setup("willow_ford", "hong").leader == "hong")
	return verdict()


## Three companies on their roads for a while, each with one junior: [sim, and
## where Su was some seconds ago, and at the start].
func _on_three_roads() -> Array:
	var sim: RefCounted = battle("mist_vale", ["xiaoyu", "ping", "zhen"], ["hong", "su"], 3)
	sim.rules.peril = sim.rules.peril.duplicate()
	sim.rules.peril.fatal = 1.0
	var su: Fighter = sim.novices[2].mentor
	var was: Array[Vector2] = []
	for tick in 60 * 12:
		was.append(su.pos)
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
	sim.take_events()
	# As far back along her road as a mentor will not go by herself.
	var back: Vector2 = su.pos
	for at: Vector2 in was:
		if at.distance_to(su.pos) > 15.0 and at.distance_to(su.pos) < 24.0 and sim.Ways.straight(sim, at, su.pos):
			back = at
			break
	return [sim, back, was[0]]


func check_junior_company_survival():
	var made: Array = _on_three_roads()
	var sim: RefCounted = made[0]
	var ping: Trooper = sim.novices[1]
	var zhen: Trooper = sim.novices[2]
	var lian: Fighter = sim.hero
	var su: Fighter = zhen.mentor
	_check("one with each, on three roads", sim.companies.size() == 3 and sim.novices.map(func(one: Trooper) -> String: return one.mentor.id) == ["lian", "hong", "su"] and su.pos.distance_to(lian.pos) > 20.0)
	_check("the next company is the next road's", Companies.next(sim).id == "hong")
	# Hurt far from the player: she says so, and goes back by her own company's road.
	strike(sim, ping, 0.24)
	_check("one hurt in another company says so", kinds(wait(sim, 0.1)) == ["junior_leaves"] and Peril.company(sim, ping).id == "hong")
	# Down beside a mentor nobody plays: she helps her up herself.
	zhen.pos = su.pos + su.pos.direction_to(made[1]) * 7.0
	Peril.fall(sim, zhen)
	_check("that is where the player is called to", Companies.next(sim) == su)
	var heard: Array = wait(sim, 8.0)
	_check("her own mentor is there first", kinds(heard, "zhen").has("junior_rescued") and heard.filter(func(event: Dictionary) -> bool: return event.kind == "junior_rescued")[0].by == "su", str(heard))
	var at: Vector2 = zhen.pos
	var how: String = zhen.plight
	zhen.plight = "down"
	zhen.pos = lian.pos + Vector2(4, 0)
	_check("one who lies nearer to the player is the player's to help", Companies.next(sim).id == "hong" and Peril.nearest(sim, zhen) == lian)
	zhen.plight = how
	zhen.pos = at
	_check("then the roads are in order again", Companies.next(sim).id == "hong")
	heard.append_array(wait(sim, 45.0, null, func() -> bool: return ping.plight == "safe" and zhen.plight == "safe"))
	_check("both are brought to safety, unplayed", ping.plight == "safe" and zhen.plight == "safe", str([ping.plight, ping.pos, zhen.plight, zhen.pos]))
	_check("everyone is there once", sim.novices.size() == 3 and sim.novices.all(func(one: Trooper) -> bool: return sim.troops.count(one) == 1))
	_check("hurt, and no worse", sim.result().hurt.get("ping") == "back" and sim.result().hurt.get("zhen") == "helped", str(sim.result().hurt))
	sim.release()
	# The player changes over and comes for her.
	made = _on_three_roads()
	sim = made[0]
	zhen = sim.novices[2]
	su = zhen.mentor
	var orders: Array = sim.companies.map(func(entry: Dictionary) -> Array: return entry.orders)
	zhen.pos = made[1]
	_check("out of reach of a mentor left to herself", zhen.pos.distance_to(su.pos) > float(sim.rules.peril.goes), str([zhen.pos, su.pos]))
	Peril.fall(sim, zhen)
	_check("she could be come to", zhen.fair)
	sim.hero.enter("free")
	_check("one change leads to her", Calls.change_places(sim) and sim.hero == su)
	heard = []
	for tick in 60 * 8:
		sim.hero.hp = sim.hero.max_hp
		sim.steer(sim.hero.pos.direction_to(zhen.pos) if zhen.plight == "down" else Vector2.ZERO)
		sim.tick()
		heard.append_array(sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "junior_rescued"))
	_check("and the player helps her up", heard.size() == 1 and heard[0].by == "su", str([heard, zhen.pos, su.pos]))
	_check("no company has changed its road", sim.companies.map(func(entry: Dictionary) -> Array: return entry.orders) == orders and sim.freed.is_empty())
	sim.release()
	# Nobody comes, though somebody could.
	made = _on_three_roads()
	sim = made[0]
	zhen = sim.novices[2]
	zhen.pos = made[2]
	zhen.hp = 0.5
	Crowd.wound(sim, zhen, 9999.0, Vector2(0.1, 0), 0.0, null)
	heard = wait(sim, 19.0)
	_check("nobody dies unannounced", kinds(heard, "zhen") == ["junior_down", "junior_missed"] and heard.filter(func(event: Dictionary) -> bool: return event.kind == "junior_missed")[0].fair, str(heard))
	_check("she could have been come to, and may be lost", sim.result().hurt.zhen == "lost")
	sim.release()
	# Too far for anybody from the first: hurt, but never lost.
	made = _on_three_roads()
	sim = made[0]
	zhen = sim.novices[2]
	zhen.pos = sim.camps.filter(func(camp: Dictionary) -> bool: return camp.kind == "seat")[0].pos
	Peril.fall(sim, zhen)
	heard = wait(sim, 19.0)
	_check("whoever could not be come to is never lost", not zhen.fair and zhen.plight == "left" and sim.result().hurt.zhen == "missed", str([zhen.fair, zhen.plight]))
	sim.release()
	return verdict()
