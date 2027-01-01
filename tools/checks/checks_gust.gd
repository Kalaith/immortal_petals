extends "res://addons/hatchery/testing/check_module.gd"
## Cloud Stair: wind that is announced, carries both sides, drops theirs and
## only sets her back, and that a pillar, a wall or a dodge answers.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
## On the first bridge, out of any pillar's lee for a wind to the east.
const SPOT := Vector2(0, 84)


func _battle() -> RefCounted:
	var sim: RefCounted = BattleSim.new(Sects.sect_for("cloud_stair", 5).battle_setup("cloud_stair", "lian"))
	sim.hero.max_hp = 1000.0
	sim.hero.hp = 1000.0
	sim.hero.pos = SPOT
	for one: Trooper in sim.troops:
		one.pos = Vector2(62, -48)
	return sim


## On to the moment it blows, to the east.
func _blow(sim: RefCounted) -> void:
	sim.air.way = Vector2.RIGHT
	sim.air.clock = float(sim.rules.gusts.every) + float(sim.rules.gusts.lift)


func check_gust():
	var sim: RefCounted = _battle()
	var rule: Dictionary = sim.rules.gusts
	_check("every bridge has pillars, and they stand on it", sim.air.pillars.size() > 20 and sim.air.pillars.all(func(at: Vector2) -> bool: return sim.ground.inside(at) > 2.0), str(sim.air.pillars.size()))
	sim.air.clock = float(rule.every) - 0.01
	sim.take_events()
	Gust.tick(sim)
	_check("it is announced", sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "gust_coming"))
	var steps: int = 0
	while not Gust.blowing(sim) and steps < 600:
		Gust.tick(sim)
		steps += 1
	_check("two seconds before", absf(steps * sim.STEP - 2.0) < 0.1 and sim.hero.pos.distance_to(SPOT) < 0.1, str(steps * sim.STEP))
	_blow(sim)
	var arrow: Dictionary = {"arrow": true, "pos": SPOT, "team": Fighter.THEIRS}
	sim.shots.append(arrow)
	for step in 30:
		Gust.tick(sim)
	_check("it carries her, and arrows", sim.hero.pos.x > 1.0 and arrow.pos.x > 2.0, str([sim.hero.pos, arrow.pos]))
	sim.shots.clear()
	sim.hero.pos = SPOT + Vector2(4.5, 0)
	_blow(sim)
	for step in int(float(rule.blow) * 60.0) + 5:
		Gust.tick(sim)
	_check("over the edge she is hurt and set back", sim.hero.hp < 1000.0 and sim.hero.hp > 800.0 and sim.hero.pos.distance_to(Vector2(0, 96)) < 1.0, str([sim.hero.hp, sim.hero.pos]))
	sim.hero.hp = 1000.0
	sim.hero.pos = SPOT
	sim.hero.enter("dodge")
	_blow(sim)
	for step in 20:
		Gust.tick(sim)
	_check("a dodge goes through it", sim.hero.pos == SPOT)
	sim.hero.enter("free")
	sim.hero.pos = sim.air.pillars[4] + Vector2(2, 0)
	var held: Vector2 = sim.hero.pos
	_blow(sim)
	for step in 90:
		Gust.tick(sim)
	_check("behind a pillar there is none", sim.hero.pos == held)
	sim.hero.pos = sim.camps[0].pos
	_check("nor inside a camp, but at the top step", not Gust.open_to(sim, sim.camps[0].pos) and Gust.open_to(sim, sim.commander.home))
	sim.release()
	return verdict()


func check_gust_takes_soldiers():
	var sim: RefCounted = _battle()
	var theirs: Trooper = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.THEIRS)[0]
	var ours: Trooper = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)[0]
	sim.camps[theirs.camp].awake = true
	for one: Trooper in [theirs, ours]:
		one.pos = SPOT + Vector2(3.5, 0)
	_blow(sim)
	for step in 90:
		Gust.tick(sim)
	_check("theirs go over the edge", theirs.state == Trooper.DEAD)
	_check("ours are roped together", ours.state != Trooper.DEAD and ours.pos.x > 4.0)
	sim.air.clock = 0.0
	sim.hero.pos = sim.commander.pos + Vector2(0, 6)
	Gust.answer(sim, sim.commander, {"gust": true})
	_check("his bell calls it, from him to her", sim.air.clock > 0.0 and sim.air.way.is_equal_approx(Vector2(0, 1)) and not Gust.blowing(sim))
	sim.duel = {"captain": sim.camps[0].captain}
	var clock: float = sim.air.clock
	Gust.tick(sim)
	_check("it holds its breath for a duel", sim.air.clock == clock and Gust.lifted(sim) == 0.0)
	sim.duel = {}
	sim.release()
	return verdict()
