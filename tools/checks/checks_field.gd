extends "res://addons/hatchery/testing/check_module.gd"
## What the field itself does for either side: the strongholds while they are
## held.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Props = preload("res://scripts/rules/battle/props.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")


func _battle(land: String) -> RefCounted:
	return BattleSim.new(Sects.sect_for(land, 3).battle_setup(land, "lian"))


func _ours(sim: RefCounted) -> int:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.team == 0 and one.state != Trooper.DEAD).size()


func check_holdings():
	var met: Dictionary = {}
	for land: Dictionary in Catalog.territories():
		# The courts of a climb hold nothing over the rest: check_ladder.
		for index in land.strongholds.size() if land.get("job", "") != "ladder" else 0:
			var sim: RefCounted = _battle(land.id)
			var camp: Dictionary = sim.camps[index]
			# Nor does a company on the march: check_hold.
			if sim.Hold.marches(sim, index):
				sim.release()
				continue
			var what: String = camp.holds
			met[what] = true
			var shared: bool = sim.camps.filter(func(one: Dictionary) -> bool: return one.holds == what).size() > 1
			_check("%s holds something, with words before and after" % camp.name, Holdings.has(sim, what) and Text.has("holds_%s_%s" % [land.id, camp.id]) and Text.has("lifted_" + what))
			var ours: int = _ours(sim)
			sim.Camps.take(sim, index)
			_check("%s: taking it lifts it" % camp.name, Holdings.has(sim, what) == shared)
			var joined: int = _ours(sim) - ours - int(sim.rules.capture_allies)
			_check("%s: %s" % [camp.name, "captives join" if what == "captives" else "nobody else joins"], joined == (int(sim.rules.holds.captives) if what == "captives" else 0), str(joined))
			sim.release()
	_check("every effect is used somewhere", met.size() == Holdings.EFFECTS.size(), str(met.keys()))
	for effect: String in ["sight", "alarm", "guard", "drive"]:
		var sim: RefCounted = _battle("crimson_gate")
		sim.held = {effect: true}
		_check("%s makes a difference, and none once lifted" % effect, Holdings.factor(sim, effect) > 1.0)
		sim.held = {}
		_check("%s is nothing once lifted" % effect, Holdings.factor(sim, effect) == 1.0)
		sim.release()
	# The jetty's men set out at once, and are its own.
	var sim: RefCounted = _battle("willow_ford")
	var all: int = sim.troops.filter(func(one: Trooper) -> bool: return one.camp == 0).size()
	_check("nobody is added to march", all == int(sim.camps[0].troops), str(all))
	sim.hero.hp = 99999.0
	sim.hero.max_hp = 99999.0
	# Past the Toll House: until its gate opens they wait where they are.
	sim.hero.pos = Vector2(0, 36)
	sim.camps[0].awake = false
	var marchers: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.marching)
	var far: float = marchers[0].pos.distance_to(sim.hero.pos)
	for step in 180:
		sim.tick()
	_check("they come to meet her", marchers.size() == int(sim.rules.holds.march) and marchers[0].pos.distance_to(sim.hero.pos) < far - 5.0)
	_check("the rest of a camp that sleeps stays", sim.troops.filter(func(one: Trooper) -> bool: return one.camp == 1 and one.pos.distance_to(one.home) > 1.0).is_empty())
	sim.release()
	return verdict()


func check_props():
	for land: Dictionary in Catalog.territories():
		var sim: RefCounted = _battle(land.id)
		_check("%s has some" % land.name, sim.props.size() >= 6 or not sim.climb.is_empty())
		for prop: Dictionary in sim.props:
			_check("%s: a %s stands clear, in a camp" % [land.name, prop.kind], sim.keep_clear(prop.pos, 0.6) == prop.pos and (not sim.front.is_empty() or sim.camps.any(func(camp: Dictionary) -> bool: return prop.pos.distance_to(camp.pos) < float(camp.radius))))
		sim.release()
	for who: String in ["her", "an officer"]:
		var sim: RefCounted = _battle("willow_ford")
		var chief: RefCounted = sim.commander
		chief.shielded = false
		chief.awake = true
		chief.rest = 99.0
		var jar: Dictionary = sim.props.filter(func(one: Dictionary) -> bool: return one.kind == "jar")[-1]
		sim.props = [jar] as Array[Dictionary]
		for index in sim.troops.size():
			sim.troops[index].pos = jar.pos + Vector2.from_angle(index) * (2.0 if index < 12 else 40.0)
		sim.hero.pos = jar.pos + Vector2(0, 1.5)
		sim.hero.dir = Vector2(0, -1)
		chief.pos = jar.pos + Vector2(0, -2)
		chief.dir = Vector2(0, 1)
		chief.hp = 5.0
		var health: float = sim.hero.hp
		Props.sweep(sim, sim.hero if who == "her" else chief, {"shape": "circle", "radius": 2.5, "ahead": 0.0}, 1.0)
		sim.tick()
		_check("a blow from %s sets it off" % who, jar.used and sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "prop"))
		_check("%s: it hurts both sides" % who, sim.hero.hp < health and sim.kos > 5, str([sim.hero.hp, sim.kos]))
		_check("%s: no officer falls to it" % who, chief.standing() and chief.hp >= 1.0)
		_check("%s: the ground burns after it" % who, sim.patches.size() == 1)
		Props.sweep(sim, sim.hero, {"shape": "circle", "radius": 9.0, "ahead": 0.0}, 1.0)
		sim.tick()
		_check("%s: only once" % who, sim.take_events().all(func(event: Dictionary) -> bool: return event.kind != "prop"))
		sim.release()
	for how: String in ["wall", "river", "open"]:
		var sim: RefCounted = _battle("willow_ford")
		var one: Trooper = sim.troops[0]
		sim.troops = [one] as Array[Trooper]
		sim.camps[one.camp].awake = true
		one.hp = 500.0
		sim.props.clear()
		var rock: Vector3 = sim.solids[0]
		var start: Dictionary = {"wall": Vector2(rock.x, rock.y + rock.z + 1.2), "river": Vector2(-10.5, 3), "open": Vector2(0, 36)}
		one.pos = start[how]
		sim.hero.pos = Vector2(40, 55)
		# Off the side of the middle ford, into deep water.
		Crowd.wound(sim, one, 1.0, Vector2(-11, 0) if how == "river" else Vector2(0, -11), 3.0, sim.hero)
		for step in 50:
			sim.tick()
		_check("thrown %s" % {"wall": "against a rock is for good", "river": "into the river is for good", "open": "on open ground is not"}[how], (one.state == Trooper.DEAD) == (how != "open"))
		sim.release()
	return verdict()
