extends SceneTree
## How often the bot stands through the tribulation, and how long it takes.
## Run: godot --path . --headless --audio-driver Dummy --script res://tools/trial_spread.gd
## The sect holds every land; [--grown] as far along as those would have brought it.
##      -- [--leader=hong] [--first=1] [--count=3] [--care=0.6]
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const Checks = preload("res://tools/checks/checks_battle.gd")
const Growth = preload("res://tools/growth.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Bot = preload("res://tools/battle_bot.gd")


func _init() -> void:
	var leader: String = LaunchArgs.value("leader", "lian")
	var first: int = int(LaunchArgs.value("first", "1"))
	for index in int(LaunchArgs.value("count", "3")):
		var run: RefCounted = Checks.sect_for("crimson_gate", first + index)
		load("res://tools/checks/checks_chapters.gd").hold_all(run)
		run.treasures = Catalog.treasure_ids()
		if not run.roster.has(leader):
			run.join(leader)
		run.roster[leader].realm = Catalog.highest_realm()
		if LaunchArgs.has("grown"):
			run = Growth.whole_sect(leader, first + index)
			print("%s: realm %d step %d, tempered %d" % [leader, run.realm_of(leader), run.stage_of(leader) + 1, run.roster[leader].temper])
		var sim := BattleSim.new(run.battle_setup(Catalog.trial().id, leader))
		var bot := Bot.new(first + index)
		bot.care = float(LaunchArgs.value("care", "0.6"))
		var hurt: Dictionary = {}
		var spent: Dictionary = {}
		while sim.outcome.is_empty() and sim.clock < 300.0:
			bot.act(sim)
			var kind: String = str(sim.trial.kind)
			sim.tick()
			spent[kind] = float(spent.get(kind, 0.0)) + sim.STEP
			for event: Dictionary in sim.take_events():
				if event.kind == "hurt":
					hurt[kind] = float(hurt.get(kind, 0.0)) + event.amount / sim.hero.max_hp
		var words: PackedStringArray = []
		for kind: String in spent:
			words.append("%s %ds -%.2f" % [kind if not kind.is_empty() else "pause", spent[kind], hurt.get(kind, 0.0)])
		print("%s seed %d: %s in %d s, health %d%%, step %d | %s" % [leader, first + index, sim.outcome, sim.clock, 100.0 * sim.hero.hp / sim.hero.max_hp, sim.trial.step, ", ".join(words)])
		sim.release()
	quit()
