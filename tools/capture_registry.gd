extends "res://addons/hatchery/testing/capture_runner.gd"
## White Jade Registry: its place on the map, the way in, a court, the
## Registrar, and the sect after it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_registry.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")
const Bot = preload("res://tools/battle_bot.gd")

const HALL: String = "white_jade_registry"


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before(HALL, "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three"]:
		run.first_time(id)
	for land: String in run.captured:
		run.first_time("after_" + land)
	main.run = run
	main.show_sect()
	await seconds(0.5)
	main.screens.current.use_place("map")
	await seconds(0.3)
	main.screens.current.panel._map.button_for(HALL).pressed.emit()
	await seconds(0.4)
	await shot("registry_map")
	main.start_battle(HALL, "lian")
	await seconds(2.2)
	await shot("registry_start")
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	for one: RefCounted in sim.troops.filter(func(it: RefCounted) -> bool: return it.team == 0 and it.band < 0).slice(0, 20):
		one.state = one.DEAD
	sim.Camps.take(sim, 0)
	sim.hero.pos = sim.Camps.Layout.way_in(sim, sim.camps[0]) + Vector2(-3, 7)
	await seconds(1.0)
	await shot("registry_friends_come")
	await seconds(2.6)
	await shot("registry_friends")
	var usher: RefCounted = sim.camps[1].captain
	sim.hero.pos = usher.pos + Vector2(0, 5)
	sim.hero.dir = Vector2(0, -1)
	await seconds(0.3)
	sim.Challenge.bow(sim)
	usher.rest = 99.0
	await seconds(2.4)
	await shot("registry_bow")
	sim._wound_officer(usher, 99999.0)
	await seconds(1.6)
	await shot("registry_bow_won")
	screen.autopilot = Bot.new(2)
	screen.skip(2.0)
	await seconds(0.8)
	await shot("registry_court")
	screen.autopilot = null
	sim.hero.hp = sim.hero.max_hp
	sim.hero.pos = sim.camps[2].pos + Vector2(3, 9)
	sim.hero.dir = Vector2(-0.3, -1).normalized()
	await seconds(1.6)
	await shot("registry_bell")
	sim.hero.hp = sim.hero.max_hp
	sim._events.append({"kind": "bell_broken", "pos": sim.bells[0].pos, "camp": 2})
	sim.bells[0].broken = true
	await seconds(1.2)
	await shot("registry_bell_broken")
	var court: Dictionary = sim.camps[3]
	sim.hero.hp = sim.hero.max_hp
	sim.hero.pos = court.pos + Vector2(1, 3)
	await seconds(0.4)
	court.hold = 0
	await seconds(2.6)
	await shot("registry_relief")
	await seconds(4.5)
	await shot("registry_relief_near")
	for index in 4:
		if not sim.camps[index].taken:
			sim.Camps.take(sim, index)
	sim.hero.hp = sim.hero.max_hp
	sim.hero.pos = sim.commander.pos + Vector2(0, 8)
	await seconds(2.2)
	await shot("registry_wuyou")
	screen.autopilot = Bot.new(2)
	screen.skip(3.0)
	await seconds(0.8)
	await shot("registry_duel")
	screen.autopilot = null
	sim.hero.hp = sim.hero.max_hp
	var wuyou: RefCounted = sim.commander
	wuyou.hp = wuyou.max_hp * 0.45
	wuyou.enter("free")
	wuyou.pos = wuyou.home
	sim.hero.pos = wuyou.home + Vector2(0, 9)
	await seconds(1.0)
	await shot("registry_second")
	for step in 200:
		if sim.Waves.Strokes.coming(wuyou).size() == 3 and wuyou.time > 1.2:
			break
		await seconds(0.02)
	await shot("registry_brush")
	await seconds(1.0)
	await shot("registry_strokes")
	sim.hero.hp = sim.hero.max_hp
	wuyou.enter("free")
	wuyou.rest = 0.0
	wuyou.hp = wuyou.max_hp * 0.24
	await seconds(1.2)
	var her: RefCounted = wuyou.struck
	sim.hero.dir = sim.hero.pos.direction_to(her.pos)
	screen.view.yaw = atan2(-sim.hero.dir.x, -sim.hero.dir.y)
	await seconds(0.5)
	await shot("registry_struck")
	sim.hero.pos = her.pos + Vector2(0, 2)
	await seconds(0.5)
	await shot("registry_restored")
	sim.hero.hp = sim.hero.max_hp
	sim._wound_officer(sim.commander, 99999.0)
	await seconds(1.4)
	await shot("registry_won")
	var won: Dictionary = Growth.victory(run.Catalog.territory(HALL), "lian")
	var gains: Dictionary = main.run.finish_battle(won)
	gains.merge(won)
	main.show_sect()
	await seconds(0.5)
	main.screens.current.open(load("res://scripts/presentation/sect/gains_panel.gd").new(main, gains))
	await seconds(0.5)
	await shot("registry_gains")
	main.show_sect()
	await seconds(0.5)
	main.screens.current.play_scene("ending_four")
	await seconds(1.2)
	await shot("registry_ending")
