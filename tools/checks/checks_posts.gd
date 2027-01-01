extends "res://addons/hatchery/testing/check_module.gd"
## Outposts and the gates they hold, on the land of checks_ground.gd.
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Bot = preload("res://tools/battle_bot.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const FieldMap = preload("res://scripts/presentation/ui/field_map.gd")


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


## The first gate of the first land, as a newcomer meets it.
func check_ford_onboarding():
	var sim: RefCounted = BattleSim.new(Sects.sect_for("willow_ford", 5).battle_setup("willow_ford", "lian"))
	var toll: int = _find(sim, "toll")
	_check("the marker leads to the toll house", Jobs.errand(sim).get("camp") == toll, str(Jobs.errand(sim)))
	_check("the gate says whose fall opens it", Posts.keeper(sim, sim.gates[0]) == "Toll House")
	var rumours: Array = FieldMap.marks(sim.land, sim).filter(func(mark: Dictionary) -> bool: return mark.kind == "rumour")
	_check("the map hints at both side roads", rumours.size() == 2, str(rumours.size()))
	# Running at it does not get past it.
	sim.hero.pos = Vector2(0, 54)
	for step in 180:
		sim.hero.hp = sim.hero.max_hp
		sim.steer(Vector2(0, -1))
		sim.tick()
	_check("the shut gate holds her", sim.hero.pos.y > 48.0, str(sim.hero.pos))
	sim.release()
	# The whole road, as the bot walks it.
	sim = BattleSim.new(Sects.sect_for("willow_ford", 5).battle_setup("willow_ford", "lian"))
	sim.hero.max_hp = 4000.0
	sim.hero.hp = 4000.0
	var bot := Bot.new(5)
	while not sim.gates[0].open and sim.outcome.is_empty() and sim.clock < 60.0:
		bot.play(sim, sim.clock + 0.5)
	var opened: float = sim.clock
	_check("its fall opens the gate", sim.gates[0].open and sim.camps[toll].taken)
	bot.play(sim, sim.clock + 4.0)
	var next: Dictionary = Jobs.errand(sim)
	_check("and the marker goes on to a stronghold", not next.is_empty() and sim.camps[next.camp].kind == "stronghold" and next.far < INF, str(next))
	var start: Vector2 = Vector2(sim.land.start[0], sim.land.start[1])
	_fell(sim, _find(sim, "watch"))
	var reached: Dictionary = sim.ground.flood(start)
	_check("both finds can be walked to", sim.finds.all(func(find: Dictionary) -> bool: return reached.has(Vector2i(find.pos.round()))))
	for step in 24:
		sim.hero.pos = sim.finds[0].pos + Vector2(1.9, 0)
		sim.steer(Vector2.ZERO)
		sim.tick()
	_check("one that is taken is no rumour any more", sim.finds[0].taken and FieldMap.marks(sim.land, sim).filter(func(mark: Dictionary) -> bool: return mark.kind == "rumour").size() == 1)
	bot.play(sim, 240.0)
	print("  first gate open after %.0f s, %s after %.0f s" % [opened, sim.outcome, sim.clock])
	_check("and the commander is beaten", sim.outcome == "won", sim.outcome)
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


## At the Gate every shortcut is a gift too, whichever Watch is taken first, and
## no gate can be walked round.
func check_gate_needs_no_outpost():
	for first: String in ["west_tower", "east_tower"]:
		var sim: RefCounted = BattleSim.new(Sects.sect_for("crimson_gate", 5).battle_setup("crimson_gate", "lian"))
		var reached: Dictionary = sim.ground.flood(Vector2(sim.land.start[0], sim.land.start[1]))
		_check("with the gates shut every place can be reached", sim.camps.all(func(camp: Dictionary) -> bool: return camp.kind == "band" or reached.has(Vector2i(camp.pos.round()))))
		_check("and all four side roads", sim.finds.size() == 4 and sim.finds.all(func(find: Dictionary) -> bool: return find.blind and reached.has(Vector2i(find.pos.round()))))
		_check("all three gates are shut", sim.gates.size() == 3 and sim.gates.all(func(gate: Dictionary) -> bool: return not reached.has(Vector2i(gate.pos.round()))))
		for id: String in [first, "east_tower" if first == "west_tower" else "west_tower", "drum"]:
			_check("the barrier stands until the last", sim.commander.shielded)
			if sim.camps[_find(sim, id)].captain != null:
				sim.camps[_find(sim, id)].captain.enter("down")
			_fell(sim, _find(sim, id))
		_check("and falls with every outpost standing", not sim.commander.shielded and Posts.errand(sim) == sim.camps.size() - 1)
		for id: String in ["winch", "barracks", "assay"]:
			_fell(sim, _find(sim, id))
		_check("each gate opens", sim.gates.all(func(gate: Dictionary) -> bool: return gate.open))
		sim.release()
	return verdict()


## In the Vale an outpost is only ever worth taking, never needed: with every
## gate shut all that must be taken can be walked to, and so can Su.
func check_vale_needs_no_outpost():
	var sim: RefCounted = BattleSim.new(Sects.sect_for("mist_vale", 5).battle_setup("mist_vale", "lian"))
	var reached: Dictionary = sim.ground.flood(Vector2(sim.land.start[0], sim.land.start[1]))
	_check("with the gates shut every stronghold can be reached", sim.camps.all(func(camp: Dictionary) -> bool: return camp.kind == "band" or reached.has(Vector2i(camp.pos.round()))))
	_check("and everything at the end of a side road", sim.finds.size() == 3 and sim.finds.all(func(find: Dictionary) -> bool: return find.blind and reached.has(Vector2i(find.pos.round()))))
	for id: String in ["archive", "terrace", "belfry"]:
		if sim.camps[_find(sim, id)].captain != null:
			sim.camps[_find(sim, id)].captain.enter("down")
		_fell(sim, _find(sim, id))
	_check("Su is found at the archive", sim.recruit == "su", str(sim.recruit))
	_check("the barrier falls with every outpost standing", not sim.commander.shielded and sim.camps.all(func(camp: Dictionary) -> bool: return camp.kind != "outpost" or not camp.taken))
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
	sim.Camps.tick(sim)


func check_bands():
	var sim: RefCounted = Grounds.battle(Grounds.land_with_posts())
	var band: int = sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.kind == "band" and camp.pos == Vector2(-34, -40))
	var men: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.camp == band)
	_check("they stand on the road from the start", men.size() == 12 and men.all(func(one: Trooper) -> bool: return sim.ground.inside(one.pos) > 0.5))
	_check("the commander's camp is still the last", sim.camps[-1].kind == "seat")
	# A dead end north of the cliff: near in a straight line, far on foot.
	sim.hero.pos = Vector2(-52, -14)
	sim.ways.tick(sim.hero.pos)
	_check("they are near as the crow flies", sim.hero.pos.distance_to(sim.camps[band].pos) < 34.0)
	_walk(sim, sim.hero.pos, 30)
	_check("but sleep while the road is long", not sim.camps[band].awake or sim.ways.to_place(band, sim.hero.pos) < 45.0)
	_walk(sim, Vector2(-26, -34), 60)
	_check("they wake when she comes", sim.camps[band].awake)
	_check("and nobody is told of it as a goal", not sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "camp_seen" and event.camp == band))
	# Away again down the road: home, and to sleep.
	_walk(sim, Vector2(40, 8), 60 * 30)
	_check("left behind, they go home and sleep", not sim.camps[band].awake and men.all(func(one: Trooper) -> bool: return one.state == Trooper.DEAD or one.pos.distance_to(one.home) < 3.5), str(sim.camps[band].awake))
	sim.take_events()
	var friends: int = _ours(sim)
	_fell(sim, band)
	_check("beaten, they give nothing", sim.camps[band].taken and _ours(sim) <= friends and not sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "captured"))
	_check("and were never a goal", Posts.errand(sim) != band and sim.camps_left() == 2)
	sim.release()
	return verdict()


static func _walk(sim: RefCounted, at: Vector2, ticks: int) -> void:
	for step in ticks:
		sim.hero.pos = at
		sim.hero.prev = at
		sim.hero.hp = 9999.0
		sim.tick()
