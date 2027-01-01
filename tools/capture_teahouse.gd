extends "res://addons/hatchery/testing/capture_runner.gd"
## The tea house: from the road, inside, its attendant, a chair, and a round of
## Big or Small. Run: .\tools\Capture.ps1 -Tour res://tools/capture_teahouse.gd
const Run = preload("res://scripts/rules/run.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.stones = 200
	main.run = run
	main.show_sect()
	var sect: Node = main.screens.current
	var view: Node = sect.view
	view.master_at = Vector2(0, 36.5)
	view.yaw = -PI * 0.5 + 0.35
	await seconds(1.0)
	await shot("tea_road")
	view.master_at = Vector2(4.0, 32.5)
	view.master_dir = Vector2(1, 0)
	view.yaw = -PI * 0.5
	await seconds(1.0)
	await shot("tea_front")
	view.master_at = view.tea_spot(Vector2(0.4, 1.6))
	await seconds(1.2)
	await shot("tea_inside")
	view.master_at = view.tea_spot(Vector2(0, -0.8))
	await press_action("interact", 1, 2)
	await seconds(1.0)
	await shot("tea_attendant")
	while not sect._speaker.is_empty():
		await press_action("interact", 1, 2)
	view.sit_down(0)
	view.yaw = PI
	view.pitch = -0.25
	await seconds(1.2)
	await shot("tea_seated")
	view.stand_up()
	view.master_at = view.PLACES.dice[2]
	sect.use_place("dice")
	await seconds(0.3)
	await shot("tea_dice_ready")
	sect.panel._roll("big")
	await seconds(0.6)
	await shot("tea_dice_shaking")
	await seconds(1.8)
	await shot("tea_dice_rolled")
	while not sect.panel._rolled.won:
		sect.panel._roll("small")
		await seconds(2.0)
	await shot("tea_dice_won")
