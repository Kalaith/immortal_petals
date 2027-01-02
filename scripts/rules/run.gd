extends RefCounted
## The sect's campaign: stores, buildings, disciples and the lands it holds.
## Everything a save must carry and every rule that changes it; nothing about
## the screen. A battle is played in battle_sim.gd; only its result comes back
## here, through `finish_battle`.
const Det = preload("res://addons/hatchery/core/det.gd")
const DataRules = preload("res://addons/hatchery/core/data_rules.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Returns = preload("res://scripts/rules/returns.gd")
const Reflections = preload("res://scripts/rules/battle/reflections.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")
const Training = preload("res://scripts/rules/training.gd")
const Friends = preload("res://scripts/rules/battle/friends.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const Flasks = preload("res://scripts/rules/flasks.gd")
const Party = preload("res://scripts/rules/party.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Cultivation = preload("res://scripts/rules/cultivation.gd")

const MAX_COUNT: int = 100000000
const STORES: Array[String] = ["stones", "herbs", "iron", "pills"]
## What can be called at the tea house's dice.
const DICE_CALLS: Array[String] = ["small", "big", "triple"]

var stones: int = 0
var herbs: int = 0
var iron: int = 0
var pills: int = 0
## Battles fought, won or lost.
var battles: int = 0
var buildings: Dictionary = {}
## How often the soldiers have been taught in the yard (training.gd).
var training: int = 0
## The forms they have been taught, by id (balance.json `training.forms`).
var forms: Array = []
## Whoever was last chosen to go with a leader (party.gd).
var party: Array = []
## Pair -> teas they have had together, and the battles fought by the last of them
## (bonds.gd).
var bonds: Dictionary = {}
var tea_after: int = 0
## Flasks that stand ready, and the one packed for the next expedition (flasks.gd).
var flasks: Dictionary = {}
var flask: String = ""
## disciple id -> {realm, stage, qi, dao, temper, kos}; `stage` is the highest
## step she has stood on in this realm (cultivation.gd).
var roster: Dictionary = {}
## Junior disciples and whom they learn from (juniors.gd).
var juniors: Dictionary = {}
## Those of them who died on an expedition, for good (juniors.gd).
var fallen: Dictionary = {}
## Rescued women who are not yet well enough to join.
var guests: Array = []
var captured: Array = []
var treasures: Array = []
## Works done on the grounds (balance.json `works`): they change how the sect
## looks and nothing else.
var works: Array = []
## Conversations and lessons already shown.
var seen: Array = []
## Land -> the best vows kept there, and land -> what waits in its optional camp
## on the next return (returns.gd).
var vows_kept: Dictionary = {}
var returns: Dictionary = {}
## Disciple -> what came of the tribulation she stood through (ascension.gd).
var heaven: Dictionary = {}
## Officers she has ever beaten in a duel. Some of them remember it.
var bowed: Array = []
var rng := RandomNumberGenerator.new()


static func new_game(seed_value: int) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
	run.rng.seed = seed_value
	run.stones = Balance.integer("start.stones")
	run.herbs = Balance.integer("start.herbs")
	run.iron = Balance.integer("start.iron")
	for id in Catalog.BUILDINGS:
		run.buildings[id] = Balance.integer("buildings.%s.start" % id)
	for id: String in Catalog.disciple_ids():
		if Catalog.disciple(id).join == "founder":
			run.join(id)
	return run


# --- Disciples ----------------------------------------------------------------

func join(id: String) -> void:
	guests.erase(id)
	if not roster.has(id):
		roster[id] = {"realm": 0, "stage": 0, "qi": 0, "dao": "", "temper": 0, "edge": "", "kos": 0}


## Whether she is here, resting here, or has gone on from here.
func knows(id: String) -> bool:
	return roster.has(id) or guests.has(id) or heaven.get(id, "") == Ascension.GONE


func realm_of(id: String) -> int:
	return int(roster[id].realm) if roster.has(id) else 0


func best_realm() -> int:
	var best: int = 0
	for id: String in roster:
		best = maxi(best, realm_of(id))
	return best


## Why a guest cannot be healed yet: "", "lodge" or "herbs".
func heal_block(id: String) -> String:
	if not guests.has(id):
		return "guest"
	if int(buildings.lodge) < 1:
		return "lodge"
	return "" if herbs >= Balance.integer("heal_herbs") else "herbs"


func heal(id: String) -> bool:
	if not heal_block(id).is_empty():
		return false
	herbs -= Balance.integer("heal_herbs")
	join(id)
	return true


## The next realm's entry, or {} at the peak.
func next_realm(id: String) -> Dictionary:
	var next: int = realm_of(id) + 1
	return Catalog.realms()[next] if next <= Catalog.highest_realm() else {}


## How many steps she has gone in her realm (cultivation.gd).
func stage_of(id: String) -> int:
	return Cultivation.stage_of(self, id)


## Why a disciple cannot break through: "", "peak", "land", "qi" or "pills".
func breakthrough_block(id: String) -> String:
	var next: Dictionary = next_realm(id)
	if next.is_empty():
		return "peak"
	if captured.size() < int(next.captured):
		return "land"
	if int(roster[id].qi) < int(next.qi):
		return "qi"
	return "" if pills >= int(next.pills) else "pills"


## Raises the disciple one realm. The first breakthrough also settles her dao,
## which is hers alone and is never changed afterwards.
func breakthrough(id: String, dao_id: String = "") -> bool:
	if not roster.has(id) or not breakthrough_block(id).is_empty():
		return false
	if str(roster[id].dao).is_empty():
		if Catalog.dao(id, dao_id).is_empty():
			return false
		roster[id].dao = dao_id
	var next: Dictionary = next_realm(id)
	pills -= int(next.pills)
	roster[id].qi = int(roster[id].qi) - int(next.qi)
	roster[id].realm = realm_of(id) + 1
	roster[id].stage = 0
	Cultivation.settle(self, id)
	return true


## What a disciple brings to a battle: her base, her realm, her tempered
## weapon, the sect's treasures and her dao, as one table of numbers.
func stats(id: String) -> Dictionary:
	var base: Dictionary = Catalog.disciple(id)
	var temper: int = int(roster[id].temper) if roster.has(id) else 0
	var result: Dictionary = {
		"hp": float(base.hp) * Cultivation.strength(self, id, "hp"),
		"power": float(base.power) * Cultivation.strength(self, id, "power") * temper_power(temper),
		"speed": float(base.speed), "realm": realm_of(id), "grade": grade_of(temper), "cue": Cultivation.cue(realm_of(id), stage_of(id)),
		"attack_speed": 1.0, "vs_afflicted": 1.0, "element_time": 1.0, "element_power": 1.0,
		"lifesteal": 0.0, "art_reach": 1.0, "art_cost": 0.0, "spirit_gain": 1.0,
		"extra_bolts": 0.0, "dodge_burst": 0.0, "leaps": 0.0, "leap_power": 1.0, "leap_reach": 1.0, "charges": 0.0,
		"edge": Edges.chosen(self, id),
	}
	var sources: Array = treasures.map(func(t: String) -> Dictionary: return Catalog.treasure(t))
	if roster.has(id) and not str(roster[id].dao).is_empty():
		sources.append(Catalog.dao(id, roster[id].dao))
	sources.append(Edges.find(id, result.edge))
	sources.append_array(Ascension.gifts(self))
	for source: Dictionary in sources:
		for key: String in source.get("effects", {}):
			var amount: float = float(source.effects[key])
			if key in ["lifesteal", "art_cost", "extra_bolts", "dodge_burst", "leaps", "charges"]:
				result[key] += amount
			else:
				result[key] *= amount
	return result


# --- The sect -----------------------------------------------------------------

func building_cost(id: String) -> Dictionary:
	var info: Dictionary = Balance.dict("buildings." + id)
	var step: int = int(buildings[id]) - int(info.start) + (1 if int(info.start) > 0 else 0)
	return info.costs[step] if int(buildings[id]) < int(info.max) else {}


func can_pay(cost: Dictionary) -> bool:
	for key: String in cost:
		if int(get(key)) < int(cost[key]):
			return false
	return true


func pay(cost: Dictionary) -> void:
	for key: String in cost:
		set(key, int(get(key)) - int(cost[key]))


func build(id: String) -> bool:
	var cost: Dictionary = building_cost(id)
	if cost.is_empty() or not can_pay(cost):
		return false
	pay(cost)
	buildings[id] = int(buildings[id]) + 1
	return true


## Why a work on the grounds cannot be done: "", "done", "land" or "cost".
func work_block(id: String) -> String:
	var info: Dictionary = Catalog.work(id)
	if info.is_empty() or works.has(id):
		return "done"
	if captured.size() < int(info.captured):
		return "land"
	return "" if can_pay(info.cost) else "cost"


func add_work(id: String) -> bool:
	if not work_block(id).is_empty():
		return false
	pay(Catalog.work(id).cost)
	works.append(id)
	return true


func brew_pill() -> bool:
	var cost: Dictionary = {"herbs": Balance.integer("pill_herbs")}
	if int(buildings.alchemy) < 1 or not can_pay(cost):
		return false
	pay(cost)
	pills += 1
	return true


## The price of the next tempering, or {} when the weapon is finished.
func temper_cost(id: String) -> Dictionary:
	var level: int = int(roster[id].temper)
	if level >= Balance.integer("temper.max"):
		return {}
	return {"iron": int(Balance.list("temper.iron")[level]), "stones": int(Balance.list("temper.stones")[level])}


## What a weapon tempered `steps` times multiplies her attacks by.
static func temper_power(steps: int) -> float:
	var total: float = 1.0
	for step: Variant in Balance.list("temper.power").slice(0, steps):
		total += float(step)
	return total


## The grade of steel a weapon tempered `steps` times is: 0 mortal, 1 spirit,
## 2 immortal.
static func grade_of(steps: int) -> int:
	return maxi(steps - 1, 0) / Balance.integer("temper.grade")


## How many lands must be held before her next tempering.
func temper_lands(id: String) -> int:
	return int(Balance.list("temper.captured")[int(roster[id].temper)])


## Why her weapon cannot be tempered: "", "forge", "done", "land" or "cost".
func temper_block(id: String) -> String:
	if int(buildings.forge) < 1:
		return "forge"
	var cost: Dictionary = temper_cost(id)
	if cost.is_empty():
		return "done"
	if captured.size() < temper_lands(id):
		return "land"
	return "" if can_pay(cost) else "cost"


func temper(id: String) -> bool:
	if not temper_block(id).is_empty():
		return false
	pay(temper_cost(id))
	roster[id].temper = int(roster[id].temper) + 1
	return true


# --- The tea house ------------------------------------------------------------

## What three dice count as: three of a kind is neither small nor big.
static func dice_fall(dice: Array) -> String:
	if dice[0] == dice[1] and dice[1] == dice[2]:
		return "triple"
	return "small" if int(dice[0]) + int(dice[1]) + int(dice[2]) <= 10 else "big"


## Stakes stones on a call and rolls: {dice, total, fell, won, paid}, `paid`
## being what comes back with the stake. {} when the stake cannot be met. The
## sect's own saved dice are used, so loading again rolls the same.
func roll_dice(call: String, stake: int) -> Dictionary:
	if call not in DICE_CALLS or stake < 1 or stones < stake:
		return {}
	stones -= stake
	var dice: Array = [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)]
	var fell: String = dice_fall(dice)
	var won: bool = fell == call
	var paid: int = stake * (1 + Balance.integer("dice.pays." + call)) if won else 0
	stones += paid
	return {"dice": dice, "total": int(dice[0]) + int(dice[1]) + int(dice[2]), "fell": fell, "won": won, "paid": paid}


# --- Territory ----------------------------------------------------------------

## Why an expedition cannot leave: "", "land" or "realm".
func territory_block(id: String, leader: String = "") -> String:
	if id == Catalog.trial().id:
		if not finished():
			return "land"
		var reached: int = best_realm() if leader.is_empty() else realm_of(leader)
		return "" if reached >= Catalog.highest_realm() else "realm"
	var needs: Dictionary = Catalog.territory(id).needs
	for land: String in needs.captured:
		if not captured.has(land):
			return "land"
	var realm: int = best_realm() if leader.is_empty() else realm_of(leader)
	return "" if realm >= int(needs.realm) else "realm"


## Whether this territory still has someone to meet or something to find.
func has_unfinished_business(id: String) -> bool:
	var land: Dictionary = Catalog.territory(id)
	if land.has("recruit") and not knows(land.recruit.id):
		return true
	for hold: Dictionary in land.strongholds:
		if hold.has("treasure") and not treasures.has(hold.treasure):
			return true
	return not Juniors.waiting(self, id).is_empty()


func finished() -> bool:
	return captured.size() >= Catalog.territories().size()


## How many soldiers set out with her.
func company() -> int:
	return Balance.integer("battle.allies") + int(buildings.lodge) * Balance.integer("battle.lodge_allies")


## Everything battle_sim needs to play this expedition.
func battle_setup(land: String, leader: String, wanted: Array = [], companies: int = 1) -> Dictionary:
	var vows: Array = Returns.allowed(self, land, wanted)
	var sisters: Array = []
	for id: String in Party.of(self, leader) if not vows.has("alone") else []:
		sisters.append({"id": id, "stats": _with_friends(id)})
	var met: String = Catalog.territory(land).get("recruit", {}).get("id", "")
	var to_meet: bool = not met.is_empty() and not knows(met)
	var setup: Dictionary = {
		"territory": land, "leader": leader, "stats": _with_friends(leader), "sisters": sisters,
		"allies": company(), "friends": Friends.of(self, Catalog.territory(land)),
		"meet": met if to_meet else "", "meet_stats": stats(met) if to_meet else {},
		"vows": vows, "returns": Returns.waiting(self, land), "juniors": Juniors.waiting(self, land), "squad": Juniors.travelling(self, leader, land, vows),
		"companies": mini(companies, Companies.most(self, land, leader, vows)),
		"bowed": bowed.duplicate(), "helpers": attendants().size(), "training": training, "forms": forms.duplicate(),
		"seed": rng.randi(),
	}
	if Catalog.territory(land).has("mirror"):
		var everyone: Dictionary = {}
		for id: String in Party.of(self, leader) + [leader]:
			everyone[id] = stats(id)
		setup["land"] = Reflections.lay(Catalog.territory(land), leader, everyone)
	return setup


## Her stats, and under `close` who she has joint techniques with (pairs.gd).
func _with_friends(id: String) -> Dictionary:
	var result: Dictionary = stats(id)
	result["close"] = Bonds.friends(self, id)
	return result


## Her stats as they would be at `stage` of her realm, nothing else changed.
func stats_at(id: String, stage: int) -> Dictionary:
	var now: int = int(roster[id].stage)
	roster[id].stage = stage
	var result: Dictionary = stats(id)
	roster[id].stage = now
	return result


## Takes a battle's result home and returns what was gained:
## {won, first, stones, herbs, iron, qi, treasures, juniors, recruit, guest}, and under
## `stages` whoever entered a new stage of her realm with it. A lost
## battle brings back a share of the cultivation and nothing else.
func finish_battle(result: Dictionary) -> Dictionary:
	if result.territory == Catalog.trial().id:
		# Nothing is won there that a store could hold, and nothing lost.
		if result.won:
			Ascension.answered(self, result.leader)
		return {"won": result.won, "trial": true, "first": false, "honour": 0, "stones": 0, "herbs": 0, "iron": 0, "qi": 0, "treasures": [], "recruit": "", "guest": ""}
	battles += 1
	var land: Dictionary = Catalog.territory(result.territory)
	var won: bool = result.won
	var first: bool = won and not captured.has(land.id)
	var gains: Dictionary = {"won": won, "land": land.id, "first": first, "honour": int(result.get("honour", 0)), "stones": 0, "herbs": 0, "iron": 0, "qi": 0, "treasures": [], "juniors": [], "recruit": "", "guest": ""}
	for id: String in result.get("bowed", []):
		if not bowed.has(id):
			bowed.append(id)
	var qi: float = float(result.kos) * Balance.number("qi.per_ko") + float(result.officers) * Balance.number("qi.per_officer")
	gains.merge(Juniors.settle(self, land.id, result.get("served", []), result.get("hurt", {})))
	if won:
		var vows: Array = result.get("vows", [])
		var share: float = Returns.share(not first, vows)
		if not first:
			Returns.keep(self, land.id, vows)
		if result.get("cache", false):
			gains["cache"] = Returns.cache_of(land.id)
			herbs += int(gains.cache.herbs)
			iron += int(gains.cache.iron)
		for key: String in result.get("found", {}):
			# The same share as the rest: half on a land already held.
			var amount: int = roundi(float(result.found[key]) * Returns.share(not first, []))
			gains.get_or_add("found", {})[key] = amount
			set(key, int(get(key)) + amount)
		for key in ["stones", "herbs", "iron"]:
			gains[key] = roundi(float(land.rewards[key]) * share)
			set(key, int(get(key)) + int(gains[key]))
		qi += float(land.rewards.qi) * share
	else:
		qi *= Balance.number("defeat_share")
	if int(buildings.meditation) >= 2:
		qi *= Balance.number("meditation_qi")
	gains.qi = roundi(qi)
	for id: String in roster:
		var share: float = 1.0 if id == result.leader else Balance.number("qi.sister_share")
		roster[id].qi = int(roster[id].qi) + roundi(qi * share)
	roster[result.leader].kos = int(roster[result.leader].kos) + int(result.kos)
	if won:
		# A climb gives its gift only to one who never asked for tea (ladder.gd).
		var given: Array = [land.gift] if land.has("gift") and land.get("job", "") != "ladder" else []
		for id: String in result.treasures + given:
			if not treasures.has(id):
				treasures.append(id)
				gains.treasures.append(id)
		var met: String = result.recruit
		if not met.is_empty() and not knows(met):
			if Catalog.disciple(met).join == "heal":
				guests.append(met)
				gains.guest = met
			else:
				join(met)
				# One who was far along before comes most of the way at once.
				roster[met].qi = int(land.recruit.get("qi", 0))
				gains.recruit = met
		gains["grown"] = Juniors.serve(self, result.get("served", []))
		gains.juniors = Juniors.welcome(self, land.id, result.get("juniors", {}), result.leader)
		if first:
			captured.append(land.id)
		Returns.choose(self, land.id)
	# Only now: the land just taken may have opened a step.
	for id: String in roster:
		if Cultivation.settle(self, id) and id != gains.recruit:
			gains.get_or_add("stages", {})[id] = stage_of(id)
	return gains


## Who has come to work here: each with a hall at a level, or with a work.
func attendants() -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in Catalog.attendants():
		if works.has(entry["with"]) or int(buildings.get(entry["with"], 0)) >= int(entry.get("level", 1)):
			found.append(entry.id)
	return found


## True the first time `key` is asked about.
func first_time(key: String) -> bool:
	if seen.has(key):
		return false
	seen.append(key)
	return true


# --- Saving -------------------------------------------------------------------

## JSON-safe state. The save adds its own schema_version.
func snapshot() -> Dictionary:
	return {
		"stones": stones, "herbs": herbs, "iron": iron, "pills": pills, "battles": battles, "training": training, "forms": forms.duplicate(), "party": party.duplicate(), "bonds": bonds.duplicate(), "tea_after": tea_after,
		"flasks": flasks.duplicate(), "flask": flask,
		"buildings": buildings.duplicate(), "roster": roster.duplicate(true), "guests": guests.duplicate(), "juniors": juniors.duplicate(true), "fallen": fallen.duplicate(true),
		"captured": captured.duplicate(), "treasures": treasures.duplicate(), "works": works.duplicate(), "seen": seen.duplicate(),
		"vows_kept": vows_kept.duplicate(true), "returns": returns.duplicate(), "heaven": heaven.duplicate(), "bowed": bowed.duplicate(),
		"rng": Det.save_state(rng),
	}


## A run from a snapshot that `problems` accepted.
static func from_snapshot(data: Dictionary) -> RefCounted:
	var run: RefCounted = load("res://scripts/rules/run.gd").new()
	for key in STORES + ["battles", "training", "tea_after"]:
		run.set(key, int(data[key]))
	for key in ["buildings", "roster", "guests", "captured", "treasures", "works", "seen", "vows_kept", "returns", "heaven", "bowed", "forms", "party", "bonds", "flasks", "juniors", "fallen"]:
		run.set(key, data[key].duplicate(true))
	run.flask = data.flask
	Det.load_state(run.rng, data.rng)
	return run


## Every shape problem in a snapshot; empty when it can be loaded.
static func problems(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var rules := DataRules.new(errors, "save")
	for key in STORES + ["battles"]:
		rules.integer_between(data, key, 0, MAX_COUNT)
	if rules.object(data, "buildings"):
		for id in Catalog.BUILDINGS:
			rules.integer_between(data.buildings, id, 0, Balance.integer("buildings.%s.max" % id))
	if rules.object(data, "roster"):
		if data.roster.is_empty():
			rules.fail("roster is empty")
		for id: String in data.roster:
			var at: RefCounted = rules.at("roster[%s]" % id)
			if Catalog.disciple(id).is_empty() or not data.roster[id] is Dictionary:
				at.fail("unknown disciple")
				continue
			var entry: Dictionary = data.roster[id]
			at.integer_between(entry, "realm", 0, Catalog.realms().size() - 1)
			at.integer_between(entry, "stage", 0, Catalog.realms()[clampi(int(entry.get("realm", 0)), 0, Catalog.realms().size() - 1)].marks.size())
			at.integer_between(entry, "temper", 0, Balance.integer("temper.max"))
			at.integer_between(entry, "qi", 0, MAX_COUNT)
			at.integer_between(entry, "kos", 0, MAX_COUNT)
			if not entry.get("dao") is String or (not entry.dao.is_empty() and Catalog.dao(id, entry.dao).is_empty()):
				at.fail("unknown dao")
			Edges.problems(at, id, entry)
	_known(rules, data, "guests", Catalog.disciple_ids())
	_known(rules, data, "captured", Catalog.territories().map(func(t: Dictionary) -> String: return t.id))
	_known(rules, data, "treasures", Catalog.treasure_ids())
	_known(rules, data, "works", Catalog.works().map(func(w: Dictionary) -> String: return w.id))
	_known(rules, data, "bowed", Catalog.officers().map(func(one: Dictionary) -> String: return one.id))
	rules.list(data, "seen")
	Training.problems(rules, data)
	Party.problems(rules, data)
	Bonds.problems(rules, data)
	Flasks.problems(rules, data)
	Juniors.problems(rules, data)
	Returns.problems(rules, data)
	Ascension.problems(rules, data)
	if not data.get("rng") is Dictionary or not Det.load_state(RandomNumberGenerator.new(), data.rng):
		rules.fail("rng must be a saved generator state")
	return errors


static func _known(rules: RefCounted, data: Dictionary, key: String, allowed: Array) -> void:
	if not rules.list(data, key):
		return
	for id: Variant in data[key]:
		if not allowed.has(id):
			rules.fail("%s names unknown %s" % [key, str(id)])
