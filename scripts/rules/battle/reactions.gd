extends RefCounted
## What happens when one element meets another on the same body. The first is
## used up and something breaks out round the spot: fire and frost make steam,
## wind carries fire to everyone near, wind breaks ice over those behind. They
## are worked out at the end of the tick, never in the middle of a blow, and
## carry no element, so none sets off another.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")


## Called as an element lands on `other`, before it takes hold. True when it met
## another: then it leaves no mark of its own.
static func meet(sim: RefCounted, other: RefCounted, by: Fighter) -> bool:
	var kind: String = ""
	if by.element == "wind":
		kind = "spread" if other.burn > 0.0 else ("shatter" if other.chill > 0.0 else "")
	elif (by.element == "fire" and other.chill > 0.0) or (by.element == "frost" and other.burn > 0.0):
		kind = "steam"
	if kind.is_empty():
		return false
	var heat: float = other.burn_rate
	other.chill = 0.0
	other.burn = 0.0
	# A hundred chilled soldiers in one blast of fire are a few clouds of steam.
	if sim.reacting.size() < int(sim.rules.reactions.most):
		sim.reacting.append({"kind": kind, "pos": other.pos, "dir": by.pos.direction_to(other.pos), "by": by, "heat": heat})
	return true


## One element of ours meets `first` on the ground at `at`.
static func set_off(sim: RefCounted, first: String, by: Fighter, at: Vector2) -> void:
	var kind: String = "steam"
	if by.element == "wind":
		kind = "spread" if first == "fire" else "shatter"
	sim.reacting.append({"kind": kind, "pos": at, "dir": by.pos.direction_to(at), "by": by, "heat": by.power * float(sim.rules.fire.share)})


static func tick(sim: RefCounted) -> void:
	if sim.reacting.is_empty():
		return
	var due: Array[Dictionary] = sim.reacting
	sim.reacting = [] as Array[Dictionary]
	for one in due:
		_break_out(sim, one)


static func _break_out(sim: RefCounted, one: Dictionary) -> void:
	var rule: Dictionary = sim.rules.reactions[one.kind]
	var at: Vector2 = one.pos
	var by: Fighter = one.by
	var reach: float = float(rule.radius)
	sim.emit("reaction", {"what": one.kind, "pos": at, "dir": one.dir, "radius": reach})
	for other: Trooper in sim.soldiers_near(at, reach) if sim.duel.is_empty() else []:
		if other.team == by.team or other.state == Trooper.DEAD or not _reached(rule, at, one.dir, other.pos):
			continue
		if one.kind == "spread":
			_light(sim, other, by, one.heat)
		var away: Vector2 = (other.pos - at).normalized() if other.pos != at else one.dir
		Crowd.wound(sim, other, by.power * float(rule.dmg), away * float(rule.push), float(rule.lift), by)
	for other: Fighter in sim.fighters:
		if other.team == by.team or not other.standing() or other.shielded or Challenge.watches(sim, other) or not _reached(rule, at, one.dir, other.pos):
			continue
		if one.kind == "spread":
			_light(sim, other, by, one.heat)
		var amount: float = by.power * float(rule.dmg)
		sim.emit("hit", {"pos": other.pos, "amount": amount, "who": other, "by": by, "element": "none", "big": true})
		sim._wound_officer(other, amount)


static func _reached(rule: Dictionary, at: Vector2, dir: Vector2, other: Vector2) -> bool:
	var apart: Vector2 = other - at
	if apart.length() > float(rule.radius):
		return false
	return not rule.has("angle") or apart.length() < 0.6 or absf(dir.angle_to(apart)) <= deg_to_rad(float(rule.angle)) * 0.5


static func _light(sim: RefCounted, other: RefCounted, by: Fighter, heat: float) -> void:
	other.burn = float(sim.rules.fire.seconds)
	other.burn_rate = maxf(heat, by.power * float(sim.rules.fire.share))
