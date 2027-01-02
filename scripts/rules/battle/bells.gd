extends RefCounted
## Bells that hold a village (`holds: "bell"` on a stronghold, `villagers` for
## how many). The stronghold is held until its bell is broken, however few
## guards are left. In a land whose whole job is bells that is all there is to
## it; elsewhere a bell may have a captain too, who must fall as well. One that
## `drains` takes a share of her spirit at every toll she stands near.
##
## Villagers fight for the bell without knowing it. One who falls lies where
## they fell and gets up again at the next toll, and counts for nothing: no
## kill, no spirit, no streak. Nobody of them ever dies. Once the bell is broken
## they sit down and look about them.
##
## The simulation's `bells` are {camp, pos, hp, max, clock, broken}. Its `folk`
## are those out of the fight, whom nothing can touch: lying (DEAD) or sitting
## (WALK). `rest` and `driven` of one lying tell how long until they rise.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")

## What a blow must reach to ring it, and what nobody can walk through.
const BODY: float = 1.5
const SOLID: float = 1.1


static func stand(sim: RefCounted) -> void:
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if camp.holds == "bell":
			var full: float = float(sim.rules.bells.hp) * sim.level
			sim.bells.append({"camp": index, "pos": camp.pos, "hp": full, "max": full, "clock": 0.0, "broken": false, "quiet": false, "unguarded": false})
			sim.solids.append(Vector3(camp.pos.x, camp.pos.y, SOLID))


static func gather(sim: RefCounted) -> void:
	for bell: Dictionary in sim.bells:
		var camp: Dictionary = sim.camps[bell.camp]
		for step in int(camp.villagers):
			# Among the guards and out past them, where the houses are.
			var out: float = float(camp.radius) * sqrt(lerpf(0.25, 1.7, (step + 0.5) / int(camp.villagers)))
			var one: Trooper = Crowd._enlist(sim, Fighter.THEIRS, camp.pos + Vector2.from_angle(step * 2.39996 + 1.0) * out, false)
			one.kind = Trooper.VILLAGER
			one.camp = bell.camp
			_mend(sim, one)


static func _mend(sim: RefCounted, one: Trooper) -> void:
	one.hp = float(sim.rules.troop.villager.hp) * sim.level
	one.burn = 0.0
	one.chill = 0.0
	one.driven = 0.0
	one.height = 0.0
	one.rise = 0.0
	one.lean = 0.0
	one.lean_was = 0.0
	one.lean_to = 0.0
	one.velocity = Vector2.ZERO
	one.target = null
	one.thrown_by = null
	one.time = 0.0


## The bell a stronghold is held by; {} when it has none.
static func of(sim: RefCounted, camp: int) -> Dictionary:
	for bell: Dictionary in sim.bells:
		if bell.camp == camp:
			return bell
	return {}


## A blow of hers or a sister's over the ground it covers.
static func sweep(sim: RefCounted, one: Fighter, hit: Dictionary, reach: float) -> void:
	for bell: Dictionary in sim.bells if one.team == Fighter.OURS else []:
		if not bell.broken and sim.covers(hit, one.pos, one.dir, bell.pos, BODY, reach):
			_ring(sim, bell, one, hit)


## The same for something thrown, once for each bell it touches.
static func touch(sim: RefCounted, shot: Dictionary) -> void:
	if sim.bells.is_empty() or shot.arrow or shot.owner.team != Fighter.OURS:
		return
	for bell: Dictionary in sim.bells:
		var name: String = "rang_%d" % bell.camp
		if not bell.broken and not shot.has(name) and shot.pos.distance_to(bell.pos) < float(shot.width) * 0.5 + BODY:
			shot[name] = true
			_ring(sim, bell, shot.owner, shot.hit)


static func _ring(sim: RefCounted, bell: Dictionary, one: Fighter, hit: Dictionary) -> void:
	var amount: float = one.power * float(hit.dmg) * Calls.strength(sim, one, false)
	bell.hp = maxf(bell.hp - amount, 0.0)
	sim.camps[bell.camp].awake = true
	sim.emit("bell_struck", {"pos": bell.pos, "amount": amount, "by": one, "big": float(hit.dmg) >= 1.6})
	sim._reward(one, float(sim.rules.spirit_officer))
	if bell.hp <= 0.0:
		bell.broken = true
		sim.emit("bell_broken", {"pos": bell.pos, "camp": bell.camp})


static func tick(sim: RefCounted) -> void:
	if sim.bells.is_empty() or not sim.outcome.is_empty():
		return
	for bell: Dictionary in sim.bells:
		if bell.broken or not sim.camps[bell.camp].awake or not sim.duel.is_empty():
			continue
		bell.clock += sim.STEP
		if bell.clock >= float(sim.rules.bells.beat):
			bell.clock = 0.0
			sim.emit("toll", {"pos": bell.pos, "camp": bell.camp})
			_drain(sim, bell)
			for one: Trooper in sim.folk:
				if one.camp == bell.camp and one.state == Trooper.DEAD and one.driven <= 0.0:
					# The sound reaches the near ones first.
					one.driven = 1.0
					one.rest = one.pos.distance_to(bell.pos) / float(sim.rules.bells.speed)
	var up: Array[Trooper] = []
	for one: Trooper in sim.folk:
		one.prev = one.pos
		one.time += sim.STEP
		if one.state == Trooper.DEAD and one.driven > 0.0:
			one.rest -= sim.STEP
			if one.rest <= 0.0:
				up.append(one)
	for one: Trooper in up:
		sim.folk.erase(one)
		_mend(sim, one)
		one.state = Trooper.WALK
		one.rest = sim.rng.randf_range(0.8, 2.0)
		sim.troops.append(one)
	if not up.is_empty():
		sim.emit("risen_folk", {"count": up.size()})


static func _drain(sim: RefCounted, bell: Dictionary) -> void:
	var near: float = float(sim.camps[bell.camp].radius) + float(sim.rules.bells.hears)
	if not sim.camps[bell.camp].drains or sim.hero.spirit <= 0.0 or sim.hero.pos.distance_to(bell.pos) > near:
		return
	sim.hero.spirit *= 1.0 - float(sim.rules.bells.drain)
	sim.emit("drained", {"pos": sim.hero.pos})


## One who has come to rest where they fell. They stay there, out of reach.
static func lay(sim: RefCounted, one: Trooper) -> void:
	_mend(sim, one)
	sim.folk.append(one)
	if sim.camps[one.camp].taken or of(sim, one.camp).broken:
		_sit(sim, one)


static func _sit(sim: RefCounted, one: Trooper) -> void:
	one.state = Trooper.WALK
	one.driven = 0.0
	# Each in their own time.
	one.rest = sim.rng.randf_range(0.0, 1.0)


## Its captain was beaten fairly while it still hangs: the guards keep to that,
## and only the bell is left, with those it rings for.
static func stand_down(sim: RefCounted, camp: int) -> void:
	var bell: Dictionary = of(sim, camp)
	if sim.camps[camp].honour and not bell.unguarded:
		bell.unguarded = true
		Crowd.rout(sim, camp)


## The bell is broken: nobody of theirs has anything left to fight for.
static func let_go(sim: RefCounted, camp: int) -> void:
	var bell: Dictionary = of(sim, camp)
	if bell.is_empty() or bell.quiet:
		return
	bell.quiet = true
	for one: Trooper in sim.folk:
		if one.camp == camp:
			_sit(sim, one)
	for one: Trooper in sim.troops:
		if one.camp == camp and one.kind == Trooper.VILLAGER and one.state != Trooper.DEAD:
			_mend(sim, one)
			_sit(sim, one)
			sim.folk.append(one)
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.camp != camp or one.kind != Trooper.VILLAGER or one.state == Trooper.DEAD)


## A collector's blow that takes its share: she has less spirit, and he is the
## better for it.
static func tithe(sim: RefCounted, by: Fighter, hit: Dictionary) -> void:
	if not hit.has("tithe") or sim.hero.spirit <= 0.0:
		return
	var taken: float = sim.hero.spirit * float(hit.tithe)
	sim.hero.spirit -= taken
	by.hp = minf(by.hp + by.max_hp * float(sim.rules.bells.tithe) * taken / float(sim.rules.spirit_max), by.max_hp)
	sim.emit("tithed", {"who": by, "pos": sim.hero.pos})


static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var bells: Array = land.strongholds.filter(func(hold: Dictionary) -> bool: return hold.get("holds", "") == "bell")
	var only: bool = land.get("job", "") == "bells"
	if only and bells.is_empty():
		found.append("a land whose job is bells has bells")
	for hold: Dictionary in bells:
		if (only and hold.has("captain")) or hold.get("ring", false) or hold.get("optional", false):
			found.append("the bell at %s is in place of a captain, a ring or a choice" % hold.name)
		if int(hold.get("villagers", 0)) < 1:
			found.append("nobody lives at " + str(hold.name))
	return found
