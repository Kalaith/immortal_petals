extends "res://addons/hatchery/testing/check_module.gd"
## Outposts and the gates they hold, on the land of checks_ground.gd.
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Bot = preload("res://tools/battle_bot.gd")


func check_outposts():
	var sim: RefCounted = Grounds.battle(Grounds.land_with_posts())
	var toll: int = _find(sim, "toll")
	var seat: int = sim.camps.size() - 1
	_check("outposts hold up nothing", sim.camps_left() == 2, str(sim.camps_left()))
	_check("the commander's camp is the last", sim.camps[seat].kind == "seat")
	_check("no way to the fort yet", is_inf(sim.ways.to_place(seat, sim.hero.pos)))
	_check("the gate stands shut", sim.ground.inside(Vector2(19, -47)) < 0.0)
	sim.hero.pos = Vector2(-20, -24)
	sim.hero.hp = 100.0
	var spirit: float = sim.hero.spirit
	var friends: int = _ours(sim)
	_fell(sim, toll)
	_check("it falls without a captain", sim.camps[toll].taken)
	_check("a little health, a little spirit, a few friends", sim.hero.hp > 100.0 and sim.hero.hp < 100.0 + sim.hero.max_hp * 0.15 and sim.hero.spirit > spirit and _ours(sim) == friends + 3, str([sim.hero.hp, sim.hero.spirit - spirit, _ours(sim) - friends]))
	_check("its gate opens", sim.gates[0].open and sim.ground.inside(Vector2(19, -47)) > 3.0)
	_check("and it is told of", sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "gate_open"))
	for step in 600:
		sim.hero.pos = Vector2(-20, -24)
		sim.hero.hp = 9999.0
		sim.tick()
	_check("now there is a way", sim.ways.to_place(seat, sim.hero.pos) < 120.0, str(sim.ways.to_place(seat, sim.hero.pos)))
	_check("the barrier still stands", sim.commander.shielded and sim.camps_left() == 2)
	friends = _ours(sim)
	_fell(sim, _find(sim, "grove"))
	_check("friends come out of hiding", _ours(sim) >= friends + 10, str(_ours(sim) - friends))
	for id: String in ["jetty", "mill"]:
		sim.camps[_find(sim, id)].captain.enter("down")
		_fell(sim, _find(sim, id))
	_check("with an outpost standing, the barrier falls", not sim.commander.shielded and not sim.camps[_find(sim, "shed")].taken)
	_check("then the errand is the commander", Posts.errand(sim) == seat)
	sim.release()
	return verdict()


func check_gates_can_be_opened():
	_check("the land can be finished", Posts.problems(Grounds.land_with_posts()).is_empty(), str(Posts.problems(Grounds.land_with_posts())))
	var made: Dictionary = Grounds.land_with_posts()
	# The one who opens it is behind it.
	made.outposts[2].pos = [15, -58]
	_check("a gate held from behind is refused", Posts.problems(made).has("no road reaches Toll Post"), str(Posts.problems(made)))
	made = Grounds.land_with_posts()
	made.gates[0].at = [-20, -30]
	_check("a gate in the open is refused", Posts.problems(made).any(func(line: String) -> bool: return line.contains("walked round")), str(Posts.problems(made)))
	# In the way of everything: the errand is whoever opens it.
	made = Grounds.land_with_posts()
	made.gates = [{"at": [0, 62], "opens": "hut"}]
	made.outposts = [{"id": "hut", "name": "Hut", "pos": [0, 72], "radius": 5, "troops": 20, "gives": "gate"}]
	var sim: RefCounted = Grounds.battle(made)
	_check("the errand is the outpost in the way", Posts.errand(sim) == _find(sim, "hut"), str(Posts.errand(sim)))
	sim.release()
	return verdict()


func check_bot_opens_the_gate():
	var sim: RefCounted = Grounds.battle(Grounds.land_with_posts())
	var bot := Bot.new(5)
	sim.hero.max_hp = 4000.0
	sim.hero.hp = 4000.0
	bot.play(sim, 240.0)
	print("  %s after %.0f s: %s" % [sim.outcome, sim.clock, sim.camps.map(func(camp: Dictionary) -> String: return "%s %s" % [camp.id, "taken" if camp.taken else camp.hold])])
	_check("it opens the gate and wins", sim.outcome == "won" and sim.gates[0].open, "%s at %s" % [sim.outcome, sim.hero.pos])
	sim.release()
	return verdict()


static func _find(sim: RefCounted, id: String) -> int:
	return sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == id)


static func _ours(sim: RefCounted) -> int:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS and one.state != Trooper.DEAD).size()


static func _fell(sim: RefCounted, index: int) -> void:
	sim.camps[index].awake = true
	sim.camps[index].hold = 0
	sim._hold_camps()
