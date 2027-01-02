extends RefCounted
## Companies that take different roads. On a patrol of a land already held that
## says `companies`, the player may split those who go: each of two or three
## disciples then leads her share of the same soldiers and her own juniors along a
## road of her own, and the player leads one of them. Whoever is not played fights
## her way from camp to camp of her `camps`, as a sister does, and comes back to
## the player when nothing is left on her road, or when she is called back.
##
## `companies` in territories.json is [{road, camps: [ids]}], the leader's first;
## never the commander's seat. The simulation's `companies` is empty in every
## other battle and once everyone is together again, or one {who, road, orders
## (places in `camps`), back (called back)} for each; the one who is played always
## leads one. A soldier, a junior or a sister who has a `lead` stays with her,
## whoever is played: changing places moves nobody from one company to another.
##
## Health and spirit are the player's, and go with her (calls.gd). Nothing on the
## field can hurt the others; the soldiers they lose are lost.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")
const Party = preload("res://scripts/rules/party.gd")

## Further from her than this, what happens is another company's business.
const APART: float = 42.0
## How near she must come to the player to be one of her company again.
const JOINS: float = 9.0
## Metres about a camp within which a company is fighting for it.
const AT_IT: float = 14.0
## She waits for her soldiers when the most of them are further off than this.
const STRUNG_OUT: float = 13.0
const SIGHT: float = 18.0


# --- For the campaign ---------------------------------------------------------

## Into how many companies an expedition could split: 1 when it cannot.
static func most(run: RefCounted, land: String, leader: String, vows: Array = []) -> int:
	if not why_not(run, land, leader, vows).is_empty() or not Catalog.territory(land).has("companies"):
		return 1
	return mini(Catalog.territory(land).companies.size(), 1 + others(run, land, leader).size())


## Why an expedition has to go together, for the words `map_together_<reason>`:
## what its job is, or "first" in the first land, whatever else holds; or "held",
## "alone", "realm". "" when it can split, or when its land says nothing of it.
static func why_not(run: RefCounted, land: String, leader: String, vows: Array = []) -> String:
	var info: Dictionary = Catalog.territory(land)
	if info.has("job") or info.has("together"):
		return str(info.get("job", info.get("together", "")))
	if not info.has("companies"):
		return ""
	if not run.captured.has(land):
		return "held"
	if vows.has("alone"):
		return "alone"
	return "realm" if others(run, land, leader).is_empty() else ""


## Who would lead the other companies, in the order of the roads.
static func others(run: RefCounted, land: String, leader: String) -> Array:
	return Party.of(run, leader).filter(func(id: String) -> bool: return run.realm_of(id) >= int(Catalog.territory(land).needs.realm))


# --- Setting out --------------------------------------------------------------

## Last of all, when everybody of ours has been stood at the start.
static func set_out(sim: RefCounted, count: int) -> void:
	if count < 2 or not sim.land.has("companies"):
		return
	var heads: Array = [sim.hero]
	for one: Fighter in sim.fighters:
		if one.team != Fighter.OURS or one == sim.hero or one.friend:
			continue
		one.lead = sim.hero
		if heads.size() < mini(count, sim.land.companies.size()) and int(one.stats.realm) >= int(sim.land.needs.realm):
			heads.append(one)
	if heads.size() < 2:
		_together(sim)
		return
	for index in heads.size():
		var plan: Dictionary = sim.land.companies[index]
		var orders: Array = plan.camps.map(func(id: String) -> int: return sim.camps.find_custom(func(camp: Dictionary) -> bool: return camp.id == id))
		heads[index].lead = null
		sim.companies.append({"who": heads[index], "road": plan.road, "orders": orders, "back": false})
		if index > 0:
			_stand(sim, heads[index], sim.hero.pos + Vector2(8.0 if index % 2 else -8.0, 2.0))
	var dealt: int = 0
	for one: Trooper in sim.troops:
		if one.team != Fighter.OURS:
			continue
		if one.junior.is_empty():
			one.lead = heads[dealt % heads.size()]
			dealt += 1
		if one.lead != sim.hero:
			_stand(sim, one, one.lead.pos + Vector2.from_angle(one.slot) * 3.0)


static func _stand(sim: RefCounted, one: RefCounted, at: Vector2) -> void:
	one.pos = sim.keep_clear(at, 0.6)
	one.prev = one.pos


# --- Who is where -------------------------------------------------------------

## The company `one` leads, or {}.
static func of(sim: RefCounted, one: RefCounted) -> Dictionary:
	for entry: Dictionary in sim.companies:
		if entry.who == one:
			return entry
	return {}


## Whether a sister belongs to a company the player is not with.
static func away(sim: RefCounted, one: Fighter) -> bool:
	return not sim.companies.is_empty() and one != sim.hero and one.lead != sim.hero


## Whether a spot is too far off for what the player does to matter there.
static func far(sim: RefCounted, at: Vector2) -> bool:
	return not sim.companies.is_empty() and at.distance_squared_to(sim.hero.pos) > APART * APART


## The leader nearest to a spot, or null when everyone is together.
static func nearest(sim: RefCounted, at: Vector2) -> Fighter:
	var found: Fighter = null
	for entry: Dictionary in sim.companies:
		if found == null or entry.who.pos.distance_squared_to(at) < found.pos.distance_squared_to(at):
			found = entry.who
	return found


## Whose doing it is that a camp has fallen.
static func taker(sim: RefCounted, at: Vector2) -> Fighter:
	return sim.hero if sim.companies.is_empty() else nearest(sim, at)


## Whether a leader who is not played has come near enough to wake a camp.
static func wakes(sim: RefCounted, index: int, near: float) -> bool:
	return sim.companies.any(func(entry: Dictionary) -> bool: return entry.who != sim.hero and entry.who.pos.distance_to(sim.camps[index].pos) < near and Ways.walk_to_camp(sim, index, entry.who.pos) < near * 1.25)


## Whom an officer has to do with: the player, or a leader who is nearer.
static func foe(sim: RefCounted, one: Fighter) -> Fighter:
	return sim.hero if sim.companies.is_empty() else nearest(sim, one.pos)


## How far someone is from a leader, as far as can be told without a flood of her own.
static func walk(sim: RefCounted, from: Vector2, to: Fighter) -> float:
	if to == sim.hero:
		return Ways.walk_to_her(sim, from)
	var apart: float = from.distance_to(to.pos)
	return apart if Ways.straight(sim, from, to.pos) else maxf(apart * 1.5, 30.0)


## The camp a company makes for now, or -1 when its road is done.
static func target(sim: RefCounted, entry: Dictionary) -> int:
	for index: int in entry.orders:
		if not sim.camps[index].taken:
			return index
	return -1


## "led", "back" (on her way to the player), "fight" or "road".
static func state(sim: RefCounted, entry: Dictionary) -> String:
	var goal: int = target(sim, entry)
	if entry.who == sim.hero:
		return "led"
	if entry.back or goal < 0:
		return "back"
	return "fight" if entry.who.pos.distance_to(sim.camps[goal].pos) < float(sim.camps[goal].radius) + AT_IT else "road"


## Where to head from `from` to come to `lead`, by the road she is on herself.
static func way(sim: RefCounted, from: Vector2, lead: Fighter) -> Vector2:
	var entry: Dictionary = of(sim, lead)
	if lead == sim.hero or entry.is_empty() or state(sim, entry) == "back":
		return lead.pos if Ways.passable(sim, from, lead.pos) else _home(sim, from)
	return Ways.round_to_camp(sim, target(sim, entry), from, lead.pos)


## Where to head from any distance to come to the player: by way of the camp
## nearest to her, until she is near enough to be found herself.
static func _home(sim: RefCounted, from: Vector2) -> Vector2:
	if Ways.passable(sim, from, sim.hero.pos) or sim.ways.to_her(from) < INF:
		return Ways.round_to_her(sim, from, sim.hero.pos)
	var by: int = -1
	for index in sim.camps.size():
		# Only their own people ever walk to the bands on the road.
		if sim.camps[index].kind != "band" and (by < 0 or sim.ways.to_place(index, sim.hero.pos) < sim.ways.to_place(by, sim.hero.pos)):
			by = index
	return Ways.round_to_camp(sim, by, from, sim.camps[by].pos)


# --- As it goes on ------------------------------------------------------------

static func tick(sim: RefCounted) -> void:
	for entry: Dictionary in sim.companies.duplicate():
		if state(sim, entry) == "back" and Ways.walk_to_her(sim, entry.who.pos) < JOINS:
			_join(sim, entry)


## She and hers are part of the player's company from now on.
static func _join(sim: RefCounted, entry: Dictionary) -> void:
	sim.companies.erase(entry)
	entry.who.lead = sim.hero
	for one: RefCounted in sim.troops + sim.fighters:
		if one.lead == entry.who and (one is Fighter or one.junior.is_empty()):
			one.lead = sim.hero
	sim.emit("company_joined", {"who": entry.who})
	if sim.companies.size() == 1:
		_together(sim)


static func _together(sim: RefCounted) -> void:
	sim.companies.clear()
	for one: RefCounted in sim.troops + sim.fighters:
		if one is Fighter or one.junior.is_empty():
			one.lead = null


## Walks a leader who is not played along her road. True while she does nothing
## else: with somebody at hand to fight, `engaged`, she fights.
static func march(sim: RefCounted, one: Fighter, engaged: bool) -> bool:
	var entry: Dictionary = of(sim, one)
	var back: bool = state(sim, entry) == "back"
	if engaged and not back:
		return false
	var to: Vector2
	if back:
		to = _home(sim, one.pos)
	else:
		var camp: int = target(sim, entry)
		to = Ways.round_to_camp(sim, camp, one.pos, sim.camps[camp].pos)
	var pace: float = one.speed * (1.0 if back else 0.25 if _strung_out(sim, one) else 0.8)
	var apart: Vector2 = to - one.pos
	# Roads are laid round cliffs, not round a cart: whoever has run up against
	# one goes round it.
	if one.velocity.length() > 2.0 and one.pos.distance_to(one.prev) < one.velocity.length() * sim.STEP * 0.5:
		if one.sidles <= 0.0:
			# Up against it again at once: that was the wrong side to go round by.
			one.side = -one.side if one.sidles > -1.0 else one.side
			one.sidles = 0.6
	one.sidles = maxf(one.sidles - sim.STEP, -1.0)
	if one.sidles > 0.0:
		apart = apart.rotated(1.25 * one.side)
	one.velocity = one.velocity.move_toward(apart.normalized() * pace if apart.length() > 0.8 else Vector2.ZERO, 40.0 * sim.STEP)
	if one.velocity.length() > 0.5:
		one.dir = sim._turn(one.dir, one.velocity.normalized(), 8.0 * sim.STEP)
	return true


static func _strung_out(sim: RefCounted, one: Fighter) -> bool:
	if sim.ticks % 20 == 0:
		var hers: Array = sim.troops.filter(func(other: Trooper) -> bool: return other.lead == one and other.state != Trooper.DEAD and other.plight.is_empty())
		var behind: int = hers.filter(func(other: Trooper) -> bool: return other.pos.distance_squared_to(one.pos) > STRUNG_OUT * STRUNG_OUT).size()
		one.waits = behind * 2 > hers.size()
	return one.waits


## Calls everybody back, or sends them on again if they were coming already.
static func rally(sim: RefCounted) -> bool:
	var out: Array = sim.companies.filter(func(entry: Dictionary) -> bool: return entry.who != sim.hero and target(sim, entry) >= 0)
	if out.is_empty() or not sim.outcome.is_empty():
		return false
	var back: bool = out.any(func(entry: Dictionary) -> bool: return not entry.back)
	for entry: Dictionary in out:
		entry.back = back
	sim.emit("rallied", {"back": back})
	return true


## Who leads the company after the player's own, in the order of the roads; or the
## one where a junior is down.
static func next(sim: RefCounted) -> Fighter:
	var urgent: Fighter = load("res://scripts/rules/battle/peril.gd").calls_for(sim)
	if urgent != null:
		return urgent
	var here: int = sim.companies.find(of(sim, sim.hero))
	return null if sim.companies.size() < 2 else sim.companies[(here + 1) % sim.companies.size()].who


## The player leads another company now: the one she left goes on by itself.
static func changed(sim: RefCounted) -> void:
	if sim.companies.is_empty():
		return
	sim.locked = null
	for entry: Dictionary in sim.companies:
		if entry.who == sim.hero:
			entry.back = false


static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = []
	if (land.has("job") or land.has("together")) and not Text.has("map_together_" + str(land.get("job", land.get("together")))):
		found.append("no words for why it is fought together")
	if not land.has("companies"):
		return found
	if land.has("job") or land.has("together") or land.get("roads", []).is_empty():
		found.append("only a land of strongholds with roads can be split between companies")
	if land.companies.size() < 2 or land.companies.size() > 3:
		found.append("two or three companies")
	var there: Dictionary = {}
	for hold: Dictionary in land.strongholds + land.get("outposts", []):
		there[hold.id] = hold
	var seen: Array = []
	for plan: Dictionary in land.companies:
		if str(plan.get("road", "")).is_empty() or plan.get("camps", []).is_empty():
			found.append("every company needs a road and camps to take")
		for id: Variant in plan.get("camps", []):
			if not there.has(id) or seen.has(id):
				found.append("companies name %s, unknown or twice" % str(id))
			elif there[id].get("holds", "") in ["bell", "relief"]:
				found.append("%s cannot be left to a company" % id)
			seen.append(id)
	return found
