extends RefCounted
## Which ground of a land is open. A land with `roads` ({points, width}) or
## `clearings` ({pos, radius}) is open there, about its start and in the rounds
## of its camps, and shut everywhere else: by `shut` ("cliff", "thicket", "street", "lake" or "cloud"), or
## by water where one of its `waters` ({points, width}) runs. Arrows fly over
## water and are stopped by the rest.
##
## Held as a grid of points a metre apart, each with how far inside the open
## ground it is: above 0 in the open, below 0 in what is shut.
const Balance = preload("res://addons/hatchery/core/balance.gd")

## How far into shut ground the grid can tell the way out.
const PAD: float = 4.0
const START: float = 10.0
## Half as thick as a shut gate is, in metres.
const BAR: float = 1.5

var corner := Vector2i.ZERO
var across: int = 0
var down: int = 0
var depth := PackedFloat32Array()
var shut: String = "cliff"
var _waters: Array = []


## The ground of a land, or null where all of it is open.
static func of(land: Dictionary) -> RefCounted:
	if not land.has("roads") and not land.has("clearings"):
		return null
	var made: RefCounted = new()
	made._build(land)
	return made


func _build(land: Dictionary) -> void:
	var half: Vector2 = Balance.vec(land.half)
	corner = Vector2i((-half).floor()) - Vector2i.ONE * 2
	across = int(half.x * 2.0) + 6
	down = int(half.y * 2.0) + 6
	depth.resize(across * down)
	depth.fill(-PAD)
	shut = land.get("shut", "cliff")
	_waters = land.get("waters", [])
	open_round(Balance.vec(land.start), START)
	for camp: Dictionary in places(land):
		# A ring garrison is drawn up a little beyond its round.
		open_round(Balance.vec(camp.pos), float(camp.radius) * (1.25 if camp.get("ring", false) else 1.0) + 2.0)
	for clearing: Dictionary in land.get("clearings", []):
		open_round(Balance.vec(clearing.pos), float(clearing.radius))
	for road: Dictionary in land.get("roads", []):
		for index in road.points.size() - 1:
			_open_strip(Balance.vec(road.points[index]), Balance.vec(road.points[index + 1]), float(road.width) * 0.5)


## Every camp of a land as the data has it, the commander's last.
static func places(land: Dictionary) -> Array:
	return land.strongholds + land.get("outposts", []) + [land.commander]


## Shuts a road from edge to edge, `along` being the way it runs. Returns what
## `unbar` needs to open it again.
func bar(at: Vector2, along: Vector2, width: float) -> Dictionary:
	var was: Dictionary = {}
	var middle := Vector2i(at.round()) - corner
	var reach: int = ceili(width * 0.5 + PAD) + 1
	for y in range(maxi(middle.y - reach, 0), mini(middle.y + reach, down - 1) + 1):
		for x in range(maxi(middle.x - reach, 0), mini(middle.x + reach, across - 1) + 1):
			var from: Vector2 = Vector2(x + corner.x, y + corner.y) - at
			var deep: float = absf(from.dot(along)) - BAR
			var index: int = y * across + x
			if absf(from.cross(along)) < width * 0.5 + 2.0 and deep < depth[index]:
				was[index] = depth[index]
				depth[index] = deep
	return was


func unbar(was: Dictionary) -> void:
	for index: int in was:
		depth[index] = was[index]


func open_round(middle: Vector2, radius: float) -> void:
	_open_strip(middle, middle, radius)


## Opens all within `wide` of the line from `a` to `b`.
func _open_strip(a: Vector2, b: Vector2, wide: float) -> void:
	var reach: float = wide + PAD
	var from := Vector2i((a.min(b) - Vector2.ONE * reach).floor()) - corner
	var to := Vector2i((a.max(b) + Vector2.ONE * reach).ceil()) - corner
	for y in range(maxi(from.y, 0), mini(to.y, down - 1) + 1):
		for x in range(maxi(from.x, 0), mini(to.x, across - 1) + 1):
			var inside: float = wide - to_line(Vector2(x + corner.x, y + corner.y), a, b)
			if inside > depth[y * across + x]:
				depth[y * across + x] = inside


static func to_line(at: Vector2, a: Vector2, b: Vector2) -> float:
	var along: Vector2 = b - a
	var long: float = along.length_squared()
	return at.distance_to(a if long == 0.0 else a + along * clampf((at - a).dot(along) / long, 0.0, 1.0))


## How far inside the open ground a spot is.
func inside(at: Vector2) -> float:
	var spot: Vector2 = (at - Vector2(corner)).clamp(Vector2.ZERO, Vector2(across - 1.01, down - 1.01))
	var x: int = int(spot.x)
	var y: int = int(spot.y)
	var index: int = y * across + x
	var part := Vector2(spot.x - x, spot.y - y)
	return lerpf(lerpf(depth[index], depth[index + 1], part.x), lerpf(depth[index + across], depth[index + across + 1], part.x), part.y)


## Whether all the line between two spots has this much open ground about it.
func clear(from: Vector2, to: Vector2, room: float) -> bool:
	var long: float = from.distance_to(to)
	var way: Vector2 = from.direction_to(to)
	var along: float = 0.0
	while true:
		var deep: float = inside(from + way * along) - room
		if deep < 0.0:
			return false
		if along >= long:
			return true
		# Nothing shut is nearer than it is deep.
		along = minf(along + maxf(deep, 0.5), long)
	return true


## Whether an arrow could fly between two spots.
func sees(from: Vector2, to: Vector2) -> bool:
	if clear(from, to, 0.0):
		return true
	var steps: int = ceili(from.distance_to(to))
	for step in steps:
		if kind_at(from.lerp(to, step / float(steps))) not in ["", "water"]:
			return false
	return true


## `at` brought back so that a body of this size stands wholly in the open.
func hold(at: Vector2, body: float) -> Vector2:
	var deep: float = inside(at)
	if deep >= body:
		return at
	if deep <= -PAD + 1.0:
		at = nearest(at)
		deep = inside(at)
	# A corner may need more than one push; each is along the slope of the grid.
	for turn in 4:
		if deep >= body:
			break
		var slope := Vector2(inside(at + Vector2(0.6, 0)) - inside(at - Vector2(0.6, 0)), inside(at + Vector2(0, 0.6)) - inside(at - Vector2(0, 0.6)))
		if slope.length_squared() < 0.0001:
			break
		at += slope.normalized() * (body - deep + 0.02)
		deep = inside(at)
	return at


## The nearest spot with a metre of open ground about it.
func nearest(at: Vector2) -> Vector2:
	var middle := Vector2i(at.round()) - corner
	for ring in maxi(across, down):
		var best: float = INF
		var found := Vector2.ZERO
		for step in maxi(ring * 8, 1):
			var side: int = step / maxi(ring * 2, 1)
			var along: int = step % maxi(ring * 2, 1) - ring
			var spot: Vector2i = middle + ([Vector2i(along, -ring), Vector2i(ring, along), Vector2i(-along, ring), Vector2i(-ring, -along)][side] if ring > 0 else Vector2i.ZERO)
			if spot.x < 0 or spot.y < 0 or spot.x >= across or spot.y >= down or depth[spot.y * across + spot.x] < 1.0:
				continue
			var far: float = Vector2(spot + corner).distance_squared_to(at)
			if far < best:
				best = far
				found = Vector2(spot + corner)
		if best < INF:
			return found
	return at


## What bars the way at a spot: "", "water", or the land's own `shut`.
func kind_at(at: Vector2) -> String:
	if inside(at) >= 0.0:
		return ""
	for water: Dictionary in _waters:
		for index in water.points.size() - 1:
			if to_line(at, Balance.vec(water.points[index]), Balance.vec(water.points[index + 1])) <= float(water.width) * 0.5:
				return "water"
	return "water" if shut in ["lake", "cloud"] else shut


## Every whole metre that can be walked to from a spot, as a set.
func flood(from: Vector2) -> Dictionary:
	var first := Vector2i(from.round())
	var reached: Dictionary = {first: true}
	var edge: Array[Vector2i] = [first]
	while not edge.is_empty():
		var at: Vector2i = edge.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + way
			var spot: Vector2i = next - corner
			if reached.has(next) or spot.x < 0 or spot.y < 0 or spot.x >= across or spot.y >= down or depth[spot.y * across + spot.x] < 1.0:
				continue
			reached[next] = true
			edge.append(next)
	return reached
