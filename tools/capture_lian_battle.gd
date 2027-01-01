extends "res://addons/hatchery/testing/capture_runner.gd"
## Pad input on a seeded Foundation save, with spirit restored for each cast.
const Sects = preload("res://tools/checks/checks_battle.gd")
const Bot = preload("res://tools/battle_bot.gd")

func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("crimson_gate",21)
	var ally := "--ally" in OS.get_cmdline_user_args()
	main.start_battle("crimson_gate","hong" if ally else "lian")
	await frames(10)
	var screen: Node = main.screens.current
	if ally:
		await allied(screen)
		return
	var hero: RefCounted = screen.sim.hero
	var figure: Node3D = screen.view.figure_of(hero)
	for expected: String in ["slash_r","slash_l","thrust","spin","overhead","lunge","slash_r","rise","dodge","snow","lotus"]:
		if expected in ["snow","lotus"]:
			hero.spirit = 100
		var button: JoyButton = JOY_BUTTON_X
		match expected:
			"overhead","rise","lunge": button = JOY_BUTTON_Y
			"thrust":
				if hero.combo==0:
					button = JOY_BUTTON_Y
			"dodge": button = JOY_BUTTON_A
			"snow": button = JOY_BUTTON_RIGHT_SHOULDER
			"lotus": button = JOY_BUTTON_LEFT_SHOULDER
		await press_pad(button)
		var began: float = screen.sim.clock
		var target: String = "DODGE" if expected=="dodge" else expected
		while figure.actor.action!=target and screen.sim.clock-began<0.65:
			await process_frame
		print(expected," => ",figure.actor.action," at ",screen.sim.clock)
		if figure.actor.action!=target:
			failed = true
			return
		if expected=="dodge":
			await seconds(.12)
			await shot("lian_field_dodge")
			await seconds(.6)
		else:
			if expected in ["snow","lotus"]:
				await seconds(.5)
				await shot("lian_field_"+expected)
			while hero.state=="attack" and hero.time<float(hero.move.chain):
				await process_frame
	screen.autopilot = Bot.new(3)
	while screen.sim.clock<13 and screen.sim.outcome.is_empty():
		screen.skip(.25)
		await frames(1)
	screen.view.yaw = atan2(-hero.dir.x,-hero.dir.y)+0.35
	await seconds(1)
	await shot("lian_field_crowd")
	print(screen.sim.troops.size()," soldiers")


func allied(screen: Node) -> void:
	screen.autopilot = Bot.new(3)
	for fighter: RefCounted in screen.sim.fighters:
		if fighter.disciple != "lian":
			continue
		var body: Node3D = screen.view.figure_of(fighter)
		var seen := {}
		while screen.sim.clock<14 and screen.sim.outcome.is_empty():
			screen.skip(.1)
			await frames(1)
			seen[body.actor.action] = true
		print("Allied Lian ",seen)
		if seen.size()<2 or fighter.is_hero:
			failed = true
		await shot("lian_ally")
		return
	push_error("No Lian in Hong party")
	failed = true
