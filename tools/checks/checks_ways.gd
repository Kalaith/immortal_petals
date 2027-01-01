extends "res://addons/hatchery/testing/check_module.gd"
## Coming round what is shut: soldiers, officers, sisters and the bot.
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Bot = preload("res://tools/battle_bot.gd")


## Two arms of a U, 30 m apart, and a room of its own beyond a shut gate.
static func _cup() -> Dictionary:
	return {
		"half": [50, 50], "start": [-22, -30], "strongholds": [{"name": "East arm", "pos": [22, -30], "radius": 8}],
		"commander": {"name": "Room", "pos": [0, 38], "radius": 8},
		"roads": [{"width": 12, "points": [[-22, -30], [-22, 10], [22, 10], [22, -30]]}],
	}


func check_ways_round():
	var ground: RefCounted = Ground.of(_cup())
	var west := Vector2(-22, -30)
	var east := Vector2(22, -30)
	var spots: Array[Vector2] = [east, Vector2(0, 38)]
	var ways := Ways.new(ground, spots, west)
	var road: float = ways.to_her(east)
	_check("the road is as long as the U", road > 95.0 or is_inf(road), str(road))
	_check("its place knows the way", absf(ways.to_place(0, west) - 118.0) < 14.0, str(ways.to_place(0, west)))
	var at: Vector2 = west
	var steps: int = 0
	while at.distance_to(east) > 1.5 and steps < 400:
		steps += 1
		var to: Vector2 = east if ground.clear(at, east, 0.0) else ways.next_to_place(0, at)
		at = ground.hold(at + at.direction_to(to) * 0.5, 0.5)
	_check("one walks round the U", at.distance_to(east) <= 1.5 and steps < 260, "%s after %d" % [at, steps])
	_check("a shut room is out of reach", is_inf(ways.to_place(1, west)))
	_check("and asks nobody to walk anywhere", ways.next_to_place(1, west) == west)
	# The gate at the foot of the U opens.
	ground.open_round(Vector2(0, 22), 7.0)
	ground.open_round(Vector2(0, 28), 7.0)
	ways.changed(Vector2(0, 25), 14.0)
	var ticks: int = 0
	while is_inf(ways.to_place(1, west)) and ticks < 600:
		ticks += 1
		ways.tick(west)
	_check("once the gate opens there is a way", ticks < 120, "%d ticks" % ticks)
	return verdict()


func check_ways_in_battle():
	var sim: RefCounted = Grounds.battle()
	# Away from her, behind the cliff by the jetty: a sister, and soldiers on the march.
	var sister: Fighter = sim.add_disciple("su", sim.hero.stats, Vector2(44, 0))
	sim.hero.pos = Vector2(-30, -28)
	sim.hero.hp = 99999.0
	sim.hero.max_hp = 99999.0
	var band: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.camp == 1).slice(0, 12)
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	for one: Trooper in band:
		one.marching = true
		sim.troops.append(one)
	for officer: Fighter in sim.fighters:
		if officer.team == Fighter.THEIRS:
			officer.enter("down")
	sim.camps[1].ring = false
	for step in 60 * 32:
		sim.hero.pos = Vector2(-30, -28)
		sim.tick()
		sim.take_events()
	_check("a sister left behind comes round", sister.pos.distance_to(sim.hero.pos) < 18.0, str(sister.pos))
	var near: int = 0
	for one: Trooper in band:
		near += 1 if one.state == Trooper.DEAD or one.pos.distance_to(sim.hero.pos) < 18.0 else 0
	_check("those on the march come round", near >= 10, "%d of %d" % [near, band.size()])
	sim.release()
	# A blind valley beside her road: 16 m off through the cliff, far by foot.
	var made: Dictionary = Grounds.land()
	made.roads.append({"width": 12, "points": [[-17, 44], [-17, 70]]})
	sim = Grounds.battle(made)
	var captain: Fighter = sim.camps[0].captain
	captain.pos = Vector2(-12, 66)
	captain.home = captain.pos
	sim.hero.pos = Vector2(4, 66)
	sim.hero.prev = sim.hero.pos
	for step in 30:
		sim.tick()
	_check("an officer does not see her through a cliff", not captain.awake and Ways.walk_to_her(sim, captain.pos) > 30.0, str(Ways.walk_to_her(sim, captain.pos)))
	captain.awake = true
	captain.rest = 0.0
	for step in 60:
		sim.tick()
	_check("nor strikes at her through it", captain.swings == 0 and captain.state == "free", captain.state)
	sim.release()
	return verdict()


func check_bot_crosses_shut_ground():
	var sim: RefCounted = Grounds.battle()
	var bot := Bot.new(5)
	var spent: int = 0
	var began: int = Time.get_ticks_usec()
	while sim.outcome.is_empty() and sim.clock < 240.0 and Time.get_ticks_usec() - began < 30000000:
		bot.act(sim)
		var from: int = Time.get_ticks_usec()
		sim.tick()
		spent += Time.get_ticks_usec() - from
		sim.take_events()
	var taken: int = sim.camps.filter(func(camp: Dictionary) -> bool: return camp.taken).size()
	print("  %s after %.0f s, %d places taken, %.2f ms a tick" % [sim.outcome, sim.clock, taken, spent / 1000.0 / maxi(sim.ticks, 1)])
	_check("the bot goes from place to place", sim.outcome == "won" or taken >= 2, "%s, at %s" % [sim.outcome, sim.hero.pos])
	sim.release()
	# The ways alone, as she runs: what they add to a tick.
	sim = Grounds.battle()
	began = Time.get_ticks_usec()
	for step in 1200:
		sim.ways.tick(Vector2(0, 80).lerp(Vector2(0, 55), fmod(step * 0.005, 1.0)))
	print("  her ways alone %.3f ms a tick" % ((Time.get_ticks_usec() - began) / 1200000.0))
	sim.release()
	return verdict()
