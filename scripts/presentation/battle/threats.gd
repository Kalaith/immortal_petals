extends RefCounted
## Blows coming from outside the picture: a red mark at the edge of the screen
## towards an officer winding up, a thinner one towards an archer drawing on her.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Warnings = preload("res://scripts/presentation/battle/warnings.gd")

const MOST: int = 4
## Pixels from the edge of the screen: outside every other instrument.
const EDGE: float = 20.0
const TONE := Color("ff4a2e")


## [{pos, share, officer}], officers first and the nearest to landing first.
## `seen` answers whether a place on the field is in the picture.
static func find(sim: RefCounted, seen: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for one: Fighter in sim.fighters:
		if covers_her(sim, one) and not seen.call(one.pos):
			found.append({"pos": one.pos, "share": one.time / float(one.move.windup) if one.state == "windup" else 1.0, "officer": true})
	var draw: float = float(sim.rules.troop.archer.windup)
	for one: Trooper in sim.troops:
		if one.kind == Trooper.ARCHER and one.state == Trooper.WINDUP and one.target == sim.hero and not seen.call(one.pos):
			found.append({"pos": one.pos, "share": minf(one.time / draw, 1.0), "officer": false})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.share) + 2.0 * int(a.officer) > float(b.share) + 2.0 * int(b.officer))
	return found.slice(0, MOST)


## Whether an officer has a hit still to come that could reach her.
static func covers_her(sim: RefCounted, one: Fighter) -> bool:
	return not Warnings.marks(one).is_empty() and one.pos.distance_to(sim.hero.pos) <= Warnings.reach(one.move) + 1.5


## Where on the edge of a screen of `size` the way to `at` leads.
static func edge_point(at: Vector2, here: Vector2, camera_basis: Basis, size: Vector2) -> Vector2:
	var apart: Vector2 = at - here
	var right := Vector2(camera_basis.x.x, camera_basis.x.z).normalized()
	var back := Vector2(-right.y, right.x)
	var way := Vector2(apart.dot(right), apart.dot(back))
	if way.length() < 0.01:
		way = Vector2(0, 1)
	var half: Vector2 = size * 0.5 - Vector2.ONE * EDGE
	return size * 0.5 + way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))


static func draw(on: Control, sim: RefCounted, camera: Camera3D) -> void:
	var seen := func(at: Vector2) -> bool: return camera.is_position_in_frustum(Vector3(at.x, 1.0, at.y))
	for one in find(sim, seen):
		var at: Vector2 = edge_point(one.pos, sim.hero.pos, camera.global_basis, on.size)
		var inward: Vector2 = Vector2(signf(on.size.x * 0.5 - at.x), 0) if absf(at.x - on.size.x * 0.5) > on.size.x * 0.5 - EDGE - 1.0 else Vector2(0, signf(on.size.y * 0.5 - at.y))
		var along: Vector2 = inward.orthogonal()
		var long: float = lerpf(90.0, 300.0 if one.officer else 130.0, one.share)
		var deep: float = lerpf(26.0, 96.0 if one.officer else 40.0, one.share)
		at -= inward * EDGE
		var tone := Color(TONE, lerpf(0.45, 0.95, one.share))
		on.draw_colored_polygon(PackedVector2Array([at - along * long, at + inward * deep, at + along * long]), Color(tone, tone.a * 0.45))
		on.draw_colored_polygon(PackedVector2Array([at - along * long * 0.6, at + inward * deep * 0.62, at + along * long * 0.6]), tone)
		on.draw_polyline(PackedVector2Array([at - along * long, at + inward * deep, at + along * long]), Color("ffd9c0", tone.a), 2.5, true)
