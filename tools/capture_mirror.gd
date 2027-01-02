extends "res://addons/hatchery/testing/capture_runner.gd"
## Mirror Lake: its place on the map, the way out over the water, a sister's
## reflection, and her own in the last court, fought, yielding and gone.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_mirror.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")
const Bot = preload("res://tools/battle_bot.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("cloud_stair", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "after_moonlit_tombs"]:
		run.first_time(id)
	main.run = run
	main.show_sect()
	await seconds(0.5)
	main.screens.current.use_place("map")
	await seconds(0.3)
	main.screens.current.panel._map.button_for("mirror_lake").pressed.emit()
	await seconds(0.4)
	await shot("mirror_map")
	main.start_battle("mirror_lake", "lian")
	await seconds(2.2)
	await shot("mirror_start")
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	sim.hero.pos = sim.camps[0].pos + Vector2(0, 6)
	await seconds(1.6)
	await shot("mirror_sister")
	screen.autopilot = Bot.new(2)
	screen.skip(4.0)
	await seconds(0.7)
	await shot("mirror_duel")
	screen.autopilot = null
	for index in sim.camps.size() - 1:
		sim.hero.pos = sim.camps[index].pos + Vector2(0, 5)
		await seconds(0.3)
		sim._wound_officer(sim.camps[index].captain, 99999.0)
		await seconds(0.3)
	await seconds(1.5)
	sim.hero.hp = sim.hero.max_hp * 0.5
	await seconds(0.2)
	await shot("mirror_rest")
	sim.hero.pos = sim.commander.pos + Vector2(0, 7)
	await seconds(1.8)
	await shot("mirror_self")
	screen.autopilot = Bot.new(2)
	screen.skip(3.0)
	await seconds(0.8)
	await shot("mirror_self_duel")
	sim._wound_officer(sim.commander, 99999.0)
	await seconds(1.4)
	await shot("mirror_won")
