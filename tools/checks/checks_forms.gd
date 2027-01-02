extends "res://addons/hatchery/testing/check_module.gd"
## The forms our soldiers are taught: who can teach them, when, and that each
## does on the field only what it says.
const Run = preload("res://scripts/rules/run.gd")
const Training = preload("res://scripts/rules/training.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Shots = preload("res://scripts/rules/battle/shots.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")


func check_forms_are_taught():
	var run: RefCounted = Run.new_game(1)
	for id: String in ["hong", "su"]:
		run.join(id)
	run.captured = ["willow_ford", "mist_vale", "crimson_gate", "nine_bend", "lantern_market", "salt_flats", "snow_crane", "ember_quarry", "drowned_library"]
	run.stones = 5000
	var pair: Array = ["lian", "hong"]
	Training.trade(run, pair, "still_water")
	_check("not before the third rank", run.forms.is_empty() and Training.owed(run) == 0 and not Training.teach(run, pair, "still_water"))
	run.training = 2
	_check("only by her own teacher", Training.teachable(run, ["hong", "su"]) == ["ember_charge", "rising_wind"])
	Training.trade(run, pair, "still_water")
	_check("learned with the lesson", run.training == 3 and run.forms == ["still_water"] and Training.owed(run) == 0)
	_check("one for each three ranks", not Training.teach(run, pair, "ember_charge"))
	run.training = 5
	_check("never twice", Training.teachable(run, pair) == ["ember_charge"])
	Training.trade(run, ["hong", "su"], "rising_wind")
	run.training = 8
	Training.trade(run, ["lian", "su"], "still_water")
	_check("a pair with nothing to teach still gives the rank", run.training == 9 and run.forms == ["still_water", "rising_wind"] and Training.owed(run) == 1)
	var stones: int = run.stones
	_check("and the form can be had later for nothing", Training.teach(run, pair, "ember_charge") and run.stones == stones and run.training == 9)
	_check("it is saved", Run.from_snapshot(run.snapshot()).forms == ["still_water", "rising_wind", "ember_charge"] and Run.problems(run.snapshot()).is_empty(), str(Run.problems(run.snapshot())))
	_check("and set out with", run.battle_setup("willow_ford", "lian").forms == run.forms)
	return verdict()


func check_forms_still_water():
	var plain: BattleSim = _battle([])
	var sim: BattleSim = _battle(["still_water"])
	var ours: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	var bearers: Array = ours.filter(func(one: Trooper) -> bool: return one.bearer)
	_check("one in four carries a shield", ours.size() == 16 and bearers.size() == 4, "%d of %d" % [bearers.size(), ours.size()])
	_check("nobody does who was not taught", not plain.troops.any(func(one: Trooper) -> bool: return one.bearer) and not sim.troops.any(func(one: Trooper) -> bool: return one.bearer and one.team != Fighter.OURS))
	_check("nothing else about the field changes", plain.troops.size() == sim.troops.size() and range(plain.troops.size()).all(func(i: int) -> bool: return plain.troops[i].pos == sim.troops[i].pos and plain.troops[i].hp == sim.troops[i].hp) and plain.rng.state == sim.rng.state)
	Crowd.muster_allies(sim, 8, sim.hero.pos)
	_check("nor fewer among those who join later", sim.troops.filter(func(one: Trooper) -> bool: return one.bearer).size() == 6)
	_check("half from in front", is_equal_approx(_harm(sim, bearers[0], -1.0), 5.0), str(_harm(sim, bearers[0], -1.0)))
	_check("all of it from behind", is_equal_approx(_harm(sim, bearers[0], 1.0), 10.0))
	bearers[0].state = Trooper.TUMBLE
	_check("and while thrown about", is_equal_approx(_harm(sim, bearers[0], -1.0), 10.0))
	var bare: Trooper = ours.filter(func(one: Trooper) -> bool: return not one.bearer)[0]
	_check("the rest are as they were", is_equal_approx(_harm(sim, bare, -1.0), 10.0))
	_check("they strike no harder", is_equal_approx(_blow(sim, bearers[0], 9.0), _blow(plain, plain.troops[-1], 9.0)))
	plain.release()
	sim.release()
	return verdict()


func check_forms_ember_charge():
	var plain: BattleSim = _battle([])
	var sim: BattleSim = _battle(["ember_charge"])
	var one: Trooper = _ours(sim)
	var usual: float = _blow(plain, _ours(plain), 9.0)
	_check("nobody carries a shield for it", not sim.troops.any(func(other: Trooper) -> bool: return other.bearer))
	var foe: Trooper = _foe(sim, one)
	one.run_up = 9.0
	Crowd._land(sim, one, sim.rules.troop.foot)
	_check("twice as hard after a run", is_equal_approx(1000.0 - foe.hp, usual * 2.0), str(1000.0 - foe.hp))
	_check("and thrown back", foe.state == Trooper.TUMBLE and foe.velocity.length() > 5.0)
	foe.hp = 1000.0
	foe.state = Trooper.WALK
	Crowd._land(sim, one, sim.rules.troop.foot)
	_check("the next blow is a plain one", is_equal_approx(1000.0 - foe.hp, usual) and foe.state != Trooper.TUMBLE)
	foe.hp = 1000.0
	one.run_up = 9.0
	Crowd._land(sim, one, sim.rules.troop.foot)
	_check("once for each enemy sought", is_equal_approx(1000.0 - foe.hp, usual))
	_check("without a run, nothing", is_equal_approx(_blow(sim, one, 1.0), usual))
	one.helper = true
	_check("those who came to help never learned it", is_equal_approx(_blow(sim, one, 9.0), float(sim.rules.ally_damage)))
	# The run itself, as the crowd moves them.
	var runner: Trooper = _ours(sim)
	runner.helper = false
	runner.pos = sim.hero.pos
	runner.prev = runner.pos
	runner.run_up = 0.0
	var far: Trooper = _foe(sim, runner)
	far.pos = runner.pos + Vector2(0, -7)
	far.prev = far.pos
	var charges: int = 0
	sim.troops.assign([runner, far])
	far.chill = 99.0
	sim.take_events()
	for tick in 400:
		Crowd.tick(sim)
		charges += sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "charge").size()
	_check("one who runs up charges, and only once", charges == 1 and far.hp < 1000.0, "%d charges, %s left, ran %s" % [charges, far.hp, runner.run_up])
	plain.release()
	sim.release()
	return verdict()


func check_forms_rising_wind():
	var plain: BattleSim = _battle([])
	var sim: BattleSim = _battle(["rising_wind", "still_water"])
	var ours: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	var bows: Array = ours.filter(func(one: Trooper) -> bool: return one.kind == Trooper.ARCHER)
	_check("one in five has a bow, and one in four a shield", ours.size() == 16 and bows.size() == 3 and ours.filter(func(one: Trooper) -> bool: return one.bearer).size() == 4, str(bows.size()))
	_check("nobody has both", not bows.any(func(one: Trooper) -> bool: return one.bearer))
	_check("as healthy as the rest", bows.all(func(one: Trooper) -> bool: return one.hp == plain.troops[-1].hp))
	_check("nobody does who was not taught", not plain.troops.any(func(one: Trooper) -> bool: return one.team == Fighter.OURS and one.kind == Trooper.ARCHER))
	var one: Trooper = bows[0]
	var foe: Trooper = _foe(sim, one)
	sim.troops.assign([one, foe])
	sim.hero.pos = one.pos + Vector2(30, 0)
	foe.pos = one.pos + Vector2(0, -8)
	sim.level = 4.0
	sim.camps[0].awake = true
	Crowd._land(sim, one, sim.rules.troop.archer)
	var arrow: Dictionary = sim.shots[0]
	_check("its arrow follows the training and not the land", is_equal_approx(float(arrow.damage), float(sim.rules.company.damage) * 2.0), str(arrow.damage))
	# A villager, one of ours and the disciple herself stand in its way.
	var villager: Trooper = _bystander(sim, one.pos + Vector2(0, -3), Fighter.THEIRS)
	villager.kind = Trooper.VILLAGER
	var friend: Trooper = _bystander(sim, one.pos + Vector2(0, -4), Fighter.OURS)
	sim.hero.pos = one.pos + Vector2(0, -5)
	var health: float = sim.hero.hp
	arrow.dir = Vector2(0, -1)
	_fly(sim)
	_check("it passes over those it is not meant for", villager.hp == 500.0 and friend.hp == 500.0 and sim.hero.hp == health)
	_check("and strikes the enemy behind them", is_equal_approx(1000.0 - foe.hp, float(arrow.damage)) and sim.shots.is_empty(), str(foe.hp))
	# A camp that sleeps hears nothing and feels nothing.
	sim.troops.assign([one, foe])
	sim.camps[0].awake = false
	foe.hp = 1000.0
	one.target = foe
	Crowd._land(sim, one, sim.rules.troop.archer)
	sim.shots[0].dir = Vector2(0, -1)
	_fly(sim)
	_check("nobody asleep is hit or woken", foe.hp == 1000.0 and not sim.camps[0].awake)
	one.target = null
	one.rest = 0.0
	var stood: Vector2 = one.pos
	sim.hero.pos = one.pos + Vector2(40, 0)
	for tick in 120:
		sim.ticks += 1
		Crowd.tick(sim)
	_check("nor shot at", one.target == null and sim.shots.is_empty())
	# Awake, an archer shoots from where they stand and fells them in the end.
	sim.camps[0].awake = true
	foe.hp = 30.0
	foe.chill = 999.0
	one.pos = stood
	sim.hero.pos = one.pos + Vector2(6, 2)
	foe.pos = one.pos + Vector2(0, -7)
	for tick in 1800:
		sim.ticks += 1
		Crowd.tick(sim)
		Shots.tick(sim)
	_check("one who is awake is shot from afar", foe.state == Trooper.DEAD or not sim.troops.has(foe), "%s left" % foe.hp)
	_check("and counted", sim.kos == 1, str(sim.kos))
	plain.release()
	sim.release()
	return verdict()


func check_forms_following_thunder():
	var sim: BattleSim = _battle(["following_thunder"])
	var one: Trooper = _ours(sim)
	var plain: float = float(sim.rules.company.damage)
	sim.take_events()
	_check("nothing more from one unmarked", is_equal_approx(_blow(sim, one, 9.0), plain) and sim.take_events().is_empty())
	for mark: String in ["chill", "burn", "swept"]:
		var foe: Trooper = _foe(sim, one)
		foe.set(mark, 1.2)
		Crowd._land(sim, one, sim.rules.troop.foot)
		_check("half as much again on one marked by " + mark, is_equal_approx(1000.0 - foe.hp, plain * 1.5), str(1000.0 - foe.hp))
		_check("the mark stays and nothing breaks out", foe.get(mark) == 1.2 and sim.reacting.is_empty())
		_check("a spark tells of it", sim.take_events().map(func(event: Dictionary) -> String: return event.kind) == ["followed"])
		sim.troops.erase(foe)
	var target: Trooper = _foe(sim, one)
	target.chill = 1.0
	target.chill = 0.0
	_check("nothing once the mark is gone", Crowd.follow(sim, one, target, 10.0) == 10.0)
	one.follows = target.get_instance_id()
	_check("unless the blow was begun before", is_equal_approx(Crowd.follow(sim, one, target, 10.0), 15.0))
	one.follows = 0
	target.chill = 1.0
	# Two stand before them, the marked one further off.
	var nearer: Trooper = _bystander(sim, one.pos + Vector2(0, 3), Fighter.THEIRS)
	target.pos = one.pos + Vector2(0, 5)
	_check("they go for the marked one first", Crowd._choose(sim, one, [nearer, target]) == target)
	target.chill = 0.0
	_check("and otherwise for the nearest", Crowd._choose(sim, one, [nearer, target]) == nearer)
	target.chill = 1.0
	_check("arrows follow as well", is_equal_approx(Crowd.follow(sim, one, target, 10.0), 15.0))
	_check("the enemy learned nothing", Crowd.follow(sim, target, target, 10.0) == 10.0)
	one.helper = true
	_check("nor did those who came to help", Crowd.follow(sim, one, target, 10.0) == 10.0)
	sim.release()
	var untaught: BattleSim = _battle([])
	target = _foe(untaught, _ours(untaught))
	target.chill = 1.0
	_check("nor anyone untaught", Crowd.follow(untaught, _ours(untaught), target, 10.0) == 10.0)
	untaught.release()
	return verdict()


func _bystander(sim: BattleSim, at: Vector2, team: int) -> Trooper:
	var one: Trooper = Crowd._enlist(sim, team, at, false)
	one.camp = 0 if team == Fighter.THEIRS else -1
	one.pos = at
	one.hp = 500.0
	return one


## Lets every arrow in the air come down, with the crowd standing still.
func _fly(sim: BattleSim) -> void:
	sim.grid = {}
	for one: Trooper in sim.troops:
		if Crowd._asleep(sim, one):
			continue
		var cell := Vector2i(floori(one.pos.x / Crowd.CELL), floori(one.pos.y / Crowd.CELL))
		sim.grid.get_or_add(cell, []).append(one)
	for tick in 120:
		Shots.tick(sim)


func _battle(forms: Array) -> BattleSim:
	var run: RefCounted = Run.new_game(3)
	run.training = 6
	run.forms = forms
	return BattleSim.new(run.battle_setup("willow_ford", "lian"))


func _ours(sim: BattleSim) -> Trooper:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)[0]


## An enemy within a spear's length of `one`, who is after them.
func _foe(sim: BattleSim, one: Trooper) -> Trooper:
	var foe: Trooper = Crowd._enlist(sim, Fighter.THEIRS, one.pos, false)
	foe.camp = 0
	foe.hp = 1000.0
	foe.pos = one.pos + Vector2(1, 0)
	one.target = foe
	return foe


## What `one` takes off a new enemy after running `run` metres.
func _blow(sim: BattleSim, one: Trooper, run: float) -> float:
	var foe: Trooper = _foe(sim, one)
	one.run_up = run
	Crowd._land(sim, one, sim.rules.troop.foot)
	sim.troops.erase(foe)
	return 1000.0 - foe.hp


## What a blow of ten takes off `one`; `way` is -1 from in front, 1 from behind.
func _harm(sim: BattleSim, one: Trooper, way: float) -> float:
	var state: int = one.state
	one.hp = 1000.0
	Crowd.wound(sim, one, 10.0, one.dir * way, 0.0, null)
	one.state = state
	return 1000.0 - one.hp


## In the first land no blow of a plain string fells a soldier by itself; one
## who lives gets up again, and those who fall together do not fall alike.
func check_falling():
	var sim: BattleSim = _battle([])
	var hero: Fighter = sim.hero
	var standing: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.THEIRS and one.kind == Trooper.FOOT)
	var strongest: float = 0.0
	for heavy: Dictionary in preload("res://scripts/core/catalog.gd").disciple("lian").heavies:
		for hit: Dictionary in heavy.hits:
			strongest = maxf(strongest, float(hit.dmg) * 20.0)
	_check("a soldier of the first land outlives her hardest plain blow", strongest > 0.0 and standing[0].hp > strongest, "%s of %s" % [strongest, standing[0].hp])
	sim.troops.assign(standing.slice(0, 12))
	var ends: Dictionary = {}
	for one: Trooper in sim.troops:
		one.pos = hero.pos
		one.prev = one.pos
		one.dir = Vector2(0, 1)
	var risen: Trooper = sim.troops[0]
	Crowd.wound(sim, risen, 1.0, Vector2(0, -5), 4.0, hero)
	for one: Trooper in sim.troops.slice(1):
		Crowd.wound(sim, one, 999.0, Vector2(0, -5), 4.0, hero)
	var flat: bool = false
	for tick in 75:
		sim.ticks += 1
		Crowd.tick(sim)
		flat = flat or (risen.state == Trooper.TUMBLE and is_equal_approx(risen.lean, PI * 0.5))
	_check("one who lives is laid flat and gets up", flat and risen.state != Trooper.TUMBLE and risen.lean == 0.0, str([flat, risen.state, risen.lean]))
	var fallen: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.state == Trooper.DEAD)
	for one: Trooper in fallen:
		ends[Vector2i((one.pos * 5.0).round())] = true
	_check("the rest all lie flat", fallen.size() == 11 and fallen.all(func(one: Trooper) -> bool: return is_equal_approx(fmod(one.lean, TAU), PI * 0.5)))
	_check("in places of their own", ends.size() >= 8, "%d places" % ends.size())
	sim.release()
	return verdict()
