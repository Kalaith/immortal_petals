extends RefCounted
## A junior disciple in danger. Badly hurt, she says so and leaves the fight: she
## strikes at nobody, nobody seeks her out, and she runs back along her company's
## road to the nearest place that is ours, a camp already taken or where they set
## out. There she stays until the battle is over.
##
## Her `plight` (trooper.gd) is "" while she fights, then "away", and "safe" once
## she is there. Numbers in balance.json `battle.peril`. She stays one of the
## simulation's `novices` all the while: that is the record of what became of her.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

## How near to the middle of a safe place is in it.
const THERE: float = 4.0
## Ticks between two looks at the way.
const LOOK: int = 12
## Seconds after which she is counted safe wherever she has got to.
const LONGEST: float = 90.0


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
	return true


static func _turn_back(sim: RefCounted, one: Trooper) -> void:
	_part(one, "away")
	_seek(sim, one)
	for other: Trooper in sim.troops:
		if other.target == one:
			other.target = null
	sim.emit("junior_leaves", {"id": one.junior, "pos": one.pos})


static func _part(one: Trooper, plight: String) -> void:
	one.plight = plight
	one.since = 0.0
	one.state = Trooper.WALK
	one.time = 0.0
	one.target = null
	one.follows = 0
	one.going_round = false
	one.burn = 0.0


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
