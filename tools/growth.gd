extends RefCounted
## A sect as far along as the lands it holds would have brought it, for checks
## and balance runs: every land before one won once, the spoils spent as they
## come in. Nothing here is part of the game.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Training = preload("res://scripts/rules/training.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")


## A victory's result by sums alone. `few` fells only what it cannot do without;
## lands still to come are taken to have 750 soldiers.
static func victory(land: Dictionary, leader: String, few: bool = false, share: float = 0.85) -> Dictionary:
	var camps: Array = land.strongholds.filter(func(hold: Dictionary) -> bool: return not (few and hold.get("optional", false)))
	var soldiers: int = 0
	for place: Dictionary in camps + ([] if few else land.get("outposts", []) + land.get("bands", [])) + [land.commander]:
		soldiers += int(place.troops)
	if land.strongholds.is_empty():
		soldiers = 330 if few else 750
	return {
		"territory": land.id, "leader": leader, "won": true, "kos": int(soldiers * (0.75 if few else share)),
		"officers": (camps.size() if not land.strongholds.is_empty() else 3) + 1, "treasures": [],
		"recruit": str(land.get("recruit", {}).get("id", "")), "seconds": 200.0, "best_streak": 40,
	}


## Everyone who can break through does, brewing what pills she needs. Returns
## who lacked only herbs.
static func break_through(run: RefCounted) -> Array:
	var short: Array = []
	for who: String in run.roster:
		while true:
			var block: String = run.breakthrough_block(who)
			if block == "pills" and run.brew_pill():
				continue
			if block == "pills":
				short.append(who)
			if not block.is_empty() or not run.breakthrough(who, Catalog.disciple(who).daos[0].id):
				break
	return short


## What is open to buy, dearest to the campaign first: halls, the leader's
## weapon, the soldiers, her sisters' weapons, the grounds. `sisters` is how
## often each of them is tempered: id -> times.
static func shopping(run: RefCounted, leader: String, sisters: Dictionary) -> Array:
	var wants: Array = []
	for hall: String in ["alchemy", "lodge", "forge", "meditation"]:
		if not run.building_cost(hall).is_empty():
			wants.append([run.building_cost(hall), run.build.bind(hall)])
	if run.temper_block(leader) in ["", "cost"]:
		wants.append([run.temper_cost(leader), run.temper.bind(leader)])
	if run.roster.has("hong") and Training.block(run, ["lian", "hong"]) in ["", "cost"]:
		wants.append([Training.cost(run), Training.trade.bind(run, ["lian", "hong"])])
	for who: String in sisters:
		if run.roster.has(who) and int(run.roster[who].temper) < int(sisters[who]) and run.temper_block(who) in ["", "cost"]:
			wants.append([run.temper_cost(who), run.temper.bind(who)])
	for work: Dictionary in Catalog.works():
		if run.work_block(work.id) in ["", "cost"]:
			wants.append([work.cost, run.add_work.bind(work.id)])
	return wants


static func spend(run: RefCounted, leader: String, sisters: Dictionary) -> void:
	var bought: bool = true
	while bought:
		bought = false
		for want: Array in shopping(run, leader, sisters):
			if run.can_pay(want[0]) and want[1].call():
				bought = true
				break
		for guest: String in run.guests.duplicate():
			run.heal(guest)


## The sect that sets out for `land` with `leader`, who has led wherever she
## could. A plain one has never trained its soldiers, keeps the weapons it had
## a chapter ago and missed every treasure.
static func sect_before(land: String, leader: String, seed_value: int, plain: bool = false) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	var chapter: String = Catalog.territory(land).chapter
	var weapons: Dictionary = {}
	for entry: Dictionary in Catalog.territories():
		if entry.id == land:
			break
		if entry.chapter == chapter and weapons.is_empty():
			weapons = _weapons(run)
		var leads: String = leader if run.roster.has(leader) and run.territory_block(entry.id, leader).is_empty() else "lian"
		var won: Dictionary = victory(entry, leads, false, 0.7)
		if not plain:
			for hold: Dictionary in entry.strongholds:
				if hold.has("treasure"):
					won.treasures.append(hold.treasure)
		run.finish_battle(won)
		break_through(run)
		var main: String = leader if run.roster.has(leader) else "lian"
		var sisters: Dictionary = {}
		for id: String in Catalog.disciple_ids():
			sisters[id] = 2 if _came_late(id) else 6
		sisters.erase(main)
		spend(run, main, sisters)
		break_through(run)
	if not run.roster.has(leader):
		run.join(leader)
	if run.territory_block(land, leader) == "realm":
		# One who joined late comes back to it as far along as the first.
		for key in ["realm", "stage", "qi", "temper"]:
			run.roster[leader][key] = run.roster.lian[key]
		run.roster[leader].dao = Catalog.disciple(leader).daos[0].id
	if plain:
		if weapons.is_empty():
			weapons = _weapons(run)
		run.training = 0
		for id: String in run.roster:
			run.roster[id].temper = int(weapons.get(id, 0))
	return run


## The sect once it holds every land there is.
static func whole_sect(leader: String, seed_value: int) -> RefCounted:
	var last: Dictionary = Catalog.territories().back()
	var run: RefCounted = sect_before(last.id, leader, seed_value)
	run.finish_battle(victory(last, leader, false, 0.7))
	break_through(run)
	spend(run, leader, {})
	break_through(run)
	return run


## Whether she was met only after the first chapter.
static func _came_late(id: String) -> bool:
	return Catalog.territories().any(func(land: Dictionary) -> bool: return land.chapter != "one" and land.get("recruit", {}).get("id", "") == id)


static func _weapons(run: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	for id: String in run.roster:
		found[id] = int(run.roster[id].temper)
	return found
