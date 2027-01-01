extends "res://addons/hatchery/testing/capture_runner.gd"
## Each battlefield as the bot fights across it, seen through the real screen:
## the opening, the thick of it, a technique and the last duel.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_battle.gd -GameArgs '--land=willow_ford'
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	var land: String = LaunchArgs.value("land", "willow_ford")
	var leader: String = {"willow_ford": "lian", "mist_vale": "su", "crimson_gate": "hong", "nine_bend": "su", "salt_flats": "hong", "snow_crane": "lian", "drowned_library": "su", "ember_quarry": "hong", "lotus_marsh": "yulan", "mountain_foot": "lian", "moonlit_tombs": "yulan", "cloud_stair": "su"}.get(land, "lian")
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for(land, 21)
	main.start_battle(land, leader)
	await frames(20)
	var screen: Node = main.screens.current
	await shot("battle_%s_start" % land)
	var bot := Bot.new(3)
	screen.autopilot = bot
	var stop_at: Array = [6.0, 20.0]
	for index in stop_at.size():
		while screen.sim.clock < stop_at[index] and screen.sim.outcome.is_empty():
			screen.skip(0.5)
			await frames(1)
		screen.view.yaw = atan2(-screen.sim.hero.dir.x, -screen.sim.hero.dir.y) + 0.2
		await seconds(1.0)
		# No frame rate here: the engine's counter still holds the run forward (see capture_frames.gd).
		print("%s: %d soldiers, %d k triangles" % [land, screen.sim.troops.size(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		await shot("battle_%s_%d" % [land, index + 1])
	screen.sim.hero.spirit = 100.0
	screen.sim.press("secret" if screen.sim.can_cast("secret") else "art")
	screen.autopilot = null
	screen.sim.steer(Vector2.ZERO)
	await seconds(0.75)
	await shot("battle_%s_technique" % land)
	await seconds(0.6)
	await shot("battle_%s_technique_end" % land)
