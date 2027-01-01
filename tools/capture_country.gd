extends "res://addons/hatchery/testing/capture_runner.gd"
## The light-footed run, and being carried from the field.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_country.gd [-GameArgs '--leader=hong']
const Sects = preload("res://tools/checks/checks_battle.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Checks = preload("res://tools/checks/checks_posts.gd")
const LaunchArgs = preload("res://addons/hatchery/settings/launch_args.gd")


func tour() -> void:
	Grounds.stand_in()
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Sects.sect_for("willow_ford", 21)
	var leader: String = LaunchArgs.value("leader", "lian")
	if leader not in main.run.roster:
		main.run.join(leader)
	main.start_battle("willow_ford", leader)
	await frames(10)
	var screen: Node = main.screens.current
	var sim: RefCounted = screen.sim
	sim.troops.clear()
	sim.hero.pos = Vector2(-50, 8)
	screen.view.yaw = 0.9
	screen.set_physics_process(false)
	for step in 128:
		sim.steer(Vector2(-0.1, -1))
		sim.tick()
		if step > 85:
			await process_frame
	await shot("light_foot_%s" % leader)
	screen.set_physics_process(true)
	Checks._fell(sim, 1)
	if sim.camps[1].captain != null:
		sim.camps[1].captain.enter("down")
	await seconds(0.3)
	sim.hurt_hero(9999.0, Vector2.UP, 1.0, "foot")
	await seconds(0.75)
	await shot("carried")
	await seconds(1.5)
	await shot("risen")
