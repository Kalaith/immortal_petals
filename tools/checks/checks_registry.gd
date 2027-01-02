extends "res://addons/hatchery/testing/check_module.gd"
## White Jade Registry: when it opens, its courts in any order, and what its
## fall ends. That it can be won is check_registry_won (checks_battle.gd).
const Growth = preload("res://tools/growth.gd")
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")
const Friends = preload("res://scripts/rules/battle/friends.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Warnings = preload("res://scripts/presentation/battle/warnings.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")

const HALL: String = "white_jade_registry"


func check_registry_opens_and_ends():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	_check("fourteen lands lead to it", run.captured.size() == 14 and run.territory_block(HALL, "lian").is_empty())
	for missing: String in ["mirror_lake", "cloud_stair"]:
		var short: RefCounted = Run.from_snapshot(run.snapshot())
		short.captured.erase(missing)
		_check("shut without " + missing, short.territory_block(HALL, "lian") == "land")
	# A save from when there were thirteen lands goes on from where it was.
	var old: Dictionary = run.snapshot()
	old.captured.erase("mirror_lake")
	var loaded: RefCounted = Run.from_snapshot(old)
	_check("a save of thirteen lands loads and has the lake to go to", loaded != null and loaded.captured.size() == 13 and Chapters.open_lands(loaded).map(func(land: Dictionary) -> String: return land.id) == ["mirror_lake"])
	_check("the Step waits for the Registry", not run.finished() and run.territory_block(Catalog.trial().id) == "land" and not Chapters.done(run, "four"))
	var won: Dictionary = Growth.victory(Catalog.territory(HALL), "lian")
	for time in 2:
		run.finish_battle(won)
	_check("it is held once, however often it is won", run.captured.size() == 15 and run.captured.count(HALL) == 1 and run.treasures.count("blank_page") == 1)
	for id: String in ["ending", "ending_two", "ending_three"]:
		run.first_time(id)
	_check("and it ends the last chapter", run.finished() and Chapters.untold(run).ending == "ending_four")
	_check("the Step is open to the highest realm", run.territory_block(Catalog.trial().id, "lian").is_empty())
	run.roster.su.realm = Catalog.highest_realm() - 1
	_check("and to nobody under it", run.territory_block(Catalog.trial().id, "su") == "realm")
	_check("all of it is kept", Run.from_snapshot(run.snapshot()).captured == run.captured)
	return verdict()


## What a land gives for being won, and not only to a sect that wins it first.
func check_gifts_come_home():
	for land: Dictionary in Catalog.territories():
		if not land.has("gift"):
			continue
		var run: RefCounted = Growth.sect_before(land.id, "lian", 5)
		var climb: bool = land.get("job", "") == "ladder"
		run.treasures.erase(land.gift)
		run.captured.append(land.id)
		var gains: Dictionary = run.finish_battle(Growth.victory(land, "lian"))
		_check("%s: %s" % [land.name, "its gift is the climber's to earn" if climb else "its gift comes home, late or not"], run.treasures.has(land.gift) != climb and gains.treasures.has(land.gift) != climb)
		run.finish_battle(Growth.victory(land, "lian"))
		_check("%s: and only one of it" % land.name, run.treasures.count(land.gift) == int(not climb))
	return verdict()


func check_registry_courts_in_any_order():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	for order: Array in [[0, 1, 2, 3], [3, 2, 1, 0], [2, 0, 3, 1]]:
		var sim := BattleSim.new(run.battle_setup(HALL, "lian"))
		for index in order.size():
			_check("Wuyou waits while a court stands %s" % [order], sim.commander.shielded)
			if sim.camps[order[index]].holds == "bell":
				sim.Camps.Bells.of(sim, order[index]).broken = true
			sim.Camps.take(sim, order[index])
			sim.tick()
		_check("and can be fought when none does %s" % [order], not sim.commander.shielded and sim.outcome.is_empty())
		sim.release()
	return verdict()


## Lands whose people were helped send a band each, under the same limit as the
## rest of ours and at the same training.
func check_registry_reinforcements():
	var full: RefCounted = Growth.sect_before(HALL, "lian", 5)
	var few: RefCounted = Growth.sect_before(HALL, "lian", 5, true)
	var hall: Dictionary = Catalog.territory(HALL)
	# All but the two that are climbed: those give theirs to whoever climbs.
	_check("every land helped sends one", Friends.of(full, hall).size() == 12, str(Friends.of(full, hall).size()))
	few.treasures = ["willow_pendant"]
	_check("one helped, one comes", Friends.of(few, hall).map(func(band: Dictionary) -> String: return band.id) == ["willow_ford"])
	_check("nobody is sent anywhere else", Friends.of(full, Catalog.territory("cloud_stair")).is_empty())
	var treasures: Array = full.treasures.duplicate()
	var told: Array = []
	for time in 2:
		var setup: Dictionary = full.battle_setup(HALL, "lian")
		setup.seed = 11
		var sim := BattleSim.new(setup)
		var limit: int = int(sim.rules.ally_limit)
		var line: Array = []
		for step in 5:
			var ours: Array = sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 0 and one.state != one.DEAD)
			_check("never more than the limit", ours.size() <= limit, str(ours.size()))
			for one: RefCounted in ours:
				if one.band >= 0:
					_check("on open ground", sim.ground.inside(one.pos) > 0.0, str(one.pos))
					line.append([one.band, one.pos])
			if step == 4:
				break
			# Room for the next: of those here, most have fallen.
			for one: RefCounted in ours.slice(0, 24):
				one.state = one.DEAD
			sim.Camps.take(sim, step)
		told.append(line)
		_check("all have come by the last court", sim.friends.all(func(band: Dictionary) -> bool: return band.came), str(sim.friends.filter(func(band: Dictionary) -> bool: return not band.came).size()))
		sim.release()
	_check("the same again from the same seed", told[0] == told[1])
	_check("no treasure is spent or won by it", full.treasures == treasures)
	few.treasures = []
	var bare := BattleSim.new(few.battle_setup(HALL, "lian"))
	_check("with no friends her company still goes", bare.friends.is_empty() and bare.troops.filter(func(one: RefCounted) -> bool: return one.team == 0 and not one.helper).size() == few.company())
	bare.release()
	return verdict()


## The bell court falls to the bell and its teller together, in either order,
## and to nothing else.
func check_registry_bell_court():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	for teller_first: bool in [true, false]:
		var sim := BattleSim.new(run.battle_setup(HALL, "lian"))
		_check("one bell in the hall", sim.bells.size() == 1)
		var bell: Dictionary = sim.bells[0]
		var camp: Dictionary = sim.camps[bell.camp]
		var goal: Callable = func() -> String: return sim.Jobs.goals(sim).filter(func(line: Dictionary) -> bool: return line.camp == camp)[0].key
		camp.awake = true
		sim.hero.pos = bell.pos + Vector2(0, 3)
		sim.hero.spirit = 50.0
		bell.clock = float(sim.rules.bells.beat)
		sim.Camps.Bells.tick(sim)
		_check("a toll draws out spirit", is_equal_approx(sim.hero.spirit, 50.0 * (1.0 - float(sim.rules.bells.drain))), str(sim.hero.spirit))
		sim.hero.pos = bell.pos + Vector2(0, 40)
		bell.clock = float(sim.rules.bells.beat)
		sim.Camps.Bells.tick(sim)
		_check("but not from far off", is_equal_approx(sim.hero.spirit, 50.0 * (1.0 - float(sim.rules.bells.drain))))
		camp.hold = 0
		sim.Camps.tick(sim)
		_check("its guards gone, it stands", not camp.taken and goal.call() == "goal_bell")
		sim.take_events()
		for step in 2:
			if teller_first == (step == 0):
				camp.captain.hp = 0.0
				camp.captain.enter("down")
			else:
				sim.hero.pos = bell.pos + Vector2(0, 2)
				sim.hero.dir = Vector2(0, -1)
				for blow in 2:
					sim.Camps.Bells.sweep(sim, sim.hero, {"shape": "circle", "radius": 3.0, "ahead": 1.0, "dmg": 999.0}, 1.0)
			sim.Camps.tick(sim)
			_check("half of it is not enough" if step == 0 else "both are", camp.taken == (step == 1), str([teller_first, step]))
			if step == 0 and not teller_first:
				_check("then it is the teller's turn", goal.call() == "goal_take")
		_check("it breaks once", sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "bell_broken").size() == 1)
		_check("nobody of its people fights on", not sim.troops.any(func(one: RefCounted) -> bool: return one.kind == one.VILLAGER) and sim.folk.size() == int(camp.villagers))
		_check("the other three still stand", sim.camps_left() == 3 and sim.commander.shielded)
		sim.release()
	return verdict()


## The court whose levy comes back for it: one horn, one company, and nothing
## lost by being somewhere else when it comes.
func check_registry_hold_court():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	for stays: bool in [true, false]:
		var sim := BattleSim.new(run.battle_setup(HALL, "lian"))
		var index: int = sim.camps.find_custom(func(one: Dictionary) -> bool: return one.holds == "relief")
		var camp: Dictionary = sim.camps[index]
		var plan: Dictionary = Catalog.territory(HALL).strongholds[index].relief
		var goal: Callable = func() -> String: return sim.Jobs.goals(sim).filter(func(line: Dictionary) -> bool: return line.camp == camp)[0].key
		var relief: Callable = func() -> Array: return sim.Camps.Relief.standing(sim, index)
		_check("they stand up the road from the start", relief.call().size() == int(plan.troops) and goal.call() == "goal_take")
		sim.hero.max_hp = 999999.0
		sim.hero.hp = 999999.0
		sim.hero.pos = camp.pos + (Vector2(0, 2) if stays else Vector2(6, 34))
		sim.hero.power = 0.0
		for other: RefCounted in sim.fighters:
			other.power = 0.0
		sim.troops = sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1 and (one.camp == index))
		camp.awake = true
		for step in 60:
			sim.tick()
		_check("nobody sets out before the horn", camp.relief.state == "" and relief.call().all(func(one: RefCounted) -> bool: return one.pos.distance_to(camp.relief.pos) < 14.0))
		camp.hold = 0
		sim.take_events()
		sim.tick()
		_check("the garrison beaten, a horn blows", camp.relief.state == "coming" and not camp.taken and goal.call() == "goal_relief")
		_check("the garrison is done", sim.troops.all(func(one: RefCounted) -> bool: return one.relief or one.state == one.DEAD))
		var horns: int = 0
		for step in 60 * 20:
			sim.tick()
			horns += sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "relief_in").size()
		if stays:
			_check("they come to her, and are not let in", camp.relief.state == "coming" and relief.call().filter(func(one: RefCounted) -> bool: return one.pos.distance_to(sim.hero.pos) < 14.0).size() > int(plan.troops) / 2, camp.relief.state)
		else:
			_check("with her gone they sit down in it, once", horns == 1 and camp.relief.state == "in" and goal.call() == "goal_retake", str([horns, camp.relief.state]))
		_check("and nothing is lost by it", sim.outcome.is_empty() and sim.camps.filter(func(one: Dictionary) -> bool: return one.taken).is_empty())
		for one: RefCounted in relief.call():
			sim.hurt_trooper(one, sim.hero, {"dmg": 1.0, "push": 3.0}, sim.hero.pos)
			one.hp = 0.0
			sim.Crowd.wound(sim, one, 99999.0, Vector2(1, 0), 0.0, sim.hero)
		for step in 30:
			sim.tick()
		_check("the company beaten, it is hers for good", camp.taken and relief.call().is_empty() and goal.call() == "goal_taken")
		_check("the other three still stand", sim.camps_left() == 3 and sim.commander.shielded)
		sim.release()
	# Few enough left of them, and nobody comes.
	var sim := BattleSim.new(run.battle_setup(HALL, "lian"))
	var index: int = sim.camps.find_custom(func(one: Dictionary) -> bool: return one.holds == "relief")
	for one: RefCounted in sim.Camps.Relief.standing(sim, index).slice(3):
		one.state = one.DEAD
	sim.camps[index].hold = 0
	sim.camps[index].awake = true
	sim.Camps.tick(sim)
	_check("beaten on the road beforehand, they never come", sim.camps[index].taken)
	sim.release()
	return verdict()


## Every order of the four courts, each in its own way, the usher by a bow in
## half of them and by the sword in the rest.
func check_registry_court_orders():
	var run: RefCounted = Growth.sect_before(HALL, "lian", 5)
	var setup: Dictionary = run.battle_setup(HALL, "lian")
	var orders: Array = []
	for code in 256:
		var order: Array = [code % 4, code / 4 % 4, code / 16 % 4, code / 64]
		if order.all(func(index: int) -> bool: return order.count(index) == 1):
			orders.append(order)
	_check("four courts, twenty-four orders", orders.size() == 24)
	for place in orders.size():
		var order: Array = orders[place]
		var bows: bool = place % 2 == 0
		var sim := BattleSim.new(setup)
		sim.hero.max_hp = 999999.0
		sim.hero.hp = 999999.0
		for index: int in order:
			_check("%s: Wuyou waits" % [order], sim.commander.shielded)
			_fell(sim, index, bows)
			_check("%s: %s falls" % [order, sim.camps[index].name], sim.camps[index].taken)
		_check("%s: and then does not" % [order], not sim.commander.shielded and sim.outcome.is_empty())
		_check("%s: a bow is remembered, and only a bow" % [order], sim.result().bowed == (["registry_usher"] if bows else []) and sim.honour == int(bows), str(sim.result().bowed))
		sim.release()
	# One who lays down arms is worth no more than one who was let be.
	var fair := BattleSim.new(setup)
	_fell(fair, 1, true)
	_check("nobody is counted who laid down arms", fair.kos == 0, str(fair.kos))
	fair.release()
	return verdict()


## Brings one court down by what it asks for, without the fighting between.
func _fell(sim: RefCounted, index: int, bows: bool) -> void:
	var camp: Dictionary = sim.camps[index]
	camp.awake = true
	if camp.holds == "bell":
		sim.Camps.Bells.of(sim, index).broken = true
	if camp.captain != null:
		sim.hero.enter("free")
		camp.captain.awake = true
		sim.hero.pos = camp.captain.pos + Vector2(0, 5)
		sim.hero.dir = Vector2(0, -1)
		if bows and camp.holds == "guard":
			_check("the usher bows", sim.Challenge.bow(sim))
		sim._wound_officer(camp.captain, 999999.0)
		sim.Challenge.tick(sim)
	if not (bows and camp.holds == "guard"):
		camp.hold = 0
	for step in 2:
		sim.Camps.tick(sim)
		if camp.holds == "relief" and not camp.taken:
			camp.hold = 0


## The character Wuyou writes: seen long before it lands, blank in one place
## that is always the same, and its ink washed off like any other.
func check_registrar_ink():
	for stays: bool in [true, false]:
		var sim := BattleSim.new(Growth.sect_before(HALL, "lian", 5).battle_setup(HALL, "lian"))
		for index in 4:
			sim.camps[index].taken = true
		var wuyou: RefCounted = sim.commander
		sim.troops.clear()
		sim.fighters = [sim.hero, wuyou] as Array[BattleSim.Fighter]
		sim.camps[wuyou.camp].awake = true
		wuyou.awake = true
		wuyou.shielded = false
		wuyou.turned = true
		wuyou.special_in = 0.0
		wuyou.rest = 0.0
		sim.hero.max_hp = 99999.0
		sim.hero.hp = 99999.0
		sim.hero.pos = wuyou.home + Vector2(0, 9)
		var at: Vector2 = sim.hero.pos
		for step in 30:
			if wuyou.state == "windup":
				break
			sim.tick()
		_check("he lifts the brush", Strokes.coming(wuyou).size() == 3 and wuyou.spot.distance_to(at) < 0.5)
		_check("all three strokes are marked before any lands", Warnings.marks(wuyou).size() == 3 and float(wuyou.move.windup) >= 1.2)
		var blank: Vector2 = wuyou.spot + Vector2(0, 4.2)
		_check("where she stood is not safe", Strokes.threatens(sim, at))
		_check("between the legs is, and she can walk there", not Strokes.threatens(sim, blank) and blank.distance_to(at) / sim.hero.speed < float(wuyou.move.windup))
		if not stays:
			sim.hero.pos = blank
			sim.hero.prev = blank
		var struck: int = 0
		var early: bool = false
		for step in 60 * 4:
			if Strokes.coming(wuyou).is_empty():
				break
			var writing: bool = wuyou.state == "windup"
			var before: float = sim.hero.hp
			if stays:
				sim.hero.pos = at
			sim.hero.push = Vector2.ZERO
			sim.tick()
			if sim.hero.hp < before:
				struck += 1
				early = early or writing
		_check("nothing lands while he writes in the air", not early)
		_check("it strikes one who stays" if stays else "and spares one who steps between", (struck > 0) == stays, str(struck))
		_check("its ink stays, two blots a stroke", sim.patches.size() == 6 and sim.patches.all(func(patch: Dictionary) -> bool: return patch.element == "ink"), str(sim.patches.size()))
		_check("and not in the blank", Patches.under(sim, blank).is_empty())
		Patches.sweep(sim, sim.hero, {"shape": "circle", "radius": 30.0, "ahead": 0.0, "element": true}, 1.0)
		_check("any element washes it off", sim.patches.is_empty())
		sim.release()
	return verdict()


## Alone with the Registrar below a quarter of his health, everyone else gone.
func _at_the_last(with_sisters: bool) -> BattleSim:
	var setup: Dictionary = Growth.sect_before(HALL, "lian", 5).battle_setup(HALL, "lian")
	if not with_sisters:
		setup.sisters = []
	var sim := BattleSim.new(setup)
	for index in 4:
		sim.camps[index].taken = true
	var wuyou: RefCounted = sim.commander
	sim.troops.clear()
	sim.camps[wuyou.camp].awake = true
	wuyou.awake = true
	wuyou.shielded = false
	wuyou.turned = true
	wuyou.rest = 0.0
	wuyou.hp = wuyou.max_hp * 0.24
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.hero.pos = wuyou.home + Vector2(0, 7)
	var place: int = 0
	for one: RefCounted in sim.fighters:
		if one.team == 0 and not one.is_hero:
			place += 1
			one.pos = sim.hero.pos + Vector2(place * 1.5 - 3.0, 2.0)
	_ticks(sim, 2)
	return sim


## He strikes a sister from the register once: she is out of the fight, not out
## of the sect, and comes back when she is reached, when the ink dries, or when
## either side has fallen. Nobody there, he crosses out the ground instead.
func check_registrar_release():
	for how: String in ["reached", "dries", "falls", "won"]:
		var sim := _at_the_last(true)
		var wuyou: RefCounted = sim.commander
		var her: RefCounted = wuyou.struck
		_check("%s: one of hers is struck out" % how, her != null and her.state == "struck" and her.team == 0 and not her.is_hero)
		if her == null:
			sim.release()
			continue
		var others: int = sim.Duelists.Calls.sisters(sim).size()
		_check("%s: she cannot be called, the others can" % how, not sim.Duelists.Calls.sisters(sim).has(her) and others == 2, str(others))
		_check("%s: her place can be walked to" % how, sim.ground.inside(her.pos) > 0.5 and sim.hero.pos.distance_to(her.pos) > 5.0)
		_check("%s: the goals say so" % how, sim.Jobs.goals(sim)[0].key == "goal_struck")
		var at: Vector2 = her.pos
		_ticks(sim, 30)
		_check("%s: she stays where she is" % how, her.state == "struck" and her.pos.distance_to(at) < 0.1)
		match how:
			"reached":
				sim.hero.pos = at + Vector2(1, 0)
				_ticks(sim, 1)
				_check("reached: she can be called at once", her.call_rest <= 0.0)
			"dries":
				wuyou.struck_left = 0.01
				_ticks(sim, 1)
			"falls":
				sim.hero.enter("down")
				_ticks(sim, 1)
			"won":
				sim._wound_officer(wuyou, 99999.0)
				_check("he can be beaten without her", sim.outcome == "won")
		_check("%s: she is herself again" % how, wuyou.struck == null and her.standing() and sim.Duelists.Calls.sisters(sim).has(her))
		if how in ["reached", "dries"]:
			sim.hero.pos = wuyou.home + Vector2(0, 7)
			wuyou.special_in = 0.0
			var again: bool = false
			for step in 60 * 20:
				sim.tick()
				again = again or wuyou.struck != null or not Strokes.coming(wuyou).is_empty()
			_check("%s: once only, and the brush is put down" % how, not again)
		sim.release()
	var sim := _at_the_last(false)
	var wuyou: RefCounted = sim.commander
	_check("alone: nobody is struck out", wuyou.named and wuyou.struck == null)
	_check("alone: the ground is marked instead", Strokes.coming(wuyou).size() == 2 and Strokes.threatens(sim, wuyou.spot))
	_check("alone: a few steps aside is clear", not Strokes.threatens(sim, wuyou.spot + Vector2(4, 0)))
	sim.release()
	return verdict()


func _ticks(sim: BattleSim, count: int) -> void:
	for step in count:
		sim.tick()
