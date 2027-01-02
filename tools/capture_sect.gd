extends "res://addons/hatchery/testing/capture_runner.gd"
## The sanctuary later in the campaign: every page, a breakthrough from start
## to finish, the news after a battle and the ending.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_sect.gd
const Run = preload("res://scripts/rules/run.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	main.run = run
	var won: Dictionary = {"territory": "willow_ford", "leader": "lian", "won": true, "kos": 142, "officers": 3, "treasures": ["willow_pendant"], "recruit": "hong", "seconds": 263.0, "best_streak": 61}
	main.battle_over(won)
	await seconds(0.8)
	var sect: Node = main.screens.current
	await shot("sect_gains")
	sect.panel.close()
	await seconds(0.9)
	await shot("sect_hong_joins")
	while not sect._speaker.is_empty():
		await press_action("interact", 1, 2)
	sect.use_place("alchemy")
	await seconds(0.3)
	await shot("sect_alchemy_ruin")
	run.build("alchemy")
	run.build("forge")
	run.brew_pill()
	sect.shut()
	sect.view.raise("alchemy", true)
	sect.view.raise("forge", true)
	sect.use_place("forge")
	await seconds(0.3)
	await shot("sect_forge")
	sect.use_place("meditation")
	await seconds(0.3)
	await shot("sect_cultivation")
	# One who has a stage before her.
	sect.panel.who = "hong"
	sect.panel.refresh()
	await seconds(0.3)
	await shot("sect_cultivation_stage")
	sect.panel.breaking.emit("lian", "falling_snow")
	await seconds(3.2)
	await shot("sect_breakthrough_gathering")
	await seconds(2.3)
	await shot("sect_breakthrough")
	await seconds(3.2)
	while not sect._speaker.is_empty():
		await press_action("interact", 1, 2)
	won.merge({"territory": "mist_vale", "recruit": "su", "treasures": ["heron_scroll"]}, true)
	main.battle_over(won)
	run.build("lodge")
	run.heal("su")
	run.roster.su.realm = 1
	run.roster.su.dao = "eye_of_the_storm"
	run.roster.hong.realm = 1
	run.roster.hong.dao = "wildfire"
	run.roster.lian.realm = 2
	won.merge({"territory": "crimson_gate", "recruit": "", "treasures": ["phoenix_seal"]}, true)
	main.battle_over(won)
	await seconds(0.6)
	sect = main.screens.current
	sect.panel.close()
	await seconds(1.2)
	await shot("sect_ending_talk")
	while not sect._speaker.is_empty():
		await press_action("interact", 1, 2)
	await seconds(0.5)
	await shot("sect_ending")
	sect.panel.close()
	sect.view.pitch = -0.42
	await seconds(4.0)
	await shot("sect_full")
