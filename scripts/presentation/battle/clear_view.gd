extends RefCounted
## Keeps the disciple in sight: whatever stands between her and the camera
## sinks out of the way and rises again once it no longer does. A thing that
## stops her feet leaves a low stump, the rest disappears.

## How low a thing that still blocks her is left standing, in metres.
const STUMP: float = 0.45
const GONE: float = 0.01
const RATE: float = 10.0
## Metres from her before anything counts: what is beside or behind her never does.
const NEAR: float = 0.55
## Metres to spare beside the line from her to the eye, and the wider measure
## kept by what has already sunk, so nothing flickers at the edge.
const WIDE: float = 0.45
const WIDE_SUNK: float = 0.95
## The height on her that must be seen, and the height of a soldier.
const SIGHT: float = 0.9
const SOLDIER: float = 1.85

## {node or many + index + place, at, turn, half, tall, low, now}.
var _blockers: Array[Dictionary] = []


## `node` stands in the field on a `half` by `half` footprint, already in its place.
func add(node: Node3D, half: Vector2, tall: float, stays: bool) -> void:
	var place: Transform3D = node.global_transform
	_blockers.append({
		"node": node, "many": null, "at": Vector2(place.origin.x, place.origin.z), "turn": place.basis.get_euler().y, "half": half,
		"tall": tall, "low": STUMP / tall if stays else GONE, "stays": stays, "now": 1.0,
	})


## Every copy of `many`, a planting: `half` and `tall` are those of a copy at full size.
func add_copies(many: MultiMesh, places: Array, half: Vector2, tall: float, stays: bool) -> void:
	for index in places.size():
		var place: Transform3D = places[index]
		var size: Vector3 = place.basis.get_scale()
		_blockers.append({
			"node": null, "many": many, "index": index, "place": place, "at": Vector2(place.origin.x, place.origin.z), "turn": place.basis.get_euler().y if half.x != half.y else 0.0,
			"half": half * size.x, "tall": place.origin.y + tall * size.y, "low": STUMP / tall if stays else GONE, "stays": stays, "now": 1.0,
		})


func update(hero: Vector2, eye: Vector3, delta: float) -> void:
	var rate: float = 1.0 - exp(-RATE * delta)
	var reach: float = hero.distance_to(Vector2(eye.x, eye.z)) + 2.0
	for one in _blockers:
		var sunk: bool = one.now < 0.999
		var far: float = reach + one.half.x + one.half.y
		var hides: bool = hero.distance_squared_to(one.at) < far * far \
			and covers(hero, eye, one.at, one.turn, one.half, one.tall, WIDE_SUNK if sunk else WIDE)
		if not hides and not sunk:
			continue
		var target: float = one.low if hides else 1.0
		if one.now == target:
			continue
		one.now = target if absf(one.now - target) < 0.004 else lerpf(one.now, target, rate)
		_show(one)


func _show(one: Dictionary) -> void:
	if one.node != null:
		one.node.scale.y = one.now
		one.node.visible = one.now > GONE
		return
	one.many.set_instance_transform(one.index, sunk_to(one.place, one.now, one.stays))


## A copy's place when `share` of it is left: a tree draws in on itself, a rock
## only sinks. Whole, it is exactly where it was planted.
static func sunk_to(place: Transform3D, share: float, stays: bool) -> Transform3D:
	if share >= 1.0:
		return place
	return Transform3D(Basis.from_scale(Vector3(1.0, share, 1.0) if stays else Vector3.ONE * share) * place.basis, place.origin)


## Whether a footprint `half` to each side of `at`, turned by `turn` and `tall`
## metres high, hides her at `hero` from `eye`, with `wide` to spare.
static func covers(hero: Vector2, eye: Vector3, at: Vector2, turn: float, half: Vector2, tall: float, wide: float) -> bool:
	# The footprint's own axes: a turn about the 3D Y runs the other way in (x, z).
	var from: Vector2 = (hero - at).rotated(turn)
	var way: Vector2 = (Vector2(eye.x, eye.z) - at).rotated(turn) - from
	var far: float = way.length()
	if far < NEAR:
		return false
	var first: float = NEAR / far
	var last: float = 1.0 + 0.4 / far
	for axis in 2:
		var edge: float = half[axis] + wide
		if absf(way[axis]) < 0.0001:
			if absf(from[axis]) > edge:
				return false
			continue
		var a: float = (-edge - from[axis]) / way[axis]
		var b: float = (edge - from[axis]) / way[axis]
		first = maxf(first, minf(a, b))
		last = minf(last, maxf(a, b))
	return first <= last and lerpf(SIGHT, eye.y, minf(first, 1.0)) < tall


## Whether a soldier at `at` stands between the eye and any of her, feet
## included, further from her than `clear`.
static func soldier_covers(hero: Vector2, eye: Vector3, at: Vector2, clear: float) -> bool:
	var way: Vector2 = Vector2(eye.x, eye.z) - hero
	var far: float = way.length()
	if far < 0.1:
		return false
	var along: float = (at - hero).dot(way) / far
	if along < clear or along > far + 1.0 or eye.y * minf(along / far, 1.0) > SOLDIER:
		return false
	return absf((at - hero).cross(way)) / far < 0.75
