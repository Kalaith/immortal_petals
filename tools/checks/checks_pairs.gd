extends "res://addons/hatchery/testing/check_module.gd"
## Two who are close cast together when one calls the other.
const Run = preload("res://scripts/rules/run.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func _sect(close: bool) -> RefCounted:
	var run: RefCounted = Run.new_game(5)
	for id: String in Catalog.disciple_ids():
		run.join(id)
		run.roster[id].realm = 2
		if close:
			for other: String in run.roster:
				if other != id:
					run.bonds[Bonds.key(id, other)] = 3
	run.captured.assign(["willow_ford", "crimson_gate"])
	return run


## `leader` calls `other` at the first stronghold. What came of it.
func _call(leader: String, other: String, close: bool, vows: Array = []) -> Dictionary:
	var run: RefCounted = _sect(close)
	run.party.assign([other])
	var sim := BattleSim.new(run.battle_setup("crimson_gate", leader, vows))
	var found: Dictionary = {"called": false, "joined": [], "swings": [], "reactions": {}, "hurt": 0.0, "sides": {}}
	sim.hero.pos = sim.camps[0].pos + Vector2(0, 5)
	sim.hero.dir = Vector2(0, -1)
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	var sister: RefCounted = null
	for one: RefCounted in Calls.sisters(sim):
		one.pos = sim.hero.pos + Vector2(40, 0)
		if one.disciple == other:
			one.pos = sim.hero.pos + Vector2(2, 2)
			sister = one
		else:
			one.call_rest = 999.0
	found.called = Calls.call_sister(sim)
	for tick in 130:
		sim.tick()
		for event: Dictionary in sim.take_events():
			match event.kind:
				"joined":
					found.joined.append(event.name)
				"swing":
					if event.what == "art":
						found.swings.append(event.who.disciple)
				"reaction":
					found.reactions[event.what] = int(found.reactions.get(event.what, 0)) + 1
	found["rest"] = sister.call_rest if sister != null else 0.0
	found["element"] = sister == null or sister.element == Catalog.disciple(other).element
	sim.release()
	return found


func check_pair_moves():
	var ids: Array = Catalog.disciple_ids()
	var kinds: Dictionary = {"fire+frost": "steam", "frost+wind": "shatter", "fire+wind": "spread"}
	for leader: String in ids:
		for other: String in ids:
			if leader == other or Bonds.written(Bonds.key(leader, other)) == 0:
				continue
			var joint: Dictionary = Catalog.pair(Bonds.key(leader, other))
			_check("%s and %s have a move" % [leader, other], not joint.is_empty())
			if joint.is_empty():
				continue
			var two: Array = [Catalog.disciple(leader).element, Catalog.disciple(other).element]
			two.sort()
			var kind: String = kinds.get("+".join(two), "leap")
			var now: Dictionary = _call(leader, other, true)
			_check("%s calls %s: %s" % [leader, other, joint.name], now.called and now.joined == [joint.name] and now.swings == [other], str(now))
			_check("their elements meet, a few times at most", int(now.reactions.get(kind, 0)) >= 1 and int(now.reactions.get(kind, 0)) <= 8, str(now.reactions))
			_check("she rests as ever and keeps her own element", now.rest > 20.0 and now.element)
	return verdict()


func check_pair_moves_kept_apart():
	var plain: Dictionary = _call("lian", "hong", false)
	_check("not close, she casts her own", plain.called and plain.joined.is_empty() and plain.swings == ["hong"])
	_check("vowed to go alone, nobody is there to call", not _call("lian", "hong", true, ["alone"]).called)
	var run: RefCounted = _sect(true)
	var sim := BattleSim.new(run.battle_setup("crimson_gate", "lian"))
	sim.duel = {"who": sim.commander}
	_check("nor in a duel", not Calls.call_sister(sim))
	sim.duel = {}
	# Another leads: what is cast with her is hers.
	var one: RefCounted = Calls.sisters(sim)[0]
	var before: Dictionary = Calls.Pairs.of(sim, one)
	_check("she is asked with the one who leads", before.id == Bonds.key("lian", one.disciple))
	_check("places are changed", Calls.change_places(sim))
	for other: RefCounted in Calls.sisters(sim):
		_check("and then with the next", Calls.Pairs.of(sim, other).id == Bonds.key(sim.hero.disciple, other.disciple))
	sim.release()
	run.bonds = {"hong+lian": 2}
	_check("two teas are not enough", run.battle_setup("crimson_gate", "lian").stats.close.is_empty())
	return verdict()
