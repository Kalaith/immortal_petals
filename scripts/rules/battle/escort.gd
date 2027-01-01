extends RefCounted
## Someone brought across alive (the "escort" job of jobs.gd). `escort` in
## territories.json holds who and the line of the road. They walk it while it is clear and
## she is near, stop short of what stands on it, and hide from what comes close.
## Never more than two soldiers turn on them at once, and nothing else can hurt
## them. Struck down, they are helped up by whoever stands beside them; the
## third time the battle is lost. At the end of the road it is won.
##
## They are battle_sim's `ward`, not one of its `fighters`. `way` holds {line,
## long, gone, falls, help, safe, after, threat, name, pace, hiding}.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")

## Ticks between two looks about.
const LOOK: int = 6


static func set_out(sim: RefCounted) -> void:
	var plan: Dictionary = sim.land.escort
	var info: Dictionary = Catalog.ward(plan.who)
	var one := Fighter.new()
	one.id = info.id
	one.name = info.name
	one.team = Fighter.OURS
	one.info = info
	one.max_hp = float(info.hp) * sqrt(sim.level)
	one.hp = one.max_hp
	one.speed = float(info.speed)
	one.awake = true
	var line := PackedVector2Array()
	for point: Array in plan.road:
		line.append(Balance.vec(point))
	sim.ward = one
	sim.way = {"line": line, "long": length(line), "gone": 0.0, "falls": 0, "help": 0.0, "safe": 0.0, "after": 0, "threat": null, "name": "", "pace": 0.0, "hiding": false}
	one.pos = line[0]
	one.prev = line[0]
	one.dir = line[0].direction_to(line[1])
	sim.commander.shielded = false


static func length(line: PackedVector2Array) -> float:
	var long: float = 0.0
	for index in line.size() - 1:
		long += line[index].distance_to(line[index + 1])
	return long


## The spot so many metres along the road.
static func along(sim: RefCounted, metres: float) -> Vector2:
	var line: PackedVector2Array = sim.way.line
	for index in line.size() - 1:
		var part: float = line[index].distance_to(line[index + 1])
		if metres <= part:
			return line[index].lerp(line[index + 1], maxf(metres, 0.0) / part)
		metres -= part
	return line[line.size() - 1]


static func tick(sim: RefCounted) -> void:
	var one: Fighter = sim.ward
	var way: Dictionary = sim.way
	var rule: Dictionary = sim.rules.escort
	one.time += sim.STEP
	one.prev = one.pos
	one.velocity = Vector2.ZERO
	way.safe = maxf(way.safe - sim.STEP, 0.0)
	if sim.ticks % LOOK == 0:
		_look(sim, one, way, rule)
	_send_riders(sim, way)
	if one.state == "down":
		_lie(sim, one, way, rule)
		return
	if way.hiding or way.threat != null or not sim.duel.is_empty() or not _with_her(sim, one, rule):
		way.pace = 0.0
		if way.threat == null:
			one.hp = minf(one.hp + one.max_hp * float(rule.mend) * sim.STEP, one.max_hp)
		return
	one.hp = minf(one.hp + one.max_hp * float(rule.mend) * sim.STEP, one.max_hp)
	# At a run to catch up, at a walk beside her.
	var wanted: float = one.speed if one.pos.distance_to(sim.hero.pos) > 7.0 or sim.hero.lightness > 0.2 else one.speed * 0.55
	way.pace = move_toward(way.pace, wanted, 9.0 * sim.STEP)
	way.gone += way.pace * sim.STEP
	one.pos = along(sim, way.gone)
	if one.pos != one.prev:
		one.dir = one.prev.direction_to(one.pos)
	one.velocity = one.dir * way.pace
	if way.gone >= way.long:
		sim._finish("won")


## Whether she is near enough to go on by: further off when she is ahead than
## when she has been left behind.
static func _with_her(sim: RefCounted, one: Fighter, rule: Dictionary) -> bool:
	var apart: Vector2 = sim.hero.pos - one.pos
	return sim.hero.standing() and apart.length() < float(rule.follow if apart.dot(one.dir) > 0.0 else rule.lead)


## Who is too close to the road just ahead, or to the one who walks it.
static func _look(sim: RefCounted, one: Fighter, way: Dictionary, rule: Dictionary) -> void:
	var shy: float = float(rule.shy)
	var ahead: Vector2 = along(sim, way.gone + float(rule.ahead))
	var best: float = INF
	way.threat = null
	way.after = 0
	way.name = ""
	way.hiding = false
	for foe: Fighter in sim.fighters:
		if foe.team == Fighter.THEIRS and foe.standing():
			best = _mind(way, one, ahead, foe.pos, foe.name, shy, best)
	for foe: Trooper in sim.troops:
		if foe.team == Fighter.OURS or foe.state == Trooper.DEAD:
			continue
		way.after += 1 if foe.target == one else 0
		if absf(foe.pos.y - one.pos.y) < 40.0:
			best = _mind(way, one, ahead, foe.pos, sim.camps[foe.camp].name, shy, best)


static func _mind(way: Dictionary, one: Fighter, ahead: Vector2, at: Vector2, name: String, shy: float, best: float) -> float:
	var near: float = at.distance_to(one.pos)
	if near > shy and at.distance_to(ahead) > shy:
		return best
	way.hiding = way.hiding or near < shy * 0.8
	if near < best:
		way.threat = at
		way.name = name
		return near
	return best


static func _lie(sim: RefCounted, one: Fighter, way: Dictionary, rule: Dictionary) -> void:
	if sim.hero.standing() and sim.hero.pos.distance_to(one.pos) < float(rule.reach):
		way.help += sim.STEP
	else:
		way.help = maxf(way.help - sim.STEP * 0.5, 0.0)
	if way.help >= float(rule.help):
		one.hp = one.max_hp * float(rule.health)
		one.enter("free")
		way.safe = float(rule.safe)
		sim.emit("ward_up", {"who": one})


## Companies that wait far out set off once the road so far has been walked.
static func _send_riders(sim: RefCounted, way: Dictionary) -> void:
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if float(camp.rides) < 0.0 or way.gone < float(camp.rides) or camp.taken:
			continue
		camp.rides = -1.0
		camp.awake = true
		for one: Trooper in sim.troops:
			if one.camp == index:
				one.marching = true
		sim.emit("riders", {"pos": camp.pos})


## Whether a soldier turns on the one she is bringing, and not on her.
static func draws(sim: RefCounted, one: Trooper) -> bool:
	if sim.ward == null or not sim.ward.standing() or sim.way.safe > 0.0 or one.kind in [Trooper.ARCHER, Trooper.DRUMMER]:
		return false
	if one.target == sim.ward:
		return one.pos.distance_to(sim.ward.pos) < float(sim.rules.escort.sought) * 1.3
	if sim.way.after >= int(sim.rules.escort.attackers) or one.pos.distance_to(sim.ward.pos) > minf(float(sim.rules.escort.sought), one.pos.distance_to(sim.hero.pos)):
		return false
	sim.way.after += 1
	return true


static func hurt(sim: RefCounted, amount: float) -> void:
	var one: Fighter = sim.ward
	if not one.standing() or sim.way.safe > 0.0 or not sim.outcome.is_empty():
		return
	one.hp -= amount
	sim.emit("ward_hurt", {"pos": one.pos})
	if one.hp > 0.0:
		return
	one.hp = 0.0
	one.enter("down")
	sim.way.help = 0.0
	sim.way.falls += 1
	var lost: bool = sim.way.falls > int(sim.rules.escort.falls)
	sim.emit("ward_down", {"who": one, "left": int(sim.rules.escort.falls) - int(sim.way.falls), "lost": lost})
	if lost:
		sim._finish("lost")


## How it stands with them: "down", "hides", "waits" (for her or the road) or "walks".
static func state(sim: RefCounted) -> String:
	if sim.ward.state == "down":
		return "down"
	return "hides" if sim.way.hiding else "walks" if sim.way.pace > 0.0 else "blocked" if sim.way.threat != null else "waits"
