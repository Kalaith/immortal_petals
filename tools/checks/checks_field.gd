extends "res://addons/hatchery/testing/check_module.gd"
## What the field itself does for either side: the strongholds while they are
## held.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")


func _battle(land: String) -> RefCounted:
	return BattleSim.new(Sects.sect_for(land, 3).battle_setup(land, "lian"))


func _ours(sim: RefCounted) -> int:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.team == 0 and one.state != Trooper.DEAD).size()


func check_holdings():
	var met: Dictionary = {}
	for land: Dictionary in Catalog.territories():
		for index in land.strongholds.size():
			var sim: RefCounted = _battle(land.id)
			var camp: Dictionary = sim.camps[index]
			var what: String = camp.holds
			met[what] = true
			var shared: bool = sim.camps.filter(func(one: Dictionary) -> bool: return one.holds == what).size() > 1
			_check("%s holds something, with words before and after" % camp.name, Holdings.has(sim, what) and Text.has("holds_%s_%s" % [land.id, camp.id]) and Text.has("lifted_" + what))
			var ours: int = _ours(sim)
			sim._take_camp(index)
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
	sim.camps[0].pos = Vector2(-20, -50)
	sim.camps[0].awake = false
	var marchers: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.marching)
	var far: float = marchers[0].pos.distance_to(sim.hero.pos)
	for step in 180:
		sim.tick()
	_check("they come to meet her", marchers.size() == int(sim.rules.holds.march) and marchers[0].pos.distance_to(sim.hero.pos) < far - 5.0)
	_check("the rest of a camp that sleeps stays", sim.troops.filter(func(one: Trooper) -> bool: return one.camp == 1 and one.pos.distance_to(one.home) > 1.0).is_empty())
	sim.release()
	return verdict()
