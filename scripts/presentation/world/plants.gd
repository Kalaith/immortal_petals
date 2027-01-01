extends RefCounted
## Trees, bamboo, rocks and grass as vertex-coloured meshes, one of each kind,
## placed many at a time through the toolkit's Instances.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

const BARK := Color("5b4036")

static var _meshes: Dictionary = {}


static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		var parts := PartMesh.new()
		match kind:
			"plum":
				_tree(parts, rng, [Color("f7b9cf"), Color("fbd6e2"), Color("ee93b5")], 3.6, 1.15)
			"maple":
				_tree(parts, rng, [Color("d9512f"), Color("ea8035"), Color("b93527")], 4.4, 1.4)
			"willow":
				_willow(parts, rng)
			"bamboo":
				_bamboo(parts, rng)
			"pine":
				_pine(parts, rng)
			"rock":
				_rock(parts, rng)
			"grass":
				_grass(parts, rng)
			"flower":
				_flower(parts, rng)
		_meshes[kind] = parts.commit()
	return _meshes[kind]


static func plant(kind: String, places: Array, shadows: bool = true) -> MultiMeshInstance3D:
	var many: MultiMeshInstance3D = Instances.build(mesh(kind), places)
	many.material_override = Buildings.material()
	if not shadows:
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return many


static func place(at: Vector3, size: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at)


static func _puff(parts: PartMesh, at: Vector3, size: Vector3, colour: Color) -> void:
	# Scallop the outline without adding leaf cards or a second draw.
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 4
	var arrays: Array = ball.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var phase: float = at.x * 5.0 + at.z * 3.0
	for i in points.size():
		var v: Vector3 = points[i]
		var lobe: float = sin(v.x * 7.0 + phase + v.y * 3.0) * cos(v.z * 6.0 - phase)
		points[i] = v * (1.0 + 0.19 * lobe) + Vector3.UP * (0.12 * lobe + 0.14 * v.x)
	arrays[Mesh.ARRAY_VERTEX] = points
	var crown := ArrayMesh.new()
	crown.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var previous: int = parts.grain
	parts.grain = PartMesh.FOLIAGE
	parts.add(crown, Transform3D(Basis.from_scale(size), at), colour.darkened(0.06), 0.025, 0.0, colour.darkened(0.34), 0.75, -0.95)
	parts.grain = previous



static func _tree(parts: PartMesh, rng: RandomNumberGenerator, blooms: Array, tall: float, puff: float) -> void:
	parts.grain = PartMesh.BARK
	for root in 4:
		var out := Vector3(sin(root * 1.57), 0, cos(root * 1.57))
		parts.rod(Vector3(-0.07, 0.35, 0), out * 0.58 - Vector3.UP * 0.04, 0.13, BARK, 0.0, 0.035)
	var fork := Vector3(0.25, tall * 0.48, 0.1)
	parts.tube([Vector3.ZERO, Vector3(-0.18, tall * 0.25, 0), fork], [0.24, 0.17, 0.13], BARK)
	for branch in 5:
		var angle: float = TAU * branch / 5.0 + rng.randf() * 0.5
		var out := Vector3(sin(angle), 0, cos(angle)) * rng.randf_range(1.1, 1.9)
		var tip: Vector3 = fork + out + Vector3(0, rng.randf_range(0.7, 1.7), 0)
		parts.tube([fork, fork + out * 0.5 + Vector3(0, 0.25, 0), tip], [0.11, 0.08, 0.04], BARK)
		for cluster in 3:
			var at: Vector3 = tip + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.7, 0.7))
			_puff(parts, at, Vector3(1.0, 0.62, 1.0) * puff * rng.randf_range(0.6, 0.95), blooms[rng.randi() % blooms.size()])


static func _willow(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	var crown := Vector3(0.3, 3.6, 0)
	parts.tube([Vector3.ZERO, Vector3(-0.2, 1.7, 0.1), crown], [0.34, 0.24, 0.2], BARK)
	for step in 5:
		_puff(parts, crown + Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(0.2, 0.9), rng.randf_range(-1.1, 1.1)), Vector3(1.3, 0.8, 1.3), Color("86ad55"))
	for strand in 30:
		var angle: float = rng.randf() * TAU
		var far: float = rng.randf_range(0.9, 2.5)
		var top: Vector3 = crown + Vector3(sin(angle) * far * 0.8, 0.7 - far * 0.12, cos(angle) * far * 0.8)
		var drop: float = rng.randf_range(1.8, 3.4)
		parts.tube([top, top + Vector3(sin(angle) * 0.35, -drop * 0.45, cos(angle) * 0.35), top + Vector3(sin(angle) * 0.4, -drop, cos(angle) * 0.4)],
			[Vector2(0.09, 0.04), Vector2(0.13, 0.05), Vector2(0.03, 0.02)], Color("7ba24e"), 0.05, 1.0, Color("b7d077"), Vector3(cos(angle), 0, -sin(angle)))


static func _bamboo(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	parts.fine = 0.4
	for stalk in 6:
		var foot := Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
		var tall: float = rng.randf_range(5.0, 8.0)
		var lean := Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7))
		var tint: Color = Color("6fa05a").lerp(Color("a4b866"), rng.randf())
		var last: Vector3 = foot
		for joint in 7:
			var share: float = (joint + 1) / 7.0
			var next: Vector3 = foot + Vector3(0, tall * share, 0) + lean * share * share
			parts.rod(last, next - Vector3(0, 0.03, 0), 0.075 - share * 0.03, tint)
			if joint >= 3:
				for leaf in 4:
					var angle: float = rng.randf() * TAU
					var out := Vector3(sin(angle), rng.randf_range(-0.35, 0.1), cos(angle))
					parts.ball(next + out * 0.5, Vector3(0.09, 0.03, 0.55), Color("7fb562").lerp(Color("4f8a4e"), rng.randf()), 0.04, Vector3(0.4, angle, 0))
			last = next


static func _pine(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	parts.tube([Vector3.ZERO, Vector3(0.3, 1.8, 0), Vector3(-0.1, 3.4, 0.2), Vector3(0.3, 4.8, 0)], [0.26, 0.2, 0.14, 0.06], BARK)
	for shelf in 6:
		var high: float = 2.0 + shelf * 0.58
		var angle: float = shelf * 2.4
		var out: float = 1.25 - shelf * 0.14
		_puff(parts, Vector3(sin(angle) * out, high, cos(angle) * out), Vector3(1.35 - shelf * 0.12, 0.3, 1.1 - shelf * 0.1), Color("3f6f56").lerp(Color("5f8f5f"), rng.randf()))


## A weathered boulder, radius about 1: a few chipped lumps with flat faces, and
## moss on the crown.
static func _rock(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for lump in 4:
		var out: float = 0.0 if lump == 0 else 0.55
		var size: float = 1.0 if lump == 0 else rng.randf_range(0.4, 0.62)
		var angle: float = lump * 2.2 + rng.randf() * 0.6
		var stone: Color = Color("85837f").lerp(Color("a09888"), rng.randf())
		parts.add(_chipped(rng), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * 1.15, size)), Vector3(sin(angle) * out, 0.1, cos(angle) * out)),
			Color("7d9159"), 0.0, 0.0, stone, 1.05, 0.55)


static func _chipped(rng: RandomNumberGenerator) -> ArrayMesh:
	var rows: int = 5
	var around: int = 8
	var points := PackedVector3Array()
	for row in rows + 1:
		var tip: float = PI * row / rows
		for step in around:
			var angle: float = TAU * (step + 0.5 * (row % 2)) / around
			var far: float = rng.randf_range(0.82, 1.06)
			points.append(Vector3(sin(angle) * sin(tip) * far, cos(tip) * (far if row % rows else 0.9), cos(angle) * sin(tip) * far))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for row in rows:
		for step in around:
			var a: int = row * around + step
			var b: int = row * around + (step + 1) % around
			var corners: Array = [a, b, a + around, b, b + around, a + around] if row % 2 else [a, b + around, a + around, a, b, b + around]
			for index: int in corners:
				tool.add_vertex(points[index])
	tool.generate_normals()
	return tool.commit()


static func _grass(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for blade in 7:
		var foot := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var tip: Vector3 = foot + Vector3(rng.randf_range(-0.16, 0.16), rng.randf_range(0.25, 0.5), rng.randf_range(-0.16, 0.16))
		var width := Vector3(cos(blade * 2.4), 0, sin(blade * 2.4)) * 0.038
		var bend: Vector3 = foot.lerp(tip, 0.55) + Vector3.UP * 0.065
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: Vector3 in [foot - width, foot + width, bend - width * 0.65, bend + width * 0.65, tip]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner)
		for index: int in [0, 1, 2, 2, 1, 3, 2, 3, 4]:
			tool.add_index(index)
		parts.add(tool.commit(), Transform3D.IDENTITY, Color("577646"), 0.03, 0.8, Color("aec56a"), foot.y, tip.y)


## Small pale heads low in the grass.
static func _flower(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for head in 7:
		var at := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.05, 0.14), rng.randf_range(-0.5, 0.5))
		parts.block(at, Vector3(0.055, 0.025, 0.055), Color("efe3bd"), 0.0, Vector3(0.3, rng.randf() * TAU, 0.2))
		parts.block(at * Vector3(1, 0.5, 1), Vector3(0.015, at.y, 0.015), Color("6f9350"))


## A karst pillar for the horizon, its foot at the origin.
static func peak(rng: RandomNumberGenerator, wide: float, tall: float, colour: Color) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 9
	var around: int = 14
	var bumps := PackedFloat32Array()
	for step in around:
		bumps.append(rng.randf_range(0.72, 1.2))
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)) * wide
	for row in rows + 1:
		var share: float = float(row) / rows
		var girth: float = wide * (1.0 - 0.5 * share) * (sqrt(maxf(1.0 - pow(share, 5.0), 0.0)) + 0.01) * (1.0 + 0.12 * sin(share * 17.0 + wide))
		for step in around:
			var angle: float = TAU * step / around
			tool.add_vertex(Vector3(sin(angle) * girth * bumps[step], tall * share, cos(angle) * girth * bumps[(step + row) % around]) + lean * share)
	for row in rows:
		for step in around:
			var a: int = row * around + step
			var b: int = row * around + (step + 1) % around
			for index: int in [a, a + around, b, b, a + around, b + around]:
				tool.add_index(index)
	tool.generate_normals()
	var parts := PartMesh.new()
	parts.grain = PartMesh.STRATA
	parts.add(tool.commit(), Transform3D.IDENTITY, colour.darkened(0.18), 0.0, 0.0, colour.darkened(0.1).lerp(Color("5f8a64"), 0.6), 0.0, tall)
	return Buildings.node(parts, false)
