extends "res://addons/hatchery/testing/check_module.gd"
## Junior disciples: how one is found, whose she is, and her days at the sect.
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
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
const JuniorsPanel = preload("res://scripts/presentation/sect/juniors_panel.gd")
const BARGE: int = 2


## More juniors than have been written yet, for what only shows with several.
static func stand_in(count: int) -> Array:
	var all: Array = Catalog.data.entries("juniors", "people")
	var made: Array = []
	for index in count:
		var one: Dictionary = all[0].duplicate(true)
		one.merge({"id": "junior_%d" % index, "name": "New Junior %d" % index, "short": "Junior %d" % index}, true)
		made.append(one)
	all.append_array(made)
	Catalog.data._index.clear()
	return made


static func take_away(made: Array) -> void:
	for one: Dictionary in made:
		Catalog.data.entries("juniors", "people").erase(one)
	Catalog.data._index.clear()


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
	var back: RefCounted = Run.from_snapshot(JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(loaded.snapshot()))))
	_check("she and her mentor are kept", back.juniors == loaded.juniors)
	for wrong: Dictionary in [{"nobody": {"mentor": "lian"}}, {"xiaoyu": {"mentor": "yulan", "active": true, "grade": 0, "served": 0}}, {"xiaoyu": {}}, {"xiaoyu": {"mentor": "lian", "active": 1, "grade": 0, "served": 0}}, {"xiaoyu": {"mentor": "lian", "active": true, "grade": 4, "served": 0}}, {"xiaoyu": {"mentor": "lian", "active": true, "grade": 0, "served": 4}}, {"xiaoyu": "lian"}, {"lian": {"mentor": "lian"}}]:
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
	Juniors.join(run, "xiaoyu", "lian")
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


func check_junior_assignment():
	var made: Array = stand_in(3)
	var run: RefCounted = Run.new_game(5)
	for id: String in ["xiaoyu", "junior_0", "junior_1"]:
		Juniors.join(run, id, "lian")
	_check("two travel, the third stays", Juniors.squad(run, "lian") == ["xiaoyu", "junior_0"] and not run.juniors.junior_1.active)
	_check("no third", not Juniors.send(run, "junior_1", true))
	_check("nobody who is not of the sect", not Juniors.assign(run, "xiaoyu", "hong") and not Juniors.assign(run, "junior_2", "lian"))
	_check("one may stay", Juniors.send(run, "xiaoyu", false) and Juniors.squad(run, "lian") == ["junior_0"])
	_check("and another go", Juniors.send(run, "junior_1", true) and not Juniors.send(run, "xiaoyu", true))
	run.join("hong")
	_check("to Hong, once she is here", Juniors.assign(run, "junior_0", "hong") and Juniors.squad(run, "hong") == ["junior_0"] and Juniors.squad(run, "lian") == ["junior_1"])
	_check("xiaoyu may go again", Juniors.send(run, "xiaoyu", true))
	Juniors.join(run, "junior_2", "hong")
	_check("no room at Hong's: she goes there and stays home", Juniors.assign(run, "xiaoyu", "hong") and not run.juniors.xiaoyu.active)
	var back: RefCounted = Run.from_snapshot(JsonIO.whole_numbers(JSON.parse_string(JSON.stringify(run.snapshot()))))
	_check("kept in a save", back.juniors == run.juniors and SaveGame.valid(saved(run)))
	var data: Dictionary = saved(run)
	data.juniors.xiaoyu.active = true
	_check("a save with three to a mentor is refused", not SaveGame.valid(data))
	var along: Callable = func(land: String, vows: Array) -> Array: return Juniors.travelling(run, "lian", land, vows).map(func(one: Dictionary) -> String: return one.id)
	_check("everyone's go", along.call("willow_ford", []) == ["junior_1", "junior_0", "junior_2"], str(along.call("willow_ford", [])))
	for land: String in ["snow_crane", "mirror_lake", "moonlit_tombs", "heaven_step"]:
		_check("none to %s" % land, along.call(land, []).is_empty())
	_check("none with one who goes alone", along.call("willow_ford", ["alone"]).is_empty())
	# Only those whose mentor goes.
	for id: String in Catalog.disciple_ids():
		run.join(id)
	_check("the setup tells the same", run.battle_setup("willow_ford", "lian").squad == Juniors.travelling(run, "lian", "willow_ford"))
	# The page: every button under the hand, and it stays there.
	var main := PageMain.new()
	main.run = run
	var page := JuniorsPanel.new(main)
	(Engine.get_main_loop() as SceneTree).root.add_child(page)
	var given: Array = []
	page.reassigned.connect(func(id: String) -> void: given.append(id))
	for button: Button in page.body.find_children("*", "Button", true, false):
		_check("within the page", button.focus_mode == Control.FOCUS_ALL)
	page.body.find_child("Mentor_junior_1_su", true, false).pressed.emit()
	page.body.find_child("Goes_junior_1", true, false).pressed.emit()
	_check("the page does it", run.juniors.junior_1 == {"mentor": "su", "active": false, "grade": 0, "served": 0} and given == ["junior_1"], str(run.juniors.junior_1))
	page._back_to("Goes_junior_1")
	var hand: Control = page.get_viewport().gui_get_focus_owner()
	_check("the hand stays where it was", hand != null and hand.name == "Goes_junior_1", str(hand))
	_check("no button for one with no room", page.body.find_child("Goes_xiaoyu", true, false).disabled)
	page.queue_free()
	main.free()
	take_away(made)
	return verdict()


class PageMain:
	extends Node
	var run: RefCounted
	var sound := Quiet.new()
	func save() -> void:
		pass


class Quiet:
	func cue(_name: String, _pitch: float = 1.0, _volume: float = 0.0) -> void:
		pass


func check_junior_growth():
	var run: RefCounted = Run.new_game(5)
	Juniors.join(run, "xiaoyu", "lian")
	var plain: RefCounted = Run.new_game(5)
	var win: Callable = func(from: RefCounted, leader: String, outcome: String, vows: Array = []) -> Dictionary:
		var sim := BattleSim.new(from.battle_setup("willow_ford", leader, vows))
		sim.outcome = outcome
		var result: Dictionary = sim.result()
		sim.release()
		return from.finish_battle(result)
	_check("nothing for a loss", win.call(run, "lian", "lost").get("grown", {}).is_empty() and run.juniors.xiaoyu.served == 0)
	win.call(plain, "lian", "lost")
	var at_first: Dictionary = Juniors.strength(run, "xiaoyu")
	var told: Dictionary = win.call(run, "lian", "won")
	win.call(plain, "lian", "won")
	_check("a step for a win", run.juniors.xiaoyu.served == 1 and told.grown == {"xiaoyu": false} and Juniors.stage(run, "xiaoyu") == 1)
	_check("and the better for it", Juniors.strength(run, "xiaoyu").hp > at_first.hp and Juniors.strength(run, "xiaoyu").power > at_first.power)
	_check("nobody else is changed by her", run.roster == plain.roster and run.stones == plain.stones and run.stats("lian") == plain.stats("lian"))
	for more in 5:
		win.call(run, "lian", "won")
	_check("a novice while her mentor is in the first realm", Juniors.grade(run, "xiaoyu") == 0 and run.juniors.xiaoyu.served == 3 and Juniors.held_back(run, "xiaoyu"))
	run.roster.lian.merge({"realm": 2, "stage": 0}, true)
	_check("no step without an expedition", Juniors.grade(run, "xiaoyu") == 0 and not Juniors.held_back(run, "xiaoyu"))
	_check("one realm at the next, not two", win.call(run, "lian", "won").grown == {"xiaoyu": true} and run.juniors.xiaoyu.grade == 1 and run.juniors.xiaoyu.served == 0)
	_check("home: nothing", Juniors.send(run, "xiaoyu", false) and win.call(run, "lian", "won").grown.is_empty() and run.juniors.xiaoyu.served == 0)
	Juniors.send(run, "xiaoyu", true)
	run.join("hong")
	_check("alone: nothing", win.call(run, "lian", "won", ["alone"]).grown.is_empty() and run.juniors.xiaoyu.served == 0)
	var with_lian: Dictionary = Juniors.strength(run, "xiaoyu")
	Juniors.assign(run, "xiaoyu", "hong")
	run.roster.hong.realm = 0
	_check("beneath a lower mentor she is a novice", Juniors.grade(run, "xiaoyu") == 0 and run.juniors.xiaoyu.grade == 1)
	win.call(run, "hong", "won")
	_check("and keeps what she had", run.juniors.xiaoyu.grade == 1 and run.juniors.xiaoyu.served == 0)
	Juniors.assign(run, "xiaoyu", "lian")
	_check("for when she goes back", Juniors.grade(run, "xiaoyu") == 1 and Juniors.strength(run, "xiaoyu") == with_lian)
	# At the very top, under every mentor at every realm.
	for id: String in Catalog.disciple_ids():
		run.join(id)
		Juniors.assign(run, "xiaoyu", id)
		for realm in Catalog.realms().size():
			run.roster[id].merge({"realm": realm, "stage": 0}, true)
			run.juniors.xiaoyu.merge({"grade": 3, "served": 12}, true)
			var own: Dictionary = run.stats(id)
			var hers: Dictionary = Juniors.strength(run, "xiaoyu")
			_check("%s in realm %d is twice what she is" % [id, realm], hers.hp < own.hp * 0.5 and hers.power < own.power * 0.5 and Juniors.grade(run, "xiaoyu") <= realm)
	_check("no further than the last", win.call(run, "yulan", "won").grown.is_empty() and run.juniors.xiaoyu.served == 12 and SaveGame.valid(saved(run)))
	# A save from when nobody served.
	var old: Dictionary = run.snapshot()
	old.juniors = {"xiaoyu": {"mentor": "lian"}}
	old[SaveGame.KEY] = 13
	var now: Dictionary = SaveGame._migrate(old)
	_check("an older save has her at the start, and going", SaveGame.valid(now) and now.juniors.xiaoyu == {"mentor": "lian", "active": true, "grade": 0, "served": 0})
	return verdict()
