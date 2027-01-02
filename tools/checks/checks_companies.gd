extends "res://addons/hatchery/testing/check_module.gd"
## An expedition split between two or three companies: who may, where they go, what
## they do there, changing between them, calling them back, and winning.
const Run = preload("res://scripts/rules/run.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Text = preload("res://scripts/core/text.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const JuniorChecks = preload("res://tools/checks/checks_juniors.gd")
const Bot = preload("res://tools/battle_bot.gd")
const LAND: String = "mist_vale"


static func sect(others: Array) -> RefCounted:
	var run: RefCounted = Run.new_game(21)
	run.captured.assign(["willow_ford", LAND])
	for id: String in others:
		run.join(id)
	return run


## Lets time pass with nobody at the controls and nothing that could end it.
func _wait(sim: RefCounted, seconds: float, until: Callable = func() -> bool: return false) -> Array:
	var heard: Array = []
	for tick in int(seconds * 60.0):
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind in ["captured", "company_joined", "junior_down", "rallied"]:
				heard.append(event)
		for entry: Dictionary in sim.companies:
			if sim.ground.inside(entry.who.pos) < 0.0:
				_check("never through what is shut", false, str(entry.who.pos))
				return heard
		if until.call():
			break
	return heard


func _camp(sim: RefCounted, id: String) -> int:
	return sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == id)


func _ours(sim: RefCounted) -> Array:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS and one.state != Trooper.DEAD)


func check_detachment_offered():
	var run: RefCounted = sect(["hong", "su"])
	_check("three at most", Companies.most(run, LAND, "lian") == 3)
	_check("not for one who goes alone", Companies.most(run, LAND, "lian", ["alone"]) == 1)
	_check("nor where the land does not say so", Companies.most(run, "willow_ford", "lian") == 1)
	_check("two with one companion", Companies.most(sect(["hong"]), LAND, "lian") == 2)
	var alone: RefCounted = sect([])
	_check("nor before there is anybody to lead", Companies.most(alone, LAND, "lian") == 1 and alone.battle_setup(LAND, "lian", [], 3).companies == 1)
	run.captured.erase(LAND)
	_check("nor on a land still to be won", Companies.most(run, LAND, "lian") == 1)
	run.captured.append(LAND)
	var plain := BattleSim.new(run.battle_setup(LAND, "lian"))
	_check("nobody has to", plain.companies.is_empty() and _ours(plain).all(func(one: Trooper) -> bool: return one.lead == null))
	plain.release()
	return verdict()


func check_split_reason():
	var run: RefCounted = sect(["hong", "su"])
	for land: Dictionary in Catalog.territories():
		var why: String = Companies.why_not(run, land.id, "lian")
		if land.has("job") or land.id == "willow_ford":
			_check("%s is fought together, and says so" % land.id, Companies.most(run, land.id, "lian") == 1 and Text.has("map_together_" + why), why)
		else:
			_check("%s has words or none" % land.id, why.is_empty() != land.has("companies") or land.id == LAND, why)
	_check("no word beside the choice", Companies.why_not(run, LAND, "lian").is_empty() and Companies.most(run, LAND, "lian") == 3)
	_check("the vow", Companies.why_not(run, LAND, "lian", ["alone"]) == "alone")
	_check("nobody to lead", Companies.why_not(sect([]), LAND, "lian") == "realm")
	run.captured.erase(LAND)
	_check("not held yet", Companies.why_not(run, LAND, "lian") == "held")
	for word: String in ["alone", "realm", "held"]:
		_check("words for " + word, Text.has("map_together_" + word))
	return verdict()


func check_detachment_one():
	var run: RefCounted = sect(["hong"])
	Juniors.join(run, "xiaoyu", "hong")
	var together := BattleSim.new(run.battle_setup(LAND, "lian"))
	var all: int = _ours(together).size()
	together.release()
	var sim := BattleSim.new(run.battle_setup(LAND, "lian", [], 2))
	var hong: Fighter = Calls.Companies.next(sim)
	_check("the same people, in two", sim.companies.size() == 2 and _ours(sim).size() == all, str([_ours(sim).size(), all]))
	_check("with about half each", absi(_ours(sim).filter(func(one: Trooper) -> bool: return one.lead == hong).size() * 2 - all) <= 2)
	_check("and the junior with her mentor", sim.novices[0].lead == hong)
	_check("who leads another is not called", Calls.sisters(sim).is_empty() and not Calls.call_sister(sim))
	var terrace: int = _camp(sim, "terrace")
	var start: Vector2 = sim.hero.pos
	_wait(sim, 25.0)
	_check("she goes her own way", hong.pos.distance_to(start) > 50.0 and Companies.state(sim, sim.companies[1]) == "fight", str(hong.pos))
	_check("which wakes the camp she comes to, and no other", sim.camps[terrace].awake and not sim.camps[_camp(sim, "belfry")].awake)
	_check("and it is fought for", int(sim.camps[terrace].hold) < int(sim.camps[terrace].full) and not sim.camps[terrace].taken)
	_check("nobody took the junior from her", not sim.novices[0].plight.is_empty() or sim.novices[0].pos.distance_to(hong.pos) < 20.0)
	var heard: Array = _wait(sim, 150.0, func() -> bool: return sim.camps[_camp(sim, "archive")].taken)
	_check("she takes every camp of her road", sim.companies.is_empty() or Companies.target(sim, sim.companies[1]) < 0, str(heard.map(func(event: Dictionary) -> Array: return [event.kind, event.get("camp", "")])))
	_check("each once, and it is her doing", heard.filter(func(event: Dictionary) -> bool: return event.kind == "captured").map(func(event: Dictionary) -> Array: return [sim.camps[event.camp].id, event.by.id]) == [["terrace", "hong"], ["kiln", "hong"], ["archive", "hong"]])
	_check("the other roads are left alone, and the commander", not sim.camps[_camp(sim, "belfry")].taken and sim.commander.standing() and sim.commander.shielded and sim.outcome.is_empty())
	_check("then she comes back", _wait(sim, 80.0, func() -> bool: return sim.companies.is_empty()).any(func(event: Dictionary) -> bool: return event.kind == "company_joined") and hong.pos.distance_to(sim.hero.pos) < 12.0, str(hong.pos))
	_check("and everyone is together", hong.lead == null and _ours(sim).all(func(one: Trooper) -> bool: return one.lead == null or not one.junior.is_empty()) and Calls.sisters(sim).has(hong))
	sim.release()
	return verdict()


func check_detachment_switch():
	var run: RefCounted = sect(["hong", "su"])
	Juniors.join(run, "xiaoyu", "lian")
	var sim := BattleSim.new(run.battle_setup(LAND, "lian", [], 2))
	var lian: Fighter = sim.hero
	var hong: Fighter = Companies.next(sim)
	var su: Fighter = sim.fighters.filter(func(one: Fighter) -> bool: return one.id == "su")[0]
	_check("one who leads nobody stays with the player", su.lead == lian and Calls.sisters(sim).size() == 1 and Calls.sisters(sim).has(su))
	_wait(sim, 14.0)
	var whose: Callable = func() -> Dictionary:
		var found: Dictionary = {}
		for one: Trooper in _ours(sim):
			found[one] = one.lead
		return found
	var before: Dictionary = whose.call()
	lian.hp = lian.max_hp * 0.5
	lian.spirit = 40.0
	_check("they change from any distance", Calls.change_block(sim).is_empty() and Calls.change_places(sim) and sim.hero == hong and hong.pos.distance_to(lian.pos) > 40.0)
	_check("with the same health and spirit", absf(hong.hp / hong.max_hp - 0.5) < 0.01 and hong.spirit == 40.0 and lian.spirit == 0.0)
	_check("nobody changes company", whose.call() == before and su.lead == lian and sim.novices[0].lead == lian)
	_check("nor can one who is a field away be called", not Calls.sisters(sim).has(su))
	_wait(sim, 20.0)
	_check("the one she left goes on by her own road", lian.pos.x > -10.0 and lian.pos.distance_to(Vector2(-20, 108)) > 25.0 and su.pos.distance_to(lian.pos) < 20.0, str([lian.pos, su.pos]))
	for turn in 6:
		_wait(sim, 1.0)
		sim.hero.enter("free")
		_check("back and forth", Calls.change_places(sim))
	_check("two companies still", sim.companies.size() == 2 and sim.hero == hong and su.lead == lian)
	# In a duel there is no going anywhere, and a field away it is no matter.
	sim.duel = {"captain": sim.commander, "middle": hong.pos, "radius": 8.5, "power": 1.0, "speed": 1.0}
	_check("not in the middle of a duel", Calls.change_block(sim) == "duel")
	sim.duel = {}
	# Called back.
	var at: Vector2 = lian.pos
	_check("she calls them", Companies.rally(sim) and Companies.state(sim, sim.companies[0]) == "back")
	_wait(sim, 1.0)
	_check("nobody is carried there", lian.pos.distance_to(at) < 12.0, str(lian.pos.distance_to(at)))
	_check("and sends them on", Companies.rally(sim) and Companies.state(sim, sim.companies[0]) != "back" and Companies.rally(sim))
	_wait(sim, 60.0, func() -> bool: return sim.companies.is_empty())
	_check("they come by the road", sim.companies.is_empty() and lian.pos.distance_to(hong.pos) < 14.0, str([lian.pos, hong.pos]))
	_check("once, and whole", sim.fighters.count(lian) == 1 and Calls.sisters(sim).size() == 2)
	_check("nobody is left to call back", not Companies.rally(sim))
	_check("and a change is the old one again", Calls.change_places(sim) and sim.companies.is_empty())
	sim.release()
	return verdict()


func check_detachment_three():
	var made: Array = JuniorChecks.stand_in(6)
	var run: RefCounted = sect(["hong", "su", "yulan"])
	for index in 6:
		Juniors.join(run, "junior_%d" % index, ["lian", "hong", "su"][index % 3])
	var one_field := BattleSim.new(run.battle_setup(LAND, "lian"))
	var all: int = _ours(one_field).size()
	one_field.release()
	var sim := BattleSim.new(run.battle_setup(LAND, "lian", [], 3))
	_check("three, of the same people", sim.companies.size() == 3 and _ours(sim).size() == all)
	var heads: Array = sim.companies.map(func(entry: Dictionary) -> Fighter: return entry.who)
	_check("each with her own juniors", heads.all(func(head: Fighter) -> bool: return sim.novices.filter(func(one: Trooper) -> bool: return one.lead == head).size() == 2))
	_check("the fourth stays with the leader", Calls.sisters(sim).size() == 1 and Calls.sisters(sim)[0].id == "yulan")
	# Everybody in turn.
	for turn in 3:
		_check("turn %d" % turn, sim.hero == heads[turn])
		sim.hero.enter("free")
		Calls.change_places(sim)
	_check("and round again", sim.hero == heads[0])
	var bot := Bot.new(3)
	var apart: float = 0.0
	var taken: Dictionary = {}
	while sim.outcome.is_empty() and sim.clock < 300.0:
		bot.act(sim)
		sim.hero.hp = sim.hero.max_hp
		sim.tick()
		for event: Dictionary in sim.take_events():
			if event.kind == "captured":
				_check("%s falls once" % sim.camps[event.camp].id, not taken.has(event.camp))
				taken[event.camp] = event.by.id
		if sim.companies.size() == 3:
			apart = maxf(apart, minf(minf(heads[0].pos.distance_to(heads[1].pos), heads[1].pos.distance_to(heads[2].pos)), heads[0].pos.distance_to(heads[2].pos)))
	_check("three fronts at once", apart > 35.0, str(apart))
	_check("each of them took something", heads.all(func(head: Fighter) -> bool: return taken.values().has(head.id)), str(taken))
	_check("and it is won, by the commander's fall", sim.outcome == "won" and not sim.commander.standing(), sim.outcome)
	_check("the result is like any other", run.finish_battle(sim.result()).won)
	sim.release()
	JuniorChecks.take_away(made)
	return verdict()


## Two companies in the vale, until the archive has been taken by whoever it is.
func _archive(run: RefCounted, swap: bool, outcome: String) -> Dictionary:
	var sim := BattleSim.new(run.battle_setup(LAND, "lian", [], 2))
	var archive: int = _camp(sim, "archive")
	if swap:
		# The player goes over to her before it falls, and back again after.
		_wait(sim, 3.0)
		Calls.change_places(sim)
		_wait(sim, 3.0)
		Calls.change_places(sim)
	var heard: Array = _wait(sim, 150.0, func() -> bool: return sim.camps[archive].taken)
	_check("she opens the archive", sim.camps[archive].taken and sim.hero.id == "lian", str(heard.size()))
	if swap:
		sim.hero.enter("free")
		Calls.change_places(sim)
	sim.outcome = outcome
	var result: Dictionary = sim.result()
	sim.release()
	return result


func check_junior_recruit_by_company():
	var run: RefCounted = sect(["hong"])
	var result: Dictionary = _archive(run, false, "lost")
	_check("lost: nobody", result.juniors == {"zhen": "hong"} and run.finish_battle(result).juniors.is_empty() and run.juniors.is_empty(), str(result.juniors))
	result.won = true
	var gains: Dictionary = run.finish_battle(result.duplicate(true))
	_check("won: whoever was there teaches her, not whoever led", gains.juniors == ["zhen"] and run.juniors.zhen.mentor == "hong" and run.juniors.zhen.active, str(run.juniors))
	_check("and she is found once", run.finish_battle(result.duplicate(true)).juniors.is_empty() and run.juniors.size() == 1)
	_check("no sister comes with her", run.roster.size() == 2)
	# Changing over and back makes it nobody else's.
	var other: RefCounted = sect(["hong"])
	other.finish_battle(_archive(other, true, "won"))
	_check("changing places changes nothing", other.juniors.zhen.mentor == "hong", str(other.juniors))
	# The player's own company, and a full one.
	var made: Array = JuniorChecks.stand_in(2)
	var full: RefCounted = sect(["hong"])
	for id: String in ["junior_0", "junior_1"]:
		Juniors.join(full, id, "lian")
	var sim := BattleSim.new(full.battle_setup(LAND, "lian", [], 2))
	sim.hero.pos = sim.camps[_camp(sim, "archive")].pos
	sim.Camps.take(sim, _camp(sim, "archive"))
	sim.outcome = "won"
	full.finish_battle(sim.result())
	sim.release()
	_check("the player's own find is hers, and waits at home when there is no room", full.juniors.zhen.mentor == "lian" and not full.juniors.zhen.active and Juniors.squad(full, "lian").size() == Juniors.most(), str(full.juniors))
	JuniorChecks.take_away(made)
	# The other land, which is fought in one company.
	var gorge: RefCounted = sect(["hong"])
	var ride := BattleSim.new(gorge.battle_setup("nine_bend", "hong"))
	ride.Camps.take(ride, _camp(ride, "stable"))
	ride.outcome = "won"
	gorge.finish_battle(ride.result())
	ride.release()
	_check("another waits in the gorge", gorge.juniors.keys() == ["ping"] and gorge.juniors.ping.mentor == "hong")
	return verdict()


## A battle in the marsh with the barn's captain fought in one way or another.
func _barn(run: RefCounted, way: String, outcome: String) -> Dictionary:
	var sim := BattleSim.new(run.battle_setup("lotus_marsh", "hong"))
	var barn: int = _camp(sim, "barn")
	var captain: Fighter = sim.camps[barn].captain
	sim.camps[barn].awake = true
	captain.awake = true
	sim.hero.max_hp = 99999.0
	sim.hero.hp = 99999.0
	sim.hero.pos = captain.pos + Vector2(0, 5)
	sim.hero.dir = Vector2(0, -1)
	sim.tick()
	sim.hero.enter("free")
	captain.enter("free")
	if way in ["duel", "broken"]:
		_check("%s: he takes the bow" % way, Challenge.bow(sim))
		if way == "broken":
			Challenge._break(sim)
	sim._wound_officer(captain, 999999.0)
	for tick in 2:
		sim.tick()
	if way != "duel":
		sim.camps[barn].hold = 0
		sim.tick()
	_check("%s: the barn falls either way" % way, sim.camps[barn].taken)
	sim.outcome = outcome
	var result: Dictionary = sim.result()
	sim.release()
	return result


func check_junior_honour():
	var run: RefCounted = sect(["hong"])
	run.captured.append("lotus_marsh")
	_check("the map says what it takes", Juniors.rumour(run, "lotus_marsh", "barn").contains("fair"))
	for way: Array in [["duel", "lost"], ["broken", "won"], ["beaten", "won"]]:
		var found: Dictionary = _barn(run, way[0], way[1])
		_check("%s and %s: she stays with them" % way, run.finish_battle(found).juniors.is_empty() and run.juniors.is_empty() and found.juniors.is_empty() == (way[0] != "duel"), str(found.juniors))
		_check("but can still be won", Juniors.waiting(run, "lotus_marsh").size() == 1)
	var result: Dictionary = _barn(run, "duel", "won")
	_check("a duel kept to the end, and the battle won", run.finish_battle(result.duplicate(true)).juniors == ["sang"] and run.juniors.sang.mentor == "hong", str(run.juniors))
	_check("once", run.finish_battle(result.duplicate(true)).juniors.is_empty() and run.juniors.size() == 1)
	var again := BattleSim.new(run.battle_setup("lotus_marsh", "hong"))
	_check("nobody watches there any more", again.juniors.is_empty())
	again.release()
	# The rescues ask for no bow.
	var ford := BattleSim.new(run.battle_setup("willow_ford", "hong"))
	ford.Camps.take(ford, _camp(ford, "barge"))
	_check("a rescue is a rescue", ford.freed == {"xiaoyu": "hong"})
	ford.release()
	return verdict()
