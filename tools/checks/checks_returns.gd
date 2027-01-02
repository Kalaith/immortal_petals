extends "res://addons/hatchery/testing/check_module.gd"
## Going back to a land already held: vows, and what the optional camp holds.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Returns = preload("res://scripts/rules/returns.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Expect = preload("res://addons/hatchery/testing/expect.gd")
const AtomicFile = preload("res://addons/hatchery/storage/atomic_file.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Run = preload("res://scripts/rules/run.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func _won(land: String, vows: Array = [], cache: bool = false) -> Dictionary:
	return {"territory": land, "leader": "lian", "won": true, "kos": 0, "officers": 0, "treasures": [], "recruit": "", "vows": vows, "cache": cache}


func _archers(sim: RefCounted) -> int:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.kind == Trooper.ARCHER).size()


func check_vows():
	var run: RefCounted = Sects.sect_for("crimson_gate", 3)
	_check("a first battle offers none", run.battle_setup("crimson_gate", "lian", ["alone", "archers"]).vows.is_empty())
	_check("never more than three", run.battle_setup("mist_vale", "lian", Returns.vow_ids()).vows.size() == Returns.MOST)
	var plain := BattleSim.new(run.battle_setup("mist_vale", "lian"))
	for vow: String in Returns.vow_ids():
		var sim := BattleSim.new(run.battle_setup("mist_vale", "lian", [vow]))
		var hero: RefCounted = sim.hero
		match vow:
			"alone":
				_check("alone: nobody comes with her", sim.fighters.filter(func(one: RefCounted) -> bool: return one.team == 0).size() == 1)
			"unhealed":
				hero.hp = 50.0
				hero.since_hurt = 99.0
				for step in 60:
					sim.tick()
				sim.Camps.take(sim, 0)
				_check("unhealed: nothing heals her", hero.hp <= 50.0)
			"second":
				sim.commander.awake = true
				sim.tick()
				_check("no mercy: not while the barrier holds", not sim.commander.turned)
				sim.commander.shielded = false
				sim.tick()
				_check("no mercy: the second half from the start", sim.commander.turned)
			"archers":
				_check("arrow rain: twice the archers, nobody added", _archers(sim) >= _archers(plain) * 2 - 2 and sim.troops.size() == plain.troops.size(), str([_archers(sim), _archers(plain)]))
			"wounded":
				_check("old wound: less health", hero.max_hp < plain.hero.max_hp and hero.hp == hero.max_hp)
			_:
				_check("%s has a check" % vow, false)
		_check("%s is carried home" % vow, sim.result().vows == [vow])
		sim.release()
	plain.release()
	var rewards: Dictionary = Catalog.territory("mist_vale").rewards
	var without: Dictionary = run.finish_battle(_won("mist_vale"))
	var three: Array = ["alone", "unhealed", "archers"]
	var with_them: Dictionary = run.finish_battle(_won("mist_vale", three))
	_check("spoils rise past the whole", int(without.stones) == roundi(float(rewards.stones) * 0.5) and with_them.stones > rewards.stones, str([without.stones, with_them.stones]))
	_check("the best set is remembered", run.vows_kept.mist_vale == three)
	run.finish_battle(_won("mist_vale", ["archers"]))
	_check("a lesser one does not replace it", run.vows_kept.mist_vale == three)
	# A version 2 save loads, with none kept.
	var path: String = Expect.scratch_path("save_second_version.json")
	AtomicFile.remove_all(path)
	var old: Dictionary = run.snapshot()
	old.erase("vows_kept")
	old.erase("returns")
	old[SaveGame.KEY] = 2
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	SaveGame.use_path(path)
	var loaded: RefCounted = SaveGame.load_run()
	_check("a version 2 save loads", loaded != null and loaded.vows_kept.is_empty() and loaded.captured == run.captured, SaveGame.last_error())
	_check("and this one comes back whole", SaveGame.save_run(run) and SaveGame.load_run().snapshot() == run.snapshot())
	SaveGame.use_path()
	AtomicFile.remove_all(path)
	return verdict()


func check_returns():
	var fresh: RefCounted = Run.new_game(3)
	var first := BattleSim.new(fresh.battle_setup("willow_ford", "lian"))
	_check("the first visit is as it was", first.returns.is_empty() and first.camps[2].treasure == "willow_pendant" and first.camps[2].holds == "captives")
	first.release()
	var run: RefCounted = Sects.sect_for("mist_vale", 3)
	run.captured.append("mist_vale")
	_check("Su still waits in a land taken without her", Returns.waiting(run, "mist_vale").is_empty())
	var rescue := BattleSim.new(run.battle_setup("mist_vale", "lian"))
	rescue.Camps.take(rescue, 2)
	_check("and can be rescued", rescue.recruit == "su" and rescue.treasures == ["heron_scroll"])
	rescue.release()
	run.join("su")
	run.treasures = ["willow_pendant", "heron_scroll"]
	run.juniors["xiaoyu"] = {"mentor": "lian", "active": true, "grade": 0, "served": 0, "hurt": 0}
	var met: Dictionary = {}
	for index in 40:
		var before: String = run.returns.get("willow_ford", "")
		run.finish_battle(_won("willow_ford"))
		var kind: String = Returns.waiting(run, "willow_ford")
		_check("not the same twice running", kind != before)
		met[kind] = true
	_check("all three come round", met.has("cache") and met.has("prisoners") and met.size() > 2, str(met.keys()))
	for kind: String in ["cache", "prisoners", "bell_warden"]:
		run.returns["willow_ford"] = kind
		var sim := BattleSim.new(run.battle_setup("willow_ford", "lian"))
		var camp: Dictionary = sim.camps[2]
		_check("%s: no treasure a second time" % kind, camp.treasure == "")
		_check("%s: %s" % [kind, "a captain holds it" if kind == "bell_warden" else "no captain"], (camp.captain != null) == (kind == "bell_warden"))
		if camp.captain != null:
			_check("made a match for this land", camp.captain.max_hp < float(Catalog.officer(kind).hp) and camp.captain.id == kind)
		var ours: int = sim.troops.filter(func(one: Trooper) -> bool: return one.team == 0).size()
		sim.Camps.take(sim, 2)
		var joined: int = sim.troops.filter(func(one: Trooper) -> bool: return one.team == 0).size() - ours - int(sim.rules.capture_allies)
		_check("%s: %s" % [kind, "they join" if kind == "prisoners" else "nobody joins"], (joined > 0) == (kind == "prisoners"))
		_check("%s: nothing found is announced" % kind, sim.treasures.is_empty())
		_check("%s: stores %s" % [kind, "carried home" if kind == "cache" else "none"], sim.result().cache == (kind == "cache"))
		sim.release()
	var iron: int = run.iron
	var gains: Dictionary = run.finish_battle(_won("willow_ford", [], true))
	_check("the stores reach the sect", run.iron == iron + int(gains.iron) + int(gains.cache.iron) and int(gains.cache.iron) > 0)
	return verdict()
