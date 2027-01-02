extends "res://addons/hatchery/testing/check_module.gd"
## She runs in curves, and can steer through a blow and a dodge.
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Gaits = preload("res://scripts/presentation/world/gaits.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const MainScene = preload("res://scenes/main.tscn")


func _alone() -> RefCounted:
	var sim: RefCounted = Grounds.battle()
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	sim.hero.pos = Vector2(0, 80)
	return sim


func _run(sim: RefCounted, ticks: int, way: Vector2) -> void:
	for step in ticks:
		sim.steer(way)
		sim.tick()


func check_running_curves():
	var sim: RefCounted = _alone()
	_run(sim, 20, Vector2.UP)
	_check("soon at full pace", absf(sim.hero.velocity.length() - sim.hero.speed) < 0.1, str(sim.hero.velocity))
	_run(sim, 5, Vector2.RIGHT)
	var way: Vector2 = sim.hero.velocity.normalized()
	_check("she sweeps through the turn", way.x > 0.3 and way.y < -0.3, str(way))
	_check("without losing pace", sim.hero.velocity.length() > sim.hero.speed * 0.95, str(sim.hero.velocity.length()))
	_run(sim, 10, Vector2.RIGHT)
	_check("and is round in a quarter of a second", sim.hero.velocity.normalized().x > 0.99, str(sim.hero.velocity))
	_run(sim, 15, Vector2.LEFT)
	_check("an about-turn is as quick", sim.hero.velocity.normalized().x < -0.99, str(sim.hero.velocity))
	_run(sim, 12, Vector2.ZERO)
	_check("let go, she stops", sim.hero.velocity == Vector2.ZERO, str(sim.hero.velocity))
	sim.release()
	return verdict()


func check_steers_through_blow_and_dodge():
	var ends: Array[Vector2] = []
	for side: Vector2 in [Vector2.ZERO, Vector2.RIGHT]:
		var sim: RefCounted = _alone()
		_run(sim, 20, Vector2.UP)
		sim.press("light")
		_run(sim, 1, Vector2.UP)
		var from: Vector2 = sim.hero.pos
		_run(sim, 10, side)
		ends.append(sim.hero.pos - from)
		sim.release()
	_check("a blow can be steered aside", ends[1].x - ends[0].x > 0.25, str(ends))
	var sim: RefCounted = _alone()
	_run(sim, 5, Vector2.UP)
	sim.press("dodge")
	_run(sim, 1, Vector2.UP)
	_run(sim, 15, Vector2.RIGHT)
	_check("a dodge bends", sim.hero.state == "dodge" and sim.hero.dir.x > 0.5 and sim.hero.dir.y < -0.2, str(sim.hero.dir))
	sim.release()
	return verdict()


func check_camera_comes_round():
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var main: Control = MainScene.instantiate()
	root.add_child(main)
	main.new_game()
	main.start_battle("willow_ford", "lian")
	var screen: Control = main.screens.current
	var before: float = screen.view.yaw
	Input.action_press("move_right")
	for step in 60:
		screen._steer(1.0 / 60.0)
	_check("running right, the camera turns right", screen.view.yaw < before - 0.4, str(screen.view.yaw - before))
	screen._unlooked = 0.0
	screen._swing = 0.0
	before = screen.view.yaw
	for step in 30:
		screen._steer(1.0 / 60.0)
	_check("but not just after the player turned it", screen.view.yaw == before, str(screen.view.yaw - before))
	Input.action_release("move_right")
	main.queue_free()
	return verdict()


## A planted foot stays where it was put, on a knee that gives, and the other knee folds.
func check_strides():
	for gait: String in Gaits.LENGTH:
		var slip: float = 0.0
		var give: float = 0.0
		var fold: float = 0.0
		var spots: Array[float] = []
		for step in 64:
			var share: float = step / 64.0
			var turn: Vector3 = Gaits.leg(gait, "r", share + 0.25)
			fold = maxf(fold, turn.y)
			if share > {"walk": 0.58, "run": 0.24, "light": 0.18}[gait]:
				continue
			give = maxf(give, turn.y)
			turn *= PI / 180.0
			var ball: float = Gaits.HALF_LEG * (sin(turn.x) + sin(turn.x - turn.y)) + 0.1 * cos(turn.z) - Gaits.ANKLE * sin(turn.z)
			spots.append(ball + share * float(Gaits.LENGTH[gait]))
		slip = spots.max() - spots.min()
		_check("%s: the planted foot holds" % gait, slip < 0.08, str(slip))
		_check("%s: the knee gives under her" % gait, give > 30.0, str(give))
		_check("%s: the other folds" % gait, fold > (60.0 if gait == "walk" else 100.0), str(fold))
	return verdict()


## Sisters following a running leader keep running, rather than starting and stopping.
func check_sisters_keep_up():
	var run: RefCounted = Sects.sect_for("willow_ford", 21)
	for id: String in ["hong", "su"]:
		if id not in run.roster:
			run.join(id)
	var sim := BattleSim.new(run.battle_setup("willow_ford", "lian"))
	var stops: int = 0
	var seen: int = 0
	for step in 180:
		sim.troops.clear()
		sim.steer(Vector2.UP)
		sim.tick()
		for one: Fighter in sim.fighters:
			if step > 60 and one.team == Fighter.OURS and not one.is_hero:
				seen += 1
				stops += 1 if one.velocity.length() < 4.0 else 0
	_check("there are sisters", seen > 0)
	_check("they never break stride", stops == 0, "%d of %d" % [stops, seen])
	sim.release()
	return verdict()
