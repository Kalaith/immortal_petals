extends "res://addons/hatchery/testing/capture_runner.gd"
## Two who are close cast together: what the map table says of it, and each of
## the moves as its elements meet. [--pair=su+yulan] for one of them alone.
## Run: .\\tools\\Capture.ps1 -Tour res://tools/capture_pairs.gd -GameArgs '--pair=su+yulan' -TimeoutSeconds 55
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")
const Growth = preload("res://tools/growth.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const MapPanel = preload("res://scripts/presentation/sect/map_panel.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var pair: String = LaunchArgs.value("pair", "hong+lian")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "mei_meet"]:
		run.first_time(id)
	for known in Bonds.pairs(run):
		run.bonds[known] = Bonds.written(known)
	main.run = run
	var two: Array = Bonds.of(pair)
	if pair == "hong+lian":
		main.show_sect()
		await seconds(0.3)
		main.screens.current.open(MapPanel.new(main))
		await seconds(0.5)
		await shot("pairs_map")
	main.start_battle("crimson_gate", two[0])
	var screen: Node = main.screens.current
	screen.set_physics_process(false)
	var sim: RefCounted = screen.sim
	var at: Vector2 = sim.camps[0].pos + Vector2(0, 3)
	sim.hero.pos = at
	sim.hero.prev = at
	sim.hero.dir = Vector2(0, -1)
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	for one: RefCounted in Calls.sisters(sim):
		one.pos = at + Vector2(3 if one.disciple == two[1] else 30, 2)
		one.prev = one.pos
		one.call_rest = 0.0 if one.disciple == two[1] else 20.0
	screen.view._focus = Vector3(at.x, 1.5, at.y)
	screen.view.pitch = -0.4
	await _play(screen, 90)
	Calls.call_sister(sim)
	for step in 100:
		await _play(screen, 1)
		if Calls.sisters(sim).any(func(one: RefCounted) -> bool: return one.move_kind == "art" and one.state == "attack" and one.next_hit >= one.move.hits.size()):
			break
	await _play(screen, 5)
	await shot("pairs_%s" % pair.replace("+", "_"))


func _play(screen: Node, ticks: int) -> void:
	for step in ticks:
		screen.sim.tick()
		for event: Dictionary in screen.sim.take_events():
			screen._react(event)
		await frames(1)
