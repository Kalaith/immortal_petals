extends RefCounted
## What stands in the water round the villages of a marsh: houses on stilts, and
## nearer in the punts nobody has taken out. Placed as the drowned library's
## halls are, and out of the way of the eye in the same manner.
const Lie = preload("res://scripts/presentation/world/lie.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Drowned = preload("res://scripts/presentation/world/drowned.gd")

const PUNTS: Dictionary = {"from": 2.8, "to": 8.0, "apart": 15.0, "share": 0.4}
const HOUSES: Dictionary = {"from": 9.5, "to": 26.0, "apart": 14.0, "share": 0.6}


static func build(root: Node3D, lie: Lie, roof: Color, clear: ClearView) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("marsh")
	var houses: Array[Vector2] = Drowned._spots(lie, rng, HOUSES)
	for kind in 2:
		Drowned._plant(root, _house(kind, roof).commit(), Buildings.material(), houses.filter(func(at: Vector2) -> bool: return houses.find(at) % 2 == kind), rng, clear, -0.4, 0.02, Vector2(2.8, 2.4))
	Drowned._plant(root, _punt().commit(), Buildings.material(), Drowned._spots(lie, rng, PUNTS), rng, clear, -0.45, 0.05, Vector2(0.6, 1.8))


static func _house(kind: int, roof: Color) -> PartMesh:
	var parts := PartMesh.new()
	var wide: float = 5.2 - kind * 1.3
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.rod(Vector3(x * wide * 0.46, -1.6, z * 1.9), Vector3(x * wide * 0.46, 1.8, z * 1.9), 0.13, Color("54463c"))
	parts.block(Vector3(0, 1.8, 0), Vector3(wide + 1.2, 0.2, 5.2), Color("7c6852"))
	parts.block(Vector3(0, 3.0, -0.3), Vector3(wide, 2.3, 3.6), Color("a8967a").darkened(0.08 * kind))
	parts.block(Vector3(0, 2.8, 1.52), Vector3(1.0, 1.8, 0.06), Color("3d3430"))
	parts.add(Buildings.roof_mesh(wide + 1.6, 5.4, 1.9, 1.6, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 4.1, -0.3)), roof)
	# The ladder down to where the boat should be.
	for side: float in [-0.35, 0.35]:
		parts.rod(Vector3(side, -0.6, 3.3), Vector3(side, 1.9, 2.5), 0.05, Color("54463c"))
	for rung in 4:
		parts.rod(Vector3(-0.35, rung * 0.55, 3.1 - rung * 0.17), Vector3(0.35, rung * 0.55, 3.1 - rung * 0.17), 0.04, Color("54463c"))
	return parts


static func _punt() -> PartMesh:
	var parts := PartMesh.new()
	var wood := Color("6b5644")
	parts.block(Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 3.4), wood.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 0.52, 0.22, 0), Vector3(0.08, 0.36, 3.5), wood, 0.0, Vector3(0, 0, -side * 0.2))
		parts.block(Vector3(0, 0.27, side * 1.8), Vector3(0.95, 0.3, 0.3), wood, 0.0, Vector3(side * 0.5, 0, 0))
	parts.block(Vector3(0, 0.33, 0.4), Vector3(1.0, 0.06, 0.34), wood.lightened(0.08))
	# Grass has come up in it.
	for blade in 9:
		var at := Vector3(sin(blade * 2.4) * 0.35, 0.1, -0.6 + cos(blade * 1.7) * 0.7)
		parts.rod(at, at + Vector3(sin(blade) * 0.15, 0.5 + 0.12 * (blade % 3), cos(blade) * 0.1), 0.025, Color("88a06a"), 0.0, 0.004)
	return parts
