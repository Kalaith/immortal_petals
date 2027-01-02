extends "res://addons/hatchery/testing/check_module.gd"
## A bow before the duel: who answers it, that nobody else joins in, what it
## wins, and the two ways to break it.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")


## A battle with her five paces before the captain of camp `index`, all awake.
func _facing(land: String, index: int, leader: String = "lian") -> RefCounted:
	var sim := BattleSim.new(Sects.sect_for(land, 3).battle_setup(land, leader))
	var captain: RefCounted = sim.camps[index].captain
	sim.camps[index].awake = true
	captain.awake = true
	sim.hero.pos = captain.pos + Vector2(0, 5)
	sim.hero.dir = Vector2(0, -1)
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 90000.0
	_ticks(sim, 1)
	return sim


func _ticks(sim: RefCounted, count: int) -> void:
	for step in count:
		sim.tick()


func _heard(sim: RefCounted, kind: String) -> bool:
	return sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == kind)


func check_challenge():
	for land: Dictionary in Catalog.territories():
		for index in land.strongholds.size():
			var hold: Dictionary = land.strongholds[index]
			# A climb's duels begin by themselves: check_ladder.
			if not hold.has("captain") or land.get("job", "") == "ladder":
				continue
			var sim: RefCounted = _facing(land.id, index)
			var captain: RefCounted = sim.camps[index].captain
			var who: String = captain.name
			var power: float = captain.power
			# Only those who could come to the ring: the rest take time and do nothing.
			sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.camp == index and one.pos.distance_to(captain.pos) < 30.0)
			_check("%s would answer" % who, Challenge.offer(sim) == captain)
			_check("%s has words for it" % who, Text.has("say_%s_bow_%s" % [land.id, captain.id]))
			_ticks(sim, 20)
			sim.hero.enter("free")
			captain.enter("free")
			sim.hero.pos = captain.pos + Vector2(0, 5)
			sim.hero.dir = Vector2(0, -1)
			_check("%s bows" % who, Challenge.bow(sim))
			_check("%s fights harder" % who, captain.power > power)
			_check("nobody can be called", Calls.ready(sim) == null and Calls.change_block(sim) != "")
			captain.rest = 999.0
			_ticks(sim, 200)
			var health: float = sim.hero.hp
			sim.take_events()
			_ticks(sim, 420)
			_check("%s: nobody else strikes her, and nothing heals her" % who, is_equal_approx(sim.hero.hp, health), str([sim.hero.hp, health]))
			var within: int = sim.troops.filter(func(one: Trooper) -> bool: return one.state != Trooper.DEAD and one.pos.distance_to(sim.duel.middle) < float(sim.duel.radius) - 0.3).size()
			var about: int = sim.troops.filter(func(one: Trooper) -> bool: return one.pos.distance_to(sim.duel.middle) < float(sim.duel.radius) + 6.0).size()
			_check("%s: the ring holds" % who, within == 0 and about > 30, str([within, about]))
			var fallen: int = sim.kos
			sim._wound_officer(captain, 999999.0)
			_ticks(sim, 2)
			if hold.get("holds", "") == "bell":
				# The guards keep to it. The bell knows nothing of bows.
				_check("%s: the guards lay down theirs, the bell hangs" % who, not sim.camps[index].taken and not sim.troops.any(func(one: Trooper) -> bool: return one.camp == index and one.kind != Trooper.VILLAGER and one.state != Trooper.DEAD))
				sim.bells[0].broken = true
				_ticks(sim, 2)
			_check("%s: the camp lays down its arms" % who, sim.camps[index].taken and sim.honour == 1 and sim.duel.is_empty())
			_check("%s: nobody is counted as defeated for it" % who, sim.kos == fallen and sim.result().honour == 1)
			_check("%s: own strength given back" % who, is_equal_approx(captain.power, power) or captain.friend)
			if captain.disciple == "hong":
				_check("Hong yields as ever", captain.state == "yielded" and sim.recruit == "hong")
			sim.release()
	var last: RefCounted = _facing("willow_ford", 0)
	last.camps[0].captain.hp *= 0.5
	_check("one already half beaten does not", Challenge.offer(last) == null)
	last.hero.pos = last.commander.pos + Vector2(0, 4)
	last.commander.awake = true
	last.commander.shielded = false
	_check("nor does a commander", Challenge.offer(last) == null)
	last.release()
	return verdict()


func check_challenge_broken():
	for way: String in ["struck", "left"]:
		var sim: RefCounted = _facing("crimson_gate", 0)
		var captain: RefCounted = sim.camps[0].captain
		var hero: RefCounted = sim.hero
		# He must outlast the blow below: if it fells him the duel is won, not broken.
		captain.max_hp = 99999.0
		captain.hp = 99999.0
		Challenge.bow(sim)
		_ticks(sim, 240)
		captain.enter("stunned")
		sim.take_events()
		var middle: Vector2 = sim.duel.middle
		var wide: float = sim.duel.radius
		# With the captain near, a blow that also passes over the edge harms nobody.
		hero.enter("free")
		hero.pos = middle + Vector2(0, wide - 0.5)
		captain.pos = middle + Vector2(0, wide - 3.0)
		hero.dir = Vector2(0, -1)
		var fallen: int = sim.kos
		sim._strike(hero, {"shape": "circle", "radius": 5.0, "ahead": 0.0, "dmg": 50.0, "push": 3.0}, 1.0)
		_check("%s: a blow over the edge breaks nothing" % way, not sim.duel.is_empty() and sim.kos == fallen)
		# Thrown against the edge, she is stopped there.
		hero.enter("hurt")
		hero.push = Vector2(0, 30)
		_ticks(sim, 12)
		_check("%s: nor does being thrown" % way, not sim.duel.is_empty() and hero.pos.distance_to(middle) <= wide + float(sim.rules.duel.margin))
		captain.pos = middle - Vector2(0, wide - 1.0)
		captain.enter("stunned")
		hero.push = Vector2.ZERO
		hero.enter("free")
		if way == "struck":
			hero.dir = Vector2(0, 1)
			sim._strike(hero, {"shape": "circle", "radius": 4.0, "ahead": 1.0, "dmg": 1.0, "push": 0.0}, 1.0)
		else:
			sim.steer(Vector2(0, 1))
			_ticks(sim, 60)
			sim.steer(Vector2.ZERO)
		_check("%s: the duel is broken" % way, sim.duel.is_empty() and _heard(sim, "duel_broken"))
		_check("%s: they close in" % way, sim.troops.filter(func(one: Trooper) -> bool: return one.target == hero and one.driven > 0.0).size() > 20)
		captain.enter("free")
		hero.enter("free")
		hero.pos = captain.pos + Vector2(0, 4)
		hero.dir = Vector2(0, -1)
		_check("%s: no second bow" % way, Challenge.offer(sim) == null and not Challenge.bow(sim))
		_check("%s: the battle goes on" % way, sim.outcome.is_empty() and sim.honour == 0 and not sim.camps[0].taken)
		sim.release()
	return verdict()
