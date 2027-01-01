extends "res://addons/hatchery/testing/check_module.gd"
## What good timing opens: a strike out of a dodge, and the finishing blow on an
## officer whose guard is broken.
const Run = preload("res://scripts/rules/run.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Openings = preload("res://scripts/rules/battle/openings.gd")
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


func check_dash():
	for id: String in Catalog.disciple_ids():
		var dealt: Array[float] = []
		for rewarded: bool in [false, true]:
			var sim: RefCounted = _duel(id)
			sim.press("dodge")
			_ticks(sim, 2)
			if rewarded:
				sim.hurt_hero(20.0, Vector2.UP, 6.0)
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
		_check("%s cannot be hurt in it" % id, not sim.hurt_hero(50.0, Vector2.UP, 9.0))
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
