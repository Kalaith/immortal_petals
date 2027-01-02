extends SceneTree
## How often the bot, a middling player, wins one land over many seeds. Use it
## after touching the numbers in balance.json, officers.json or the camps.
## Stops after 45 s with what it has; run one per land side by side.
## Run: godot --headless --path . --script res://tools/battle_spread.gd
##      -- --land=crimson_gate --leader=su [--care=0.6] [--realm=1] [--open] (no buildings in the way)
##      [--vows=alone,archers] [--held=cache|prisoners|<captain>] (a land gone back to)
##      [--qi=200] what she has gathered, which sets the stage of her realm
##      [--training=3] the rank our soldiers have been trained to, [--forms=still_water,ember_charge] the forms they know
## [--bow] bows to every captain. [--clear] in a pursuit, takes every shelter first. [--far] takes the furthest strongholds first. [--first=1] [--count=14] the seeds to play, to share them between several runs
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Checks = preload("res://tools/checks/checks_battle.gd")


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
	## Share of her health each kind of enemy takes in a battle, on average.
	var hurt: Dictionary = {"foot": 0.0, "arrows": 0.0, "officers": 0.0, "ground": 0.0}
	## Strongholds still to take when she fell.
	var fell: Array[int] = []
	while played < count and Time.get_ticks_msec() < 45000:
		var run: RefCounted = Checks.sect_for(land, first + played)
		if leader not in run.roster:
			# One who joins late comes as far along as the others.
			run.join(leader)
			var other: Dictionary = run.roster.lian
			run.roster[leader].merge({"realm": other.realm, "temper": other.temper, "dao": LaunchArgs.value("dao", Catalog.disciple(leader).daos[0].id) if int(other.realm) > 0 else ""}, true)
		if not LaunchArgs.value("realm").is_empty():
			run.roster[leader].realm = LaunchArgs.int_value("realm")
			run.roster[leader].dao = Catalog.disciple(leader).daos[0].id
		run.roster[leader].qi = LaunchArgs.int_value("qi")
		run.training = LaunchArgs.int_value("training")
		run.forms = Array(LaunchArgs.value("forms").split(",", false))
		var vows: PackedStringArray = LaunchArgs.value("vows").split(",", false)
		if LaunchArgs.has("held") or not vows.is_empty():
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
		played += 1
		wins += 1 if sim.outcome == "won" else 0
		left.append(roundi(100.0 * maxf(sim.hero.hp, 0.0) / sim.hero.max_hp))
		seconds.append(roundi(sim.clock))
		sim.release()
	print("%s %s%s: won %d of %d, health left %s, seconds %s" % [land, leader, " open" if LaunchArgs.has("open") else "", wins, played, left, seconds])
	print("  she loses: foot %.2f, arrows %.2f, officers %.2f, fire underfoot %.2f of her health; fell with %s strongholds left" % [hurt.foot / played, hurt.arrows / played, hurt.officers / played, hurt.ground / played, fell])
	print("  + %s blooms %d, at most %d awake" % [land, blooms, awake])
	quit()
