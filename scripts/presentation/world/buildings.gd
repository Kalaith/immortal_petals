extends RefCounted
## Halls, pavilions, gates and camp furniture, each one vertex-coloured mesh.
## The roof is the signature: eaves that sweep up to lifted corners.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const PROP_SHADER: Shader = preload("res://scripts/presentation/shaders/prop.gdshader")

const WOOD := Color("7c2f2a")
const DARK_WOOD := Color("4a2c26")
const PLASTER := Color("f0e6d4")
const STONE := Color("b3aea5")
const GOLD := Color("e3b653")

static var _material: ShaderMaterial = null


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = PROP_SHADER
	return _material


static func node(parts: PartMesh, shadows: bool = true) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = parts.commit()
	made.material_override = material()
	if not shadows:
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


## A curved roof over a `wide` by `deep` hall: each of its four faces sags from
## the ridge and turns up at the corners.
static func roof_mesh(wide: float, deep: float, tall: float, ridge: float, lift: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across: int = 14
	var up: int = 6
	var base: int = 0
	for face in 4:
		var turned := Basis(Vector3.UP, PI * 0.5 * face)
		var half_wide: float = (wide if face % 2 == 0 else deep) * 0.5
		var half_deep: float = (deep if face % 2 == 0 else wide) * 0.5
		var ridge_here: float = ridge * 0.5 if face % 2 == 0 else 0.0
		var ridge_back: float = 0.0 if face % 2 == 0 else ridge * 0.5
		# Use the lowest strip for a turned-down lip, keeping the triangle budget.
		for row in up + 2:
			var v: float = float(maxi(row - 1, 0)) / up
			var lip: float = minf(0.14, tall * 0.1) if row == 0 else 0.0
			for column in across + 1:
				var u: float = float(column) / across * 2.0 - 1.0
				var corner: float = pow(absf(u), 3.5) * pow(1.0 - v, 2.0)
				tool.add_vertex(turned * Vector3(
					u * lerpf(half_wide * (1.0 + 0.06 * corner), ridge_here, v),
					tall * pow(v, 1.55) + lift * corner - lip,
					lerpf(half_deep * (1.0 + 0.06 * corner), ridge_back, v)))
		for row in up + 1:
			for column in across:
				var a: int = base + row * (across + 1) + column
				for index: int in [a, a + across + 1, a + 1, a + 1, a + across + 1, a + across + 2]:
					tool.add_index(index)
		base += (across + 1) * (up + 2)
	tool.generate_normals()
	return tool.commit()


static func roof(parts: PartMesh, at: Vector3, wide: float, deep: float, tall: float, colour: Color, ridge: float = -1.0) -> void:
	var along: float = maxf(wide - deep, 0.0) + wide * 0.18 if ridge < 0.0 else ridge
	var lift: float = tall * 0.34
	parts.grain = PartMesh.TILES
	parts.add(roof_mesh(wide, deep, tall, along, lift), Transform3D(Basis.IDENTITY, at), colour)
	parts.grain = PartMesh.PLAIN
	# Just under the tiles, which sag close to it near the eaves.
	parts.block(at - Vector3(0, 0.01, 0), Vector3(wide * 0.86, 0.06, deep * 0.86), DARK_WOOD)
	parts.rod(at + Vector3(-along * 0.5 - 0.1, tall, 0), at + Vector3(along * 0.5 + 0.1, tall, 0), 0.11, colour.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		parts.ball(at + Vector3(side * (along * 0.5 + 0.12), tall + 0.12, 0), Vector3(0.14, 0.2, 0.12), GOLD)
		for end: float in [-1.0, 1.0]:
			# Hip ridges run down to the lifted corners.
			var last := Vector3(side * along * 0.5, tall, 0)
			for step in range(1, 7):
				var v: float = 1.0 - step / 6.0
				var next := Vector3(
					side * lerpf(wide * 0.5 * (1.0 + 0.06 * pow(1.0 - v, 2.0)), along * 0.5, v),
					tall * pow(v, 1.55) + lift * pow(1.0 - v, 2.0) + 0.03,
					end * lerpf(deep * 0.5 * (1.0 + 0.06 * pow(1.0 - v, 2.0)), 0.0, v))
				parts.rod(at + last, at + next, 0.065, colour.darkened(0.3))
				last = next
			parts.ball(at + last, Vector3.ONE * 0.1, GOLD)


## A hall on a stone plinth. `open` leaves the walls out (a pavilion); `tiers`
## stacks smaller roofs above.
static func hall(wide: float, deep: float, tall: float, roof_colour: Color, open: bool = false, tiers: int = 1, glow := Color("ffd489")) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.2, 0), Vector3(wide + 1.6, 0.4, deep + 1.6), STONE)
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 0.1, deep * 0.5 + 1.1), Vector3(wide * 0.35, 0.2, 0.8), STONE.lightened(0.08))
	# A pair of lamps under the front eaves.
	for side: float in [-1.0, 1.0]:
		_hanging_lamp(parts, Vector3(side * wide * 0.5, 0.4 + tall - 0.3, deep * 0.5 + 0.55), glow)
	var floor_at: float = 0.4
	var columns: int = maxi(int(wide / 2.2), 2)
	for tier in tiers:
		var w: float = wide * (1.0 - tier * 0.26)
		var d: float = deep * (1.0 - tier * 0.26)
		var h: float = tall * (1.0 if tier == 0 else 0.5)
		for column in columns + 1:
			for side: float in [-1.0, 1.0]:
				parts.rod(Vector3(lerpf(-w, w, float(column) / columns) * 0.5, floor_at, side * d * 0.5), Vector3(lerpf(-w, w, float(column) / columns) * 0.5, floor_at + h, side * d * 0.5), 0.15, WOOD)
		if not open or tier > 0:
			parts.block(Vector3(0, floor_at + h * 0.5, 0), Vector3(w * 0.96, h, d * 0.9), PLASTER)
			for column in columns:
				var x: float = lerpf(-w, w, (column + 0.5) / columns) * 0.5
				for side: float in [-1.0, 1.0]:
					var z: float = side * d * 0.455
					parts.block(Vector3(x, floor_at + h * 0.52, z), Vector3(w / columns * 0.62, h * 0.62, 0.05), glow, 0.55)
					for bar in 3:
						parts.block(Vector3(x + (bar - 1) * w / columns * 0.2, floor_at + h * 0.52, z + side * 0.03), Vector3(0.05, h * 0.62, 0.04), WOOD)
					parts.block(Vector3(x, floor_at + h * 0.52, z + side * 0.03), Vector3(w / columns * 0.62, 0.05, 0.04), WOOD)
		parts.block(Vector3(0, floor_at + h - 0.12, 0), Vector3(w + 0.3, 0.22, d + 0.3), Color("2f6b6a"))
		# Brackets carry the eaves out over the columns.
		for column in columns + 1:
			for side: float in [-1.0, 1.0]:
				parts.block(Vector3(lerpf(-w, w, float(column) / columns) * 0.5, floor_at + h - 0.06, side * (d * 0.5 + 0.35)), Vector3(0.26, 0.2, 0.7), GOLD.darkened(0.15))
		roof(parts, Vector3(0, floor_at + h, 0), w + 2.2, d + 2.2, tall * 0.62 * (1.0 - tier * 0.2), roof_colour)
		floor_at += h + tall * 0.34
	return node(parts)


static func _hanging_lamp(parts: PartMesh, at: Vector3, glow: Color) -> void:
	parts.block(at + Vector3(0, 0.1, 0), Vector3(0.03, 0.5, 0.03), DARK_WOOD)
	parts.ball(at - Vector3(0, 0.3, 0), Vector3(0.2, 0.24, 0.2), Color("d8442e").lerp(glow, 0.35), 0.7)
	parts.block(at - Vector3(0, 0.62, 0), Vector3(0.05, 0.24, 0.05), GOLD)


## A ceremonial gate: posts, a name board and two lifted roofs.
static func gate(wide: float, tall: float, roof_colour: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * wide * 0.5, 0.35, 0), Vector3(0.9, 0.7, 0.9), STONE)
		parts.rod(Vector3(side * wide * 0.5, 0, 0), Vector3(side * wide * 0.5, tall, 0), 0.26, WOOD)
		# A lean-to post braces each side, and a lamp hangs within.
		parts.rod(Vector3(side * wide * 0.5, tall * 0.62, 0), Vector3(side * wide * 0.5, 0, 1.3), 0.1, DARK_WOOD)
		_hanging_lamp(parts, Vector3(side * wide * 0.3, tall * 0.8 - 0.35, 0), Color("ffd489"))
	parts.block(Vector3(0, tall * 0.8, 0), Vector3(wide + 0.8, 0.35, 0.35), DARK_WOOD)
	parts.block(Vector3(0, tall * 0.98, 0), Vector3(wide + 0.8, 0.3, 0.4), Color("2f6b6a"))
	parts.block(Vector3(0, tall * 0.89, 0.12), Vector3(wide * 0.34, 0.62, 0.1), Color("1d2a3c"))
	parts.block(Vector3(0, tall * 0.89, 0.18), Vector3(wide * 0.26, 0.1, 0.03), GOLD, 0.3)
	roof(parts, Vector3(0, tall + 0.1, 0), wide + 2.8, 2.4, 1.3, roof_colour)
	return node(parts)


static func wall(from: Vector3, to: Vector3, tall: float, colour: Color = PLASTER, cap := Color("3c5a66")) -> MeshInstance3D:
	var parts := PartMesh.new()
	var long: float = from.distance_to(to)
	parts.block(Vector3(0, tall * 0.5, 0), Vector3(long, tall, 0.5), colour)
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.2, 0), Vector3(long, 0.4, 0.62), STONE)
	parts.grain = PartMesh.TILES
	parts.block(Vector3(0, tall + 0.08, 0), Vector3(long + 0.1, 0.16, 0.95), cap)
	parts.block(Vector3(0, tall + 0.24, 0), Vector3(long + 0.1, 0.18, 0.45), cap.darkened(0.2))
	var made: MeshInstance3D = node(parts)
	made.position = (from + to) * 0.5
	made.rotation.y = -atan2(to.z - from.z, to.x - from.x)
	return made


static func lantern(tall: float = 1.5, glow := Color("ffcf7a")) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.block(Vector3(0, 0.1, 0), Vector3(0.6, 0.2, 0.6), STONE)
	parts.rod(Vector3(0, 0.1, 0), Vector3(0, tall * 0.65, 0), 0.12, STONE)
	parts.block(Vector3(0, tall * 0.75, 0), Vector3(0.42, 0.36, 0.42), glow, 1.0)
	parts.add(roof_mesh(0.95, 0.95, 0.3, 0.0, 0.12), Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.75 + 0.18, 0)), STONE.darkened(0.25))
	return node(parts)


## A war camp's tent, in its side's colour.
static func tent(colour: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.add(roof_mesh(4.2, 4.2, 2.1, 0.3, 0.35), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), colour)
	# Cloth walls in broad stripes, the flaps tied back from a dark doorway.
	var pale: Color = PLASTER.darkened(0.16)
	parts.block(Vector3(0, 0.7, 0), Vector3(3.3, 1.4, 3.3), pale)
	for turn in 4:
		var facing := Basis(Vector3.UP, PI * 0.5 * turn)
		for x: float in [-1.35, -0.72, 0.72, 1.35]:
			parts.block(facing * Vector3(x, 0.7, 1.66), Vector3(0.3, 1.4, 0.03), colour.darkened(0.12), 0.0, Vector3(0, PI * 0.5 * turn, 0))
		parts.rod(facing * Vector3(2.0, 1.45, 2.0), facing * Vector3(2.75, 0, 2.75), 0.025, DARK_WOOD)
	parts.block(Vector3(0, 0.62, 1.66), Vector3(0.95, 1.24, 0.04), DARK_WOOD.darkened(0.4))
	parts.block(Vector3(0, 1.36, 1.72), Vector3(3.4, 0.12, 0.06), GOLD)
	parts.ball(Vector3(0, 3.5, 0), Vector3(0.12, 0.2, 0.12), GOLD)
	return node(parts)


## A tall war banner. Its cloth has a material of its own so a captured camp
## can change colours: returns [pole node, cloth node].
static func banner(tall: float) -> Array[MeshInstance3D]:
	var parts := PartMesh.new()
	parts.rod(Vector3.ZERO, Vector3(0, tall, 0), 0.07, DARK_WOOD)
	parts.rod(Vector3(-0.1, tall - 0.2, 0), Vector3(1.3, tall - 0.2, 0), 0.045, DARK_WOOD)
	parts.ball(Vector3(0, tall + 0.1, 0), Vector3(0.11, 0.18, 0.11), GOLD)
	var pole: MeshInstance3D = node(parts)
	var silk := PartMesh.new()
	silk.tube([Vector3(0.7, tall - 0.22, 0), Vector3(0.7, tall - 1.6, 0), Vector3(0.7, tall - 3.0, 0)], [Vector2(0.52, 0.015), Vector2(0.5, 0.015), Vector2(0.36, 0.01)], Color.WHITE, 0.12, 0.45)
	var cloth: MeshInstance3D = node(silk)
	pole.add_child(cloth)
	return [pole, cloth]


static func rack() -> MeshInstance3D:
	var parts := PartMesh.new()
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side, 0, 0), Vector3(side, 1.2, 0), 0.06, DARK_WOOD)
	parts.rod(Vector3(-1.1, 1.0, 0), Vector3(1.1, 1.0, 0), 0.05, DARK_WOOD)
	for step in 5:
		var x: float = -0.8 + step * 0.4
		parts.rod(Vector3(x, 0, 0.3), Vector3(x, 1.9, -0.15), 0.025, WOOD)
		parts.rod(Vector3(x, 1.9, -0.15), Vector3(x, 2.25, -0.23), 0.05, Color("dfe8f2"), 0.0, 0.004)
	return node(parts)


## A bronze cauldron for the alchemy pavilion, lit from beneath.
static func cauldron() -> MeshInstance3D:
	var parts := PartMesh.new()
	var bronze := Color("6d7f5e")
	parts.ball(Vector3(0, 0.95, 0), Vector3(0.75, 0.55, 0.75), bronze)
	parts.ring(Vector3(0, 1.3, 0), 0.66, 0.08, GOLD)
	parts.ball(Vector3(0, 1.28, 0), Vector3(0.58, 0.05, 0.58), Color("8effc0"), 1.2)
	for step in 3:
		var out := Vector3(sin(TAU * step / 3.0), 0, cos(TAU * step / 3.0))
		parts.rod(out * 0.62, out * 0.5 + Vector3(0, 0.7, 0), 0.08, bronze)
	parts.ball(Vector3(0, 0.15, 0), Vector3(0.4, 0.2, 0.4), Color("ff9a3c"), 1.5)
	return node(parts)


static func anvil() -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.rod(Vector3.ZERO, Vector3(0, 0.55, 0), 0.34, DARK_WOOD)
	parts.block(Vector3(0, 0.68, 0), Vector3(0.9, 0.24, 0.34), Color("4d5563"))
	parts.rod(Vector3(0.45, 0.7, 0), Vector3(0.8, 0.74, 0), 0.11, Color("4d5563"), 0.0, 0.01)
	parts.block(Vector3(-0.05, 0.83, 0), Vector3(0.75, 0.04, 0.07), Color("ffb066"), 1.5)
	return node(parts)
