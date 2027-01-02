extends "res://addons/hatchery/testing/check_module.gd"
## Junior disciples: how one is found, whose she is, and her days at the sect.
const Run = preload("res://scripts/rules/run.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Returns = preload("res://scripts/rules/returns.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")
const Spar = preload("res://scripts/rules/battle/spar.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const Folk = preload("res://scripts/presentation/sect/folk.gd")
const BARGE: int = 2


## The result of an expedition to Willow Ford, as the battle itself tells it.
func _expedition(run: RefCounted, leader: String, barge: bool, outcome: String) -> Dictionary:
	var sim := BattleSim.new(run.battle_setup("willow_ford", leader))
	_check("the barge is where it was", sim.camps[BARGE].id == "barge")
	if barge:
		sim.Camps.take(sim, BARGE)
	sim.outcome = outcome
	var result: Dictionary = sim.result()
	sim.release()
	return result


static func saved(run: RefCounted) -> Dictionary:
	var data: Dictionary = run.snapshot()
	data[SaveGame.KEY] = SaveGame.VERSION
	return data


func check_junior_recruit():
	var run: RefCounted = Run.new_game(5)
	_check("nobody at first", run.juniors.is_empty())
	_check("lost with the barge taken: nobody", run.finish_battle(_expedition(run, "lian", true, "lost")).juniors.is_empty() and run.juniors.is_empty())
	_check("won without the barge: nobody", run.finish_battle(_expedition(run, "lian", false, "won")).juniors.is_empty() and run.juniors.is_empty())
	_check("she still waits, and the camp is as it was", run.has_unfinished_business("willow_ford") and Returns.waiting(run, "willow_ford").is_empty() and not Juniors.rumour(run, "willow_ford", "barge").is_empty())
	run.join("hong")
	var stones: int = run.stones
	var gains: Dictionary = run.finish_battle(_expedition(run, "hong", true, "won"))
	_check("a later visit finds her, for whoever led", gains.juniors == ["xiaoyu"] and run.juniors.xiaoyu.mentor == "hong", str(run.juniors))
	_check("with no more spoils than a return ever brings", run.stones - stones == roundi(float(Catalog.territory("willow_ford").rewards.stones) * Returns.share(true, [])))
	_check("she is in nobody's place", not run.roster.has("xiaoyu") and not run.attendants().has("xiaoyu") and not Spar.able(run).has("xiaoyu"))
	var again: Dictionary = run.finish_battle(_expedition(run, "lian", true, "won"))
	_check("never twice", again.juniors.is_empty() and run.juniors.size() == 1 and run.juniors.xiaoyu.mentor == "hong")
	_check("nothing is left behind there", not run.has_unfinished_business("willow_ford") and Juniors.rumour(run, "willow_ford", "barge").is_empty())
	# One who takes the lead half way is the one who frees her.
	var other: RefCounted = Run.new_game(5)
	other.join("hong")
	var sim := BattleSim.new(other.battle_setup("willow_ford", "lian"))
	sim.hero = sim.fighters.filter(func(one: RefCounted) -> bool: return one.id == "hong")[0]
	sim.Camps.take(sim, BARGE)
	sim.outcome = "won"
	other.finish_battle(sim.result())
	sim.release()
	_check("whoever led at that moment", other.juniors.xiaoyu.mentor == "hong")
	# One met only today has no pupils yet.
	var early: RefCounted = Run.new_game(5)
	early.finish_battle(_expedition(early, "lian", false, "won").merged({"juniors": {"xiaoyu": "hong"}}, true))
	_check("or else the leader", early.juniors.xiaoyu.mentor == "lian")
	var spar: RefCounted = BattleSim.new(Spar.setup(run, "lian", "hong", 3))
	_check("practice knows nothing of it", spar.juniors.is_empty() and spar.result().juniors.is_empty())
	spar.release()
	run.heaven["hong"] = Ascension.OPEN
	for id: String in run.roster:
		run.roster[id].merge({"realm": Catalog.highest_realm(), "stage": 0}, true)
	_check("when her mentor goes on, another takes her", Ascension.go(run, "hong") and run.juniors.xiaoyu.mentor == "lian" and SaveGame.valid(saved(run)), str([run.juniors, run.heaven, run.roster.keys(), Run.problems(saved(run))]))
	return verdict()


func check_junior_save():
	var run: RefCounted = Run.new_game(5)
	run.captured.append("willow_ford")
	var old: Dictionary = run.snapshot()
	old.erase("juniors")
	old[SaveGame.KEY] = 12
	var now: Dictionary = SaveGame._migrate(old)
	_check("an older save loads with none", SaveGame.valid(now) and now.juniors.is_empty())
	var loaded: RefCounted = Run.from_snapshot(now)
	_check("and can still find her", loaded.finish_battle(_expedition(loaded, "lian", true, "won")).juniors == ["xiaoyu"])
	var back: RefCounted = Run.from_snapshot(JSON.parse_string(JSON.stringify(loaded.snapshot())))
	_check("she and her mentor are kept", back.juniors == loaded.juniors)
	for wrong: Dictionary in [{"nobody": {"mentor": "lian"}}, {"xiaoyu": {"mentor": "yulan"}}, {"xiaoyu": {}}, {"xiaoyu": "lian"}, {"lian": {"mentor": "lian"}}]:
		var data: Dictionary = saved(loaded)
		data.juniors = wrong
		_check("refused: %s" % wrong, not SaveGame.valid(data))
	return verdict()


func check_junior_folk():
	var run: RefCounted = Run.new_game(1)
	run.captured.assign(["willow_ford"])
	var before := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(before)
	for step in 10:
		before.folk.advance(0.01)
	_check("nobody new before she is found", not before.folk.people.has("xiaoyu"))
	var there: int = before.folk.people.size()
	before.queue_free()
	run.juniors["xiaoyu"] = {"mentor": "lian"}
	# With the quarters' rows drilling beside her, and without.
	for quarters: bool in [false, true]:
		if quarters:
			run.works.append("quarters")
		var view := SectView.new(Run.from_snapshot(run.snapshot()))
		(Engine.get_main_loop() as SceneTree).root.add_child(view)
		var folk: Folk = view.folk
		folk._rng.seed = 5
		for step in 20:
			folk.advance(0.01)
		_check("she is there, once", folk.people.has("xiaoyu") and (quarters or folk.people.size() == there + 1))
		_check("at work", folk.people.xiaoyu.doing == "work" and folk._there(folk.people.xiaoyu))
		for at: Vector2 in Folk.PRACTICE:
			_check("room to practise at %s" % at, view._clear(at).distance_to(at) < 0.05, str(view._clear(at)))
			var path: Array = folk.way(Vector2(0, 21), at)
			_check("and a way there", path.size() < 2 or folk._straight(path[-2], at), str(path))
			for id: String in Folk.POSTS:
				for post: Dictionary in Folk.POSTS[id].at:
					_check("clear of %s" % id, post.has("hall") or (post.at as Vector2).distance_to(at) > 1.5)
		view.master_at = folk.people.xiaoyu.pos + Vector2(1.2, 0)
		_check("she can be spoken to", view.within_reach().get("id", "") == "xiaoyu", str(view.within_reach()))
		var did: Dictionary = {}
		for step in 1500:
			folk.advance(1.0 / 15.0)
			did[folk.people.xiaoyu.doing] = true
			if folk.people.xiaoyu.out == Folk.NOWHERE and view._clear(folk.people.xiaoyu.pos).distance_to(folk.people.xiaoyu.pos) > 0.2:
				_check("never through a wall", false, str(folk.people.xiaoyu.pos))
		_check("she does other things as well", did.size() > 2, str(did.keys()))
		view.queue_free()
	return verdict()
