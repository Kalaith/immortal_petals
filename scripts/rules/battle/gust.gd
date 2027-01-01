extends RefCounted
## Wind across a land of bridges (`wind` in territories.json: {ways}). Still
## air, then the banners lift for two seconds and show which way, then it blows
## and carries everybody along who stands in the open: both sides alike, and
## arrows with them. Behind a pillar or inside a camp's walls there is none, and
## a dodge goes through it. Over the edge a soldier of theirs is gone and the
## disciple climbs out at the nearest ground she holds. Ours are roped together.
## The commander's seat has no walls. A duel holds the wind's breath.
##
## The simulation's `air` is {clock, way, pillars, cells, edge, blown}, empty
## in a land without wind: still until `every`, lifting for `lift`, then
## blowing for `blow`.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")

## Metres across a square of `cells`, which holds the pillars felt in it.
const CELL: float = 8.0


static func stand(sim: RefCounted) -> void:
	if not sim.land.has("wind"):
		return
	var rule: Dictionary = sim.rules.gusts
	sim.air = {"clock": float(rule.every) * 0.4, "way": Vector2.ZERO, "pillars": pillars(sim.land, rule), "cells": {}, "edge": 0.0, "blown": 0}
	var reach: float = float(rule.lee) + 1.0
	for at: Vector2 in sim.air.pillars:
		sim.solids.append(Vector3(at.x, at.y, float(rule.pillar)))
		for x in range(floori((at.x - reach) / CELL), floori((at.x + reach) / CELL) + 1):
			for y in range(floori((at.y - reach) / CELL), floori((at.y + reach) / CELL) + 1):
				sim.air.cells.get_or_add(Vector2i(x, y), []).append(at)


## Where the pillars stand: along every bridge, now to one side of its middle
## and now to the other, and four about the commander's seat.
static func pillars(land: Dictionary, rule: Dictionary) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var seat: Vector2 = Balance.vec(land.commander.pos)
	for step in 4:
		found.append(seat + Vector2.from_angle(PI * 0.25 + step * PI * 0.5) * float(land.commander.radius) * 0.62)
	var side: float = 1.0
	for road: Dictionary in land.roads:
		var left: float = float(rule.apart) * 0.5
		for index in road.points.size() - 1:
			var a: Vector2 = Balance.vec(road.points[index])
			var b: Vector2 = Balance.vec(road.points[index + 1])
			while left < a.distance_to(b):
				var at: Vector2 = a.move_toward(b, left) + a.direction_to(b).orthogonal() * side * float(rule.aside)
				left += float(rule.apart)
				if _free(land, at) and found.all(func(other: Vector2) -> bool: return other.distance_to(at) > 7.0):
					found.append(at)
					side = -side
			left -= a.distance_to(b)
	return found


static func _free(land: Dictionary, at: Vector2) -> bool:
	for camp: Dictionary in land.strongholds + land.get("outposts", []) + [land.commander]:
		if at.distance_to(Balance.vec(camp.pos)) < float(camp.radius) + 2.5:
			return false
	for gate: Dictionary in land.get("gates", []):
		if at.distance_to(Balance.vec(gate.at)) < 5.0:
			return false
	for find: Dictionary in land.get("finds", []):
		if at.distance_to(Balance.vec(find.pos)) < 4.0:
			return false
	return at.distance_to(Balance.vec(land.start)) > 5.0


## How far the banners have lifted, 0 in still air and 1 from when it blows.
static func lifted(sim: RefCounted) -> float:
	if sim.air.is_empty() or not sim.duel.is_empty():
		return 0.0
	return clampf((float(sim.air.clock) - float(sim.rules.gusts.every)) / float(sim.rules.gusts.lift), 0.0, 1.0)


static func blowing(sim: RefCounted) -> bool:
	return lifted(sim) >= 1.0


## Whether the wind reaches a spot, blowing the way it will next.
static func open_to(sim: RefCounted, at: Vector2) -> bool:
	for camp: Dictionary in sim.camps:
		if camp.kind not in ["seat", "band"] and at.distance_squared_to(camp.pos) < (float(camp.radius) + 1.0) * (float(camp.radius) + 1.0):
			return false
	var rule: Dictionary = sim.rules.gusts
	for pillar: Vector2 in sim.air.cells.get(Vector2i((at / CELL).floor()), []):
		var from: Vector2 = at - pillar
		var behind: float = from.dot(sim.air.way)
		if behind > 0.0 and behind < float(rule.lee) and absf(from.cross(sim.air.way)) < float(rule.shade):
			return false
	return true


## Metres of bridge left downwind of a spot, as far as `most`.
static func room(sim: RefCounted, at: Vector2, most: float = 9.0) -> float:
	var far: float = 0.0
	while far < most and sim.ground.inside(at + sim.air.way * far) > 0.6:
		far += 0.5
	return minf(far, most)


## The nearest lee she could stand in, or Vector2.INF.
static func lee(sim: RefCounted, at: Vector2) -> Vector2:
	var found := Vector2.INF
	for pillar: Vector2 in sim.air.cells.get(Vector2i((at / CELL).floor()), []):
		var spot: Vector2 = pillar + sim.air.way * (float(sim.rules.gusts.pillar) + 1.2)
		if sim.ground.inside(spot) > 0.7 and spot.distance_to(at) < found.distance_to(at):
			found = spot
	return found


## A bell rung for the wind: it comes now, from him to her.
static func answer(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	if not hit.get("gust", false) or sim.air.is_empty() or lifted(sim) > 0.0:
		return
	sim.air.clock = float(sim.rules.gusts.every)
	_lift(sim, one.pos.direction_to(sim.hero.pos))


static func tick(sim: RefCounted) -> void:
	if sim.air.is_empty() or not sim.duel.is_empty() or not sim.outcome.is_empty():
		return
	var rule: Dictionary = sim.rules.gusts
	var before: float = sim.air.clock
	sim.air.clock += sim.STEP
	if before < float(rule.every) and sim.air.clock >= float(rule.every):
		var ways: Array = sim.land.wind.ways
		_lift(sim, Balance.vec(ways[sim.rng.randi() % ways.size()]).normalized())
	if not blowing(sim):
		return
	if before < float(rule.every) + float(rule.lift):
		sim.emit("gust", {"way": sim.air.way})
	if sim.air.clock >= float(rule.every) + float(rule.lift) + float(rule.blow):
		sim.air.clock = 0.0
		return
	var shove: Vector2 = sim.air.way * float(rule.push) * sim.STEP
	for shot: Dictionary in sim.shots:
		if shot.arrow:
			shot.pos += sim.air.way * float(rule.arrows) * sim.STEP
	for one: Fighter in sim.fighters:
		if one.standing() and not one.shielded and one.state != "dodge" and open_to(sim, one.pos):
			_carry(sim, one, shove)
	for one: Trooper in sim.troops:
		if one.state == Trooper.DEAD or Crowd._asleep(sim, one) or _steady(sim, one) or not open_to(sim, one.pos):
			continue
		var wanted: Vector2 = one.pos + shove
		one.pos = sim.keep_clear(wanted, 0.4)
		if one.team == Fighter.THEIRS and sim.ground.inside(wanted) < 0.35 and (one.pos - wanted).dot(sim.air.way) < -0.01:
			sim.emit("thrown_down", {"pos": one.pos, "how": "cloud"})
			Crowd.wound(sim, one, 9999.0, sim.air.way * 6.0, 2.0, sim.hero)


static func _lift(sim: RefCounted, way: Vector2) -> void:
	sim.air.way = way
	sim.air.edge = 0.0
	sim.air.blown += 1
	sim.emit("gust_coming", {"way": way})


## A garrison knows where to hold on in its own camp.
static func _steady(sim: RefCounted, one: Trooper) -> bool:
	return one.camp >= 0 and one.pos.distance_to(sim.camps[one.camp].pos) < float(sim.camps[one.camp].radius) + 2.0


static func _carry(sim: RefCounted, one: Fighter, shove: Vector2) -> void:
	var wanted: Vector2 = one.pos + shove
	one.pos = sim.keep_clear(wanted, one.radius)
	if not one.is_hero:
		return
	# A moment at the very edge, in which a dodge still saves her.
	var over: bool = sim.ground.inside(wanted) < one.radius and (one.pos - wanted).dot(sim.air.way) < -0.01
	sim.air.edge = float(sim.air.edge) + sim.STEP if over else 0.0
	if sim.air.edge < float(sim.rules.gusts.edge):
		return
	sim.air.edge = 0.0
	if sim.hurt_hero(one.max_hp * float(sim.rules.gusts.hero), Vector2.ZERO, 0.0, "gust") and one.standing():
		_climb_out(sim, one)


static func _climb_out(sim: RefCounted, one: Fighter) -> void:
	var from: Vector2 = one.pos
	var to: Vector2 = Balance.vec(sim.land.start)
	for camp: Dictionary in sim.camps:
		if camp.taken and camp.kind != "band" and camp.pos.distance_to(from) < to.distance_to(from):
			to = camp.pos + Vector2(0, float(camp.radius) * 0.4)
	one.pos = sim.keep_clear(to, one.radius)
	one.prev = one.pos
	one.velocity = Vector2.ZERO
	one.push = Vector2.ZERO
	one.enter("free")
	sim.locked = null
	# It has done its worst.
	sim.air.clock = 0.0
	sim.emit("blown_off", {"from": from, "pos": one.pos})


static func problems(land: Dictionary) -> Array[String]:
	if not land.has("wind"):
		return []
	if land.get("shut") != "cloud" or not land.has("roads"):
		return ["wind needs bridges over cloud"]
	var ways: Variant = land.wind.get("ways")
	if not ways is Array or ways.is_empty() or not ways.all(func(way: Variant) -> bool: return way is Array and way.size() == 2 and Balance.vec(way) != Vector2.ZERO):
		return ["wind needs ways to blow"]
	return []
