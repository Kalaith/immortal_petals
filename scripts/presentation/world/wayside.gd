extends RefCounted
## Small things by the road: a villager's cart, a wayside shrine.
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")


static func parts(kind: String) -> PartMesh:
	var made := PartMesh.new()
	match kind:
		"cart":
			_cart(made)
		"shrine":
			_shrine(made)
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
