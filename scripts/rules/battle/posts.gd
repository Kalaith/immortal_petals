extends RefCounted
## Outposts and gates. An outpost is a small camp on a road, without a captain,
## that nobody has to take; each `gives` one thing when it falls:
##   gate      a gate that bars a road swings open (`gates`: {at, opens})
##   allies    friends who wait nearby join her
##   healing   she is healed as by a stronghold
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Layout = preload("res://scripts/rules/battle/layout.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

const GIVES: Array[String] = ["gate", "allies", "healing"]


## Shuts every gate of the land, before anyone is stood in it.
static func shut_gates(sim: RefCounted) -> void:
	for gate: Dictionary in sim.land.get("gates", []):
		var made: Dictionary = place_gate(sim.land, gate)
		made.merge({"opens": gate.opens, "open": false, "bar": sim.ground.bar(made.pos, made.dir, made.width)})
		sim.gates.append(made)


## {pos, dir (along the road), width}: across the road it stands on.
static func place_gate(land: Dictionary, gate: Dictionary) -> Dictionary:
	var at: Vector2 = Balance.vec(gate.at)
	var found: Dictionary = {"pos": at, "dir": Vector2.DOWN, "width": 12.0}
	var best: float = INF
	for road: Dictionary in land.get("roads", []):
		for index in road.points.size() - 1:
			var a: Vector2 = Balance.vec(road.points[index])
			var b: Vector2 = Balance.vec(road.points[index + 1])
			var far: float = Ground.to_line(at, a, b)
			if far < best:
				best = far
				found.dir = a.direction_to(b)
				found.width = float(road.width)
	return found


## An outpost has fallen: a little of everything, and what it was worth taking for.
static func fall(sim: RefCounted, camp: Dictionary) -> void:
	var rule: Dictionary = sim.rules.outpost
	sim.heal(float(rule.gift_heal if camp.gives == "healing" else rule.heal))
	sim.add_spirit(float(rule.spirit))
	Crowd.muster_allies(sim, int(rule.gift_allies if camp.gives == "allies" else rule.allies), Layout.way_in(sim, camp))
	for gate: Dictionary in sim.gates:
		if gate.opens == camp.id:
			open_gate(sim, gate)


static func open_gate(sim: RefCounted, gate: Dictionary) -> void:
	if gate.open:
		return
	gate.open = true
	sim.ground.unbar(gate.bar)
	sim.ways.changed(gate.pos, gate.width)
	sim.emit("gate_open", {"pos": gate.pos})


## The name of whoever must fall before a gate opens.
static func keeper(sim: RefCounted, gate: Dictionary) -> String:
	for place: Dictionary in sim.camps + sim.sides:
		if place.get("id", "") == gate.opens:
			return place.name
	return ""


## The camp to make for next: the nearest still needed that can be walked to,
## or an outpost whose gate stands in the way of the rest. -1 when none is left.
static func errand(sim: RefCounted) -> int:
	var found: int = -1
	for needed: bool in [true, false]:
		var best: float = INF
		for index in sim.camps.size():
			var camp: Dictionary = sim.camps[index]
			if camp.taken or (camp.kind == "seat" and sim.camps_left() > 0):
				continue
			var wanted: bool = camp.kind in ["stronghold", "seat"] and not camp.optional
			if wanted != needed or (not needed and camp.gives != "gate"):
				continue
			var far: float = Ways.walk_to_camp(sim, index, sim.hero.pos)
			if far < best:
				best = far
				found = index
		if found >= 0:
			break
	return found


## Whether a place is the last stronghold of the side whose winning opens a gate.
static func _won_by(land: Dictionary, side: String, place: Dictionary) -> bool:
	if not land.has("fronts") or not land.strongholds.has(place) or place.get("optional", false):
		return false
	var west: bool = float(place.pos[0]) < float(land.fronts.wall)
	var its: Array = land.strongholds.filter(func(hold: Dictionary) -> bool: return not hold.get("optional", false) and (float(hold.pos[0]) < float(land.fronts.wall)) == west)
	return land.fronts.sides[0 if west else 1].id == side and its.back() == place


## Every problem with the roads of a land: a place that cannot be walked to
## whatever falls first, or a gate that can be walked round.
static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var ground: Ground = Ground.of(land)
	if ground == null:
		return found
	var bars: Dictionary = {}
	for gate: Dictionary in land.get("gates", []):
		var made: Dictionary = place_gate(land, gate)
		for side: float in [-1.0, 1.0]:
			if ground.inside(made.pos + made.dir.orthogonal() * side * (made.width * 0.5 + 1.5)) > 0.0:
				found.append("the gate at %s can be walked round" % made.pos)
				break
		bars[gate] = ground.bar(made.pos, made.dir, made.width)
	var places: Array = Ground.places(land)
	var reached: Dictionary = {}
	while true:
		reached = ground.flood(Balance.vec(land.start))
		for side: Dictionary in land.get("fronts", {}).get("sides", []):
			reached.merge(ground.flood(Balance.vec(side.start)))
		var opened: bool = false
		for gate: Dictionary in bars.keys():
			for place: Dictionary in places:
				if (place.get("id", "") == gate.opens or _won_by(land, gate.opens, place)) and reached.has(Vector2i(Balance.vec(place.pos).round())):
					ground.unbar(bars[gate])
					bars.erase(gate)
					opened = true
					break
		if not opened:
			break
	for place: Dictionary in places:
		if not reached.has(Vector2i(Balance.vec(place.pos).round())):
			found.append("no road reaches " + str(place.name))
	for thing: Dictionary in land.get("bands", []) + land.get("sights", []) + land.get("finds", []):
		if not reached.has(Vector2i(Balance.vec(thing.pos).round())):
			found.append("a band, a sight or a find at %s is off the road" % str(thing.pos))
	return found
