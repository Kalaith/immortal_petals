extends RefCounted
## The rock that stands between the folds of a gorge's road: a spire wherever
## there is room for one, each sinking out of sight when it comes between her
## and the eye (clear_view.gd).
const Lie = preload("res://scripts/presentation/world/lie.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

const KINDS: int = 3
## Metres of rock a spire needs about its middle, and between two of them.
const FROM: float = 4.2
const APART: float = 6.4
const PATCH: float = 52.0
## Width and height of a spire as it is made.
const WIDE: float = 3.0
const TALL: float = 10.0


## Where spires stand: (x, z, width).
static func spots(lie: Lie, rng: RandomNumberGenerator) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var edge: Vector2 = lie.half + Vector2.ONE * 8.0
	for row in int(edge.y * 2.0 / 3.0):
		for column in int(edge.x * 2.0 / 3.0):
			var at: Vector2 = (Vector2(column, row) + Vector2(rng.randf(), rng.randf())) * 3.0 - edge
			var out: float = lie.out(at)
			if out < FROM or out > 24.0 or lie.to_water(at) < 3.0:
				continue
			var wide: float = minf(out - 1.2, rng.randf_range(2.6, 4.6))
			if not found.any(func(other: Vector3) -> bool: return at.distance_to(Vector2(other.x, other.y)) < maxf(APART, (wide + other.z) * 0.95)):
				found.append(Vector3(at.x, at.y, wide))
	return found


static func build(root: Node3D, lie: Lie, colour: Color, clear: ClearView) -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crags")
	var meshes: Array[MeshInstance3D] = []
	for kind in KINDS:
		meshes.append(Plants.peak(rng, WIDE, TALL, colour, colour.lightened(0.12)))
	var beds: Dictionary = {}
	var placed: Array[Vector3] = spots(lie, rng)
	for spot: Vector3 in placed:
		var at := Vector2(spot.x, spot.y)
		var size := Vector3(spot.z / WIDE, rng.randf_range(0.55, 1.25) * (0.5 + 0.5 * spot.z / 4.6), spot.z / WIDE)
		beds.get_or_add([rng.randi() % KINDS, Vector2i((at / PATCH).floor())], []).append(
			Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(size), Vector3(at.x, lie.rise(at) - 0.6, at.y)))
	for bed: Array in beds:
		var planted: MultiMeshInstance3D = Instances.build(meshes[bed[0]].mesh, beds[bed])
		planted.material_override = meshes[bed[0]].material_override
		planted.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(planted)
		clear.add_copies(planted.multimesh, beds[bed], Vector2.ONE * WIDE * 0.9, TALL, false)
	for one: MeshInstance3D in meshes:
		one.free()
	return placed
