extends "res://addons/hatchery/testing/check_module.gd"
## What a land asks for (jobs.gd): strongholds as ever, and
## one who runs from place to place.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Returns = preload("res://scripts/rules/returns.gd")
const Escort = preload("res://scripts/rules/battle/escort.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


static func hunt() -> Dictionary:
	var made: Dictionary = Grounds.land()
	made.job = "pursuit"
	return made


static func crossing() -> Dictionary:
	var made: Dictionary = Grounds.land()
	made.job = "escort"
	made.escort = {"who": "qiu", "road": [[0, 80], [0, 55], [26, 40], [44, 0], [10, -34], [22, -52], [10, -72]]}
	made.bands = [{"pos": [-45, 8], "troops": 12, "rides": 20}]
	return made


func check_ladder():
	var run: RefCounted = Sects.sect_for("snow_crane", 3)
	_check("she has to have both roads first", run.territory_block("snow_crane", "lian").is_empty() and not run.knows("yulan"))
	var sim: RefCounted = BattleSim.new(run.battle_setup("snow_crane", "lian"))
	var monks: int = sim.troops.size()
	_check("no soldiers of hers, and no barrier", monks == 34 and not sim.commander.shielded and sim.commander.disciple == "yulan", str(monks))
	_check("tea is for whoever has won something", Ladder.offers(sim) == -1)
	# Nobody is fought before the duel, and nobody in turn.
	sim.hero.pos = sim.commander.pos + Vector2(0, 2)
	wait(sim, 0.5, func() -> bool: return false)
	_check("the top waits for the courts below", sim.duel.is_empty())
	var blow: Dictionary = sim.hero.info.heavies[2].hits[0]
	sim._strike(sim.hero, blow, 5.0)
	_check("no blow touches one who waits, or a monk", sim.commander.hp == sim.commander.max_hp and sim.troops.size() == monks and sim.kos == 0)
	for index in 3:
		var camp: Dictionary = sim.camps[index]
		sim.hero.pos = camp.pos + Vector2(0, 4)
		_check("%s begins as she steps in" % camp.name, wait(sim, 0.2, func() -> bool: return not sim.duel.is_empty()) and sim.duel.captain == camp.captain)
		sim.hero.enter("free")
		for step in 90:
			sim.steer(Vector2(0, 1))
			sim.hero.hp = sim.hero.max_hp
			sim.tick()
		_check("there is no walking out", not sim.duel.is_empty() and sim.hero.pos.distance_to(camp.pos) < float(camp.radius) + 1.5)
		sim.steer(Vector2.ZERO)
		sim.hero.hp = sim.hero.max_hp * 0.3
		sim._wound_officer(camp.captain, 99999.0)
		for step in 3:
			sim.tick()
		_check("won, and nothing is mended", camp.taken and sim.hero.hp <= sim.hero.max_hp * 0.3)
		sim.hero.enter("free")
		if index == 1:
			_check("she asks, once", sim.honour == 2 and Ladder.ask(sim) and not Ladder.ask(sim) and sim.hero.hp > sim.hero.max_hp * 0.6 and sim.honour == 1)
	sim.hero.pos = sim.commander.pos + Vector2(0, 4)
	wait(sim, 0.2, func() -> bool: return not sim.duel.is_empty())
	sim._wound_officer(sim.commander, 99999.0)
	sim.tick()
	_check("the top is the end of it", sim.outcome == "won" and sim.recruit == "yulan" and sim.treasures.is_empty())
	# She comes as a beginner who was far along before.
	var gains: Dictionary = run.finish_battle(sim.result())
	_check("Yulan is home", gains.recruit == "yulan" and run.realm_of("yulan") == 0 and run.roster.yulan.qi >= 420 and run.roster.yulan.dao == "")
	sim.release()
	# A second time somebody else waits, and asking for nothing is rewarded.
	sim = BattleSim.new(run.battle_setup("snow_crane", "yulan"))
	_check("another waits at the top", sim.commander.id == "crane_cook" and Returns.waiting(run, "snow_crane").is_empty())
	sim._wound_officer(sim.commander, 99999.0)
	_check("a feather for who asked nothing", sim.outcome == "won" and sim.result().treasures == ["crane_feather"])
	sim.release()
	return verdict()


## Plays on with her standing still and unhurt until `done`, or the seconds are
## over. Returns whether it was done.
static func wait(sim: RefCounted, seconds: float, done: Callable) -> bool:
	for tick in int(seconds * 60.0):
		if done.call():
			return true
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
	return done.call()


func check_strongholds_as_ever():
	var sim: RefCounted = Grounds.battle(Grounds.land_with_posts())
	_check("behind a barrier", sim.chase.is_empty() and sim.commander.shielded and Jobs.errand(sim).camp == Posts.errand(sim))
	var keys: Array = Jobs.goals(sim).map(func(goal: Dictionary) -> String: return goal.key)
	_check("the goals are as they were", keys == ["goal_take", "goal_take", "goal_optional", "goal_commander"], str(keys))
	sim.release()
	return verdict()


func check_pursuit():
	_check("a land for it is accepted", Jobs.problems(hunt()).is_empty(), str(Jobs.problems(hunt())))
	var gated: Dictionary = Grounds.land_with_posts()
	gated.job = "pursuit"
	_check("but not with a gate in his way", Jobs.problems(gated).size() == 1, str(Jobs.problems(gated)))

	var sim: RefCounted = Grounds.battle(hunt())
	var one: Fighter = sim.commander
	var first: int = sim.chase.stops[0]
	var second: int = sim.chase.stops[1]
	_check("he starts at the first place, and no barrier", one.camp == first and not one.shielded and one.pos.distance_to(sim.camps[first].pos) < 5.0)
	_check("the goal is the one who runs", Jobs.errand(sim).pos == one.pos and Jobs.goals(sim)[0].key == "goal_catch")
	# Hurt enough he goes, by the road, and the marker goes with him.
	sim.troops.clear()
	sim.hero.pos = one.pos + Vector2(0, 5)
	one.hp -= one.max_hp * 0.35
	var hurt: float = one.hp
	_check("hurt, he runs", wait(sim, 1.0, func() -> bool: return sim.chase.running) and one.camp == second)
	var strayed: Array = [0.0]
	var came: bool = wait(sim, 40.0, func() -> bool:
		strayed[0] = minf(strayed[0], sim.ground.inside(one.pos))
		return not sim.chase.running)
	_check("and comes to the next", came and one.pos.distance_to(sim.camps[second].pos) < 6.0, str(one.pos))
	_check("by the road", strayed[0] > -0.5, str(strayed[0]))
	_check("where he is patched up", one.hp > hurt + one.max_hp * 0.1)
	_check("the marker followed", Jobs.errand(sim).camp == second)
	# The place falls: he goes on, to his own seat, and there he stays.
	sim.camps[second].taken = true
	_check("a fallen place is no shelter", wait(sim, 2.0, func() -> bool: return sim.chase.running) and one.camp == sim.chase.stops[-1])
	_check("he is cornered at the last", wait(sim, 60.0, func() -> bool: return Jobs.cornered(sim)))
	one.hp = one.max_hp * 0.2
	_check("and runs no more", not wait(sim, 3.0, func() -> bool: return sim.chase.running))
	one.hp = 1.0
	sim._wound_officer(one, 50.0)
	_check("caught is won", sim.outcome == "won")
	sim.release()

	# Left standing, he loses patience; with every shelter gone, he makes straight for his seat.
	sim = Grounds.battle(hunt())
	one = sim.commander
	sim.troops.clear()
	sim.hero.pos = one.pos + Vector2(0, 5)
	_check("nor does he wait for ever", wait(sim, float(sim.rules.pursuit.patience) + 8.0, func() -> bool: return sim.chase.running))
	sim.release()
	sim = Grounds.battle(hunt())
	sim.camps[sim.chase.stops[0]].taken = true
	sim.camps[sim.chase.stops[1]].taken = true
	wait(sim, 0.2, func() -> bool: return sim.chase.running)
	_check("with nothing to shelter him he makes for his seat", sim.commander.camp == sim.chase.stops[-1])
	sim.release()

	# A broken guard holds him where he is: he can be caught at the first.
	sim = Grounds.battle(hunt())
	one = sim.commander
	sim.troops.clear()
	one.enter("stunned")
	one.hp = one.max_hp * 0.3
	_check("stunned, he cannot run", not wait(sim, 1.0, func() -> bool: return sim.chase.running))
	sim._wound_officer(one, one.hp + 1.0)
	_check("caught at the first is won", sim.outcome == "won")
	sim.release()
	return verdict()


func check_escort():
	_check("a land for it is accepted", Jobs.problems(crossing()).is_empty(), str(Jobs.problems(crossing())))
	var astray: Dictionary = crossing()
	astray.escort.road = [[0, 80], [44, 0]]
	_check("a road through the cliff is refused", Jobs.problems(astray).size() == 1)
	var sim: RefCounted = Grounds.battle(crossing())
	var one: Fighter = sim.ward
	_check("no barrier, and nobody of hers", not sim.commander.shielded and one != null and not sim.fighters.has(one) and Calls.sisters(sim).is_empty())
	# He walks while she is by, waits when she is not, and runs to catch up.
	var band: Array = sim.troops.filter(func(other: Trooper) -> bool: return other.team == Fighter.THEIRS and sim.camps[other.camp].kind == "band")
	sim.troops.clear()
	for other: Fighter in sim.fighters:
		if other.team == Fighter.THEIRS:
			other.pos = Vector2(-60, -90)
	sim.hero.pos = one.pos
	_check("he sets out", wait(sim, 4.0, func() -> bool: return sim.way.gone > 8.0) and Escort.state(sim) == "walks")
	sim.hero.pos = one.pos + Vector2(0, 20)
	wait(sim, 1.0, func() -> bool: return false)
	var stood: float = sim.way.gone
	wait(sim, 2.0, func() -> bool: return false)
	_check("and waits for her when he has got ahead", is_equal_approx(sim.way.gone, stood) and Escort.state(sim) == "waits")
	sim.hero.pos = one.pos + Vector2(0, -20)
	wait(sim, 0.9, func() -> bool: return false)
	_check("he keeps up at a run", one.velocity.length() > 7.4, str(one.velocity.length()))
	# Riders set off once he has come so far; their reaching him makes him hide.
	sim.troops.append_array(band)
	_check("riders set out for him", wait(sim, 6.0, func() -> bool: return band[0].marching))
	for index in band.size():
		band[index].pos = one.pos + Vector2(4 + index, 0)
	sim.hero.pos = one.pos + Vector2(0, -25)
	wait(sim, 0.3, func() -> bool: return false)
	_check("he hides from them", sim.way.hiding and one.velocity == Vector2.ZERO)
	var most: Array = [0]
	var fell: bool = wait(sim, 40.0, func() -> bool:
		most[0] = maxi(most[0], sim.troops.filter(func(other: Trooper) -> bool: return other.target == one).size())
		return one.state == "down")
	_check("left alone with them he is struck down", fell and sim.way.falls == 1)
	_check("by no more than two at once", most[0] in [1, 2], str(most))
	_check("the marker calls her back", Jobs.errand(sim).pos == one.pos and Jobs.goals(sim)[0].key == "goal_ward_down")
	sim.troops.clear()
	sim.hero.pos = one.pos + Vector2(1, 0)
	_check("she helps him up", wait(sim, 2.0, func() -> bool: return one.standing()) and one.hp > one.max_hp * 0.5)
	sim.way.safe = 0.0
	Escort.hurt(sim, 9999.0)
	_check("a second time too", wait(sim, 2.0, func() -> bool: return one.standing()) and sim.outcome.is_empty())
	sim.way.safe = 0.0
	Escort.hurt(sim, 9999.0)
	_check("the third is the last", sim.outcome == "lost" and sim.result().wounds == {"ward": 1.0})
	sim.release()

	# The commander beaten does not end it: the end of the road does.
	sim = Grounds.battle(crossing())
	sim._wound_officer(sim.commander, 99999.0)
	_check("his seat falls with the commander", sim.outcome.is_empty() and sim.camps.any(func(camp: Dictionary) -> bool: return camp.kind == "seat" and camp.taken))
	sim.troops.clear()
	sim.fighters.assign([sim.hero])
	sim.way.gone = sim.way.long - 3.0
	sim.hero.pos = Vector2(10, -70)
	sim.ward.pos = Escort.along(sim, sim.way.gone)
	_check("across is won", wait(sim, 4.0, func() -> bool: return sim.outcome == "won"))
	sim.release()
	return verdict()


func check_escort_played():
	var won: int = 0
	for seed_value in 3:
		var sim: RefCounted = Grounds.battle(crossing())
		var bot := Bot.new(seed_value + 1)
		while sim.outcome.is_empty() and sim.clock < 200.0:
			bot.act(sim)
			sim.tick()
			sim.take_events()
		print("  across: %s in %d s, he fell %d times, %d m of %d" % [sim.outcome, sim.clock, sim.way.falls, sim.way.gone, sim.way.long])
		won += 1 if sim.outcome == "won" else 0
		sim.release()
	_check("she gets him across", won >= 2)
	return verdict()


## Played by the bot, both ways: after him, and shelters first.
func check_pursuit_played():
	for clears: bool in [false, true]:
		var ends: Array = []
		for time in 2:
			var sim: RefCounted = Grounds.battle(hunt())
			var bot := Bot.new(5)
			bot.clears = clears
			var ran: int = 0
			while sim.outcome.is_empty() and sim.clock < 240.0:
				bot.act(sim)
				sim.tick()
				for event: Dictionary in sim.take_events():
					ran += 1 if event.kind == "runs" else 0
			ends.append([sim.outcome, sim.ticks, sim.kos, sim.hero.hp])
			if time == 0:
				print("  %s: %s in %d s, he ran %d times, %d shelters left" % ["shelters first" if clears else "after him", sim.outcome, sim.clock, ran, sim.camps_left()])
				_check("it comes to an end", not sim.outcome.is_empty())
			sim.release()
			if clears:
				break
		_check("the same seed, the same chase", ends[0] == ends[-1], str(ends))
	return verdict()
