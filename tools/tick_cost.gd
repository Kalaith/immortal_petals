extends SceneTree
## What the rules of a battle cost, without drawing it, and a fingerprint of how
## it went: the same before and after a change that is only meant to be faster.
## The battle is the one of capture_frames.gd, told in stretches of ten seconds.
## Run: godot --headless --path . --script res://tools/tick_cost.gd
##      -- --land=mountain_foot --leader=hong [--until=60] [--juniors=6] [--companies=3] [--seed=21]
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const Juniors = preload("res://tools/checks/checks_juniors.gd")
const STRETCH: int = 600


func _init() -> void:
	var land: String = LaunchArgs.value("land", "mountain_foot")
	var leader: String = LaunchArgs.value("leader", "hong")
	var run: RefCounted = Sects.sect_for(land, int(LaunchArgs.value("seed", "21")))
	for index in int(LaunchArgs.value("juniors", "0")):
		if index == 0:
			Juniors.stand_in(8)
		run.Juniors.join(run, "junior_%d" % index, run.roster.keys()[index % run.roster.size()])
	if LaunchArgs.value("companies", "1") != "1":
		run.captured.append(land)
		for id: String in ["hong", "su"]:
			run.join(id)
	var sim := BattleSim.new(run.battle_setup(land, leader, [], int(LaunchArgs.value("companies", "1"))))
	var most: int = 0
	var bot := Bot.new(3)
	var times: Array[float] = []
	while sim.outcome.is_empty() and sim.clock < float(LaunchArgs.value("until", "60")) and Time.get_ticks_msec() < 45000:
		bot.act(sim)
		var from: int = Time.get_ticks_usec()
		sim.tick()
		times.append((Time.get_ticks_usec() - from) / 1000.0)
		sim.take_events()
		if sim.ticks % 30 == 0:
			most = maxi(most, sim.troops.filter(func(one: RefCounted) -> bool: return one.state != 4 and (one.camp < 0 or one.marching or sim.camps[one.camp].awake)).size())
		if sim.ticks % STRETCH == 0:
			times.sort()
			print("%s %s to %d s: %d soldiers, tick median %.2f, 99%% under %.2f, worst %.2f ms, fingerprint %d" % [land, leader, roundi(sim.clock), sim.troops.size(), times[times.size() / 2], times[int(times.size() * 0.99)], times[-1], fingerprint(sim)])
			times.clear()
	print("%s %s: %s at %.1f s, %d felled, at most %d awake, health %d, juniors well %d of %d %s, fingerprint %d" % [land, leader, "still fighting" if sim.outcome.is_empty() else sim.outcome, sim.clock, sim.kos, most, roundi(sim.hero.hp), sim.novices.filter(func(one: RefCounted) -> bool: return one.plight.is_empty()).size(), sim.novices.size(), str(sim.result().hurt.values()), fingerprint(sim)])
	sim.release()
	quit()


## Where everyone is, how they are and what the dice will say next.
static func fingerprint(sim: RefCounted) -> int:
	var all: Array = [sim.rng.state, sim.kos]
	for one: RefCounted in sim.fighters:
		all.append_array([one.pos, one.hp, one.state])
	for one: RefCounted in sim.troops:
		all.append_array([one.pos, one.dir, one.hp, one.state, one.height, one.stride])
	return hash(all)
