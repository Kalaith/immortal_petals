extends "res://addons/hatchery/testing/check_module.gd"
## Mirror Lake: who waits in its courts, made from the sect as it set out.
const Growth = preload("res://tools/growth.gd")
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bot = preload("res://tools/battle_bot.gd")

const LAKE: String = "mirror_lake"


func _sim(run: RefCounted, leader: String, wanted: Array = []) -> RefCounted:
	return BattleSim.new(run.battle_setup(LAKE, leader, wanted))


## Who stands in the courts from the first to the last: id, health, strength and moves.
func _roster(sim: RefCounted) -> Array:
	return sim.camps.map(func(camp: Dictionary) -> Array: return [camp.captain.id, camp.captain.max_hp, camp.captain.power, JSON.stringify(camp.captain.info.moves)])


func _who(sim: RefCounted) -> Array:
	return _roster(sim).map(func(one: Array) -> String: return one[0])


func check_mirror_roster():
	var run: RefCounted = Growth.sect_before(LAKE, "lian", 5)
	_check("open once the tombs are held, beside the stair", run.territory_block(LAKE, "lian").is_empty() and Catalog.territory(LAKE).needs == Catalog.territory("cloud_stair").needs)
	var land: String = JSON.stringify(Catalog.territory(LAKE))
	for leader: String in run.roster:
		var sim: RefCounted = _sim(run, leader)
		var sisters: Array = run.roster.keys().filter(func(id: String) -> bool: return id != leader)
		_check("%s meets her sisters and then herself" % leader, _who(sim) == sisters + [leader], str(_who(sim)))
		_check("nobody else can fight", sim.troops.is_empty())
		for camp: Dictionary in sim.camps:
			var one: RefCounted = camp.captain
			_check("%s is a reflection, and nobody to win over" % one.name, one.name != Catalog.disciple(one.id).name and one.disciple.is_empty() and one.stats.realm == run.realm_of(one.id))
			for moment: String in ["bow_self_" if one.is_commander else "bow_", "yielded_self_" if one.is_commander else "yielded_", "second_"]:
				_check("she has words", Text.has("say_%s_%s%s" % [LAKE, moment, one.id]), moment + one.id)
		print("  %s: %s" % [leader, _roster(sim).map(func(one: Array) -> String: return "%s %d/%d" % [one[0], one[1], one[2]])])
		sim.release()
	_check("the land itself is as it was", JSON.stringify(Catalog.territory(LAKE)) == land)
	# The same sect finds the same; another path, another order, another lake.
	var first: RefCounted = _sim(run, "lian")
	var again: RefCounted = _sim(run, "lian")
	_check("the same sect meets the same", _roster(first) == _roster(again))
	var before: Array = _roster(first)
	run.roster.su.dao = Catalog.disciple("su").daos.filter(func(dao: Dictionary) -> bool: return dao.id != run.roster.su.dao)[0].id
	run.roster.hong.dao = Catalog.disciple("hong").daos.filter(func(dao: Dictionary) -> bool: return dao.id != run.roster.hong.dao)[0].id
	_check("one who has set out finds them as they were", _roster(first) == before)
	var other: RefCounted = _sim(run, "lian")
	_check("another dao shows in the water", _roster(other)[0] != before[0], str(_roster(other)[0].slice(0, 3)))
	var alone: RefCounted = Growth.sect_before(LAKE, "lian", 5)
	alone.captured.append(LAKE)
	var vowed: RefCounted = _sim(alone, "lian", ["alone"])
	_check("a vow to go alone leaves their reflections there", _who(vowed).size() == alone.roster.size())
	for sim: RefCounted in [first, again, other, vowed]:
		sim.release()
	return verdict()


## With nobody else in the sect there is one court, and it can be won, and what
## is taken home is no one's place in the roster.
func check_mirror_alone():
	var won: int = 0
	for leader: String in Catalog.disciple_ids():
		for seed_value in range(1, 4):
			var one: RefCounted = Growth.sect_before(LAKE, leader, seed_value)
			for id: String in one.roster.keys():
				if id != leader:
					one.roster.erase(id)
			var tried: RefCounted = _sim(one, leader)
			Bot.new(seed_value).play(tried, 200.0)
			won += int(tried.outcome == "won")
			tried.release()
	print("  alone, four leaders three times each: won %d of 12" % won)
	_check("any of them can win it alone", won >= 9, str(won))
	var run: RefCounted = Growth.sect_before(LAKE, "lian", 5)
	for id: String in ["hong", "su", "yulan"]:
		run.roster.erase(id)
	var sim: RefCounted = _sim(run, "lian")
	_check("only herself", _who(sim) == ["lian"])
	Bot.new(5).play(sim, 200.0)
	var result: Dictionary = sim.result()
	print("  alone: %s in %d s, health %d%%" % [sim.outcome, sim.clock, 100.0 * sim.hero.hp / sim.hero.max_hp])
	_check("it can be won alone", result.won and result.recruit.is_empty() and result.bowed.is_empty(), str([sim.outcome, result.recruit, result.bowed]))
	sim.release()
	var gains: Dictionary = run.finish_battle(result)
	_check("held, and nobody joins twice", run.captured.has(LAKE) and run.roster.keys() == ["lian"] and gains.recruit.is_empty() and gains.treasures == ["still_bowl"], str(gains))
	_check("and the sect can be saved and read again", Run.from_snapshot(run.snapshot()) != null)
	var back: RefCounted = _sim(run, "lian")
	_check("she can go back", back.camps.size() == 1 and run.battle_setup(LAKE, "lian").returns.is_empty())
	back.release()
	return verdict()
