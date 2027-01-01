extends RefCounted
## The sanctuary's own buildings. Nobody fights among them, so they carry the
## detail the battlefields go without: terraces with balustrades, bracketed
## eaves, latticed doors, moon windows and a shape of their own each. Every
## building faces +Z and is one vertex-coloured mesh.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")

const WOOD := Buildings.WOOD
const DARK := Buildings.DARK_WOOD
const PLASTER := Buildings.PLASTER
const STONE := Buildings.STONE
const GOLD := Buildings.GOLD
const PALE_STONE := Color("cfc9bd")
const TEAL := Color("2f6b6a")
const GLOW := Color("ffd489")
const JADE := Color("7fc4a4")


# --- The halls ----------------------------------------------------------------

## The meditation hall: a double-eaved hall on a two-step terrace. Improved, it
## gains an upper storey and a wing to either side.
static func meditation(level: int, tiles: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	var floor_at: float = terrace(parts, 14.0, 8.2, 0.35, 2, 4.2)
	storey(parts, Vector3(0, floor_at, 0), 12.0, 6.2, 3.6, 5)
	var top: float = floor_at + 3.6
	Buildings.roof(parts, Vector3(0, top, 0), 14.8, 9.0, 1.7, tiles)
	# The band between the two eaves, then the roof proper.
	parts.block(Vector3(0, top + 1.25, 0), Vector3(9.4, 1.5, 4.7), WOOD)
	parts.block(Vector3(0, top + 1.75, 0), Vector3(9.8, 0.24, 5.0), TEAL)
	_studs(parts, Vector3(0, top + 1.75, 2.52), 9.0, 10)
	if level < 2:
		Buildings.roof(parts, Vector3(0, top + 1.9, 0), 11.8, 6.8, 2.3, tiles)
		_ridge_beasts(parts, Vector3(0, top + 4.2, 0), 6.9, tiles)
	else:
		storey(parts, Vector3(0, top + 1.5, 0), 8.6, 3.9, 2.3, 4)
		balustrade(parts, Vector3(-4.9, top + 1.7, 2.5), Vector3(4.9, top + 1.7, 2.5), 0.6, WOOD)
		Buildings.roof(parts, Vector3(0, top + 3.8, 0), 11.4, 6.6, 2.5, tiles)
		_ridge_beasts(parts, Vector3(0, top + 6.3, 0), 6.6, tiles)
		for side: float in [-1.0, 1.0]:
			var wing := Vector3(side * 10.4, 0, -0.6)
			parts.grain = PartMesh.MASONRY
			parts.block(wing + Vector3(0, 0.25, 0), Vector3(5.0, 0.5, 5.2), STONE)
			parts.grain = PartMesh.PLAIN
			storey(parts, wing + Vector3(0, 0.5, 0), 3.6, 3.8, 2.7, 2)
			Buildings.roof(parts, wing + Vector3(0, 3.2, 0), 5.8, 6.0, 1.7, tiles, 1.2)
	# The name board, hung forward under the eaves.
	parts.block(Vector3(0, top + 1.2, 2.6), Vector3(2.9, 0.95, 0.14), Color("1d2a3c"), 0.0, Vector3(0.16, 0, 0))
	for bar: Array in [[Vector3(0, 0.5, 0), Vector3(3.1, 0.1, 0.2)], [Vector3(0, -0.5, 0), Vector3(3.1, 0.1, 0.2)], [Vector3(-1.5, 0, 0), Vector3(0.1, 1.1, 0.2)], [Vector3(1.5, 0, 0), Vector3(0.1, 1.1, 0.2)]]:
		parts.block(Vector3(0, top + 1.2, 2.62) + bar[0], bar[1], GOLD)
	for step in 4:
		parts.block(Vector3(-0.96 + step * 0.64, top + 1.2, 2.7), Vector3(0.36, 0.4, 0.05), GOLD, 0.3)
	for side: float in [-1.0, 1.0]:
		_censer(parts, Vector3(side * 3.6, 0, 6.3))
	return Buildings.node(parts)


## Six pillars under two green roofs, drawers of herbs, and the cauldron.
static func alchemy(tiles: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	round_terrace(parts, 4.1, 0.5, 6)
	var tall: float = 3.1
	for step in 6:
		var out: Vector3 = _corner(step, 6, 3.3)
		_column(parts, out + Vector3(0, 0.5, 0), tall)
		var next: Vector3 = _corner(step + 1, 6, 3.3)
		_beam(parts, out + Vector3(0, tall + 0.35, 0), next + Vector3(0, tall + 0.35, 0), 0.26, TEAL)
		_beam(parts, out + Vector3(0, tall + 0.02, 0), next + Vector3(0, tall + 0.02, 0), 0.12, GOLD.darkened(0.1))
		hanging_lamp(parts, (out + next) * 0.5 + Vector3(0, tall - 0.1, 0), JADE.lightened(0.3), 0.8)
		# A low rail, left open at the front.
		if step != 0:
			balustrade(parts, next + Vector3(0, 0.5, 0), out + Vector3(0, 0.5, 0), 0.62, WOOD)
	spire(parts, Vector3(0, 0.5 + tall, 0), 4.4, 1.35, 6, tiles)
	for step in 6:
		_beam(parts, _corner(step, 6, 1.9) + Vector3(0, tall + 1.75, 0), _corner(step + 1, 6, 1.9) + Vector3(0, tall + 1.75, 0), 1.0, WOOD)
	spire(parts, Vector3(0, tall + 2.2, 0), 3.0, 1.9, 6, tiles)
	_gourd(parts, Vector3(0, tall + 4.05, 0), 1.0, GOLD, 0.2)
	# Herb drawers along the back, jars on top.
	var chest := Vector3(0, 0.5, -2.25)
	parts.block(chest + Vector3(0, 0.75, 0), Vector3(2.5, 1.5, 0.55), DARK)
	for row in 4:
		for column in 6:
			parts.block(chest + Vector3(-1.02 + column * 0.41, 0.24 + row * 0.35, 0.29), Vector3(0.35, 0.29, 0.04), WOOD.lightened(0.12))
			parts.block(chest + Vector3(-1.02 + column * 0.41, 0.24 + row * 0.35, 0.33), Vector3(0.07, 0.05, 0.04), GOLD)
	for step in 5:
		var tint: Color = [Color("5f9fb0"), Color("d9cfae"), Color("88a86a"), Color("b0694a"), Color("5f9fb0")][step]
		parts.ball(chest + Vector3(-0.95 + step * 0.47, 1.68, 0), Vector3(0.16, 0.2, 0.16), tint)
		parts.rod(chest + Vector3(-0.95 + step * 0.47, 1.84, 0), chest + Vector3(-0.95 + step * 0.47, 1.94, 0), 0.07, DARK)
	# Herbs drying on racks outside.
	for side: float in [-1.0, 1.0]:
		var rack := Vector3(side * 4.9, 0, 2.2)
		for shelf in 3:
			parts.block(rack + Vector3(0, 0.5 + shelf * 0.45, 0), Vector3(1.0, 0.05, 0.9), WOOD)
			parts.ball(rack + Vector3(0, 0.56 + shelf * 0.45, 0), Vector3(0.44, 0.07, 0.38), [Color("88a86a"), Color("c9a25c"), Color("b5657a")][shelf])
		for x: float in [-0.5, 0.5]:
			for z: float in [-0.44, 0.44]:
				parts.rod(rack + Vector3(x, 0, z), rack + Vector3(x, 1.6, z), 0.04, DARK)
	return Buildings.node(parts)


## A working forge: brick furnace and chimney at the back, tools, a trough and
## finished blades, under a heavy roof on stone piers.
static func forge(tiles: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.22, 0), Vector3(8.6, 0.44, 7.2), STONE.darkened(0.1))
	for x: float in [-3.3, 3.3]:
		for z: float in [-2.6, 2.6]:
			parts.block(Vector3(x, 1.1, z), Vector3(0.75, 1.4, 0.75), STONE.darkened(0.18))
	var brick := Color("8a5a4a")
	parts.block(Vector3(0, 1.9, -2.5), Vector3(5.9, 2.9, 0.5), STONE.darkened(0.12))
	parts.block(Vector3(0, 1.45, -1.8), Vector3(2.7, 2.0, 1.6), brick)
	parts.block(Vector3(0, 2.8, -2.1), Vector3(1.9, 0.9, 1.2), brick)
	parts.block(Vector3(0, 5.2, -2.3), Vector3(1.15, 4.6, 1.0), brick)
	parts.block(Vector3(0, 7.5, -2.3), Vector3(1.45, 0.3, 1.3), STONE.darkened(0.2))
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 1.3, -0.99), Vector3(1.3, 1.0, 0.06), Color("3a2320"))
	parts.ball(Vector3(0, 1.1, -0.96), Vector3(0.6, 0.45, 0.1), Color("ff8a34"), 1.6)
	parts.ball(Vector3(0.05, 1.0, -0.9), Vector3(0.36, 0.26, 0.1), Color("ffe08a"), 1.8)
	for x: float in [-3.3, 3.3]:
		for z: float in [-2.6, 2.6]:
			parts.rod(Vector3(x, 1.8, z), Vector3(x, 3.6, z), 0.2, WOOD)
			parts.rod(Vector3(x, 2.7, z), Vector3(x * 0.72, 3.5, z), 0.1, DARK)
	for z: float in [-2.6, 2.6]:
		_beam(parts, Vector3(-3.7, 3.55, z), Vector3(3.7, 3.55, z), 0.32, DARK)
	for x: float in [-3.3, 3.3]:
		_beam(parts, Vector3(x, 3.55, -3.0), Vector3(x, 3.55, 3.0), 0.28, DARK)
	_studs(parts, Vector3(0, 3.55, 2.8), 6.4, 7)
	for side: float in [-1.0, 1.0]:
		hanging_lamp(parts, Vector3(side * 2.2, 3.3, 2.9), Color("ff9a4c"))
	Buildings.roof(parts, Vector3(0, 3.7, 0), 9.4, 7.8, 2.1, tiles)
	_ridge_beasts(parts, Vector3(0, 5.8, 0), 3.2, tiles)
	# Blades on the back wall, either side of the fire.
	for side: float in [-1.0, 1.0]:
		for step in 3:
			var at := Vector3(side * (1.75 + step * 0.42), 1.0, -2.2)
			parts.rod(at + Vector3(0, 0.45, 0), at + Vector3(0, 1.75, 0), 0.05, Color("dfe8f2"), 0.05, 0.01)
			parts.block(at + Vector3(0, 0.42, 0), Vector3(0.24, 0.06, 0.08), GOLD)
			parts.rod(at + Vector3(0, 0.08, 0), at + Vector3(0, 0.4, 0), 0.035, DARK)
	# Quenching trough, a stack of ingots, charcoal.
	parts.block(Vector3(2.5, 0.72, 0.6), Vector3(0.9, 0.56, 1.9), DARK)
	parts.block(Vector3(2.5, 0.99, 0.6), Vector3(0.7, 0.04, 1.7), Color("6fb3c4"), 0.15)
	for step in 6:
		parts.block(Vector3(-2.7 + (step % 3) * 0.34, 0.53 + int(step / 3.0) * 0.18, 1.3), Vector3(0.28, 0.16, 0.7), Color("68717f"))
	for step in 7:
		parts.ball(Vector3(-2.5 + sin(step * 2.3) * 0.5, 0.55, -0.4 + cos(step * 1.7) * 0.45), Vector3(0.2, 0.15, 0.2), Color("3b3634"))
	return Buildings.node(parts)


## The guest lodge: a long low house with a porch, a moon door, a side room
## and a fenced garden with a tea table.
static func lodge(tiles: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.2, -0.3), Vector3(9.6, 0.4, 7.0), STONE)
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 0.43, 2.1), Vector3(9.0, 0.08, 1.9), Color("a5734c"))
	parts.block(Vector3(0, 0.1, 3.6), Vector3(2.0, 0.2, 0.8), PALE_STONE)
	_house_body(parts, Vector3(0, 0.4, -0.9), 8.4, 4.0, 2.8)
	_moon_door(parts, Vector3(0, 1.75, 1.14), 1.15)
	for column in 5:
		if column != 2:
			_column(parts, Vector3(-4.2 + column * 2.1, 0.4, 2.8), 2.45, 0.12)
	_beam(parts, Vector3(-4.5, 2.95, 2.8), Vector3(4.5, 2.95, 2.8), 0.24, TEAL)
	_studs(parts, Vector3(0, 2.95, 2.94), 8.4, 9)
	for side: float in [-1.0, 1.0]:
		balustrade(parts, Vector3(side * 4.2, 0.45, 2.8), Vector3(side * 2.1, 0.45, 2.8), 0.55, WOOD)
		hanging_lamp(parts, Vector3(side * 1.5, 2.8, 2.9), GLOW)
	Buildings.roof(parts, Vector3(0, 3.1, 0.1), 10.8, 8.0, 2.3, tiles)
	_ridge_beasts(parts, Vector3(0, 5.4, 0.1), 4.6, tiles)
	# A dormer lights the loft.
	parts.block(Vector3(0, 4.15, 1.9), Vector3(1.9, 1.0, 1.4), PLASTER)
	parts.block(Vector3(0, 4.15, 2.62), Vector3(1.4, 0.6, 0.06), GLOW, 0.5)
	for bar in 4:
		parts.block(Vector3(-0.6 + bar * 0.4, 4.15, 2.67), Vector3(0.05, 0.6, 0.04), WOOD)
	Buildings.roof(parts, Vector3(0, 4.7, 1.9), 3.0, 2.6, 0.8, tiles)
	# Tea under the eaves' edge, and flowers in pots.
	parts.rod(Vector3(3.2, 0, 5.0), Vector3(3.2, 0.62, 5.0), 0.16, STONE)
	parts.rod(Vector3(3.2, 0.62, 5.0), Vector3(3.2, 0.72, 5.0), 0.62, PALE_STONE)
	parts.ball(Vector3(3.2, 0.84, 5.0), Vector3(0.15, 0.13, 0.15), Color("5f9fb0"))
	for step in 3:
		var out: Vector3 = Basis(Vector3.UP, TAU * step / 3.0) * Vector3(0, 0, 1.05)
		parts.rod(Vector3(3.2, 0, 5.0) + out, Vector3(3.2, 0.4, 5.0) + out, 0.22, STONE.lightened(0.05))
	for x: float in [-1.5, 1.5, -3.4, 4.4]:
		flower_pot(parts, Vector3(x, 0, 3.75), Color("ee93b5") if x < 0.0 else Color("f2c25c"))
	return Buildings.node(parts)


## A small dwelling for the disciples' quarters. `kind` varies it.
static func house(kind: int) -> MeshInstance3D:
	var parts := PartMesh.new()
	var tiles: Color = [Color("4c7387"), Color("6a5f86"), Color("52806f")][kind % 3]
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, -0.3, 0), Vector3(6.6, 1.2, 5.2), STONE)
	parts.grain = PartMesh.PLAIN
	_house_body(parts, Vector3(0, 0.3, 0), 5.6, 3.8, 2.6)
	parts.block(Vector3(0, 1.35, 1.93), Vector3(1.3, 2.1, 0.1), WOOD)
	parts.block(Vector3(0, 1.75, 1.99), Vector3(0.9, 1.0, 0.05), GLOW, 0.5)
	for bar in 3:
		parts.block(Vector3(-0.3 + bar * 0.3, 1.75, 2.02), Vector3(0.05, 1.0, 0.04), WOOD)
	hanging_lamp(parts, Vector3(1.1, 2.6, 2.3), GLOW, 0.8)
	var top: float = 2.9
	if kind % 3 == 1:
		Buildings.roof(parts, Vector3(0, top, 0), 7.4, 5.6, 0.9, tiles)
		_house_body(parts, Vector3(0, top + 0.5, 0), 4.2, 2.7, 1.9)
		top += 2.4
		Buildings.roof(parts, Vector3(0, top, 0), 6.0, 4.5, 1.6, tiles)
	else:
		Buildings.roof(parts, Vector3(0, top, 0), 7.4, 5.6, 2.0, tiles)
	flower_pot(parts, Vector3(-1.2, 0.3, 2.3), Color("ee93b5"))
	return Buildings.node(parts)


## The scripture pagoda: seven eight-sided storeys, each with its gallery, and
## bells at the corners.
static func pagoda(tiles: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.fine = 0.6
	round_terrace(parts, 4.2, 0.5, 8)
	round_terrace(parts, 3.6, 0.9, 8)
	var at: float = 0.9
	for level in 7:
		var far: float = 2.75 - level * 0.24
		var tall: float = 2.5 - level * 0.16
		for step in 8:
			var a: Vector3 = _corner(step, 8, far)
			var b: Vector3 = _corner(step + 1, 8, far)
			var middle: Vector3 = (a + b) * 0.5
			var out: Vector3 = middle.normalized()
			var facing: float = atan2(out.x, out.z)
			var wide: float = a.distance_to(b)
			parts.block(middle * 0.97 + Vector3(0, at + tall * 0.5, 0), Vector3(wide, tall, 0.2), PLASTER, 0.0, Vector3(0, facing, 0))
			parts.rod(a + Vector3(0, at, 0), a + Vector3(0, at + tall, 0), 0.12, WOOD)
			_beam(parts, a + Vector3(0, at + tall - 0.14, 0), b + Vector3(0, at + tall - 0.14, 0), 0.24, TEAL)
			# Lit doorways to the four quarters, lattice between.
			if step % 2 == 0:
				parts.block(middle * 1.02 + Vector3(0, at + tall * 0.42, 0), Vector3(wide * 0.5, tall * 0.68, 0.12), GLOW, 0.6, Vector3(0, facing, 0))
				parts.block(middle * 1.05 + Vector3(0, at + tall * 0.42, 0), Vector3(0.06, tall * 0.68, 0.1), WOOD, 0.0, Vector3(0, facing, 0))
			else:
				parts.block(middle * 1.02 + Vector3(0, at + tall * 0.5, 0), Vector3(wide * 0.5, tall * 0.3, 0.1), WOOD, 0.0, Vector3(0, facing, 0))
			if level > 0:
				_beam(parts, _corner(step, 8, far + 0.5) + Vector3(0, at + 0.42, 0), _corner(step + 1, 8, far + 0.5) + Vector3(0, at + 0.42, 0), 0.07, WOOD)
				parts.rod(_corner(step, 8, far + 0.5) + Vector3(0, at, 0), _corner(step, 8, far + 0.5) + Vector3(0, at + 0.48, 0), 0.05, WOOD)
		if level > 0:
			parts.rod(Vector3(0, at - 0.08, 0), Vector3(0, at + 0.04, 0), far + 0.6, DARK)
		spire(parts, Vector3(0, at + tall, 0), far + 1.25, 0.95 if level < 6 else 2.0, 8, tiles, 0.3, far * 0.72 if level < 6 else 0.0)
		for step in 8:
			var tip: Vector3 = _corner(step, 8, (far + 1.25) / cos(PI / 8.0) * 1.03) + Vector3(0, at + tall + 0.05, 0)
			parts.ball(tip, Vector3(0.09, 0.13, 0.09), GOLD)
		at += tall + 0.72
	at += 1.2
	parts.rod(Vector3(0, at - 0.3, 0), Vector3(0, at + 2.8, 0), 0.1, GOLD, 0.2, 0.02)
	for step in 5:
		parts.ball(Vector3(0, at + 0.3 + step * 0.4, 0), Vector3(0.42 - step * 0.06, 0.09, 0.42 - step * 0.06), GOLD, 0.2)
	return Buildings.node(parts)


## The mountain gate: a tall middle bay between two lower ones.
static func gate(wide: float, tall: float, tiles: Color) -> MeshInstance3D:
	var parts := PartMesh.new()
	var half: float = wide * 0.5
	for side: float in [-1.0, 1.0]:
		for post: Array in [[half, tall], [half + 2.9, tall * 0.74]]:
			var foot := Vector3(side * float(post[0]), 0, 0)
			parts.block(foot + Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 1.3), PALE_STONE)
			# Drum stones before and behind.
			for face: float in [-1.0, 1.0]:
				parts.rod(foot + Vector3(-0.16, 0.85, face * 0.55), foot + Vector3(0.16, 0.85, face * 0.55), 0.34, STONE)
			_column(parts, foot, float(post[1]), 0.25)
		var low: float = tall * 0.74
		_beam(parts, Vector3(side * half, low * 0.78, 0), Vector3(side * (half + 3.2), low * 0.78, 0), 0.24, DARK)
		_beam(parts, Vector3(side * half, low - 0.1, 0), Vector3(side * (half + 3.2), low - 0.1, 0), 0.32, TEAL)
		Buildings.roof(parts, Vector3(side * (half + 1.6), low + 0.1, 0), 4.5, 2.3, 1.0, tiles)
		hanging_lamp(parts, Vector3(side * half * 0.58, tall * 0.74, 0), GLOW, 1.3)
	_beam(parts, Vector3(-half - 0.4, tall * 0.78, 0), Vector3(half + 0.4, tall * 0.78, 0), 0.3, DARK)
	_beam(parts, Vector3(-half - 0.4, tall - 0.05, 0), Vector3(half + 0.4, tall - 0.05, 0), 0.38, TEAL)
	for face: float in [-1.0, 1.0]:
		_studs(parts, Vector3(0, tall - 0.05, face * 0.2), wide, 9)
		parts.block(Vector3(0, tall * 0.89, face * 0.16), Vector3(wide * 0.4, 0.74, 0.08), Color("1d2a3c"))
		for step in 4:
			parts.block(Vector3((step - 1.5) * 0.62, tall * 0.89, face * 0.22), Vector3(0.38, 0.42, 0.04), GOLD, 0.35)
	for step in 7:
		_bracket(parts, Vector3(lerpf(-half, half, step / 6.0), tall + 0.14, 0), 0.9)
	Buildings.roof(parts, Vector3(0, tall + 0.5, 0), wide + 2.6, 3.0, 1.6, tiles)
	_ridge_beasts(parts, Vector3(0, tall + 2.1, 0), wide + 1.5, tiles)
	return Buildings.node(parts)


## The sect's wall: capped piers along it, with fan-shaped windows between.
static func wall(from: Vector3, to: Vector3, tall: float) -> MeshInstance3D:
	var made: MeshInstance3D = Buildings.wall(from, to, tall)
	var parts := PartMesh.new()
	var long: float = from.distance_to(to)
	var bays: int = maxi(roundi(long / 6.0), 1)
	for step in bays + 1:
		var x: float = lerpf(-long, long, float(step) / bays) * 0.5
		parts.grain = PartMesh.MASONRY
		parts.block(Vector3(x, tall * 0.5 + 0.1, 0), Vector3(0.8, tall + 0.2, 0.8), PALE_STONE)
		parts.grain = PartMesh.PLAIN
		parts.add(Buildings.roof_mesh(1.35, 1.35, 0.42, 0.0, 0.16), Transform3D(Basis.IDENTITY, Vector3(x, tall + 0.2, 0)), Color("3c5a66"))
		parts.ball(Vector3(x, tall + 0.66, 0), Vector3(0.1, 0.13, 0.1), GOLD)
		if step == bays:
			break
		var middle: float = x + long / bays * 0.5
		for face: float in [-1.0, 1.0]:
			parts.block(Vector3(middle, tall * 0.58, face * 0.26), Vector3(1.3, 0.72, 0.05), Color("5b7f86"))
			for bar in 5:
				parts.block(Vector3(middle - 0.52 + bar * 0.26, tall * 0.58, face * 0.3), Vector3(0.05, 0.72, 0.04), PALE_STONE)
			for high: float in [-0.4, 0.4]:
				parts.block(Vector3(middle, tall * 0.58 + high, face * 0.29), Vector3(1.5, 0.1, 0.08), PALE_STONE)
	made.add_child(Buildings.node(parts))
	return made


# --- Pieces -------------------------------------------------------------------

static func _corner(step: int, sides: int, far: float) -> Vector3:
	var angle: float = TAU * (step - 0.5) / sides
	return Vector3(sin(angle) * far, 0, cos(angle) * far)


static func _beam(parts: PartMesh, from: Vector3, to: Vector3, thick: float, colour: Color) -> void:
	var along: Vector3 = to - from
	parts.block((from + to) * 0.5, Vector3(along.length() + thick * 0.4, thick, maxf(thick * 0.8, 0.07) if thick < 0.5 else 0.16), colour, 0.0, Vector3(0, atan2(-along.z, along.x), 0))


static func _column(parts: PartMesh, foot: Vector3, tall: float, thick: float = 0.16) -> void:
	parts.rod(foot, foot + Vector3(0, 0.22, 0), thick * 1.7, PALE_STONE, 0.0, thick * 1.3)
	parts.rod(foot + Vector3(0, 0.2, 0), foot + Vector3(0, tall, 0), thick, WOOD)
	parts.rod(foot + Vector3(0, tall - 0.34, 0), foot + Vector3(0, tall - 0.24, 0), thick * 1.12, GOLD)


## Three arms stepping outward under an eave.
static func _bracket(parts: PartMesh, at: Vector3, size: float = 1.0) -> void:
	for step in 3:
		var wide: float = (0.24 + step * 0.2) * size
		parts.block(at + Vector3(0, step * 0.13 * size, 0), Vector3(wide, 0.1 * size, wide * 1.3), GOLD.darkened(0.12) if step == 1 else TEAL.lightened(0.1))


static func _studs(parts: PartMesh, middle: Vector3, wide: float, count: int) -> void:
	for step in count:
		parts.block(middle + Vector3(lerpf(-wide, wide, (step + 0.5) / count) * 0.5, 0, 0), Vector3(0.13, 0.13, 0.05), GOLD, 0.0, Vector3(0, 0, PI * 0.25))


## Curled dragon tails at both ends of a ridge and a pearl between them.
static func _ridge_beasts(parts: PartMesh, at: Vector3, long: float, tiles: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = at + Vector3(side * long * 0.5, 0, 0)
		parts.tube([foot + Vector3(-side * 0.5, 0.05, 0), foot + Vector3(0, 0.4, 0), foot + Vector3(-side * 0.08, 0.9, 0), foot + Vector3(-side * 0.38, 0.95, 0)],
			[Vector2(0.16, 0.13), Vector2(0.22, 0.15), Vector2(0.13, 0.1), Vector2(0.03, 0.03)], GOLD.lerp(tiles, 0.25), 0.0, 0.0, null, Vector3(0, 0, 1))
	parts.ball(at + Vector3(0, 0.3, 0), Vector3(0.2, 0.26, 0.2), GOLD, 0.15)


## Steps of dressed stone with a balustrade round the top one, open for stairs
## at the front. Returns the height of its floor.
static func terrace(parts: PartMesh, wide: float, deep: float, rise: float, steps: int, stairs: float) -> float:
	for step in steps:
		var out: float = (steps - 1 - step) * 1.0
		var at: float = step * rise
		parts.grain = PartMesh.MASONRY
		parts.block(Vector3(0, at + rise * 0.5, 0), Vector3(wide + out * 2.0, rise, deep + out * 2.0), STONE)
		parts.grain = PartMesh.PLAIN
		parts.block(Vector3(0, at + rise - 0.04, 0), Vector3(wide + out * 2.0 + 0.16, 0.1, deep + out * 2.0 + 0.16), PALE_STONE)
	var high: float = rise * steps
	var count: int = steps * 2
	for step in count:
		var tread: float = high * (1.0 - float(step + 1) / (count + 1))
		parts.block(Vector3(0, tread * 0.5, deep * 0.5 + 0.2 + step * 0.42), Vector3(stairs, tread, 0.44), PALE_STONE)
	for side: float in [-1.0, 1.0]:
		var x: float = side * (wide * 0.5 - 0.15)
		var z: float = deep * 0.5 - 0.15
		balustrade(parts, Vector3(side * stairs * 0.5, high, z), Vector3(x, high, z), 0.62, PALE_STONE)
		balustrade(parts, Vector3(x, high, z), Vector3(x, high, -z), 0.62, PALE_STONE)
	return high


static func round_terrace(parts: PartMesh, far: float, high: float, sides: int) -> void:
	for lip in 2:
		var slab := CylinderMesh.new()
		slab.radial_segments = sides
		slab.rings = 0
		slab.bottom_radius = far + lip * 0.09
		slab.top_radius = slab.bottom_radius
		slab.height = high if lip == 0 else 0.1
		parts.grain = PartMesh.MASONRY if lip == 0 else PartMesh.PLAIN
		parts.add(slab, Transform3D(Basis(Vector3.UP, PI / sides), Vector3(0, high * 0.5 if lip == 0 else high - 0.04, 0)), STONE if lip == 0 else PALE_STONE)
	parts.grain = PartMesh.PLAIN


static func balustrade(parts: PartMesh, from: Vector3, to: Vector3, high: float, colour: Color) -> void:
	var count: int = maxi(roundi(from.distance_to(to) / 1.25), 1)
	var fine: float = parts.fine
	parts.fine = 0.5
	for step in count + 1:
		var foot: Vector3 = from.lerp(to, float(step) / count)
		parts.block(foot + Vector3(0, high * 0.55, 0), Vector3(0.15, high * 1.1, 0.15), colour)
		parts.ball(foot + Vector3(0, high * 1.18, 0), Vector3(0.1, 0.12, 0.1), colour.lightened(0.1))
	for share: float in [0.35, 0.85]:
		_beam(parts, from + Vector3(0, high * share, 0), to + Vector3(0, high * share, 0), 0.09, colour)
	parts.fine = fine


## One storey of a great hall: columns, latticed doors and windows along the
## front and back, a moon window at either end, a painted beam and brackets.
static func storey(parts: PartMesh, at: Vector3, wide: float, deep: float, tall: float, bays: int) -> void:
	parts.block(at + Vector3(0, tall * 0.5, 0), Vector3(wide * 0.97, tall, deep * 0.88), PLASTER)
	parts.block(at + Vector3(0, tall * 0.13, 0), Vector3(wide * 0.975, tall * 0.26, deep * 0.895), WOOD.darkened(0.15))
	var bay: float = wide / bays
	for column in bays + 1:
		for side: float in [-1.0, 1.0]:
			var x: float = lerpf(-wide, wide, float(column) / bays) * 0.5
			_column(parts, at + Vector3(x, 0, side * deep * 0.5), tall, 0.17)
			_bracket(parts, at + Vector3(x, tall - 0.44, side * (deep * 0.5 + 0.2)))
	for column in bays:
		var x: float = lerpf(-wide, wide, (column + 0.5) / bays) * 0.5
		for side: float in [-1.0, 1.0]:
			var z: float = side * deep * 0.452
			var door: bool = column == bays / 2 and bays % 2 == 1 and side > 0.0
			_lattice(parts, at + Vector3(x, tall * (0.45 if door else 0.54), z), bay * 0.74, tall * (0.82 if door else 0.52), side, door)
	for side: float in [-1.0, 1.0]:
		var middle: Vector3 = at + Vector3(side * wide * 0.487, tall * 0.55, 0)
		parts.rod(middle, middle + Vector3(side * 0.04, 0, 0), tall * 0.24, GLOW, 0.5)
		parts.ring(middle + Vector3(side * 0.05, 0, 0), tall * 0.25, 0.07, WOOD, 0.0, Vector3(0, 0, PI * 0.5))
		for bar in 3:
			parts.block(middle + Vector3(side * 0.06, 0, (bar - 1) * tall * 0.13), Vector3(0.04, tall * 0.42, 0.05), WOOD)
	for side: float in [-1.0, 1.0]:
		parts.block(at + Vector3(0, tall - 0.16, side * deep * 0.5), Vector3(wide + 0.5, 0.3, 0.26), TEAL)
		parts.block(at + Vector3(0, tall - 0.36, side * deep * 0.5), Vector3(wide + 0.3, 0.09, 0.2), GOLD.darkened(0.1))
		_studs(parts, at + Vector3(0, tall - 0.16, side * (deep * 0.5 + 0.15)), wide, bays * 2)
		parts.block(at + Vector3(side * wide * 0.5, tall - 0.16, 0), Vector3(0.26, 0.3, deep + 0.3), TEAL)


## Paper behind a wooden lattice, lit from within.
static func _lattice(parts: PartMesh, at: Vector3, wide: float, tall: float, side: float, door: bool) -> void:
	parts.block(at, Vector3(wide, tall, 0.06), GLOW, 0.5)
	var front := Vector3(0, 0, side * 0.05)
	var columns: int = 6 if door else 5
	for bar in columns + 1:
		var edge: bool = bar == 0 or bar == columns or (door and bar * 2 == columns)
		parts.block(at + front + Vector3(lerpf(-wide, wide, float(bar) / columns) * 0.5, 0, 0), Vector3(0.1 if edge else 0.04, tall, 0.06), WOOD)
	for bar in 5:
		parts.block(at + front + Vector3(0, lerpf(-tall, tall, bar / 4.0) * 0.5, 0), Vector3(wide + 0.1, 0.1 if bar % 4 == 0 else 0.04, 0.06), WOOD)
	if door:
		parts.block(at + front + Vector3(0, -tall * 0.34, 0), Vector3(wide, tall * 0.3, 0.07), WOOD.lightened(0.06))
		for half: float in [-1.0, 1.0]:
			parts.ring(at + front * 2.0 + Vector3(half * 0.22, -tall * 0.02, 0), 0.1, 0.025, GOLD, 0.0, Vector3(PI * 0.5, 0, 0))


## White walls framed in dark timber, with a window either side of the front.
static func _house_body(parts: PartMesh, at: Vector3, wide: float, deep: float, tall: float) -> void:
	parts.block(at + Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep), PLASTER)
	parts.block(at + Vector3(0, tall * 0.1, 0), Vector3(wide + 0.06, tall * 0.2, deep + 0.06), STONE)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.block(at + Vector3(side * wide * 0.5, tall * 0.5, z * deep * 0.5), Vector3(0.2, tall, 0.2), DARK)
			parts.block(at + Vector3(side * wide * 0.17, tall * 0.5, z * deep * 0.5), Vector3(0.13, tall, 0.1), DARK)
			_lattice(parts, at + Vector3(side * wide * 0.335, tall * 0.58, z * (deep * 0.5 + 0.02)), wide * 0.2, tall * 0.42, z, false)
		parts.block(at + Vector3(0, tall * 0.9, side * deep * 0.5), Vector3(wide + 0.2, 0.16, 0.14), DARK)
		parts.block(at + Vector3(side * wide * 0.5, tall * 0.9, 0), Vector3(0.14, 0.16, deep), DARK)
		parts.block(at + Vector3(side * wide * 0.5, tall * 0.5, 0), Vector3(0.1, tall, 0.13), DARK)


static func _moon_door(parts: PartMesh, at: Vector3, far: float) -> void:
	var disc := CylinderMesh.new()
	disc.bottom_radius = far
	disc.top_radius = far
	disc.height = 0.1
	disc.radial_segments = 28
	disc.rings = 0
	parts.add(disc, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), GLOW, 0.45)
	parts.ring(at + Vector3(0, 0, 0.05), far, 0.12, WOOD, 0.0, Vector3(PI * 0.5, 0, 0))
	# A plum branch painted across the paper.
	parts.tube([at + Vector3(-far * 0.8, -far * 0.4, 0.08), at + Vector3(-0.1, 0.05, 0.08), at + Vector3(far * 0.55, far * 0.5, 0.08)], [0.05, 0.035, 0.015], DARK)
	for spot: Vector2 in [Vector2(-0.3, 0.1), Vector2(0.15, 0.3), Vector2(0.5, 0.3), Vector2(-0.6, -0.1)]:
		parts.ball(at + Vector3(spot.x * far, spot.y * far, 0.09), Vector3(0.1, 0.1, 0.03), Color("e0708f"))


static func hanging_lamp(parts: PartMesh, at: Vector3, glow: Color, size: float = 1.0) -> void:
	parts.block(at, Vector3(0.03, 0.4, 0.03) * size, DARK)
	parts.ball(at - Vector3(0, 0.42, 0) * size, Vector3(0.25, 0.27, 0.25) * size, Color("dd4a33").lerp(glow, 0.3), 0.7)
	for end: float in [-0.18, -0.66]:
		parts.rod(at + Vector3(0, end - 0.03, 0) * size, at + Vector3(0, end + 0.03, 0) * size, 0.13 * size, GOLD)
	parts.block(at - Vector3(0, 0.84, 0) * size, Vector3(0.05, 0.3, 0.05) * size, GOLD)


static func flower_pot(parts: PartMesh, at: Vector3, bloom: Color) -> void:
	var fine: float = parts.fine
	parts.fine = 0.6
	parts.rod(at, at + Vector3(0, 0.34, 0), 0.17, Color("5b7f96"), 0.0, 0.25)
	parts.ball(at + Vector3(0, 0.52, 0), Vector3(0.3, 0.24, 0.3), Color("5f9157"))
	for step in 6:
		var out: Vector3 = Basis(Vector3.UP, step * 1.1) * Vector3(0, 0, 0.2)
		parts.ball(at + out + Vector3(0, 0.66 + 0.05 * (step % 2), 0), Vector3(0.09, 0.07, 0.09), bloom, 0.1)
	parts.fine = fine


static func _gourd(parts: PartMesh, at: Vector3, size: float, colour: Color, glow: float) -> void:
	parts.ball(at + Vector3(0, 0.25, 0) * size, Vector3(0.34, 0.3, 0.34) * size, colour, glow)
	parts.ball(at + Vector3(0, 0.68, 0) * size, Vector3(0.21, 0.2, 0.21) * size, colour, glow)
	parts.rod(at + Vector3(0, 0.8, 0) * size, at + Vector3(0, 1.15, 0) * size, 0.06 * size, colour, glow, 0.01)


## A bronze censer on three legs; its smoke is the view's.
static func _censer(parts: PartMesh, at: Vector3) -> void:
	var bronze := Color("7c7350")
	for step in 3:
		var out: Vector3 = Basis(Vector3.UP, TAU * step / 3.0) * Vector3(0, 0, 0.36)
		parts.rod(at + out * 1.15, at + out + Vector3(0, 0.55, 0), 0.08, bronze)
	parts.ball(at + Vector3(0, 0.75, 0), Vector3(0.52, 0.34, 0.52), bronze)
	parts.ring(at + Vector3(0, 0.95, 0), 0.46, 0.06, GOLD)
	for side: float in [-1.0, 1.0]:
		parts.ring(at + Vector3(side * 0.5, 1.08, 0), 0.14, 0.035, GOLD, 0.0, Vector3(PI * 0.5, 0, 0))
	parts.ball(at + Vector3(0, 1.0, 0), Vector3(0.3, 0.07, 0.3), Color("ff9a4c"), 0.9)


## A swept roof over a regular polygon, `far` from its middle to an eave. With
## `stop` it ends at that distance, for the next storey to stand on.
static func spire_mesh(far: float, tall: float, sides: int, lift: float, stop: float = 0.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across: int = 8
	var up: int = 6
	var slope: float = tan(PI / sides)
	for face in sides:
		var turned := Basis(Vector3.UP, TAU * face / sides)
		var base: int = face * (across + 1) * (up + 1)
		for row in up + 1:
			var v: float = float(row) / up
			for column in across + 1:
				var u: float = float(column) / across * 2.0 - 1.0
				var corner: float = pow(absf(u), 3.0) * pow(1.0 - v, 2.0)
				var out: float = lerpf(far, maxf(stop, 0.05), v) * (1.0 + 0.05 * corner)
				tool.add_vertex(turned * Vector3(u * out * slope, tall * pow(v, 1.5) + lift * corner, out))
		for row in up:
			for column in across:
				var a: int = base + row * (across + 1) + column
				for index: int in [a, a + across + 1, a + 1, a + 1, a + across + 1, a + across + 2]:
					tool.add_index(index)
	tool.generate_normals()
	return tool.commit()


static func spire(parts: PartMesh, at: Vector3, far: float, tall: float, sides: int, tiles: Color, lift: float = 0.45, stop: float = 0.0) -> void:
	var fine: float = parts.fine
	parts.grain = PartMesh.TILES
	parts.add(spire_mesh(far, tall, sides, lift, stop), Transform3D(Basis.IDENTITY, at), tiles)
	parts.grain = PartMesh.PLAIN
	parts.rod(at - Vector3(0, 0.05, 0), at + Vector3(0, 0.01, 0), far * 0.9, DARK)
	# Ridges down to the lifted corners.
	parts.fine = 0.6
	for step in sides:
		var last := Vector3.INF
		for row in 6:
			var v: float = 1.0 - row / 5.0
			var out: float = lerpf(far, maxf(stop, 0.05), v) * (1.0 + 0.05 * pow(1.0 - v, 2.0)) / cos(PI / sides)
			var next: Vector3 = at + _corner(step, sides, out) + Vector3(0, tall * pow(v, 1.5) + lift * pow(1.0 - v, 2.0) + 0.03, 0)
			if last != Vector3.INF:
				parts.rod(last, next, 0.06, tiles.darkened(0.3))
			last = next
		parts.ball(last, Vector3.ONE * 0.1, GOLD)
	parts.fine = fine
