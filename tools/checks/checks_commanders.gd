extends "res://addons/hatchery/testing/check_module.gd"
## The second half of each commander.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Waves = preload("res://scripts/rules/battle/waves.gd")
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
		# The lake's are made as she sets out: check_mirror_roster.
		if land.has("mirror"):
			continue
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


## One ring of the bell passing her `far` from it; `way` is how she meets it.
## Returns [health lost, spirit won].
func _ringed(far: float, way: String) -> Array:
	var sim: RefCounted = _before("mist_vale")
	var mo: RefCounted = sim.commander
	mo.rest = 999.0
	var hit: Dictionary = mo.info.second.special.hits[0]
	Waves.ring(sim, mo, hit)
	var wave: Dictionary = sim.waves[0]
	var angle: float = float(wave.gaps[0]) + (0.0 if way == "gap" else PI * 0.5)
	sim.solids.clear()
	sim._solid_squares.clear()
	sim.half = Vector2(200, 200)
	# Only the ring is asked about, not the thicket round the bell.
	sim.ground = null
	sim.hero.pos = mo.pos + Vector2.from_angle(angle) * far
	for step in int(float(hit.range) / float(hit.speed) * 60.0) + 30:
		mo.rest = 999.0
		if way == "dodge" and not sim.waves.is_empty() and sim.hero.state == "free" and sim.hero.pos.distance_to(wave.middle) - float(wave.radius) < 1.2 and not wave.struck:
			sim.steer(sim.hero.pos.direction_to(wave.middle))
			sim.press("dodge")
		sim.tick()
		sim.steer(Vector2.ZERO)
	var out: Array = [99999.0 - sim.hero.hp, sim.hero.spirit, sim.take_events().filter(func(event: Dictionary) -> bool: return event.kind == "hurt").size()]
	sim.release()
	return out


func check_wave():
	for far: float in [1.5, 6.0, 14.0, 24.0]:
		var stood: Array = _ringed(far, "stand")
		_check("%.0f m off it strikes her once" % far, stood[2] == 1, str(stood))
		_check("%.0f m off a gap is safe" % far, _ringed(far, "gap")[2] == 0)
		var dodged: Array = _ringed(far, "dodge")
		_check("%.0f m off it can be dodged through, for spirit" % far, dodged[2] == 0 and dodged[1] > 0.0, str(dodged))
	_check("beyond its reach it is gone", _ringed(30.0, "stand")[2] == 0)
	# His own soldiers stand in it unhurt; he goes home to ring, and a broken
	# guard stops the ringing.
	var sim := BattleSim.new(Sects.sect_for("mist_vale", 3).battle_setup("mist_vale", "lian"))
	var mo: RefCounted = sim.commander
	mo.shielded = false
	mo.awake = true
	mo.pos = mo.home + Vector2(0, 7)
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.hero.pos = mo.home + Vector2(0, 11)
	sim.camps[sim.camps.size() - 1].awake = true
	sim.troops = sim.troops.filter(func(one: RefCounted) -> bool: return one.team == 1)
	var health: float = sim.troops.reduce(func(sum: float, one: RefCounted) -> float: return sum + one.hp, 0.0)
	mo.hp = mo.max_hp * 0.4
	for step in 600:
		sim.tick()
		if not sim.waves.is_empty():
			break
	_check("he rings it from his own place", not sim.waves.is_empty() and mo.pos.distance_to(mo.home) < 1.6)
	for step in 30:
		sim.tick()
	_check("his own side is untouched", is_equal_approx(health, sim.troops.reduce(func(sum: float, one: RefCounted) -> float: return sum + one.hp, 0.0)))
	mo.poise = 1.0
	sim.hurt_fighter(mo, sim.hero, {"dmg": 1.0, "push": 0.0}, sim.hero.pos)
	sim.take_events()
	for step in 150:
		sim.tick()
	_check("a broken guard stops the ringing", sim.take_events().all(func(event: Dictionary) -> bool: return event.kind != "wave"))
	sim.release()
	return verdict()


func check_patches():
	var sim: RefCounted = _before("crimson_gate")
	var chief: RefCounted = sim.commander
	var hero: RefCounted = sim.hero
	sim.used = {"frost": 9, "fire": 2}
	chief.hp = chief.max_hp * 0.4
	sim.tick()
	_check("the element used least is borrowed", chief.turned and chief.element == "fire", chief.element)
	var most: int = 0
	var open: bool = true
	for step in 60 * 30:
		chief.hp = chief.max_hp * 0.4
		hero.hp = 99999.0
		hero.pos = chief.pos + Vector2(0, 3)
		sim.tick()
		most = maxi(most, sim.patches.size())
		if step % 60 == 0:
			var free: int = 0
			for turn in 12:
				free += int(Patches.under(sim, hero.pos + Vector2.from_angle(TAU * turn / 12.0) * 5.5).is_empty())
			open = open and free > 0
	_check("blows leave it on the ground, never more than six", most > 2 and most <= int(sim.rules.patches.most), str(most))
	_check("there is always open ground a few steps off", open)
	for element: String in ["fire", "frost"]:
		sim.patches.clear()
		sim.patches.append({"pos": hero.pos, "radius": 2.5, "element": element, "left": 9.0, "age": 1.0})
		chief.enter("free")
		chief.rest = 999.0
		chief.pos = hero.pos + Vector2(0, -12)
		hero.enter("free")
		hero.hp = 99999.0
		_ticks(sim, 61)
		_check("%s ground %s" % [element, "burns" if element == "fire" else "does not hurt"], (hero.hp < 99999.0) == (element == "fire"))
		_check("%s ground %s" % [element, "holds her feet" if element == "frost" else "does not slow her"], (Patches.pace(sim) < 1.0) == (element == "frost"))
		var blow: Dictionary = {"shape": "circle", "radius": 3.0, "ahead": 0.0, "dmg": 0.1, "push": 0.0, "element": true}
		var own: String = hero.element
		hero.element = element
		Patches.sweep(sim, hero, blow, 1.0)
		_check("the same element leaves %s ground" % element, sim.patches.size() == 1)
		hero.element = "wind"
		sim.take_events()
		Patches.sweep(sim, hero, blow, 1.0)
		sim.tick()
		_check("another clears %s ground, with a reaction" % element, sim.patches.is_empty() and sim.take_events().any(func(event: Dictionary) -> bool: return event.kind == "reaction"))
		hero.element = own
	sim.patches.append({"pos": hero.pos, "radius": 2.5, "element": "fire", "left": 9.0, "age": 1.0})
	sim._wound_officer(chief, chief.max_hp)
	_check("none is left when the Sovereign is beaten", sim.patches.is_empty() and sim.outcome == "won")
	sim.release()
	return verdict()
