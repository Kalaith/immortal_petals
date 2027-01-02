extends RefCounted
## Small things by the road: a villager's cart, a wayside shrine, a spring.
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Drowned = preload("res://scripts/presentation/world/drowned.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")


static func parts(kind: String) -> PartMesh:
	var made := PartMesh.new()
	match kind:
		"cart":
			_cart(made)
		"shrine":
			_shrine(made)
		"stall":
			_stall(made)
		"casting":
			casting(made, 1.0)
		"shelf":
			return Drowned.bookcase(1)
		"wreck":
			_wreck(made)
		"bell":
			_hung_bell(made)
		"herbs":
			_herb_rack(made)
		"spring":
			_spring(made)
		"remedy":
			_remedy(made)
	return made


## Left in a hurry: one shaft on the ground, sacks still aboard.
static func _cart(parts: PartMesh) -> void:
	parts.block(Vector3(0, 0.85, 0), Vector3(1.3, 0.12, 2.3), Buildings.WOOD)
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 0.62, 1.08, 0), Vector3(0.08, 0.36, 2.3), Buildings.WOOD.darkened(0.12))
		for step in 10:
			var a: float = TAU * step / 10.0
			var b: float = TAU * (step + 1) / 10.0
			var hub := Vector3(side * 0.82, 0.62, -0.1)
			parts.rod(hub + Vector3(0, sin(a), cos(a)) * 0.6, hub + Vector3(0, sin(b), cos(b)) * 0.6, 0.06, Buildings.DARK_WOOD)
			if step % 2 == 0:
				parts.rod(hub, hub + Vector3(0, sin(a), cos(a)) * 0.58, 0.035, Buildings.WOOD)
		parts.rod(Vector3(side * 0.5, 0.85, 1.1), Vector3(side * 0.42, 0.08, 2.9), 0.05, Buildings.DARK_WOOD)
	for sack: Array in [[Vector3(-0.25, 1.15, -0.6), 0.36], [Vector3(0.28, 1.12, -0.35), 0.32], [Vector3(-0.1, 1.1, 0.3), 0.34], [Vector3(0.05, 1.55, -0.45), 0.28]]:
		parts.ball(sack[0], Vector3(1.0, 0.85, 1.15) * sack[1], Color("c9b083"))


## A table of somebody else's things under a striped cloth.
static func _stall(parts: PartMesh) -> void:
	for x: float in [-1.15, 1.15]:
		for z: float in [-0.7, 0.7]:
			parts.rod(Vector3(x, 0, z), Vector3(x, 2.3 - 0.25 * signf(z), z), 0.05, Buildings.DARK_WOOD)
	parts.block(Vector3(0, 0.85, 0), Vector3(2.4, 0.1, 1.4), Buildings.WOOD)
	parts.block(Vector3(0, 0.55, 0.66), Vector3(2.3, 0.6, 0.04), Color("8a3a34"))
	for step in 5:
		parts.block(Vector3(lerpf(-1.1, 1.1, step / 4.0), 2.34, 0), Vector3(0.56, 0.05, 1.9), Color("c9573f") if step % 2 else Color("efe2c6"), 0.08, Vector3(0.18, 0, 0))
	# A gong, an incense burner, scrolls and a sword: all from up the mountain.
	parts.ring(Vector3(-0.75, 1.3, -0.1), 0.3, 0.04, Buildings.GOLD)
	parts.ball(Vector3(-0.75, 1.3, -0.1), Vector3(0.28, 0.28, 0.03), Buildings.GOLD.darkened(0.15))
	parts.ball(Vector3(0.0, 1.05, 0.1), Vector3(0.2, 0.15, 0.2), Color("6d7f5e"))
	for step in 3:
		parts.rod(Vector3(0.45 + 0.14 * step, 0.96, -0.35), Vector3(0.45 + 0.14 * step, 0.96, 0.2), 0.055, Color("efe6cf"))
	parts.rod(Vector3(-0.5, 0.95, 0.5), Vector3(0.7, 0.95, 0.5), 0.02, Color("dfe8f2"))
	parts.ball(Vector3(1.15, 1.75, 0.85), Vector3(0.2, 0.25, 0.2), Color("ffc060"), 1.0)


## A whole bell hanging from its crown, which is at nought unless told.
static func bell(parts: PartMesh, size: float, crown := Vector3.ZERO) -> void:
	var bronze := Color("7d6a4e")
	var rows: Array = [[-2.5, 0.98], [-2.3, 0.9], [-1.7, 0.78], [-0.9, 0.7], [-0.45, 0.58], [-0.25, 0.25]]
	for index in rows.size() - 1:
		parts.rod(crown + Vector3(0, rows[index][0], 0) * size, crown + Vector3(0, rows[index + 1][0], 0) * size, rows[index][1] * size, bronze.lightened(0.05 * (index % 2)), 0.04, rows[index + 1][1] * size)
	for high: Array in [[-2.45, 0.98, 0.06], [-1.75, 0.8, 0.035], [-0.8, 0.7, 0.03]]:
		parts.ring(crown + Vector3(0, high[0], 0) * size, high[1] * size, high[2] * size, Color("cdb2f0"), 0.5)
	parts.ring(crown + Vector3(0, -0.12, 0) * size, 0.14 * size, 0.05 * size, bronze, 0.0, Vector3(PI * 0.5, 0, 0))
	parts.rod(crown + Vector3(0, -2.3, 0) * size, crown + Vector3(0, -2.75, 0) * size, 0.13 * size, Color("463a30"))


## A bell in a frame of its own, with the beam that strikes it.
static func _hung_bell(parts: PartMesh) -> void:
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * 1.45, 0, 0), Vector3(side * 1.1, 3.5, 0), 0.13, Buildings.DARK_WOOD)
		parts.block(Vector3(side * 1.45, 0.14, 0), Vector3(0.5, 0.28, 1.5), Buildings.STONE)
		parts.rod(Vector3(side * 1.4, 0.3, 0.65), Vector3(side * 1.25, 1.9, 0), 0.07, Buildings.WOOD)
	parts.block(Vector3(0, 3.45, 0), Vector3(3.1, 0.24, 0.26), Buildings.WOOD)
	Buildings.roof(parts, Vector3(0, 3.6, 0), 3.5, 1.7, 0.7, Color("4f5a72"), 0.2)
	parts.rod(Vector3(0, 3.35, 0), Vector3(0, 3.0, 0), 0.05, Color("463a30"))
	bell(parts, 0.78, Vector3(0, 3.1, 0))
	parts.rod(Vector3(0, 1.75, 1.0), Vector3(0, 1.75, 2.1), 0.12, Buildings.WOOD.darkened(0.15))


## Trays of leaves drying one above another, and bundles hung from the top.
static func _herb_rack(parts: PartMesh) -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.5, 0.5]:
			parts.rod(Vector3(side * 1.25, 0, z), Vector3(side * 1.25, 2.1, z), 0.06, Color("9bab62"))
	for tray in 3:
		var high: float = 0.5 + 0.55 * tray
		parts.block(Vector3(0, high, 0), Vector3(2.6, 0.07, 1.15), Color("c2a66c").darkened(0.05 * tray))
		for heap in 5:
			parts.ball(Vector3(-1.0 + 0.5 * heap, high + 0.1, 0.16 * ((heap + tray) % 3 - 1)), Vector3(0.3, 0.13, 0.36), [Color("6fae5c"), Color("8c9f4a"), Color("b7895a")][(heap + tray) % 3])
	parts.rod(Vector3(-1.35, 2.1, 0.5), Vector3(1.35, 2.1, 0.5), 0.05, Color("9bab62"))
	for bundle in 4:
		var x: float = -0.9 + 0.6 * bundle
		parts.rod(Vector3(x, 2.08, 0.5), Vector3(x, 1.8, 0.5), 0.03, Color("b08d5a"))
		parts.ball(Vector3(x, 1.68, 0.5), Vector3(0.14, 0.24, 0.14), Color("7fa657").darkened(0.08 * (bundle % 2)))


## A bell still half in its clay, as tall as `size` times a tall man.
static func casting(parts: PartMesh, size: float) -> void:
	var bronze := Color("9a6a3c")
	var rows: Array = [[0.1, 1.0], [0.35, 0.94], [0.9, 0.8], [1.5, 0.72], [1.9, 0.6], [2.15, 0.3]]
	for index in rows.size() - 1:
		parts.rod(Vector3(0, rows[index][0], 0) * size, Vector3(0, rows[index + 1][0], 0) * size, rows[index][1] * size, bronze.darkened(0.05 * (index % 2)), 0.05, rows[index + 1][1] * size)
	for high: float in [0.14, 0.95, 1.86]:
		parts.ring(Vector3(0, high, 0) * size, (1.0 if high < 0.5 else 0.81 if high < 1.5 else 0.63) * size, 0.05 * size, Color("ffb25a"), 0.9 if high < 0.5 else 0.25)
	parts.ring(Vector3(0, 2.3, 0) * size, 0.2 * size, 0.06 * size, bronze, 0.0, Vector3(PI * 0.5, 0, 0))
	# The clay of the mould, broken away from one side.
	for slab in 6:
		var turn: float = 1.9 + slab * 0.55
		parts.block(Vector3(sin(turn) * 1.12, 0.55 + 0.25 * (slab % 3), cos(turn) * 1.12) * size, Vector3(0.62, 1.1 + 0.5 * (slab % 3), 0.2) * size, Color("6d4f43").darkened(0.06 * (slab % 2)), 0.0, Vector3(0, turn, 0))


## A roofed stone with a bowl before it and a red cloth.
static func _shrine(parts: PartMesh) -> void:
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.2, 0), Vector3(1.5, 0.4, 1.3), Buildings.STONE)
	parts.block(Vector3(0, 0.95, -0.1), Vector3(0.9, 1.1, 0.7), Buildings.STONE.lightened(0.08))
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 1.0, 0.26), Vector3(0.5, 0.7, 0.06), Color("3a2b2a"))
	parts.ball(Vector3(0, 0.95, 0.3), Vector3(0.14, 0.24, 0.1), Buildings.GOLD, 0.3)
	parts.block(Vector3(0, 0.62, 0.3), Vector3(0.62, 0.14, 0.1), Color("b13a3a"))
	parts.ball(Vector3(0, 0.46, 0.5), Vector3(0.16, 0.09, 0.16), Color("8a6f4e"))
	Buildings.roof(parts, Vector3(0, 1.5, -0.1), 1.7, 1.5, 0.6, Color("5b6f6a"), 0.3)


## A cart on its side, its baskets of herbs spilt before it.
static func _wreck(parts: PartMesh) -> void:
	# The bed on its edge, plank by plank, one of them gone.
	for plank: int in [0, 1, 3, 4]:
		parts.block(Vector3(0, 0.2 + plank * 0.25, -0.1 - plank * 0.09), Vector3(2.3 - 0.2 * (plank % 2), 0.22, 0.09), Color("94704a").darkened(0.07 * (plank % 3)), 0.0, Vector3(-0.35, 0, 0.06))
	for side: float in [-0.8, 0.8]:
		parts.rod(Vector3(side, 0.05, -0.12), Vector3(side, 1.3, -0.6), 0.06, Buildings.DARK_WOOD)
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * 0.5, 0.35, 0.1), Vector3(side * 0.7, 0.12, 1.9), 0.05, Buildings.DARK_WOOD)
	for step in 10:
		var a: float = TAU * step / 10.0
		var b: float = TAU * (step + 1) / 10.0
		var hub := Vector3(1.35, 0.5, -0.5)
		parts.rod(hub + Vector3(0.1 * sin(a), sin(a), cos(a)) * 0.5, hub + Vector3(0.1 * sin(b), sin(b), cos(b)) * 0.5, 0.06, Buildings.DARK_WOOD)
	for basket: Vector3 in [Vector3(-0.6, 0.22, 0.6), Vector3(0.25, 0.2, 0.85), Vector3(0.75, 0.22, 0.35)]:
		parts.rod(basket - Vector3(0, 0.2, 0), basket + Vector3(0, 0.12, 0), 0.24, Color("b08d5a"), 0.0, 0.3)
		for leaf in 5:
			var out := Vector3(sin(leaf * 1.3), 0, cos(leaf * 1.3))
			parts.ball(basket + Vector3(0, 0.2, 0) + out * 0.13, Vector3(0.13, 0.16, 0.13), Color("6fae5c").lightened(0.06 * (leaf % 3)))


## A ring of stones about water that catches the light.
static func _spring(parts: PartMesh) -> void:
	for step in 9:
		var out := Vector3(sin(TAU * step / 9.0), 0, cos(TAU * step / 9.0))
		parts.ball(out * 0.95 + Vector3(0, 0.12, 0), Vector3(0.34, 0.26 + 0.07 * (step % 3), 0.3), Buildings.STONE.darkened(0.05 * (step % 3)))
	parts.ball(Vector3(0, 0.12, 0), Vector3(0.85, 0.06, 0.85), Color("8fd6ea"), 0.45)
	parts.ball(Vector3(0, 0.5, -0.95), Vector3(0.5, 0.75, 0.35), Buildings.STONE.darkened(0.1))
	parts.rod(Vector3(0, 0.72, -0.72), Vector3(0, 0.16, -0.38), 0.05, Color("c9f0fa"), 0.5, 0.09)


## A medicine gourd with a red cord, in a soft ring that shows from afar.
static func _remedy(parts: PartMesh) -> void:
	var skin := Color("6fc283")
	parts.ball(Vector3(0, 0.34, 0), Vector3(0.34, 0.32, 0.34), skin, 0.35)
	parts.ball(Vector3(0, 0.78, 0), Vector3(0.21, 0.21, 0.21), skin.lightened(0.12), 0.35)
	parts.ring(Vector3(0, 0.6, 0), 0.17, 0.045, Color("c9423a"), 0.2)
	parts.rod(Vector3(0, 0.95, 0), Vector3(0, 1.1, 0), 0.07, Buildings.DARK_WOOD)
	parts.ring(Vector3(0, 0.02, 0), 0.62, 0.035, Color("b9f2c4"), 0.8)


## A plank bridge level with the road, its rails along the edge of what can be
## walked. It lies along z.
static func bridge(long: float, wide: float) -> PartMesh:
	var made := PartMesh.new()
	var count: int = int(long / 0.6)
	for step in count:
		var z: float = ((step + 0.5) / count - 0.5) * long
		made.block(Vector3(0.06 * (step % 3 - 1), 0.0, z), Vector3(wide + 0.9, 0.12, long / count - 0.05), Color("a8865c").darkened(0.06 * ((step * 7) % 4)))
	for side: float in [-1.0, 1.0]:
		var x: float = side * (wide * 0.5 + 0.25)
		for step in 5:
			var z: float = (step / 4.0 - 0.5) * (long - 0.4)
			made.rod(Vector3(x, -1.0, z), Vector3(x, 1.2, z), 0.13, Buildings.DARK_WOOD)
			made.ball(Vector3(x, 1.28, z), Vector3(0.17, 0.15, 0.17), Buildings.WOOD)
		for high: float in [0.55, 1.05]:
			made.block(Vector3(x, high, 0), Vector3(0.1, 0.12, long), Buildings.WOOD.darkened(0.1))
	return made
