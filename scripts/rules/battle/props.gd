extends RefCounted
## What stands about in the camps and can be used once: oil jars that burst and
## braziers that tip their fire over. A blow from either side sets them off and
## the fire spares nobody, but no officer falls to one alone. Also where a
## thrown soldier comes down: against a wall or in the river is for good.
##
## Props are dictionaries {kind, pos, used, by} in the simulation's `props`.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")

const BODY: float = 0.6


static func stand(sim: RefCounted) -> void:
	for entry: Dictionary in sim.land.get("props", []):
		sim.props.append({"kind": entry.kind, "pos": Vector2(entry.pos[0], entry.pos[1]), "used": false, "by": null})


## A blow of any fighter over the ground it covers. What it knocks over goes off
## at the end of the tick.
static func sweep(sim: RefCounted, one: Fighter, hit: Dictionary, reach: float) -> void:
	for prop: Dictionary in sim.props:
		if not prop.used and prop.by == null and sim.covers(hit, one.pos, one.dir, prop.pos, BODY, reach):
			prop.by = one


static func touch(sim: RefCounted, one: Fighter, at: Vector2, wide: float) -> void:
	for prop: Dictionary in sim.props:
		if not prop.used and prop.by == null and at.distance_to(prop.pos) < wide + BODY:
			prop.by = one


static func tick(sim: RefCounted) -> void:
	# Told off first: a jar set off by another goes up a tick later.
	for prop: Dictionary in sim.props.filter(func(one: Dictionary) -> bool: return one.by != null and not one.used):
		_go_off(sim, prop)


static func _go_off(sim: RefCounted, prop: Dictionary) -> void:
	prop.used = true
	var by: Fighter = prop.by
	prop.by = null
	var rule: Dictionary = sim.rules.props[prop.kind]
	var at: Vector2 = prop.pos
	var wide: float = float(rule.radius)
	sim.emit("prop", {"what": prop.kind, "pos": at, "radius": wide})
	for other: Dictionary in sim.props:
		if not other.used and other.by == null and other.pos.distance_to(at) < wide:
			other.by = by
	for other: Fighter in sim.fighters:
		if not other.standing() or other.shielded or other.pos.distance_to(at) > wide + other.radius:
			continue
		if other.is_hero:
			sim.hurt_hero(other.max_hp * float(rule.hero), other.pos - at, float(rule.push), prop.kind)
		elif other.team == Fighter.THEIRS:
			var amount: float = minf(other.max_hp * float(rule.officer), other.hp - 1.0)
			if amount > 0.0:
				sim.emit("hit", {"pos": other.pos, "amount": amount, "who": other, "by": by, "element": "fire", "big": true})
				sim._wound_officer(other, amount)
	# In a duel those who watch stand clear.
	if sim.duel.is_empty():
		for other: Trooper in sim.troops:
			if other.state != Trooper.DEAD and other.pos.distance_to(at) <= wide:
				Crowd.wound(sim, other, float(rule.soldier) * sim.level, at.direction_to(other.pos) * float(rule.push), float(rule.lift), by)
	if sim.patches.size() >= int(sim.rules.patches.most):
		sim.patches.remove_at(0)
	sim.patches.append({"pos": at, "radius": float(rule.fire), "element": "fire", "left": float(rule.seconds), "age": 0.0, "both": true})


static func in_river(sim: RefCounted, at: Vector2) -> bool:
	if not sim.land.has("river"):
		return false
	return absf(at.y - float(sim.land.river[0]) - sin(at.x * 0.07) * 3.0) < float(sim.land.river[1]) * 0.8


## A thrown soldier has come from `wanted` to `got`: true when it is for good.
static func stopped(sim: RefCounted, one: Trooper, wanted: Vector2, got: Vector2) -> bool:
	# Off a causeway even a light shove is enough.
	var lake: bool = sim.ground != null and sim.ground.shut in ["lake", "cloud"]
	if one.kind == Trooper.VILLAGER or one.state != Trooper.TUMBLE or one.velocity.length() < float(sim.rules.props["shove" if lake else "hard"]):
		return false
	var how: String = ""
	if wanted.abs() < sim.half and (got - wanted).dot(one.velocity.normalized()) < -0.02:
		# A body is stopped a little before the edge itself: what lies beyond it counts.
		how = ("cloud" if sim.ground != null and sim.ground.shut == "cloud" else "river") if sim.ground != null and sim.ground.kind_at(wanted + one.velocity.normalized() * 0.6) == "water" else "wall"
	elif one.height <= 0.0 and one.time > 0.1 and in_river(sim, got):
		how = "river"
	if how.is_empty():
		return false
	sim.emit("thrown_down", {"pos": got, "how": how})
	return true
