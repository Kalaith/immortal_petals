extends SceneTree
## How companies fare on the roads of a land that can be split: when each camp
## falls, to whom, and when everybody is together again. The player stands still
## until somebody has done her road, then leads her, so that the leader's own
## road is walked too; then the bot plays on and wins.
## Run: godot --headless --path . --script res://tools/split_roads.gd -- --land=crimson_gate [--companies=3] [--seed=21]
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Growth = preload("res://tools/growth.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Bot = preload("res://tools/battle_bot.gd")


func _init() -> void:
	var land: String = LaunchArgs.value("land", "crimson_gate")
	var told: Dictionary = play(land, int(LaunchArgs.value("companies", "3")), int(LaunchArgs.value("seed", "21")))
	for entry: Dictionary in told.taken:
		print("  %5.1f s  %-12s %s" % [entry.at, entry.camp, entry.by])
	print("%s: roads done at %.1f s, together at %.1f s, %s at %.1f s; worst standstill %.1f s %s; in shut ground %s; %.1f s of work" % [land, told.done, told.together, told.outcome, told.clock, told.still, told.where, told.shut, Time.get_ticks_msec() / 1000.0])
	quit()


## A sect as far along as the land wants, with the land held and everybody's realm enough.
static func sect(land: String, seed_value: int) -> RefCounted:
	var run: RefCounted = Growth.sect_before(land, "lian", seed_value)
	for id: String in ["hong", "su"]:
		run.join(id)
		run.roster[id] = run.roster["lian"].duplicate(true)
		run.roster[id].dao = run.Catalog.disciple(id).daos[0].id if not str(run.roster["lian"].dao).is_empty() else ""
	if not run.captured.has(land):
		run.captured.append(land)
	return run


## {taken: [{at, camp, by}], done, together, outcome, clock, still, where, shut}
static func play(land: String, count: int, seed_value: int, until: float = 300.0, budget: int = 50000, finish: bool = true) -> Dictionary:
	var run: RefCounted = sect(land, seed_value)
	run.party.assign(["hong", "su"])
	var sim := BattleSim.new(run.battle_setup(land, "lian", [], count))
	var heads: Array = sim.companies.map(func(entry: Dictionary) -> RefCounted: return entry.who)
	var orders: Array = sim.companies.map(func(entry: Dictionary) -> Array: return entry.orders)
	var told: Dictionary = {"companies": sim.companies.size(), "roads": orders.map(func(road: Array) -> Array: return road.map(func(camp: int) -> String: return sim.camps[camp].id)), "heads": heads.map(func(one: RefCounted) -> String: return one.id), "taken": [], "done": -1.0, "together": -1.0, "still": 0.0, "where": "", "shut": false}
	var bot := Bot.new(3)
	var from: Dictionary = {}
	var began: int = Time.get_ticks_msec()
	while sim.outcome.is_empty() and (finish or told.together < 0.0) and sim.clock < until and Time.get_ticks_msec() - began < budget:
		if told.together >= 0.0:
			bot.act(sim)
		elif sim.companies.any(func(entry: Dictionary) -> bool: return entry.who == heads[0] and sim.hero == heads[0]):
			# As soon as anybody is done, the player is she.
			for entry: Dictionary in sim.companies:
				if entry.who != sim.hero and Companies.target(sim, entry) < 0 and sim.hero == heads[0]:
					sim.hero.enter("free")
					_lead(sim, entry.who)
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind == "captured":
				told.taken.append({"at": sim.clock, "camp": sim.camps[event.camp].id, "by": event.by.id})
		if told.done < 0.0 and orders.all(func(road: Array) -> bool: return road.all(func(camp: int) -> bool: return sim.camps[camp].taken)):
			told.done = sim.clock
		if told.together < 0.0 and sim.companies.is_empty():
			told.together = sim.clock
		for entry: Dictionary in sim.companies:
			var one: RefCounted = entry.who
			told.shut = told.shut or (sim.ground != null and sim.ground.inside(one.pos) < -0.05)
			if one == sim.hero or Companies.state(sim, entry) == "fight" or not from.has(one) or one.pos.distance_to(from[one].pos) > 2.0:
				from[one] = {"pos": one.pos, "at": sim.clock}
			elif sim.clock - from[one].at > told.still:
				told.still = sim.clock - from[one].at
				told.where = "%s at %s" % [one.id, str(one.pos.round())]
	told.merge({"outcome": sim.outcome, "clock": sim.clock}, true)
	sim.release()
	return told


## The player goes over to somebody who leads, whoever would be next.
static func _lead(sim: RefCounted, who: RefCounted) -> void:
	for turn in sim.companies.size():
		if sim.hero != who:
			sim.hero.enter("free")
			Calls.change_places(sim)
