extends RefCounted
## A junior disciple in danger. Badly hurt, she says so and leaves the fight: she
## strikes at nobody, nobody seeks her out, and she runs back along her company's
## road to the nearest place that is ours, a camp already taken or where they set
## out. There she sits and slowly gets better, says a word to whoever is played
## when they come by, and once she is well enough runs back to her mentor. That
## happens once in a battle: hurt again she stays there until it is over.
##
## Struck down all the same, she lies where she fell for `window` seconds. Whoever
## is played, or her own mentor, helps her up by standing by her for a moment, and
## then she goes back out of harm's way, and fights no more that day; a mentor left to herself comes for her when
## she is near. Time stands still for it in a duel, when nobody could come. Where
## the way to her was too long from the start, or shut, for whoever is played and
## for her mentor, whom the player could lead instead, she is never lost by it.
##
## Her `plight` (trooper.gd) is "" while she fights, "away" on her way back, "safe"
## once she is there, "down", and "left" when nobody came in time. Numbers in
## balance.json `battle.peril`. She stays one of the simulation's `novices` all the
## while: that is the record of what became of her.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

## How near to the middle of a safe place is in it.
const THERE: float = 4.0
## Ticks between two looks at the way.
const LOOK: int = 12
## Seconds after which she is counted safe wherever she has got to.
const LONGEST: float = 90.0
## The share of the time left that the way to her may take, for it to count as one
## that somebody could have gone.
const ENOUGH: float = 0.6
## Metres within which she speaks to whoever is played, and seconds for which her
## words stand over her and before she has something else to say.
const SPEAKS: float = 8.0
const WORDS: float = 4.0
const QUIET: float = 9.0


static func set_out(sim: RefCounted) -> void:
	if sim.ground != null and not sim.novices.is_empty():
		sim.way_home = sim.ways.lay(Balance.vec(sim.land.start))


## Once a tick for each who is on her feet, before she looks for a fight. True
## when she is not to have one.
static func leaves(sim: RefCounted, one: Trooper) -> bool:
	if one.plight.is_empty():
		if one.hp > one.full * float(sim.rules.peril.at):
			return false
		_turn_back(sim, one)
	if one.plight == "away":
		_run(sim, one)
	else:
		one.velocity = Vector2.ZERO
		if one.plight == "left":
			one.since += sim.STEP
		elif one.plight == "safe":
			return not _rest(sim, one)
	return true


## Whether this rest ends with her back in the fight.
static func comes_back(one: Trooper) -> bool:
	return not one.saved and not one.returned


## She gets her breath back. True once she is up and on her way to her mentor.
static func _rest(sim: RefCounted, one: Trooper) -> bool:
	one.speaking = maxf(one.speaking - sim.STEP, 0.0)
	one.quiet = maxf(one.quiet - sim.STEP, 0.0)
	if one.quiet <= 0.0 and sim.duel.is_empty() and one.pos.distance_to(sim.hero.pos) < SPEAKS:
		one.said += 1
		one.speaking = WORDS
		one.quiet = WORDS + QUIET
	if not comes_back(one):
		return false
	var enough: float = one.full * float(sim.rules.peril.again)
	one.hp = maxf(one.hp, minf(one.hp + one.full * float(sim.rules.peril.recover) * sim.STEP, enough))
	if one.hp < enough or not sim.duel.is_empty() or not one.mentor.standing():
		return false
	_part(sim, one, "")
	one.returned = true
	one.speaking = 0.0
	sim.emit("junior_returns", {"id": one.junior, "pos": one.pos})
	return true


## Nobody strikes at one who is down, nor at one who has been helped up.
static func beyond_harm(one: Trooper) -> bool:
	return one.saved or one.plight in ["safe", "down", "left"]


static func fall(sim: RefCounted, one: Trooper) -> void:
	_part(sim, one, "down")
	one.hp = 0.0
	one.helped = 0.0
	one.fair = _within_reach(sim, one)
	one.height = 0.0
	one.rise = 0.0
	one.lean = 0.0
	one.lean_was = 0.0
	sim.emit("junior_down", {"id": one.junior, "pos": one.pos})


## The time of those who are down, and the help they get.
static func tick(sim: RefCounted) -> void:
	for one: Trooper in sim.novices:
		if one.plight != "down":
			continue
		var by: Fighter = _helper(sim, one)
		if by != null:
			one.helped += sim.STEP
			if one.helped >= float(sim.rules.peril.help):
				_raise(sim, one, by)
			continue
		one.helped = maxf(one.helped - sim.STEP * 0.5, 0.0)
		if not sim.duel.is_empty() or not sim.hero.standing():
			continue
		one.since += sim.STEP
		if not one.fair and (sim.ticks + one.slot) % LOOK == 0:
			one.fair = _within_reach(sim, one)
		if one.since >= float(sim.rules.peril.window):
			one.plight = "left"
			sim.emit("junior_missed", {"id": one.junior, "pos": one.pos, "fair": one.fair})


## Whether whoever is played, or her mentor, has time enough to come to her.
static func _within_reach(sim: RefCounted, one: Trooper) -> bool:
	return [sim.hero, one.mentor].any(func(who: Fighter) -> bool: return who.standing() and Companies.walk(sim, one.pos, who) < who.speed * left(sim, one) * ENOUGH)


## Whose company she belongs to, or null while they are all together.
static func company(sim: RefCounted, one: Trooper) -> Fighter:
	if sim.companies.is_empty():
		return null
	return one.mentor if one.mentor == sim.hero or not Companies.of(sim, one.mentor).is_empty() else one.mentor.lead


## Who should come to her: whoever is played, or who leads her company, by which
## of them is nearer. Null while they are all together.
static func nearest(sim: RefCounted, one: Trooper) -> Fighter:
	var head: Fighter = company(sim, one)
	if head == null or one.pos.distance_to(sim.hero.pos) < one.pos.distance_to(head.pos):
		return null if head == null else sim.hero
	return head


## Who leads the company, not the player's own, where somebody is down and can
## still be come to: the one with the least time left. Null when there is none, or
## when whoever is played is nearer to her than they are.
static func calls_for(sim: RefCounted) -> Fighter:
	var found: Fighter = null
	var least: float = INF
	for one: Trooper in sim.novices:
		if one.plight == "down" and left(sim, one) < least and not nearest(sim, one) in [null, sim.hero]:
			least = left(sim, one)
			found = company(sim, one)
	return found


## What the campaign needs to know of those who were hurt: id -> "back" (she left
## in time), "helped", "cut" (down when the battle ended), "missed", or "lost": she
## whom nobody reached in time may die of it. Asked again, it says the same.
static func outcomes(sim: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	for one: Trooper in sim.novices:
		if not one.plight.is_empty():
			found[one.junior] = "helped" if one.saved else {"down": "cut", "left": "lost" if one.fair and dies(sim, one) else "missed"}.get(one.plight, "back")
	return found


## Settled by the battle's seed and who she is alone: how the rest of it went, or
## how often this is asked, changes nothing, and nothing else is changed by it.
static func dies(sim: RefCounted, one: Trooper) -> bool:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([sim.rng.seed, one.junior])
	return dice.randf() < float(sim.rules.peril.fatal)


## Seconds left to come to her.
static func left(sim: RefCounted, one: Trooper) -> float:
	return maxf(float(sim.rules.peril.window) - one.since, 0.0)


static func _helper(sim: RefCounted, one: Trooper) -> Fighter:
	for who: Fighter in [sim.hero, one.mentor]:
		if who.standing() and who.pos.distance_to(one.pos) < float(sim.rules.peril.reach) and Ways.straight(sim, who.pos, one.pos):
			return who
	return null


static func _raise(sim: RefCounted, one: Trooper, by: Fighter) -> void:
	one.saved = true
	one.hp = one.full * float(sim.rules.peril.at)
	_part(sim, one, "away")
	_seek(sim, one)
	sim.emit("junior_rescued", {"id": one.junior, "pos": one.pos, "by": by.id})


## A mentor nobody plays leaves what she is doing for a pupil who is down close by.
static func goes_to(sim: RefCounted, who: Fighter) -> bool:
	for one: Trooper in sim.novices:
		if one.plight != "down" or one.mentor != who or who.pos.distance_to(one.pos) > float(sim.rules.peril.goes) or not Ways.passable(sim, who.pos, one.pos):
			continue
		var apart: Vector2 = one.pos - who.pos
		var there: bool = apart.length() < float(sim.rules.peril.reach) * 0.6
		who.velocity = Vector2.ZERO if there else apart.normalized() * who.speed * 1.2
		if apart.length() > 0.1:
			who.dir = sim._turn(who.dir, apart.normalized(), 9.0 * sim.STEP)
		return true
	return false


static func _turn_back(sim: RefCounted, one: Trooper) -> void:
	_part(sim, one, "away")
	_seek(sim, one)
	sim.emit("junior_leaves", {"id": one.junior, "pos": one.pos})


## Out of the fight, or on to what comes next: whoever was after her lets her be.
static func _part(sim: RefCounted, one: Trooper, plight: String) -> void:
	one.plight = plight
	one.since = 0.0
	one.state = Trooper.WALK
	one.time = 0.0
	one.target = null
	one.follows = 0
	one.going_round = false
	one.burn = 0.0
	one.velocity = Vector2.ZERO
	for other: Trooper in sim.troops:
		if other.target == one:
			other.target = null


## The nearest place of ours by road: a camp, or where they set out (-1).
static func _seek(sim: RefCounted, one: Trooper) -> void:
	one.rally = Balance.vec(sim.land.start)
	one.rally_by = -1
	var best: float = _home(sim, one)
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if not camp.taken or camp.kind == "band":
			continue
		var far: float = Ways.walk_to_camp(sim, index, one.pos)
		if far < best:
			best = far
			one.rally = camp.pos
			one.rally_by = index
	if best == INF:
		# A gate has opened since the way back was laid.
		sim.way_home = sim.ways.lay(one.rally)
	one.corner = one.rally


static func _home(sim: RefCounted, one: Trooper) -> float:
	var apart: float = one.pos.distance_to(one.rally)
	return apart if sim.ground == null else maxf(sim.ways.far(sim.way_home, one.pos), apart)


static func _run(sim: RefCounted, one: Trooper) -> void:
	one.since += sim.STEP
	# A hall may stand in the middle of a camp: its yard will do.
	var near: float = THERE if one.rally_by < 0 else maxf(float(sim.camps[one.rally_by].radius) * 0.6, THERE)
	if one.pos.distance_to(one.rally) < near or one.since > LONGEST:
		one.plight = "safe"
		one.velocity = Vector2.ZERO
		sim.emit("junior_safe", {"id": one.junior, "pos": one.pos})
		return
	if (sim.ticks + one.slot) % LOOK == 0 or one.pos.distance_squared_to(one.corner) < 1.5:
		if Ways.passable(sim, one.pos, one.rally):
			one.corner = one.rally
		else:
			one.corner = sim.ways._next(sim.way_home if one.rally_by < 0 else sim.ways.places[one.rally_by], one.pos)
	var way: Vector2 = one.pos.direction_to(one.corner)
	# Run up against a rock or an edge, she tries one way round it, then the other.
	if one.sidles <= 0.0 and one.velocity.length() > 2.0 and one.pos.distance_to(one.prev_step) < one.velocity.length() * sim.STEP * 0.4:
		one.sidles = 0.5
		one.side = -one.side
	one.prev_step = one.pos
	if one.sidles > 0.0:
		one.sidles -= sim.STEP
		way = way.rotated(1.25 * one.side)
	one.dir = way if one.dir.dot(way) < -0.95 else one.dir.lerp(way, 0.16).normalized()
	one.velocity = one.velocity.lerp(way * one.mentor.speed * float(sim.rules.peril.pace), 0.15)
