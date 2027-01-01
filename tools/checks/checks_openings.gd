extends "res://addons/hatchery/testing/check_module.gd"
## What good timing opens: a strike out of a dodge, and the finishing blow on an
## officer whose guard is broken.
const Run = preload("res://scripts/rules/run.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Openings = preload("res://scripts/rules/battle/openings.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


## A battle with `leader` standing alone before the commander, no barrier up.
func _duel(leader: String = "lian") -> RefCounted:
	var run: RefCounted = Run.new_game(3)
	if leader not in run.roster:
		run.join(leader)
	var sim := BattleSim.new(run.battle_setup("willow_ford", leader))
	sim.troops.clear()
	sim.commander.shielded = false
	sim.commander.awake = true
	sim.commander.rest = 99.0
	sim.hero.pos = sim.commander.pos + Vector2(0, 3)
	sim.hero.dir = Vector2(0, -1)
	return sim


func _ticks(sim: RefCounted, count: int) -> void:
	for step in count:
		sim.tick()


func check_bloom():
	var sim: RefCounted = _duel()
	var hero: RefCounted = sim.hero
	var need: int = int(sim.rules.bloom.count)
	hero.move_kind = "heavy"
	hero.spirit = 0.0
	for index in need - 1:
		sim.count_ko(hero, hero.pos)
	_check("not one too early", not sim.bloom and not sim.can_cast("art"))
	sim.count_ko(hero, hero.pos)
	_check("it blooms, and the technique is free", sim.bloom and sim.cast_cost("art") == 0.0 and sim.can_cast("art"))
	_check("the secret art is not", sim.cast_cost("secret") > 0.0)
	for index in need * 2:
		sim.count_ko(hero, hero.pos)
	_ticks(sim, 1)
	_check("it waits once the streak has run out", sim.bloom)
	sim.press("art")
	_ticks(sim, 1)
	_check("casting spends it, whatever the streak was", hero.move_kind == "art" and hero.bloomed and not sim.bloom and hero.spirit >= 0.0)
	var wide: float = 0.0
	for event: Dictionary in sim.take_events() + _run(sim, 40):
		if event.kind == "release" and event.what == "art":
			wide = event.reach
	_check("and it reaches further", is_equal_approx(wide, float(hero.stats.art_reach) * float(sim.rules.bloom.reach)), str(wide))
	_ticks(sim, 90)
	sim.streak = 0
	sim.petals = 0.0
	hero.move_kind = "light"
	for index in need:
		sim.count_ko(hero, hero.pos)
	_check("light blows alone take twice as many", not sim.bloom and sim.petals > 0.0)
	var sister: RefCounted = sim.commander
	var had: float = sim.petals
	sim.count_ko(sister, hero.pos)
	_check("nobody else's count", sim.petals == had)
	hero.enter("dodge")
	sim.streak_left = 0.1
	sim.hurt_hero(5.0, Vector2.UP, 6.0, "foot")
	_check("a dodge through a blow keeps it going", sim.streak_left > 2.0 and sim.petals == had)
	hero.enter("free")
	sim.hurt_hero(5.0, Vector2.UP, 1.0, "foot")
	_check("a scratch does not end it", sim.petals == had)
	sim.bloom = true
	sim.hurt_hero(5.0, Vector2.UP, 6.0, "foot")
	_check("a heavy blow scatters it", not sim.bloom and sim.petals == 0.0 and sim.streak == 0)
	sim.release()
	return verdict()


func _run(sim: RefCounted, count: int) -> Array:
	var heard: Array = []
	for step in count:
		sim.tick()
		heard.append_array(sim.take_events())
	return heard


func check_dash():
	for id: String in Catalog.disciple_ids():
		var dealt: Array[float] = []
		for rewarded: bool in [false, true]:
			var sim: RefCounted = _duel(id)
			sim.press("dodge")
			_ticks(sim, 2)
			if rewarded:
				sim.hurt_hero(20.0, Vector2.UP, 6.0, "foot")
			_ticks(sim, 10)
			sim.hero.pos = sim.commander.pos + Vector2(0, 3)
			sim.press("light")
			_ticks(sim, 6)
			_check("%s strikes out of a dodge" % id, sim.hero.move_kind == "dash" and sim.hero.state == "attack", sim.hero.state)
			sim.press("dodge")
			_ticks(sim, 6)
			_check("%s: no dodge cuts it short" % id, sim.hero.state == "attack")
			_ticks(sim, 24)
			dealt.append(sim.commander.max_hp - sim.commander.hp)
			sim.release()
		_check("%s hits harder after a blow went through her" % id, dealt[1] > dealt[0] * 1.3 and dealt[0] > 0.0, str(dealt))
	var sim: RefCounted = _duel()
	sim.press("light")
	_ticks(sim, 1)
	_check("a plain attack is still plain", sim.hero.move_kind == "light")
	sim.release()
	return verdict()


func check_finish():
	for id: String in Catalog.disciple_ids():
		var sim: RefCounted = _duel(id)
		sim.commander.enter("stunned")
		sim.press("heavy")
		_ticks(sim, 2)
		_check("%s begins it" % id, sim.hero.move_kind == "finish")
		_check("%s cannot be hurt in it" % id, not sim.hurt_hero(50.0, Vector2.UP, 9.0, "foot"))
		_ticks(sim, 45)
		_check("%s lands it" % id, sim.commander.hp < sim.commander.max_hp - 80.0, str(sim.commander.hp))
		_check("%s ends the stun" % id, sim.commander.state == "thrown" and Openings.open_officer(sim) == null, sim.commander.state)
		_check("%s is paid spirit" % id, sim.hero.spirit >= float(sim.rules.spirit_finish))
		sim.press("heavy")
		_ticks(sim, 60)
		_check("%s: once only" % id, sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "finish").size() == 1)
		sim.release()
	var sim: RefCounted = _duel()
	sim.commander.enter("stunned")
	sim.hero.pos = sim.commander.pos + Vector2(0, 9)
	sim.press("heavy")
	_ticks(sim, 1)
	_check("out of reach it is a heavy blow", sim.hero.move_kind == "heavy")
	_ticks(sim, 170)
	_check("left alone, the officer recovers", sim.commander.state != "stunned")
	# It can end the fight.
	sim.hero.enter("free")
	sim.hero.pos = sim.commander.pos + Vector2(0, 3)
	sim.commander.hp = 20.0
	sim.commander.enter("stunned")
	sim.press("heavy")
	_ticks(sim, 50)
	_check("it can beat a commander", sim.outcome == "won")
	sim.release()
	sim = _duel()
	var hong: RefCounted = sim.fighters.filter(func(one: RefCounted) -> bool: return one.id == "hong_hired")[0]
	hong.hp = 20.0
	hong.awake = true
	hong.enter("stunned")
	sim.hero.pos = hong.pos + Vector2(0, 3)
	sim.press("heavy")
	_ticks(sim, 50)
	_check("Hong yields to it", hong.state == "yielded" and sim.recruit == "hong", hong.state)
	sim.release()
	return verdict()


## Looses one arrow at her from `from` metres away along `way` once her light
## attack is `into` ticks old (-1: no attack). Returns the battle 60 ticks on.
func _arrow(way: Vector2, into: int, what: String = "light") -> RefCounted:
	var run: RefCounted = Run.new_game(3)
	run.captured.append("willow_ford")
	var sim := BattleSim.new(run.battle_setup("mist_vale", "lian"))
	var archer: RefCounted = sim.troops.filter(func(one: RefCounted) -> bool: return one.kind == Trooper.ARCHER)[0]
	sim.troops = [archer] as Array[Trooper]
	# Open ground: the Vale's thicket stops arrows.
	sim.ground = null
	sim.hero.pos = Vector2(0, 50)
	sim.hero.dir = Vector2(0, -1)
	sim.hero.spirit = 100.0
	archer.pos = sim.hero.pos + way * 9.0
	archer.rest = 99.0
	sim.camps[archer.camp].awake = true
	if into >= 0:
		sim.press(what)
		_ticks(sim, into + 1)
	sim.hero.dir = Vector2(0, -1)
	sim.shots.append({"pos": sim.hero.pos + way * 2.8, "prev": Vector2.ZERO, "dir": -way, "speed": 15.0, "left": 20.0, "width": 0.5, "hit": {},
		"owner": null, "archer": archer, "team": 1, "arrow": true, "struck": [], "damage": 9.0})
	sim.take_events()
	_ticks(sim, 60)
	return sim


func check_arrows():
	var ahead := Vector2(0, -1)
	for shot: Array in [["unmet", ahead, -1, true, false], ["met early", ahead, 1, false, true], ["met late", ahead, 7, false, false],
			["after the swing", ahead, 16, true, false], ["from behind", -ahead, 1, true, false]]:
		var sim: RefCounted = _arrow(shot[1], shot[2])
		_check("%s: %s" % [shot[0], "hits" if shot[3] else "does not hit"], (sim.hero.hp < sim.hero.max_hp) == shot[3])
		_check("%s: archer %s" % [shot[0], "falls to it" if shot[4] else "stands"], (sim.kos == 1 and sim.streak == 1) == shot[4], str(sim.kos))
		sim.release()
	var sim: RefCounted = _arrow(-ahead, 6, "art")
	_check("a technique clears them all round", sim.hero.hp == sim.hero.max_hp)
	sim.release()
	# An officer's volley is not so easily turned.
	sim = _duel()
	sim.commander.pos = sim.hero.pos + Vector2(0, -9)
	sim.press("light")
	_ticks(sim, 2)
	sim.shots.append({"pos": sim.hero.pos + ahead * 2.5, "prev": Vector2.ZERO, "dir": -ahead, "speed": 14.0, "left": 20.0, "width": 1.3,
		"hit": {"dmg": 1.0, "push": 1.0}, "owner": sim.commander, "team": 1, "arrow": false, "struck": [], "damage": 0.0})
	_ticks(sim, 20)
	_check("an officer's bolt still hits", sim.hero.hp < sim.hero.max_hp)
	sim.release()
	return verdict()
