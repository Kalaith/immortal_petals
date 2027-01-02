extends "res://addons/hatchery/testing/capture_runner.gd"
## The roles of the juniors: each as she stands at the sect, the page that gives
## them their mentors, the map table, and a shield and a bow in the field.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_roles.gd -TimeoutSeconds 55
const Companies_ = preload("res://tools/checks/checks_companies.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Companies_.sect(["hong", "su"])
	run.first_time("intro")
	run.battles = 9
	for id: String in ["ping", "zhen"]:
		run.Juniors.join(run, id, "lian")
	run.Juniors.join(run, "xiaoyu", "hong")
	main.run = run
	main.show_sect()
	await seconds(0.8)
	var sect: Node = main.screens.current
	sect.use_place("yard")
	await seconds(0.4)
	sect.panel.to_juniors.emit()
	await seconds(0.5)
	await shot("roles_page")
	sect.use_place("map")
	sect.panel.land = "mist_vale"
	sect.panel._tell()
	await seconds(0.4)
	await shot("roles_map")
	main.start_battle("mist_vale", "lian")
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	await seconds(0.5)
	var bot := Bot.new(3)
	for role: String in ["guard", "bow"]:
		var she: RefCounted = sim.novices.filter(func(one: Trooper) -> bool: return one.role == role)[0]
		while sim.clock < 90.0 and not (she.state == Trooper.WINDUP and she.time > (0.25 if role == "guard" else 0.8) and she.pos.distance_to(sim.hero.pos) < 6.0):
			bot.act(sim)
			sim.hero.hp = sim.hero.max_hp
			she.hp = she.full
			sim.tick()
			for event: Dictionary in sim.take_events():
				if event.kind != "captured":
					screen._react(event)
			if sim.ticks % 6 == 0:
				await process_frame
		screen.hud.hush()
		await process_frame
		await shot("roles_" + role)
