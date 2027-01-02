extends RefCounted
## Trees, bamboo, rocks and grass as vertex-coloured meshes, one of each kind,
## placed many at a time through the toolkit's Instances.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Detail = preload("res://scripts/presentation/world/detail.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

const BARK := Color("5b4036")

static var _meshes: Dictionary = {}
static var _fan: ArrayMesh
static var _blade: ArrayMesh


static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(kind)
		var parts := PartMesh.new()
		match kind:
			"plum", "old_plum":
				_tree(parts, rng, [Color("f7b9cf"), Color("fbd6e2"), Color("ee93b5")], 3.6, 1.15, kind == "old_plum")
			"maple":
				_tree(parts, rng, [Color("d9512f"), Color("ea8035"), Color("b93527")], 4.4, 1.4)
			"willow":
				_willow(parts, rng)
			"bamboo":
				_bamboo(parts, rng)
			"pine":
				_pine(parts, rng)
			"snow_pine":
				_pine(parts, rng, true)
			"snow_rock":
				_rock(parts, rng, [Color("7d8794"), Color("a9b3bf"), Color("f0f4f8")])
			"rock":
				_rock(parts, rng, [Color("85837f"), Color("a09888"), Color("7d9159")])
			"sandstone":
				_rock(parts, rng, [Color("9c5f40"), Color("bd7d52"), Color("cf9a68")])
			"bush":
				for clump in 3:
					_leaves(parts, rng, Vector3(sin(clump * 2.1) * 0.5, 0.45 + 0.18 * (clump % 2), cos(clump * 2.1) * 0.5), 0.95, [Color("6f8f52"), Color("7f9c58"), Color("5d7f4e")][clump], 1.5)
			"charred":
				_charred(parts, rng)
			"slag":
				_rock(parts, rng, [Color("2f2a2e"), Color("463d40"), Color("5b4a48")])
			"lotus":
				_lotus(parts, rng)
			"reed":
				_reed(parts, rng)
			"crust":
				_crust(parts, rng)
			"scrub":
				_scrub(parts, rng)
			"grass":
				_grass(parts, rng)
			"flower":
				_flower(parts, rng)
		_meshes[kind] = parts.commit()
	return _meshes[kind]


static func plant(kind: String, places: Array, shadows: bool = true) -> MultiMeshInstance3D:
	var many: MultiMeshInstance3D = Instances.build(mesh(kind), places)
	many.material_override = Buildings.material()
	# Kept beside the copies, which cannot be asked where they stand without a screen.
	many.set_meta("places", places)
	if kind in ["maple", "plum", "pine", "snow_pine", "willow", "bamboo"]:
		# Fine twigs disappear early, especially in the unshadowed hillside woods.
		many.lod_bias = 0.42 if shadows else 0.15
	if not shadows:
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Detail.note(kind, many)
	return many


static func place(at: Vector3, size: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at)


# A folded spray with a broken edge. All crowns reuse this opaque mesh,
# including the smaller tufts that break up the outline against the sky.
static func _spray(parts: PartMesh, at: Vector3, size: Vector3, turn: Vector3, tint: Color) -> void:
	if _fan == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(0, 0.32, 0))
		for i in 16:
			var angle: float = TAU * i / 16.0
			var ray := Vector3(sin(angle), 0, cos(angle))
			var length: float = (0.79 if i % 2 else 1.0) + sin(i * 4.1) * 0.13
			tool.set_normal((Vector3.UP + ray * 0.45).normalized())
			tool.add_vertex(ray * length + Vector3.UP * (0.13 * sin(i * 2.5) - 0.09))
		for i in 16:
			tool.add_index(0)
			tool.add_index(1 + (i + 1) % 16)
			tool.add_index(1 + i)
		_fan = tool.commit()
	var basis := Basis.from_euler(turn) * Basis.from_scale(size)
	parts.grain = PartMesh.FOLIAGE
	parts.add(_fan, Transform3D(basis, at), tint, 0.035, 0.16, tint.darkened(0.19), 0.32, -0.27)
	parts.grain = PartMesh.BARK


static func _leaves(parts: PartMesh, rng: RandomNumberGenerator, tip: Vector3, size: float, tint: Color, flat: float = 1.0, detailed: bool = false) -> void:
	# Only the solitary courtyard plum is seen close enough for small blossom sprays.
	var count: int = 17 if detailed else 4
	for i in count:
		var angle: float = i * 2.4 + tip.x
		var out := Vector3(sin(angle), 0, cos(angle))
		var offset: Vector3 = out * (0.0 if i == 0 else 0.44) + Vector3.UP * (0.24 - i * 0.095) * flat
		var reach: float = 0.94 if i == 0 else rng.randf_range(0.44, 0.75)
		if detailed:
			var radius: float = sqrt(float(i) / count)
			offset = out * radius * 0.85 + Vector3.UP * (0.42 - radius * 0.52 + rng.randf_range(-0.18, 0.18))
			reach = rng.randf_range(0.29, 0.57) * (1.15 - 0.54 * radius)
		var tilt := Vector3(rng.randf_range(-0.35, 0.65) * flat, angle, rng.randf_range(-0.5, 0.5) * flat)
		_spray(parts, tip + offset * size, Vector3(0.92, flat, 1.1) * reach * size, tilt, tint.darkened(float(i) / count * 0.15))


static func _tree(parts: PartMesh, rng: RandomNumberGenerator, blooms: Array, tall: float, spread: float, detailed: bool = false) -> void:
	parts.grain = PartMesh.BARK
	parts.fine = 0.65 if detailed else 0.45
	for root in 5:
		var out := Vector3(sin(root * 2.4), 0, cos(root * 2.4))
		parts.rod(Vector3(-0.09, 0.4, 0), out * rng.randf_range(0.45, 0.73) - Vector3.UP * 0.04, 0.145, BARK, 0.0, 0.035)
	# Branches leave the bends of a crooked leader at different heights.
	var trunk: Array[Vector3] = [Vector3.ZERO, Vector3(-0.22, tall * 0.24, 0.06),
		Vector3(0.16, tall * 0.43, 0.12), Vector3(0.52, tall * 0.56, -0.08),
		Vector3(0.29, tall * 0.76, -0.18), Vector3(0.64, tall * 0.94, 0.0)]
	parts.tube(trunk, [0.29, 0.205, 0.165, 0.125, 0.078, 0.035], BARK)
	_leaves(parts, rng, trunk.back(), spread * 0.94, blooms[1], 1.0, detailed)
	for branch in 7:
		var start: Vector3 = trunk[1 + (branch + 1) / 2]
		var angle: float = -1.43 + branch * 2.4
		var out := Vector3(sin(angle), 0, cos(angle))
		var side := Vector3(out.z, 0, -out.x)
		var reach: float = spread * (1.68 - branch * 0.115)
		var elbow: Vector3 = start + out * reach * 0.41 + Vector3.UP * rng.randf_range(0.25, 0.55)
		var fork: Vector3 = elbow + (out * 0.32 + side * 0.14) * reach + Vector3.UP * 0.12
		var tip: Vector3 = fork + out * reach * 0.27 + Vector3.UP * rng.randf_range(0.31, 0.72)
		var thick: float = 0.125 - branch * 0.01
		parts.tube([start, elbow, fork, tip], [thick, thick * 0.72, 0.045, 0.018], BARK, 0.0, 0.0, null, side)
		_leaves(parts, rng, tip, spread * rng.randf_range(0.69, 0.9), blooms[branch % 3], 1.0, detailed)
		for sign_side: float in [-1.0, 1.0]:
			var base: Vector3 = elbow if sign_side < 0 else fork
			var split: Vector3 = base + (side * sign_side + out * 0.35) * spread * 0.54
			var end: Vector3 = split + side * sign_side * 0.18 + Vector3.UP * rng.randf_range(0.25, 0.7)
			parts.tube([base, split + Vector3.UP * 0.15, end], [0.044, 0.025, 0.008], BARK)
			_leaves(parts, rng, end, spread * rng.randf_range(0.37, 0.62), blooms[rng.randi_range(0, 2)], 1.0, detailed)


static func _willow(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	parts.fine = 0.45
	parts.grain = PartMesh.BARK
	var crown := Vector3(0.3, 3.3, 0)
	parts.tube([Vector3.ZERO, Vector3(-0.2, 1.7, 0.1), crown], [0.34, 0.22, 0.15], BARK)
	_leaves(parts, rng, crown + Vector3.UP, 1.4, Color("93ba61"))
	for limb in 9:
		var angle: float = limb * 2.4
		var out := Vector3(sin(angle), 0, cos(angle))
		var reach: float = rng.randf_range(1.12, 2.12)
		var top: Vector3 = crown + out * reach + Vector3.UP * (1.6 - reach * 0.68)
		parts.grain = PartMesh.BARK
		parts.tube([crown, crown + out * 0.8 + Vector3.UP * 0.79, top], [0.102, 0.065, 0.018], BARK)
		_leaves(parts, rng, top, 1.02, Color("86ad55"))
		parts.grain = PartMesh.PLAIN
		for strand in 5:
			var side := Vector3(out.z, 0, -out.x)
			var start: Vector3 = top + side * (strand - 2) * 0.22
			var drop: float = rng.randf_range(1.6, 3.35)
			var end: Vector3 = start + out * 0.46 - Vector3.UP * drop
			parts.tube([start, start + out * 0.39 - Vector3.UP * drop * 0.35, end],
				[Vector2(0.11, 0.04), Vector2(0.14, 0.05), Vector2(0.008, 0.008)], Color("69964a"), 0.05, 1.0, Color("bad66c"), side)


static func _bamboo(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	parts.fine = 0.4
	if _blade == null:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for point: Vector3 in [Vector3.ZERO, Vector3(-0.09, 0.08, 0.24), Vector3(0, 0.13, 0.24), Vector3(0.09, 0.08, 0.24), Vector3(0, -0.14, 0.73)]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
		for index: int in [0, 2, 1, 0, 3, 2, 1, 2, 4, 2, 3, 4]:
			tool.add_index(index)
		_blade = tool.commit()
	for stalk in 6:
		var foot := Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
		var tall: float = rng.randf_range(5.0, 8.0)
		var lean := Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7))
		var tint: Color = Color("6fa05a").lerp(Color("a4b866"), rng.randf())
		var last: Vector3 = foot
		for joint in 7:
			var share: float = (joint + 1) / 7.0
			var next: Vector3 = foot + Vector3(0, tall * share, 0) + lean * share * share
			parts.rod(last, next, 0.075 - share * 0.03, tint)
			if joint >= 3:
				var angle: float = rng.randf() * TAU
				var out := Vector3(sin(angle), 0.27, cos(angle))
				parts.rod(next, next + out * 0.89, 0.026, tint, 0.0, 0.008)
				for leaf in 6:
					var turn: float = angle + (-0.78 if leaf % 2 else 0.78)
					var start: Vector3 = next + out * (0.22 + leaf * 0.13)
					var tilt := Vector3(rng.randf_range(0.2, 0.8), turn, 0.3)
					var colour: Color = Color("89b562").lerp(Color("4f8a4e"), rng.randf())
					parts.add(_blade, Transform3D(Basis.from_euler(tilt), start), colour, 0.04, 0.6, colour.lightened(0.12), 0.0, -0.14)
			last = next


static func _pine(parts: PartMesh, rng: RandomNumberGenerator, snow: bool = false) -> void:
	parts.fine = 0.5
	parts.grain = PartMesh.BARK
	var bends: Array[Vector3] = [Vector3.ZERO, Vector3(0.3, 1.8, 0), Vector3(-0.1, 3.4, 0.2), Vector3(0.3, 4.8, 0)]
	parts.tube(bends, [0.26, 0.2, 0.14, 0.06], BARK)
	for shelf in 10:
		var high: float = 1.8 + shelf * 0.29
		var segment: int = 1 if high < 3.4 else 2
		var start: Vector3 = bends[segment].lerp(bends[segment + 1], inverse_lerp(bends[segment].y, bends[segment + 1].y, high))
		var angle: float = shelf * 2.4
		var out := Vector3(sin(angle), 0, cos(angle)) * (1.49 - shelf * 0.093)
		var tip: Vector3 = start + out + Vector3.UP * 0.31
		parts.tube([start, start + out * 0.63, tip], [0.079, 0.047, 0.012], BARK)
		# Bent under what has fallen on it.
		if snow:
			tip.y -= 0.34
		_leaves(parts, rng, tip, 1.17 - shelf * 0.044, Color("36654d").lerp(Color("69985e"), rng.randf()) if not snow else Color("3d6157").lerp(Color("52776a"), rng.randf()), 0.53)
		if snow:
			_leaves(parts, rng, tip + Vector3.UP * 0.2, 1.05 - shelf * 0.044, Color("eef3f8"), 0.36)
	_leaves(parts, rng, bends.back(), 0.91, Color("689659") if not snow else Color("f4f7fb"), 0.66)


## A weathered boulder, radius about 1: a few chipped lumps with flat faces, and
## moss or dust on the crown, the last of its `tones`.
static func _rock(parts: PartMesh, rng: RandomNumberGenerator, tones: Array) -> void:
	for lump in 4:
		var out: float = 0.0 if lump == 0 else 0.55
		var size: float = 1.0 if lump == 0 else rng.randf_range(0.4, 0.62)
		var angle: float = lump * 2.2 + rng.randf() * 0.6
		var stone: Color = tones[0].lerp(tones[1], rng.randf())
		parts.add(_chipped(rng), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * 1.15, size)), Vector3(sin(angle) * out, 0.1, cos(angle) * out)),
			tones[2], 0.0, 0.0, stone, 1.05, 0.55)


## Salt heaved up in broken plates, white above and grey below.
static func _crust(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for plate in 6:
		var angle: float = plate * 2.4
		var out: float = 0.15 + 0.13 * plate
		var size := Vector3(rng.randf_range(0.8, 1.3), rng.randf_range(0.25, 0.45), rng.randf_range(0.7, 1.1)) * (1.1 - plate * 0.08)
		parts.block(Vector3(sin(angle) * out, 0.55 - plate * 0.05, cos(angle) * out), size, Color("b9b4bd").lerp(Color("e4e0da"), rng.randf()), 0.0,
			Vector3(rng.randf_range(-0.7, 0.7), angle, rng.randf_range(-0.5, 0.5)))


## Three pads on the water, and a flower over one of them.
static func _lotus(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for pad in 3:
		var at := Vector3(sin(pad * 2.3) * 0.62, 0.0, cos(pad * 2.3) * 0.62)
		parts.ball(at, Vector3(0.46, 0.025, 0.42), Color("5f8f62").lerp(Color("86ab6a"), rng.randf()), 0.0, Vector3(0, pad * 1.3, 0))
	for petal in 6:
		var turn: float = petal * TAU / 6.0
		parts.ball(Vector3(sin(turn) * 0.13, 0.24, cos(turn) * 0.13), Vector3(0.06, 0.15, 0.06), Color("f2c6d2").lerp(Color("fff2f2"), rng.randf()), 0.05, Vector3(cos(turn) * 0.6, 0, -sin(turn) * 0.6))
	parts.rod(Vector3(0, -0.1, 0), Vector3(0, 0.16, 0), 0.02, Color("6f9350"))


## Reeds with brown heads, standing in the shallows.
static func _reed(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for blade in 8:
		var from := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		var tip: Vector3 = from * 1.5 + Vector3(0, rng.randf_range(1.1, 1.9), 0)
		parts.rod(from, tip, 0.03, Color("8a9a62").lerp(Color("b3a873"), rng.randf()), 0.0, 0.006)
		if blade % 3 == 0:
			parts.rod(tip * Vector3(0.97, 0.9, 0.97), tip, 0.05, Color("6e4f38"))


## What the heat left of a pine.
static func _charred(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	var bends: Array[Vector3] = [Vector3.ZERO, Vector3(0.25, 1.7, 0), Vector3(-0.1, 3.2, 0.2), Vector3(0.2, 4.5, 0)]
	parts.tube(bends, [0.24, 0.17, 0.11, 0.02], Color("241f22"))
	for branch in 7:
		var high: float = 1.5 + branch * 0.38
		var turn: float = branch * 2.4
		var out := Vector3(sin(turn), 0.25 + rng.randf() * 0.4, cos(turn)) * (1.3 - branch * 0.12)
		var from := Vector3(0.05, high, 0.05)
		parts.tube([from, from + out * 0.55, from + out + Vector3.UP * 0.2], [0.07, 0.04, 0.008], Color("2c2528"))


## Dry stalks that grow where the salt lets them.
static func _scrub(parts: PartMesh, rng: RandomNumberGenerator) -> void:
	for stalk in 11:
		var angle: float = stalk * 2.4
		var foot := Vector3(sin(angle), 0, cos(angle)) * 0.12
		var tip: Vector3 = foot * rng.randf_range(2.5, 5.0) + Vector3.UP * rng.randf_range(0.4, 0.85)
		parts.rod(foot, tip, 0.03, Color("8d7a5b").lerp(Color("b5a07a"), rng.randf()), 0.0, 0.01)
		if stalk % 2 == 0:
			parts.ball(tip, Vector3(0.09, 0.07, 0.09), Color("b98a78"))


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
static func peak(rng: RandomNumberGenerator, wide: float, tall: float, colour: Color, top := Color("5f8a64")) -> MeshInstance3D:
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
	parts.add(tool.commit(), Transform3D.IDENTITY, colour.darkened(0.18), 0.0, 0.0, colour.darkened(0.1).lerp(top, 0.6), 0.0, tall)
	return Buildings.node(parts, false)
