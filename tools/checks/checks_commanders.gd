extends "res://addons/hatchery/testing/check_module.gd"
## The second half of each commander.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Second = preload("res://scripts/rules/battle/second.gd")
const Text = preload("res://scripts/core/text.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


## She stands alone before a commander who has no barrier.
func _before(land: String, leader: String = "lian") -> RefCounted:
	var sim := BattleSim.new(Sects.sect_for(land, 3).battle_setup(land, leader))
	sim.troops.clear()
	sim.commander.shielded = false
	sim.commander.awake = true
	sim.hero.pos = sim.commander.pos + Vector2(0, 4)
	sim.hero.dir = Vector2(0, -1)
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.fighters = sim.fighters.filter(func(one: RefCounted) -> bool: return one == sim.hero or one == sim.commander)
	return sim


func _count(sim: RefCounted, kind: String) -> int:
	return sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == kind).size()


func _ticks(sim: RefCounted, count: int) -> void:
	for step in count:
		sim.tick()


func check_second_half():
	for land: Dictionary in Catalog.territories():
		var info: Dictionary = Catalog.officer(land.commander.officer)
		if info.has("second"):
			_check("%s has a line for it" % info.name, Text.has("say_%s_second_%s" % [land.id, info.id]))
	var sim: RefCounted = _before("willow_ford")
	var duan: RefCounted = sim.commander
	_ticks(sim, 30)
	_check("not before the mark", not duan.turned and _count(sim, "second") == 0)
	# One blow from well above the mark to well below it.
	sim._wound_officer(duan, duan.max_hp * 0.8)
	sim.tick()
	_check("a huge blow past the mark still brings it", duan.turned and duan.state == "turning" and _count(sim, "second") == 1)
	_check("she is pushed back, unhurt", sim.hero.push.length() > 5.0 and sim.hero.hp >= 99998.0)
	var poise: float = duan.poise
	sim.hurt_fighter(duan, sim.hero, {"dmg": 0.1, "push": 0.0}, sim.hero.pos)
	_check("nothing interrupts it", duan.state == "turning" and duan.poise == poise)
	# From here: two blows close together, then a long breath.
	var gaps: Array[float] = []
	var ended: float = -1.0
	var was: String = duan.state
	var picks: Array[String] = []
	for step in 60 * 40:
		sim.hero.pos = duan.pos + Vector2(0, 3.0)
		duan.hp = duan.max_hp * 0.3
		sim.tick()
		if was == "attack" and duan.state == "free":
			ended = sim.clock
		if duan.state == "windup" and was != "windup":
			picks.append(duan.move.pose)
			if ended > 0.0:
				gaps.append(sim.clock - ended)
		was = duan.state
	var plan: Dictionary = duan.info.second
	_check("it happens once", _count(sim, "second") == 0 and duan.turned)
	var short: int = gaps.filter(func(gap: float) -> bool: return gap < float(plan.pause) + 0.1).size()
	var long: int = gaps.filter(func(gap: float) -> bool: return gap > float(plan.breath) - 0.1).size()
	_check("blows come in twos with a long rest between", short + long == gaps.size() and absi(short - long) <= 1 and long > 4, str(gaps.slice(0, 6)))
	var thrice: bool = false
	for index in range(2, picks.size()):
		thrice = thrice or (picks[index] == picks[index - 1] and picks[index] == picks[index - 2])
	_check("never the same three times running", not thrice and picks.size() > 9, str(picks))
	sim.release()
	sim = _before("willow_ford")
	sim._wound_officer(sim.commander, sim.commander.max_hp * 2.0)
	_check("a blow that takes all he has beats him outright", sim.outcome == "won" and not sim.commander.turned)
	sim.release()
	# A captain has no second half.
	sim = BattleSim.new(Sects.sect_for("willow_ford", 3).battle_setup("willow_ford", "lian"))
	var peng: RefCounted = sim.camps[0].captain
	peng.awake = true
	sim._wound_officer(peng, peng.max_hp * 0.7)
	_ticks(sim, 5)
	_check("one without it goes on as before", not peng.turned and peng.state != "turning")
	sim.release()
	return verdict()
