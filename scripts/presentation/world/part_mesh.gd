extends RefCounted
## Gathers the pieces of one bone into a single vertex-coloured mesh, so a
## figure costs a draw per bone however many parts dress it. Each vertex keeps
## its colour, how much it glows (COLOR.a) and how freely it flutters (UV.x).
const Limb = preload("res://addons/hatchery/draw/limb_mesh.gd")

## When set, written to every vertex's UV instead of the flutter (the crowd's
## shader reads which limb a vertex belongs to from it).
var mark: Variant = null
## What prop.gdshader paints on the parts added next (UV.y).
enum {PLAIN, TILES, MASONRY, STRATA, FOLIAGE, BARK, BRICK, PLANKS, METAL}
const LANTERN_STONE := -1
const LANTERN_TILES := -2
const VEINED_STONE := -3
var grain: int = PLAIN
## Share of the usual roundness: the crowd is drawn by the hundred and uses less.
var fine: float = 1.0

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


func is_empty() -> bool:
	return _vertices.is_empty()


## Adds `mesh` posed by `pose`. `colour` may change towards `hem` and the
## flutter rise to `loose` between heights `top` and `bottom` (in the mesh's
## own space, along Y).
func add(mesh: Mesh, pose: Transform3D, colour: Color, glow: float = 0.0, loose: float = 0.0, hem: Variant = null, top: float = 0.0, bottom: float = -1.0) -> void:
	var tint: Color = colour
	var edge: Color = (hem as Color) if hem != null else tint
	var turned: Basis = pose.basis.inverse().transposed()
	for surface in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var start: int = _vertices.size()
		for i in points.size():
			var down: float = clampf((points[i].y - top) / (bottom - top), 0.0, 1.0)
			var here: Color = tint.lerp(edge, smoothstep(0.35, 1.0, down))
			here.a = glow
			_vertices.append(pose * points[i])
			_normals.append((turned * normals[i]).normalized())
			_colours.append(here)
			_uvs.append(Vector2(loose * down, grain) if mark == null else mark)
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		if indices == null or indices.is_empty():
			for i in points.size():
				_indices.append(start + i)
		else:
			for i: int in indices:
				_indices.append(start + i)


func tube(points: Array, sizes: Array, colour: Color, glow: float = 0.0, loose: float = 0.0, hem: Variant = null, side: Vector3 = Vector3.RIGHT) -> void:
	var path := PackedVector3Array(points)
	var girths := PackedVector2Array()
	for size: Variant in sizes:
		girths.append(size if size is Vector2 else Vector2(size, size))
	add(Limb.flat_tube(path, girths, side, 3 if fine >= 1.0 else 1, maxi(int(12 * fine), 5)), Transform3D.IDENTITY, colour, glow, loose, hem, path[0].y, path[path.size() - 1].y)


func ball(at: Vector3, size: Vector3, colour: Color, glow: float = 0.0, turn: Vector3 = Vector3.ZERO) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = maxi(int(14 * fine), 5)
	mesh.rings = maxi(int(8 * fine), 2)
	add(mesh, Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at), colour, glow)


func block(at: Vector3, size: Vector3, colour: Color, glow: float = 0.0, turn: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add(mesh, Transform3D(Basis.from_euler(turn), at), colour, glow)


func rod(from: Vector3, to: Vector3, radius: float, colour: Color, glow: float = 0.0, tip: float = -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if tip < 0.0 else tip
	mesh.height = from.distance_to(to)
	mesh.radial_segments = maxi(int(8 * fine), 3)
	mesh.rings = 1 if fine >= 1.0 else 0
	var along: Vector3 = from.direction_to(to)
	var turn := Basis(Quaternion(Vector3.UP, along)) if absf(along.dot(Vector3.UP)) < 0.9999 else (Basis.IDENTITY if along.y > 0.0 else Basis(Vector3.RIGHT, PI))
	add(mesh, Transform3D(turn, (from + to) * 0.5), colour, glow)


func ring(at: Vector3, radius: float, thick: float, colour: Color, glow: float = 0.0, turn: Vector3 = Vector3.ZERO) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thick
	mesh.outer_radius = radius + thick
	mesh.rings = 28
	mesh.ring_segments = 6
	add(mesh, Transform3D(Basis.from_euler(turn), at), colour, glow)


## A robe's skirt: rows of {y, x, z} half-widths from the waist down, folded
## more deeply towards the hem, seen from both sides.
func skirt(rows: Array, folds: int, depth: float, colour: Color, hem: Color, loose: float, lift_front: float = 0.0) -> void:
	var around: int = 48
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: int = rows.size() - 1
	for side in 2:
		for row in rows.size():
			var share: float = float(row) / last
			for step in around:
				var angle: float = TAU * step / around
				var fold: float = 1.0 + cos(angle * folds) * depth * share
				var inset: float = 0.0 if side == 0 else 0.008
				var front: float = maxf(cos(angle), 0.0)
				tool.add_vertex(Vector3(
					sin(angle) * (float(rows[row].x) - inset) * fold,
					float(rows[row].y) + lift_front * pow(front, 3.0) * share,
					cos(angle) * (float(rows[row].z) - inset) * fold))
	for side in 2:
		for row in last:
			for step in around:
				var a: int = side * rows.size() * around + row * around + step
				var b: int = side * rows.size() * around + row * around + (step + 1) % around
				var corners: Array = [a, b, a + around, b, b + around, a + around]
				if side == 1:
					corners.reverse()
				for corner: int in corners:
					tool.add_index(corner)
	tool.generate_normals()
	add(tool.commit(), Transform3D.IDENTITY, colour, 0.0, loose, hem, float(rows[0].y), float(rows[last].y))


## `plainer` also works out coarser versions, which the renderer takes by itself
## once the difference is under a pixel. A MultiMesh is judged by its nearest
## edge as one body, so copies that stand all about the camera gain nothing.
func commit(plainer: bool = true) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	if plainer:
		var made := ImporterMesh.new()
		made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.generate_lods(60.0, 25.0, [])
		return made.get_mesh()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
