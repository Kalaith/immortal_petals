extends RefCounted
## The sea of cloud a stair stands in: heaped white tops between the bridges,
## and further off the towers that the next bridges would go to. What comes
## between her and the eye sinks out of sight (clear_view.gd).
const Lie = preload("res://scripts/presentation/world/lie.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Drowned = preload("res://scripts/presentation/world/drowned.gd")

const LOW: Dictionary = {"from": 3.2, "to": 9.0, "apart": 5.0, "share": 0.6}
const HIGH: Dictionary = {"from": 9.0, "to": 36.0, "apart": 9.0, "share": 0.7}
const TOWERS: Dictionary = {"from": 13.0, "to": 34.0, "apart": 30.0, "share": 0.5}


static func build(root: Node3D, lie: Lie, roof: Color, clear: ClearView) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("clouds")
	var halls: Array[Vector2] = Drowned._spots(lie, rng, TOWERS)
	var hall: MeshInstance3D = Buildings.hall(6.5, 6.5, 4.2, roof, false, 3, Color("f2ead0"))
	Drowned._plant(root, hall.mesh, hall.material_override, halls, rng, clear, -5.0, 0.0, Vector2(3.5, 3.5))
	hall.free()
	for size in 2:
		var spots: Array[Vector2] = Drowned._spots(lie, rng, [LOW, HIGH][size])
		for kind in 3:
			_heap_up(root, _heap(kind, 1.0 + size * 1.3), spots.filter(func(at: Vector2) -> bool: return spots.find(at) % 3 == kind), rng, clear, 1.0 + size * 1.3)


static func _heap_up(root: Node3D, parts: PartMesh, spots: Array, rng: RandomNumberGenerator, clear: ClearView, big: float) -> void:
	Drowned._plant(root, parts.commit(), _paint(), spots, rng, clear, -1.25, 0.05, Vector2(2.0, 1.6) * big)


static func _paint() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.vertex_color_use_as_albedo = true
	made.vertex_color_is_srgb = true
	made.roughness = 1.0
	made.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	made.emission_enabled = true
	made.emission = Color("8f9cc4")
	made.emission_energy_multiplier = 0.22
	return made


static func _heap(kind: int, big: float) -> PartMesh:
	var parts := PartMesh.new()
	for ball in 4 + kind:
		var turn: float = ball * 2.4 + kind
		var far: float = 0.55 * ball
		var wide: float = (1.7 - 0.16 * ball) * big
		parts.ball(Vector3(sin(turn) * far * big, 0.1 * big, cos(turn) * far * 0.7 * big), Vector3(wide, wide * 0.62, wide), [Color("dfe3f2"), Color("cfd7ec"), Color("ecdfe6")][ball % 3])
	return parts
