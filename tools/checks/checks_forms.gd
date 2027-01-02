extends "res://addons/hatchery/testing/check_module.gd"
## The forms our soldiers are taught: who can teach them, when, and that each
## does on the field only what it says.
const Run = preload("res://scripts/rules/run.gd")
const Training = preload("res://scripts/rules/training.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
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
	_check("only by her own teacher", Training.teachable(run, ["hong", "su"]) == ["ember_charge"])
	Training.trade(run, pair, "still_water")
	_check("learned with the lesson", run.training == 3 and run.forms == ["still_water"] and Training.owed(run) == 0)
	_check("one for each three ranks", not Training.teach(run, pair, "ember_charge"))
	run.training = 5
	_check("never twice", Training.teachable(run, pair) == ["ember_charge"])
	Training.trade(run, ["lian", "su"], "still_water")
	_check("a pair with nothing to teach still gives the rank", run.training == 6 and run.forms == ["still_water"] and Training.owed(run) == 1)
	var stones: int = run.stones
	_check("and the form can be had later for nothing", Training.teach(run, pair, "ember_charge") and run.stones == stones and run.training == 6)
	_check("it is saved", Run.from_snapshot(run.snapshot()).forms == ["still_water", "ember_charge"] and Run.problems(run.snapshot()).is_empty(), str(Run.problems(run.snapshot())))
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
