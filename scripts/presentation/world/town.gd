extends RefCounted
## The houses of a land whose ways are streets: shops along every kerb, taller
## houses behind them, and a low wall wherever no house stands.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")

## Half the ground each kind of house covers.
const SHOPS: Array[Vector2] = [Vector2(3.4, 2.6), Vector2(4.4, 2.6), Vector2(2.7, 2.6)]
const HOUSES: Array[Vector2] = [Vector2(5.2, 4.0), Vector2(4.45, 4.0), Vector2(6.2, 4.0)]
const TILES: Array[Color] = [Color("45566a"), Color("4d6460"), Color("5a5266")]
const WALL: float = 1.05
## How far back from the kerb houses are still built.
const DEEP: float = 30.0

## Circles that nothing may grow in.
var taken: Array[Vector3] = []
var _lie: Lie
var _root: Node3D
var _clear: ClearView
## {at, turn, half}.
var _stood: Array[Dictionary] = []


func build(root: Node3D, lie: Lie, solids: Array, clear: ClearView) -> void:
	_root = root
	_lie = lie
	_clear = clear
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var shops: Array[ArrayMesh] = [_shop(0), _shop(1), _shop(2)]
	for road: Dictionary in _lie.roads:
		for index in road.points.size() - 1:
			_line(Balance.vec(road.points[index]), Balance.vec(road.points[index + 1]), float(road.width) * 0.5, shops, solids, rng)
	var houses: Array[ArrayMesh] = [Landmarks._town_house(0), Landmarks._town_house(1), Landmarks._town_house(2)]
	var reach: Vector2 = _lie.half + Vector2.ONE * 12.0
	for y in range(int(-reach.y), int(reach.y), 3):
		for x in range(int(-reach.x), int(reach.x), 3):
			var kind: int = rng.randi() % 3
			var turn: float = PI * 0.5 * (rng.randi() % 4)
			if _lie.out(Vector2(x, y)) < DEEP and _fits(Vector2(x, y), turn, HOUSES[kind], solids, 2.5):
				_stand(houses[kind], Vector2(x, y), turn, HOUSES[kind], -0.9)
	_walls(solids)


## Shops shoulder to shoulder along both sides of a street, their fronts to it.
func _line(a: Vector2, b: Vector2, wide: float, shops: Array[ArrayMesh], solids: Array, rng: RandomNumberGenerator) -> void:
	var way: Vector2 = a.direction_to(b)
	for side: float in [-1.0, 1.0]:
		var out: Vector2 = way.orthogonal() * side
		var along: float = 0.0
		while along < a.distance_to(b):
			var placed: bool = false
			var first: int = rng.randi() % 3
			for other in 3:
				var kind: int = (first + other) % 3
				var half: Vector2 = SHOPS[kind]
				var at: Vector2 = a + way * (along + half.x) + out * (wide + half.y + 0.55)
				var turn: float = atan2(-out.x, -out.y)
				if _fits(at, turn, half, solids, 0.35):
					_stand(shops[kind], at, turn, half, 0.0)
					along += half.x * 2.0 + 0.5
					placed = true
					break
			if not placed:
				along += 1.0


func _stand(mesh: ArrayMesh, at: Vector2, turn: float, half: Vector2, high: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Buildings.material()
	node.position = Vector3(at.x, high, at.y)
	node.rotation.y = turn
	_root.add_child(node)
	_clear.add(node, half, mesh.get_aabb().end.y, true)
	_stood.append({"at": at, "turn": turn, "half": half})
	taken.append(Vector3(at.x, at.y, half.length()))


## Whether a house there would stand wholly off the street and clear of the rest.
func _fits(at: Vector2, turn: float, half: Vector2, solids: Array, kerb: float) -> bool:
	for x: float in [-1.0, -0.33, 0.33, 1.0]:
		for y: float in [-1.0, 0.0, 1.0]:
			var corner: Vector2 = at + Vector2(x * half.x, y * half.y).rotated(-turn)
			if _lie.ground.inside(corner) > -kerb or solids.any(func(round_: Vector3) -> bool: return corner.distance_to(Vector2(round_.x, round_.y)) < round_.z + 1.6):
				return false
	for other in _stood:
		if at.distance_to(other.at) < half.length() + other.half.length() and _meets(at, turn, half, other):
			return false
	return true


## Two footprints overlap unless one of their four sides parts them.
static func _meets(at: Vector2, turn: float, half: Vector2, other: Dictionary) -> bool:
	var between: Vector2 = other.at - at
	for axis: Vector2 in [Vector2.RIGHT.rotated(-turn), Vector2.DOWN.rotated(-turn), Vector2.RIGHT.rotated(-other.turn), Vector2.DOWN.rotated(-other.turn)]:
		if absf(between.dot(axis)) > _width(turn, half, axis) + _width(other.turn, other.half, axis):
			return false
	return true


static func _width(turn: float, half: Vector2, axis: Vector2) -> float:
	return absf(Vector2.RIGHT.rotated(-turn).dot(axis)) * half.x + absf(Vector2.DOWN.rotated(-turn).dot(axis)) * half.y


## A garden wall along every edge that no house closes, by patches.
func _walls(solids: Array) -> void:
	var patches: Dictionary = {}
	var ground: RefCounted = _lie.ground
	for y in range(0, ground.down - 2, 2):
		for x in range(0, ground.across - 2, 2):
			var ends: Array[Vector2] = []
			var corners: Array[Vector2] = [Vector2(x, y), Vector2(x + 2, y), Vector2(x + 2, y + 2), Vector2(x, y + 2)]
			for index in 4:
				var a: Vector2 = corners[index]
				var b: Vector2 = corners[(index + 1) % 4]
				var deep_a: float = ground.depth[int(a.y) * ground.across + int(a.x)] + 0.4
				var deep_b: float = ground.depth[int(b.y) * ground.across + int(b.x)] + 0.4
				if (deep_a > 0.0) != (deep_b > 0.0):
					ends.append(a.lerp(b, deep_a / (deep_a - deep_b)) + Vector2(ground.corner))
			if ends.size() != 2 or ends[0].distance_to(ends[1]) < 0.05:
				continue
			var middle: Vector2 = (ends[0] + ends[1]) * 0.5
			if solids.any(func(round_: Vector3) -> bool: return middle.distance_to(Vector2(round_.x, round_.y)) < round_.z) or _by_a_house(middle):
				continue
			var parts: PartMesh = patches.get_or_add(Vector2i((middle / 30.0).floor()), PartMesh.new())
			var long: float = ends[0].distance_to(ends[1]) + 0.15
			var way: Vector2 = ends[0].direction_to(ends[1])
			var turn := Vector3(0, -way.angle(), 0)
			parts.grain = PartMesh.PLAIN
			parts.block(Vector3(middle.x, WALL * 0.5, middle.y), Vector3(long, WALL, 0.3), Color("b9ac9c"), 0.0, turn)
			parts.grain = PartMesh.TILES
			parts.block(Vector3(middle.x, WALL + 0.07, middle.y), Vector3(long, 0.16, 0.56), TILES[0], 0.0, turn)
	for patch: Vector2i in patches:
		_root.add_child(Buildings.node(patches[patch], false))


func _by_a_house(at: Vector2) -> bool:
	return _stood.any(func(house: Dictionary) -> bool:
		var from: Vector2 = (at - house.at).rotated(house.turn)
		return absf(from.x) < house.half.x + 0.1 and absf(from.y) < house.half.y + 1.1)


## One storey, open to the street: a counter of goods under an awning, a lit
## room behind, and a lantern at each end of the eave.
static func _shop(kind: int) -> ArrayMesh:
	var parts := PartMesh.new()
	parts.fine = 0.7
	var wide: float = SHOPS[kind].x * 2.0 - 0.5
	var cloth: Color = [Color("b8503c"), Color("3f7d8c"), Color("c99a3e")][kind]
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.15, 0), Vector3(wide + 0.4, 0.3, 5.0), Buildings.STONE)
	parts.grain = PartMesh.PLANKS
	parts.block(Vector3(0, 1.7, -0.3), Vector3(wide, 2.9, 3.8), Buildings.WOOD.darkened(0.1))
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 1.75, 1.62), Vector3(wide * 0.84, 1.9, 0.05), Color("ffd489"), 0.5)
	for step in 5:
		parts.rod(Vector3(lerpf(-0.5, 0.5, step / 4.0) * wide * 0.96, 0.3, 1.7), Vector3(lerpf(-0.5, 0.5, step / 4.0) * wide * 0.96, 3.1, 1.7), 0.09, Buildings.DARK_WOOD)
	parts.block(Vector3(0, 0.75, 2.0), Vector3(wide * 0.8, 0.9, 0.55), Buildings.WOOD)
	for step in 7:
		var x: float = lerpf(-0.36, 0.36, step / 6.0) * wide
		var goods: Color = [Color("d8c9a0"), Color("5f8f9a"), Color("b4583c"), Color("7d9a5a")][(step + kind) % 4]
		if (step + kind) % 3 == 0:
			parts.rod(Vector3(x, 1.2, 2.0), Vector3(x, 1.62, 2.0), 0.16, goods, 0.0, 0.08)
		else:
			parts.ball(Vector3(x, 1.32, 2.0), Vector3(0.2, 0.15, 0.2), goods)
	# The awning, in stripes.
	for step in 6:
		var x: float = lerpf(-0.5, 0.5, (step + 0.5) / 6.0) * wide
		parts.block(Vector3(x, 2.72, 2.15), Vector3(wide / 6.0, 0.06, 1.15), cloth if step % 2 else Color("efe2c6"), 0.06, Vector3(0.38, 0, 0))
	Buildings.roof(parts, Vector3(0, 3.15, -0.25), wide + 1.3, 5.3, 1.5, TILES[kind])
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * wide * 0.5, 3.1, 2.3), Vector3(side * wide * 0.5, 2.5, 2.3), 0.02, Buildings.DARK_WOOD)
		parts.ball(Vector3(side * wide * 0.5, 2.25, 2.3), Vector3(0.24, 0.29, 0.24), Color("ff7a42") if kind == 1 else Color("ffc060"), 1.0)
	return parts.commit()
