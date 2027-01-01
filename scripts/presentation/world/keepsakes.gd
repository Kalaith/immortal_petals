extends RefCounted
## What the later chapters leave in the court: the sect's bell hung again, a
## stone with the names of the lands, and two lions at the gate.
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")

const BRONZE := Color("8f7a4a")


static func make(what: String) -> MeshInstance3D:
	var parts := PartMesh.new()
	match what:
		"bell":
			_bell(parts)
		"stele":
			_stele(parts)
		"lion":
			_lion(parts)
	return Buildings.node(parts)


static func _bell(parts: PartMesh) -> void:
	parts.block(Vector3(0, 0.15, 0), Vector3(3.2, 0.3, 2.2), Buildings.STONE)
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * 1.25, 0.3, 0), Vector3(side * 1.15, 3.1, 0), 0.14, Buildings.WOOD)
		for lean: float in [-1.0, 1.0]:
			parts.rod(Vector3(side * 1.25, 0.3, lean * 0.75), Vector3(side * 1.17, 1.7, 0), 0.08, Buildings.DARK_WOOD)
	parts.block(Vector3(0, 3.1, 0), Vector3(3.1, 0.24, 0.26), Buildings.WOOD)
	Buildings.roof(parts, Vector3(0, 3.3, 0), 3.6, 1.9, 0.75, Color("3f7a78"), 0.1)
	# Rod by rod, wider toward the lip.
	parts.rod(Vector3(0, 2.95, 0), Vector3(0, 2.6, 0), 0.07, Buildings.DARK_WOOD)
	parts.ball(Vector3(0, 2.5, 0), Vector3(0.5, 0.3, 0.5), BRONZE)
	parts.rod(Vector3(0, 2.5, 0), Vector3(0, 1.45, 0), 0.5, BRONZE, 0.0, 0.58)
	parts.rod(Vector3(0, 1.45, 0), Vector3(0, 1.2, 0), 0.6, BRONZE.lightened(0.12), 0.0, 0.68)
	for high: float in [2.35, 1.75]:
		parts.rod(Vector3(0, high, 0), Vector3(0, high - 0.07, 0), 0.57, BRONZE.darkened(0.2), 0.0, 0.58)


static func _stele(parts: PartMesh) -> void:
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.2, 0), Vector3(1.9, 0.4, 1.3), Buildings.STONE)
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 1.7, 0), Vector3(1.25, 2.6, 0.34), Buildings.STONE.darkened(0.3))
	parts.block(Vector3(0, 3.1, 0), Vector3(1.5, 0.3, 0.5), Buildings.STONE.lightened(0.05))
	parts.ball(Vector3(0, 3.3, 0), Vector3(0.5, 0.25, 0.2), Buildings.STONE.lightened(0.05))
	# Names, cut and gilded, in columns.
	for column in 4:
		for row in 6 - column % 2:
			parts.block(Vector3(0.42 - column * 0.28, 2.7 - row * 0.34, 0.18), Vector3(0.13, 0.2 + 0.04 * ((row + column) % 2), 0.02), Buildings.GOLD, 0.12)


## Seated, one paw on a ball, looking down the road.
static func _lion(parts: PartMesh) -> void:
	var stone: Color = Buildings.STONE.lightened(0.1)
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 1.6), Buildings.STONE)
	parts.grain = PartMesh.PLAIN
	parts.ball(Vector3(0, 1.3, -0.3), Vector3(0.46, 0.48, 0.52), stone)
	parts.ball(Vector3(0, 1.7, 0.1), Vector3(0.4, 0.58, 0.38), stone)
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * 0.25, 1.6, 0.3), Vector3(side * 0.27, 0.95, 0.5), 0.13, stone)
		parts.ball(Vector3(side * 0.3, 1.0, -0.15), Vector3(0.2, 0.16, 0.34), stone)
		parts.ball(Vector3(side * 0.24, 2.62, 0.2), Vector3(0.1, 0.13, 0.07), stone.darkened(0.1))
	parts.ball(Vector3(0.27, 1.05, 0.55), Vector3(0.18, 0.18, 0.18), Buildings.GOLD)
	parts.ball(Vector3(0, 2.3, 0.28), Vector3(0.34, 0.32, 0.34), stone)
	parts.ball(Vector3(0, 2.2, 0.56), Vector3(0.2, 0.15, 0.16), stone.lightened(0.06))
	for step in 9:
		var turn: float = TAU * step / 9.0
		parts.ball(Vector3(sin(turn) * 0.34, 2.3 + cos(turn) * 0.32, 0.12), Vector3.ONE * 0.15, stone.darkened(0.14))
