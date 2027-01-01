extends "res://addons/hatchery/testing/check_module.gd"
## Sisters answer the leader: they come when called, each in her turn, and one
## can take the lead in the middle of a battle.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Run = preload("res://scripts/rules/run.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func _ticks(sim: RefCounted, count: int) -> void:
	for step in count:
		sim.tick()


func check_calls():
	var sim := BattleSim.new(Run.new_game(3).battle_setup("willow_ford", "lian"))
	_check("nobody to call", not Calls.call_sister(sim) and Calls.sisters(sim).is_empty())
	sim.release()
	sim = BattleSim.new(Sects.sect_for("crimson_gate", 3).battle_setup("crimson_gate", "lian"))
	var hero: RefCounted = sim.hero
	hero.pos = sim.camps[0].pos + Vector2(0, 8)
	hero.dir = Vector2(0, -1)
	hero.max_hp = 99999.0
	hero.hp = 99999.0
	var two: Array = Calls.sisters(sim)
	two[0].pos = hero.pos + Vector2(3, 3)
	two[1].pos = hero.pos + Vector2(-35, 10)
	var at: Vector2 = hero.pos
	var spirit: float = hero.spirit
	_check("the nearest comes", Calls.call_sister(sim) and two[0].call_rest > 0.0 and two[1].call_rest <= 0.0)
	_ticks(sim, 20)
	_check("then the other, in turn", Calls.call_sister(sim) and two[1].call_rest > 0.0)
	_check("then nobody", not Calls.call_sister(sim))
	var cast: Array = []
	for step in 90:
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind == "swing" and event.what == "art":
				cast.append([event.who.id, event.who.pos.distance_to(at)])
	_check("both cast their own technique beside her, even from far off", cast.size() == 2 and cast.all(func(one: Array) -> bool: return one[1] < 6.0), str(cast))
	_check("she is not moved and pays nothing", hero.pos.distance_to(at) < 1.5 and hero.spirit >= spirit)
	_ticks(sim, int(float(sim.rules.call_rest) * 60.0))
	_check("rested, they can be called again", Calls.ready(sim) != null)
	sim.release()
	return verdict()


func check_change_places():
	var sim := BattleSim.new(Sects.sect_for("crimson_gate", 3).battle_setup("crimson_gate", "lian"))
	var old: RefCounted = sim.hero
	old.hp = old.max_hp * 0.4
	old.spirit = 62.0
	sim.press("heavy")
	_ticks(sim, 3)
	_check("not in the middle of a blow", not Calls.change_places(sim))
	old.enter("hurt")
	_check("nor while reeling", not Calls.change_places(sim))
	old.enter("free")
	sim.troops[0].target = old
	_check("free, she can", Calls.change_places(sim))
	var next: RefCounted = sim.hero
	_check("another leads", next != old and next.is_hero and not old.is_hero)
	_check("with the same share of health", absf(next.hp / next.max_hp - 0.4) < 0.01)
	_check("and the same spirit", next.spirit == 62.0 and old.spirit == 0.0)
	_check("soldiers turn to her", sim.troops.all(func(one: Trooper) -> bool: return one.target != old))
	_ticks(sim, 60)
	_check("the one who led fights on", old.standing() and Calls.sisters(sim).has(old))
	_check("the one who set out is remembered", sim.result().leader == "lian")
	for one: RefCounted in Calls.sisters(sim):
		one.stats = one.stats.duplicate()
		one.stats.realm = 0
	sim.hero.enter("free")
	_check("no lower realm leads here", Calls.change_block(sim) == "realm" and not Calls.change_places(sim))
	sim.release()
	return verdict()


## Soldiers in a row before her, each carrying what `first` leaves, then struck
## by `second`'s element. Returns the battle and what broke out.
func _met(first: String, second: String, count: int = 6) -> Array:
	var run: RefCounted = Sects.sect_for("crimson_gate", 3)
	if "yulan" in [first, second]:
		run.join("yulan")
	var sim := BattleSim.new(run.battle_setup("crimson_gate", "lian"))
	var ours: Dictionary = {}
	for one: RefCounted in sim.fighters:
		if one.team == 0:
			ours[one.disciple] = one
			one.pos = sim.camps[0].pos + Vector2(0, 3)
			one.dir = Vector2(0, -1)
	sim.camps[0].awake = true
	for index in sim.troops.size():
		var one: Trooper = sim.troops[index]
		one.pos = sim.camps[0].pos + Vector2((index % 5) - 2, -floorf(index / 5.0)) if one.camp == 0 and index < count else Vector2(40, 60)
		one.hp = 500.0
	sim.tick()
	sim.take_events()
	var blow: Dictionary = {"shape": "circle", "radius": 2.9, "ahead": 2.0, "dmg": 0.1, "push": 0.0, "element": true}
	sim._strike(ours[first], blow, 1.0)
	sim.tick()
	_check("%s alone sets nothing off" % first, sim.take_events().all(func(event: Dictionary) -> bool: return event.kind != "reaction"))
	sim._strike(ours[second], blow, 1.0)
	sim.tick()
	var out: Array = sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "reaction")
	return [sim, out]


func check_reactions():
	for pair: Array in [["lian", "hong", "steam"], ["hong", "lian", "steam"], ["hong", "su", "spread"], ["lian", "su", "shatter"]]:
		var what: String = "%s then %s" % [pair[0], pair[1]]
		var met: Array = _met(pair[0], pair[1])
		var sim: RefCounted = met[0]
		_check("%s: %s" % [what, pair[2]], not met[1].is_empty() and met[1].all(func(event: Dictionary) -> bool: return event.what == pair[2]), str(met[1].size()))
		_check("%s: no more than a few at once" % what, met[1].size() <= int(sim.rules.reactions.most))
		_check("%s: the first is used up" % what, sim.troops.all(func(one: Trooper) -> bool: return one.chill <= 0.0))
		_check("%s: fire %s" % [what, "spreads" if pair[2] == "spread" else "is out"], sim.troops.any(func(one: Trooper) -> bool: return one.burn > 0.0) == (pair[2] == "spread"))
		_check("%s: and sets off nothing more" % what, _quiet(sim))
		sim.release()
	var one: Array = _met("lian", "hong", 40)
	var two: Array = _met("lian", "hong", 40)
	_check("the same seed, the same steam", one[1].size() == two[1].size() and one[0].troops[3].pos == two[0].troops[3].pos)
	one[0].release()
	two[0].release()
	return verdict()


func check_yulan():
	for first: String in ["lian", "hong", "su"]:
		var met: Array = _met(first, "yulan", 20)
		var sim: RefCounted = met[0]
		var most: int = int(sim.rules.reactions.leap.leaps) + 1
		_check("thunder leaps from what %s leaves" % first, not met[1].is_empty() and met[1].all(func(event: Dictionary) -> bool: return event.what == "leap" and event.path.size() > 1), str(met[1].size()))
		_check("so far and no further", met[1].all(func(event: Dictionary) -> bool: return event.path.size() <= most))
		_check("never further than it can reach", met[1].all(func(event: Dictionary) -> bool:
			return range(event.path.size() - 1).all(func(index: int) -> bool: return event.path[index].distance_to(event.path[index + 1]) <= float(sim.rules.reactions.leap.radius))))
		_check("and sets off nothing more", _quiet(sim))
		sim.release()
	var run: RefCounted = Sects.sect_for("crimson_gate", 3)
	run.join("yulan")
	# The two daos: further leaps, or thunder that charges by itself.
	for dao: String in ["answering_thunder", "gathering_cloud"]:
		run.roster.yulan.dao = dao
		run.roster.yulan.realm = 1
		var stats: Dictionary = run.stats("yulan")
		_check("%s tells" % dao, stats.leaps == 3.0 and stats.leap_power > 1.2 if dao == "answering_thunder" else stats.charges == 1.0)
	var sim := BattleSim.new(run.battle_setup("crimson_gate", "yulan"))
	var blow: Dictionary = {"shape": "circle", "radius": 3.0, "ahead": 0.0, "dmg": 0.1, "push": 0.0, "element": true}
	sim.camps[0].awake = true
	sim.hero.pos = sim.camps[0].pos
	sim.tick()
	sim.take_events()
	var leapt: Array[int] = []
	for strike in 2:
		sim._strike(sim.hero, blow, 1.0)
		sim.tick()
		leapt.append(sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "reaction" and event.what == "leap").size())
	_check("a charged crowd answers the second blow", leapt[0] == 0 and leapt[1] > 0, str(leapt))
	sim.release()
	return verdict()


func _quiet(sim: RefCounted) -> bool:
	for step in 12:
		sim.fighters.map(func(one: RefCounted) -> void: one.rest = 9.0)
		sim.tick()
	return sim.take_events().all(func(event: Dictionary) -> bool: return event.kind != "reaction")
