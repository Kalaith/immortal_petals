extends "res://addons/hatchery/testing/check_module.gd"
## What a land asks for (jobs.gd): strongholds as ever, and
## one who runs from place to place.
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


static func hunt() -> Dictionary:
	var made: Dictionary = Grounds.land()
	made.job = "pursuit"
	return made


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
