extends RefCounted
## Curtain walls across a land (`walls` in territories.json, lines of points):
## battlements wherever the line runs over shut ground, and a tower where it
## comes to a road. It is never on ground anyone can walk, so it stops nobody
## by itself; what bars the way there is the rock it stands on.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

## Metres of rock between a road and the wall.
const FROM: float = 1.0
const LONG: float = 6.0
const TALL: float = 4.0
const TOWER: float = 3.0
const STEP: float = 0.5
const BRICK := Color("9c5a4c")


## Returns the circles nothing may grow in.
static func build(root: Node3D, land: Dictionary, lie: Lie, roof: Color, clear: ClearView) -> Array[Vector3]:
	var taken: Array[Vector3] = []
	var section: ArrayMesh = _section()
	var tower: ArrayMesh = _tower(roof)
	for run: Array in runs(land, lie):
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var way: Vector2 = a.direction_to(b)
		var towers: Array[Transform3D] = []
		for end: Vector2 in [a + way * TOWER * 0.5, b - way * TOWER * 0.5]:
			towers.append(_place(end, way, 1.0, lie))
			taken.append(Vector3(end.x, end.y, TOWER * 0.7))
		_plant(root, tower, towers, Vector2.ONE * TOWER * 0.5, clear)
		var sections: Array[Transform3D] = []
		var long: float = a.distance_to(b) - TOWER * 2.0
		var count: int = ceili(long / LONG)
		for index in count:
			var at: Vector2 = a + way * (TOWER + (index + 0.5) * long / count)
			sections.append(_place(at, way, long / count / LONG, lie))
			taken.append(Vector3(at.x, at.y, long / count * 0.55))
		_plant(root, section, sections, Vector2(LONG * 0.5, 0.8), clear)
	return taken


## [from, to] of every stretch of the lines that lies wholly on shut ground.
static func runs(land: Dictionary, lie: Lie) -> Array[Array]:
	var found: Array[Array] = []
	for line: Dictionary in land.get("walls", []):
		for index in line.points.size() - 1:
			var a: Vector2 = Balance.vec(line.points[index])
			var b: Vector2 = Balance.vec(line.points[index + 1])
			var way: Vector2 = a.direction_to(b)
			var side: Vector2 = way.orthogonal() * TOWER * 0.5
			var began: float = -1.0
			var steps: int = int(a.distance_to(b) / STEP)
			for step in steps + 1:
				var at: Vector2 = a + way * step * STEP
				var shut: bool = [at, at + side, at - side].all(func(spot: Vector2) -> bool: return lie.out(spot) >= FROM)
				if shut and began < 0.0:
					began = step * STEP
				if began >= 0.0 and (not shut or step == steps):
					if step * STEP - began > TOWER * 2.0 + 2.0:
						found.append([a + way * began, at])
					began = -1.0
	return found


static func _place(at: Vector2, way: Vector2, stretch: float, lie: Lie) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -way.angle()) * Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(at.x, lie.rise(at) - 0.9, at.y))


## One stretch is one batch: a node for every section cost a draw each.
static func _plant(root: Node3D, mesh: ArrayMesh, places: Array[Transform3D], half: Vector2, clear: ClearView) -> void:
	var planted: MultiMeshInstance3D = Instances.build(mesh, places)
	planted.material_override = Buildings.material()
	root.add_child(planted)
	clear.add_copies(planted.multimesh, places, half, mesh.get_aabb().end.y, true)


static func _section() -> ArrayMesh:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, TALL * 0.5, 0), Vector3(LONG, TALL, 1.2), BRICK)
	parts.block(Vector3(0, 0.6, 0), Vector3(LONG, 1.2, 1.6), Buildings.STONE)
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, TALL + 0.08, 0), Vector3(LONG, 0.18, 1.5), Buildings.STONE)
	for step in 4:
		for side: float in [-1.0, 1.0]:
			parts.block(Vector3((step - 1.5) * LONG * 0.25, TALL + 0.5, side * 0.6), Vector3(0.85, 0.7, 0.26), BRICK.lightened(0.06))
	return parts.commit()


static func _tower(roof: Color) -> ArrayMesh:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 2.9, 0), Vector3(TOWER - 0.3, 5.8, TOWER - 0.3), BRICK.darkened(0.05))
	parts.block(Vector3(0, 0.7, 0), Vector3(TOWER, 1.4, TOWER), Buildings.STONE)
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 5.85, 0), Vector3(TOWER + 0.3, 0.2, TOWER + 0.3), Buildings.STONE)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.rod(Vector3(x, 5.9, z), Vector3(x, 7.5, z), 0.1, Buildings.DARK_WOOD)
	parts.ball(Vector3(0, 6.9, 0), Vector3(0.24, 0.3, 0.24), Color("ffcf7a"), 0.9)
	Buildings.roof(parts, Vector3(0, 7.5, 0), TOWER + 1.2, TOWER + 1.2, 1.2, roof, 0.1)
	return parts.commit()
