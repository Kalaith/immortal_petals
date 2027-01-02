extends "res://addons/hatchery/testing/check_module.gd"
## The tribulation: who may climb, that there is always room under the
## lightning, the shades, and what winning and losing bring.
const Chapters = preload("res://tools/checks/checks_chapters.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Tribulation = preload("res://scripts/rules/battle/tribulation.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const Run = preload("res://scripts/rules/run.gd")
const Bot = preload("res://tools/battle_bot.gd")

const PEAK: String = "heaven_step"


static func ready_sect() -> RefCounted:
	var run: RefCounted = Sects.sect_for("crimson_gate", 3)
	Chapters.hold_all(run)
	run.treasures = Catalog.treasure_ids()
	for one: Dictionary in Catalog.juniors():
		run.juniors[one.id] = {"mentor": "lian", "active": true, "grade": 0, "served": 0}
	run.join("yulan")
	for id: String in run.roster:
		run.roster[id].realm = Catalog.highest_realm()
	return run


func check_tribulation():
	var run: RefCounted = Sects.sect_for("crimson_gate", 3)
	run.roster.lian.realm = Catalog.highest_realm()
	_check("every land comes first", run.territory_block(PEAK, "lian") == "land")
	Chapters.hold_all(run)
	_check("with the last land held nothing is left to take", run.finished())
	_check("then the highest realm", run.territory_block(PEAK, "lian").is_empty() and run.territory_block(PEAK, "hong") == "realm")
	var sim := BattleSim.new(run.battle_setup(PEAK, "lian"))
	_check("nobody else is there", sim.troops.is_empty() and sim.camps.is_empty())
	for which in 24:
		sim.strikes.clear()
		if which % 2:
			Tribulation.rings(sim, which % 4 == 1)
		else:
			Tribulation.sweep(sim, Vector2.from_angle(which))
		Tribulation.call_down(sim, sim.hero.pos, 0.0)
		var tight: float = 1.0
		while not sim.strikes.is_empty():
			var open: int = 0
			var all: int = 0
			for x in range(-15, 16, 2):
				for y in range(-15, 16, 2):
					if Vector2(x, y).length() < sim.summit:
						all += 1
						open += 1 if Tribulation.danger(sim, Vector2(x, y)) <= 0.0 else 0
			tight = minf(tight, float(open) / all)
			for strike: Dictionary in sim.strikes:
				strike.left -= 0.1
			sim.strikes = sim.strikes.filter(func(strike: Dictionary) -> bool: return strike.left > 0.0)
		_check("there is always room to stand", tight > 0.3, str(tight))
	# Struck standing, and dodged through.
	for dodging: bool in [false, true]:
		sim.strikes.clear()
		sim.hero.hp = sim.hero.max_hp
		sim.hero.spirit = 0.0
		sim.hero.enter("dodge" if dodging else "free")
		sim.hero.dodge_rewarded = false
		sim.strikes.append({"pos": sim.hero.pos, "id": 0, "radius": 2.5, "left": 0.01, "full": 1.0})
		sim.tick()
		_check("dodged, it is spirit" if dodging else "standing, it hurts", (sim.hero.hp == sim.hero.max_hp and sim.hero.spirit > 20.0) if dodging else sim.hero.hp < sim.hero.max_hp)
	sim.release()
	# The heart loses only its share each time.
	var full: RefCounted = ready_sect()
	sim = BattleSim.new(full.battle_setup(PEAK, "lian"))
	var downs: int = 0
	while sim.outcome.is_empty() and sim.clock < 200.0:
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind == "heart_down":
				downs += 1
				sim._wound_officer(sim.trial.heart, 99999.0)
				_check("down %d: it falls only at the last" % downs, sim.outcome.is_empty() == (downs < 3))
			elif event.kind == "shade":
				sim._wound_officer(event.who, 99999.0)
	_check("three times down, then won", downs == 3 and sim.outcome == "won")
	var before: Dictionary = full.snapshot()
	var gains: Dictionary = full.finish_battle(sim.result())
	_check("it is no land, and pays nothing", gains.won and full.captured == before.captured and full.roster == before.roster and full.stones == before.stones)
	sim.release()
	var lost: Dictionary = full.finish_battle({"territory": PEAK, "leader": "lian", "won": false})
	_check("losing costs nothing", not lost.won and full.roster == before.roster)
	return verdict()


func check_shades():
	var run: RefCounted = ready_sect()
	var sim := BattleSim.new(run.battle_setup(PEAK, "hong"))
	var met: Array = []
	while sim.outcome.is_empty() and sim.clock < 200.0:
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind == "shade":
				met.append(event.who.id)
				_check("%s has a name of its own" % event.who.id, event.who.name.begins_with("Shade of"))
				_check("one at a time", sim.fighters.filter(func(one: RefCounted) -> bool: return one.team == 1).size() == 1)
				sim._wound_officer(event.who, 99999.0)
			elif event.kind == "heart_down":
				sim._wound_officer(sim.trial.heart, 99999.0)
	_check("in the order she met them", met == ["ford_captain", "bell_elder", "sovereign"], str(met))
	sim.release()
	sim = BattleSim.new(run.battle_setup(PEAK, "hong"))
	_check("a call for each sister", Calls.sisters(sim).size() == run.roster.size() - 1 and Calls.sisters(sim).all(func(_one: RefCounted) -> bool: return Calls.call_sister(sim)))
	for step in 60 * 40:
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
	_check("and never another", Calls.ready(sim) == null and not Calls.change_places(sim))
	sim.release()
	sim = BattleSim.new(run.battle_setup(PEAK, "su"))
	var bot := Bot.new(3)
	bot.play(sim, 180.0)
	_check("decided inside three minutes", not sim.outcome.is_empty(), str(sim.clock))
	sim.release()
	return verdict()


func check_ascension():
	for id: String in Catalog.disciple_ids():
		for goes: bool in [true, false]:
			var run: RefCounted = ready_sect()
			var other: String = "hong" if id != "hong" else "lian"
			var before: Dictionary = run.stats(other)
			_check("%s: nothing to choose before the storm" % id, Ascension.waiting(run).is_empty() and not Ascension.go(run, id))
			run.finish_battle({"territory": PEAK, "leader": id, "won": true})
			_check("%s: then she asks" % id, Ascension.waiting(run) == id)
			if not goes:
				_check("%s stays and can climb again" % id, Ascension.stay(run, id) and run.roster.has(id) and run.stats(other) == before and run.territory_block(PEAK, id).is_empty())
				continue
			_check("%s goes" % id, Ascension.go(run, id) and not run.roster.has(id) and Ascension.waiting(run).is_empty())
			_check("%s: her gift is felt" % id, run.stats(other) != before)
			_check("%s: she is not met again" % id, not run.has_unfinished_business("willow_ford") and not run.has_unfinished_business("mist_vale"))
			for land: Dictionary in Catalog.territories():
				_check("%s: %s can be led to" % [id, land.name], run.battle_setup(land.id, other).meet == "" and run.territory_block(land.id, other).is_empty())
			var data: Dictionary = run.snapshot()
			data[SaveGame.KEY] = SaveGame.VERSION
			_check("%s: it saves and loads" % id, SaveGame.valid(data) and Run.from_snapshot(data).snapshot() == run.snapshot())
	var run: RefCounted = ready_sect()
	run.roster.hong.realm = 0
	run.roster.su.realm = 0
	run.roster.yulan.realm = 0
	run.finish_battle({"territory": PEAK, "leader": "lian", "won": true})
	_check("the last who can lead may not go", not Ascension.may_go(run, "lian") and not Ascension.go(run, "lian") and run.roster.has("lian"))
	# A version 3 save knows nothing of it.
	var old: Dictionary = ready_sect().snapshot()
	old.erase("heaven")
	old[SaveGame.KEY] = 3
	var raised: Dictionary = SaveGame._migrate(old)
	_check("a version 3 save loads", SaveGame.valid(raised) and raised.heaven.is_empty())
	return verdict()
