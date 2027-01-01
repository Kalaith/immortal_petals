extends RefCounted
## What still stands out of the lake round a drowned library: bookcases leaning
## near the causeways, and further out the upper floors of its halls. All of it
## sinks out of sight when it comes between her and the eye (clear_view.gd).
const Lie = preload("res://scripts/presentation/world/lie.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

const PATCH: float = 52.0
## {metres of water each needs about it, metres between two, how many}.
const CASES: Dictionary = {"from": 2.6, "to": 9.0, "apart": 9.5, "share": 0.5}
const HALLS: Dictionary = {"from": 10.5, "to": 34.0, "apart": 17.0, "share": 0.75}


static func build(root: Node3D, lie: Lie, roof: Color, clear: ClearView) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("drowned")
	var halls: Array[Vector2] = _spots(lie, rng, HALLS)
	for kind in 2:
		var hall: MeshInstance3D = Buildings.hall(9.0 - kind * 2.5, 6.5 - kind, 3.6, roof.darkened(0.08 * kind), false, 2 + kind, Color("e8dcae"))
		_plant(root, hall.mesh, hall.material_override, halls.filter(func(at: Vector2) -> bool: return halls.find(at) % 2 == kind), rng, clear, -4.3 - kind, 0.06, Vector2(4.5, 3.5))
		hall.free()
	var cases: Array[Vector2] = _spots(lie, rng, CASES)
	for kind in 3:
		_plant(root, bookcase(kind).commit(), Buildings.material(), cases.filter(func(at: Vector2) -> bool: return cases.find(at) % 3 == kind), rng, clear, -1.5, 0.2, Vector2(1.0, 0.4))


static func _spots(lie: Lie, rng: RandomNumberGenerator, rule: Dictionary) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var edge: Vector2 = lie.half + Vector2.ONE * 24.0
	for row in int(edge.y * 2.0 / 4.0):
		for column in int(edge.x * 2.0 / 4.0):
			var at: Vector2 = (Vector2(column, row) + Vector2(rng.randf(), rng.randf())) * 4.0 - edge
			var out: float = lie.out(at)
			if out < float(rule.from) or out > float(rule.to) or rng.randf() > float(rule.share):
				continue
			if not found.any(func(other: Vector2) -> bool: return at.distance_to(other) < float(rule.apart)):
				found.append(at)
	return found


static func _plant(root: Node3D, mesh: Mesh, paint: Material, spots: Array, rng: RandomNumberGenerator, clear: ClearView, high: float, lean: float, half: Vector2) -> void:
	var beds: Dictionary = {}
	for at: Vector2 in spots:
		var turn := Basis.from_euler(Vector3(rng.randf_range(-lean, lean), rng.randf() * TAU, rng.randf_range(-lean, lean)))
		beds.get_or_add(Vector2i((at / PATCH).floor()), []).append(Transform3D(turn, Vector3(at.x, high + rng.randf_range(-0.5, 0.3), at.y)))
	for bed: Vector2i in beds:
		var planted: MultiMeshInstance3D = Instances.build(mesh, beds[bed])
		planted.material_override = paint
		planted.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(planted)
		clear.add_copies(planted.multimesh, beds[bed], half, mesh.get_aabb().end.y, false)


## A case of scrolls and bound books, some of its shelves empty.
static func bookcase(kind: int) -> PartMesh:
	var parts := PartMesh.new()
	var tall: float = 3.6
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 1.05, tall * 0.5, 0), Vector3(0.12, tall, 0.62), Buildings.DARK_WOOD)
	parts.block(Vector3(0, tall * 0.5, -0.27), Vector3(2.1, tall, 0.06), Buildings.DARK_WOOD.darkened(0.15))
	parts.block(Vector3(0, tall + 0.05, 0), Vector3(2.5, 0.14, 0.8), Buildings.WOOD)
	for shelf in 5:
		var high: float = 0.15 + shelf * 0.7
		parts.block(Vector3(0, high, 0), Vector3(2.1, 0.08, 0.58), Buildings.WOOD)
		if (shelf + kind) % 4 == 3:
			continue
		for book in 7:
			if (book * 3 + shelf * 5 + kind) % 7 < 2:
				continue
			var x: float = -0.84 + book * 0.28
			if (shelf + kind) % 2:
				for row in 2:
					parts.rod(Vector3(x, high + 0.13 + row * 0.16, -0.2), Vector3(x, high + 0.13 + row * 0.16, 0.24), 0.07, Color("e9dfc2").darkened(0.07 * ((book + row) % 3)))
			else:
				parts.block(Vector3(x, high + 0.26, 0.02), Vector3(0.2, 0.44, 0.38), [Color("3c5262"), Color("7a4038"), Color("c9b98e"), Color("4d5f4a")][(book + shelf + kind) % 4])
	return parts
