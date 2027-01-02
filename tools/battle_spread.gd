extends SceneTree
## How often the bot, a middling player, wins one land over many seeds. Use it
## after touching the numbers in balance.json, officers.json or the camps.
## Stops after 45 s with what it has; run one per land side by side.
## Run: godot --headless --path . --script res://tools/battle_spread.gd
##      -- --land=crimson_gate --leader=su [--care=0.6] [--realm=1] [--open] (no buildings in the way)
##      [--vows=alone,archers] [--held=cache|prisoners|<captain>] (a land gone back to)
## The sect is as far along as the lands before this one would bring it
## (growth.gd); [--plain] one that never trained, missed the treasures and has
## the weapons of the chapter before. These set one thing aside from that:
##      [--edge=long] the edge of her weapon (edges.gd)
##      [--close] everyone close to everyone (bonds.gd)
##      [--qi=200] what she has gathered, which sets the stage of her realm
##      [--training=3] the rank our soldiers have been trained to, [--forms=still_water,ember_charge] the forms they know
##      [--juniors] the juniors found in the lands before go along, grown by every land since
## [--bow] bows to every captain. [--clear] in a pursuit, takes every shelter first. [--far] takes the furthest strongholds first. [--first=1] [--count=14] the seeds to play, to share them between several runs
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Growth = preload("res://tools/growth.gd")
const Party = preload("res://scripts/rules/party.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")


func _init() -> void:
	var land: String = LaunchArgs.value("land", "crimson_gate")
	var leader: String = LaunchArgs.value("leader", "lian")
	var first: int = int(LaunchArgs.value("first", "1"))
	var count: int = int(LaunchArgs.value("count", "14"))
	var wins: int = 0
	var played: int = 0
	var blooms: int = 0
	## The most enemy soldiers awake at once.
	var awake: int = 0
	var left: Array[int] = []
	var seconds: Array[int] = []
	## Where a road is held, how many got by.
	var passed: Array[int] = []
	## Share of her health each kind of enemy takes in a battle, on average.
	var hurt: Dictionary = {"foot": 0.0, "arrows": 0.0, "officers": 0.0, "ground": 0.0}
	## Strongholds still to take when she fell.
	var fell: Array[int] = []
	## With --juniors: how many set out in all, and how those who were hurt fared.
	var juniors: int = 0
	var fates: Dictionary = {}
	while played < count and Time.get_ticks_msec() < 45000:
		var run: RefCounted = Growth.sect_before(land, leader, first + played, LaunchArgs.has("plain"))
		if not LaunchArgs.value("realm").is_empty():
			run.roster[leader].merge({"realm": LaunchArgs.int_value("realm"), "stage": 0, "qi": 0, "dao": Catalog.disciple(leader).daos[0].id}, true)
		if not LaunchArgs.value("qi").is_empty():
			run.roster[leader].merge({"qi": LaunchArgs.int_value("qi"), "stage": 0}, true)
		if not LaunchArgs.value("training").is_empty():
			run.training = LaunchArgs.int_value("training")
		if not LaunchArgs.value("edge").is_empty():
			run.roster[leader].edge = LaunchArgs.value("edge")
		if LaunchArgs.has("close"):
			for pair in Bonds.pairs(run):
				run.bonds[pair] = Bonds.written(pair)
		if LaunchArgs.has("juniors"):
			_bring_juniors(run, land, leader)
		run.forms = Array(LaunchArgs.value("forms").split(",", false))
		if played == 0:
			var mine: Dictionary = run.roster[leader]
			print("%s sets out: realm %d step %d, tempered %d, soldiers of rank %d, %d treasures, sisters %s" % [leader, mine.realm, run.stage_of(leader) + 1, mine.temper, run.training, run.treasures.size(), run.roster.keys().filter(func(id: String) -> bool: return id != leader).map(func(id: String) -> String: return "%s %d.%d" % [id, run.realm_of(id), run.stage_of(id) + 1])])
		var vows: PackedStringArray = LaunchArgs.value("vows").split(",", false)
		if not LaunchArgs.value("held").is_empty() or not vows.is_empty():
			run.captured.append(land)
			run.treasures = Catalog.treasure_ids()
			run.returns[land] = LaunchArgs.value("held", "cache")
		var sim := BattleSim.new(run.battle_setup(land, leader, Array(vows)))
		if LaunchArgs.has("open"):
			sim.solids = sim.obstacles.duplicate()
		var bot := Bot.new(first + played)
		bot.bows = LaunchArgs.has("bow")
		bot.clears = LaunchArgs.has("clear")
		bot.far_first = LaunchArgs.has("far")
		bot.care = float(LaunchArgs.value("care", "0.6"))
		while sim.outcome.is_empty() and sim.clock < 400.0:
			bot.act(sim)
			sim.tick()
			if sim.ticks % 30 == 0:
				awake = maxi(awake, sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1 and one.state != 4 and sim.camps[one.camp].awake).size())
			for event: Dictionary in sim.take_events():
				if event.kind == "bloom":
					blooms += 1
		for source: String in sim.wounds:
			var from: String = {"foot": "foot", "shield": "foot", "drummer": "foot", "archer": "arrows", "ground": "ground", "jar": "ground", "brazier": "ground"}.get(source, "officers")
			hurt[from] += sim.wounds[source] / sim.hero.max_hp
		if sim.outcome != "won":
			fell.append(sim.camps_left())
		juniors += sim.novices.size()
		for fate: String in sim.result().hurt.values():
			fates[fate] = int(fates.get(fate, 0)) + 1
		played += 1
		wins += 1 if sim.outcome == "won" else 0
		left.append(roundi(100.0 * maxf(sim.hero.hp, 0.0) / sim.hero.max_hp))
		seconds.append(roundi(sim.clock))
		if sim.front.has("passed"):
			passed.append(int(sim.front.passed))
		sim.release()
	print("%s %s%s: won %d of %d, health left %s, seconds %s" % [land, leader, " open" if LaunchArgs.has("open") else "", wins, played, left, seconds])
	print("  she loses: foot %.2f, arrows %.2f, officers %.2f, fire underfoot %.2f of her health; fell with %s strongholds left" % [hurt.foot / played, hurt.arrows / played, hurt.officers / played, hurt.ground / played, fell])
	if not passed.is_empty():
		print("  %s: got by her line %s" % [land, passed])
	if LaunchArgs.has("juniors"):
		print("  %s: %d juniors set out, hurt %s" % [land, juniors, fates])
	print("  + %s blooms %d, at most %d awake" % [land, blooms, awake])
	quit()


## Those found before this land, with the leader while she has room and then with
## the sisters who go along. None of them was ever hurt on the way here.
func _bring_juniors(run: RefCounted, land: String, leader: String) -> void:
	for entry: Dictionary in Catalog.territories():
		if entry.id == land:
			return
		Juniors.serve(run, run.juniors.keys())
		for one: Dictionary in Juniors.waiting(run, entry.id):
			for with: String in [leader] + Party.of(run, leader):
				if Juniors.has_room(run, with):
					Juniors.join(run, one.id, with)
					break
