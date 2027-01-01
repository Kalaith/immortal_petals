extends "res://addons/hatchery/testing/check_module.gd"
## Lotus Marsh: villagers who rise while their bell rings and count for nothing,
## a bell in place of a captain, and a collector who takes his share.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func check_bells():
	var sim: RefCounted = BattleSim.new(Sects.sect_for("lotus_marsh", 5).battle_setup("lotus_marsh", "lian"))
	var bell: Dictionary = sim.bells[0]
	var camp: Dictionary = sim.camps[bell.camp]
	var folk: Callable = func() -> int: return sim.troops.filter(func(one: Trooper) -> bool: return one.camp == bell.camp and one.kind == Trooper.VILLAGER).size()
	var all: int = folk.call()
	_check("the village is full", all == int(camp.villagers), str(all))
	camp.awake = true
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	var hold: int = camp.hold
	var spirit: float = sim.hero.spirit
	for one: Trooper in sim.troops:
		if one.camp == bell.camp and one.kind == Trooper.VILLAGER:
			sim.hurt_trooper(one, sim.hero, {"dmg": 90.0, "push": 3.0}, sim.hero.pos)
	_check("they count for nothing", sim.kos == 0 and sim.streak == 0 and camp.hold == hold and sim.hero.spirit == spirit)
	for step in 90:
		Crowd.tick(sim)
	_check("they lie out of the fight, each once", folk.call() == 0 and sim.folk.size() == all, str([folk.call(), sim.folk.size()]))
	bell.clock = float(sim.rules.bells.beat)
	for step in 150:
		Bells.tick(sim)
	_check("a toll has them all up", folk.call() == all and sim.folk.is_empty(), str([folk.call(), sim.folk.size()]))
	camp.hold = 0
	sim.Camps.tick(sim)
	_check("with every guard gone the village is still held", not camp.taken)
	# Some are down and some on their feet when it breaks.
	for one: Trooper in sim.troops.slice(0):
		if one.camp == bell.camp and one.kind == Trooper.VILLAGER and one.slot % 2 == 0:
			sim.hurt_trooper(one, sim.hero, {"dmg": 90.0, "push": 3.0}, sim.hero.pos)
	sim.hero.pos = bell.pos + Vector2(0, 2)
	sim.hero.dir = Vector2(0, -1)
	var full: float = bell.hp
	Bells.sweep(sim, sim.commander, {"shape": "circle", "radius": 500.0, "ahead": 0.0, "dmg": 99.0}, 1.0)
	_check("their own blows do not hurt it", bell.hp == full)
	Bells.sweep(sim, sim.hero, {"shape": "circle", "radius": 3.0, "ahead": 1.0, "dmg": 1.0}, 1.0)
	_check("hers do", bell.hp < full and not bell.broken)
	Bells.sweep(sim, sim.hero, {"shape": "circle", "radius": 3.0, "ahead": 1.0, "dmg": 999.0}, 1.0)
	sim.Camps.tick(sim)
	for step in 90:
		Crowd.tick(sim)
	_check("broken, it lets every one of them go", camp.taken and folk.call() == 0 and sim.folk.size() == all and sim.folk.all(func(one: Trooper) -> bool: return one.state == Trooper.WALK), str([camp.taken, folk.call(), sim.folk.size()]))
	_check("and nobody was counted", sim.kos == 0)
	sim.release()
	return verdict()


func check_tithe():
	var sim: RefCounted = BattleSim.new(Sects.sect_for("lotus_marsh", 5).battle_setup("lotus_marsh", "lian"))
	sim.hero.spirit = 80.0
	sim.commander.hp = sim.commander.max_hp * 0.5
	var was: float = sim.commander.hp
	var blow: Dictionary = {"dmg": 0.1, "push": 1.0, "tithe": 0.5}
	sim.hurt_fighter(sim.hero, sim.commander, blow, sim.commander.pos)
	_check("half her spirit, and he mends", sim.hero.spirit == 40.0 and sim.commander.hp > was)
	sim.hero.enter("dodge")
	sim.hero.spirit = 40.0
	was = sim.commander.hp
	sim.hurt_fighter(sim.hero, sim.commander, blow, sim.commander.pos)
	_check("nothing from one who dodges", sim.hero.spirit >= 40.0 and sim.commander.hp == was)
	sim.release()
	return verdict()
