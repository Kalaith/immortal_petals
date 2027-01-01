extends RefCounted
## The tea house on the road below the gate, where anyone may sit down: a
## counter, guest tables and a table for dice. It faces +Z in its own space and
## all positions here are in that space, as (x, z).
##
## Its walls and roof are children ("Back", "Left", "Right", "Roof") that
## `open_to` lifts away from a camera looking in from outside.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")

const FLOOR: float = 0.25
## The walls: half the width, the back and the open front.
const SIDE: float = 5.2
const BACK: float = -4.2
const FRONT: float = 3.6
const DOOR: float = 1.8
const TALL: float = 3.1
## Where the attendant stands, behind the counter.
const POST := Vector2(0, -2.95)
const DICE := Vector2(3.2, 0.4)
const TABLES: Array[Vector2] = [Vector2(-3.2, 1.0), Vector2(-3.1, -1.6)]
const SIGN := Vector2(-3.4, 7.2)
const LACQUER := Color("a8382f")


static func inside(at: Vector2) -> bool:
	return absf(at.x) < SIDE and at.y > BACK and at.y < FRONT


static func floor_height(at: Vector2) -> float:
	return FLOOR if absf(at.x) < SIDE + 0.6 and at.y > BACK - 0.6 and at.y < FRONT + 1.0 else 0.0


## What nobody walks through: (x, z, radius).
static func blocks() -> Array[Vector3]:
	var found: Array[Vector3] = [Vector3(DICE.x, DICE.y, 0.75), Vector3(3.3, -2.3, 0.7), Vector3(-3.0, -3.4, 0.7), Vector3(SIGN.x, SIGN.y, 0.3)]
	for step in 5:
		found.append(Vector3(-1.8 + step * 0.9, -2.1, 0.4))
	for step in 12:
		var share: float = step / 11.0
		found.append(Vector3(lerpf(-SIDE, SIDE, share), BACK, 0.35))
		for side: float in [-1.0, 1.0]:
			found.append(Vector3(side * SIDE, lerpf(BACK, FRONT, share), 0.35))
	for side: float in [-1.0, 1.0]:
		for step in 5:
			found.append(Vector3(side * lerpf(DOOR + 0.1, SIDE, step / 4.0), FRONT, 0.35))
	for table in TABLES:
		found.append(Vector3(table.x, table.y, 0.45))
	for one in seats():
		found.append(Vector3(one.at.x, one.at.y, 0.2))
	return found


## Every chair: {at, table, rise}, `rise` being where one stands on getting up.
static func seats() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for index in TABLES.size():
		var table: Vector2 = TABLES[index]
		for side: float in [1.0, -1.0]:
			found.append({"at": table + Vector2(side * 0.95, 0), "table": table, "rise": Vector2(table.x, 2.2 if index == 0 else -0.3)})
	return found


## Lifts away whatever stands between a camera at `eye` (own space) and the
## room, while `watched` says that someone inside is being looked at.
static func open_to(root: Node3D, eye: Vector3, watched: bool) -> void:
	root.get_node("Roof").visible = not watched or eye.y < TALL - 0.2
	root.get_node("Back").visible = not watched or eye.z > BACK
	root.get_node("Left").visible = not watched or eye.x > -SIDE
	root.get_node("Right").visible = not watched or eye.x < SIDE


static func build() -> Node3D:
	var root := Node3D.new()
	var parts := PartMesh.new()
	_base(parts)
	_counter(parts)
	_dice_table(parts)
	for table in TABLES:
		_guest_table(parts, table)
	_sign(parts)
	root.add_child(Buildings.node(parts))
	var back: Node3D = _wall(SIDE * 2.0, 3)
	_shelves(back)
	_hang(root, back, "Back", Vector3(0, FLOOR, BACK), PI)
	_hang(root, _wall(FRONT - BACK, 2), "Left", Vector3(-SIDE, FLOOR, (FRONT + BACK) * 0.5), -PI * 0.5)
	_hang(root, _wall(FRONT - BACK, 2), "Right", Vector3(SIDE, FLOOR, (FRONT + BACK) * 0.5), PI * 0.5)
	_hang(root, _roof(), "Roof", Vector3.ZERO, 0.0)
	root.add_child(Works.plume(Vector3(3.3, 1.75, -2.3), Color("f4f2ee"), 0.07, 0.5))
	# The lamps' warmth: one light in the middle stands for them all.
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.5, -0.9)
	glow.light_color = Color("ffd9a0")
	glow.light_energy = 1.4
	glow.omni_range = 7.5
	root.add_child(glow)
	return root


static func _hang(root: Node3D, node: Node3D, called: String, at: Vector3, turn: float) -> void:
	node.name = called
	node.position = at
	node.rotation.y = turn
	root.add_child(node)


# --- The house ----------------------------------------------------------------

static func _base(parts: PartMesh) -> void:
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, FLOOR * 0.5 - 0.02, 0.2), Vector3(11.6, FLOOR - 0.02, 9.4), Buildings.STONE)
	parts.block(Vector3(0, 0.07, 5.2), Vector3(4.2, 0.14, 0.8), Halls.PALE_STONE)
	parts.grain = PartMesh.PLAIN
	for step in 13:
		var tone: Color = Color("a5734c") if step % 2 else Color("9a6a45")
		parts.block(Vector3(-4.86 + step * 0.81, FLOOR - 0.02, -0.3), Vector3(0.806, 0.06, 7.8), tone)
	for x: float in [-SIDE, -DOOR, DOOR, SIDE]:
		Halls._column(parts, Vector3(x, FLOOR, FRONT), TALL, 0.15)
	for side: float in [-1.0, 1.0]:
		Halls.balustrade(parts, Vector3(side * SIDE, FLOOR, FRONT), Vector3(side * DOOR, FLOOR, FRONT), 0.7, Halls.WOOD)
		Halls.flower_pot(parts, Vector3(side * 2.5, FLOOR, 4.4), Color("ee93b5") if side < 0.0 else Color("f2c25c"))


## A wall facing +Z outward, with lit lattice windows on both faces.
static func _wall(wide: float, windows: int) -> Node3D:
	var parts := PartMesh.new()
	parts.block(Vector3(0, TALL * 0.5, 0), Vector3(wide, TALL, 0.14), Halls.PLASTER)
	parts.block(Vector3(0, 0.4, 0), Vector3(wide, 0.8, 0.2), Halls.WOOD)
	parts.block(Vector3(0, TALL - 0.12, 0), Vector3(wide, 0.24, 0.24), Halls.DARK)
	for step in windows + 1:
		parts.block(Vector3(lerpf(-wide, wide, float(step) / windows) * 0.5, TALL * 0.5, 0), Vector3(0.2, TALL, 0.26), Halls.DARK)
	for step in windows:
		for face: float in [-1.0, 1.0]:
			Halls._lattice(parts, Vector3(lerpf(-wide, wide, (step + 0.5) / windows) * 0.5, 1.75, face * 0.1), wide / windows * 0.5, 1.15, face, false)
	return Buildings.node(parts)


## Jars and teacakes along the back wall, either side of the middle window.
static func _shelves(wall: Node3D) -> void:
	var parts := PartMesh.new()
	parts.fine = 0.6
	var glazes: Array[Color] = [Color("5f9fb0"), Color("d9cfae"), Color("88a86a"), Color("b0694a"), Color("70607e")]
	for side: float in [-1.0, 1.0]:
		for shelf in 3:
			var at := Vector3(side * 1.75, 1.0 + shelf * 0.55, -0.3)
			parts.block(at, Vector3(1.5, 0.05, 0.34), Halls.DARK)
			for jar in 4:
				var spot: Vector3 = at + Vector3(-0.54 + jar * 0.36, 0, 0)
				if (jar + shelf) % 3 == 2:
					parts.rod(spot + Vector3(0, 0.19, -0.04), spot + Vector3(0, 0.19, 0.02), 0.15, Color("6f5138"))
				else:
					parts.ball(spot + Vector3(0, 0.17, 0), Vector3(0.12, 0.15, 0.12), glazes[(jar + shelf * 2) % glazes.size()])
					parts.rod(spot + Vector3(0, 0.3, 0), spot + Vector3(0, 0.36, 0), 0.06, Halls.DARK)
	wall.add_child(Buildings.node(parts))


static func _roof() -> Node3D:
	var parts := PartMesh.new()
	var tiles := Color("8a5a3c")
	var top: float = FLOOR + TALL
	for z: float in [BACK, FRONT]:
		parts.block(Vector3(0, top - 0.14, z), Vector3(SIDE * 2.0 + 0.5, 0.3, 0.32), Halls.TEAL)
	for x: float in [-SIDE, SIDE]:
		parts.block(Vector3(x, top - 0.14, -0.3), Vector3(0.32, 0.3, FRONT - BACK + 0.4), Halls.TEAL)
	Halls._studs(parts, Vector3(0, top - 0.14, FRONT + 0.18), SIDE * 2.0, 13)
	Buildings.roof(parts, Vector3(0, top + 0.05, -0.3), 13.4, 10.6, 1.5, tiles, 5.6)
	# A lit upper room with a roof of its own.
	parts.block(Vector3(0, top + 1.7, -0.3), Vector3(5.6, 1.5, 3.4), Halls.WOOD)
	for side: float in [-1.0, 1.0]:
		for step in 3:
			Halls._lattice(parts, Vector3(-1.75 + step * 1.75, top + 1.9, -0.3 + side * 1.73), 1.3, 0.75, side, false)
	Buildings.roof(parts, Vector3(0, top + 2.45, -0.3), 7.8, 5.6, 1.7, tiles)
	Halls._ridge_beasts(parts, Vector3(0, top + 4.15, -0.3), 3.4, tiles)
	for x: float in [-3.5, -1.2, 1.2, 3.5]:
		Halls.hanging_lamp(parts, Vector3(x, top - 0.3, FRONT + 0.5), Halls.GLOW, 0.9)
	for x: float in [-2.6, 2.6]:
		Halls.hanging_lamp(parts, Vector3(x, top - 0.1, -0.4), Halls.GLOW, 0.9)
	return Buildings.node(parts)


# --- What stands in it --------------------------------------------------------

static func _counter(parts: PartMesh) -> void:
	parts.block(Vector3(0, FLOOR + 0.48, -2.1), Vector3(3.9, 0.96, 0.6), Halls.WOOD.darkened(0.15))
	parts.block(Vector3(0, FLOOR + 0.99, -2.1), Vector3(4.2, 0.08, 0.76), Color("b07c50"))
	for step in 4:
		parts.block(Vector3(-1.44 + step * 0.96, FLOOR + 0.5, -1.79), Vector3(0.8, 0.62, 0.04), Halls.WOOD.lightened(0.08))
	var top: float = FLOOR + 1.03
	parts.fine = 0.7
	_teapot(parts, Vector3(-1.2, top, -2.1), Color("8a4f38"), 1.25)
	_teapot(parts, Vector3(1.35, top, -2.15), Color("5f9fb0"), 1.1)
	for step in 5:
		_cup(parts, Vector3(-0.8 + step * 0.13, top, -1.95 - 0.1 * (step % 2)))
	# An abacus, for those who ask what they owe.
	parts.block(Vector3(0.75, top + 0.02, -2.05), Vector3(0.44, 0.04, 0.24), Halls.DARK)
	for step in 18:
		parts.ball(Vector3(0.58 + (step % 6) * 0.07, top + 0.05, -2.12 + (step / 6) * 0.07), Vector3.ONE * 0.024, Color("d8a45c"))
	# The stove and its kettle.
	parts.fine = 1.0
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(3.3, FLOOR + 0.42, -2.3), Vector3(1.1, 0.84, 1.0), Color("8a5a4a"))
	parts.grain = PartMesh.PLAIN
	parts.ball(Vector3(3.3, FLOOR + 0.32, -1.8), Vector3(0.22, 0.18, 0.04), Color("ff8a34"), 1.5)
	_teapot(parts, Vector3(3.3, FLOOR + 0.84, -2.3), Color("3f4248"), 2.2)
	# Sacks of leaf by the other wall.
	for step in 3:
		parts.ball(Vector3(-3.5 + step * 0.55, FLOOR + 0.3, -3.5 + (step % 2) * 0.2), Vector3(0.32, 0.36, 0.3), Color("c9b48a").darkened(0.06 * step))


static func _teapot(parts: PartMesh, at: Vector3, glaze: Color, size: float) -> void:
	parts.ball(at + Vector3(0, 0.085, 0) * size, Vector3(0.105, 0.085, 0.105) * size, glaze)
	parts.ball(at + Vector3(0, 0.18, 0) * size, Vector3.ONE * 0.022 * size, Halls.GOLD)
	parts.rod(at + Vector3(0.08, 0.07, 0) * size, at + Vector3(0.18, 0.15, 0) * size, 0.02 * size, glaze)
	parts.ring(at + Vector3(-0.11, 0.09, 0) * size, 0.05 * size, 0.012 * size, glaze, 0.0, Vector3(PI * 0.5, 0, 0))


static func _cup(parts: PartMesh, at: Vector3) -> void:
	parts.rod(at, at + Vector3(0, 0.06, 0), 0.028, Halls.PALE_STONE, 0.0, 0.043)


static func _guest_table(parts: PartMesh, at: Vector2) -> void:
	var foot := Vector3(at.x, FLOOR, at.y)
	parts.fine = 1.0
	parts.rod(foot, foot + Vector3(0, 0.06, 0), 0.26, Halls.DARK)
	parts.rod(foot, foot + Vector3(0, 0.68, 0), 0.07, Halls.DARK)
	parts.rod(foot + Vector3(0, 0.68, 0), foot + Vector3(0, 0.74, 0), 0.46, Color("a5734c"))
	parts.fine = 0.7
	_teapot(parts, foot + Vector3(0, 0.74, -0.12), Color("88a86a"), 1.0)
	for side: float in [-1.0, 1.0]:
		_cup(parts, foot + Vector3(side * 0.26, 0.74, 0.1))
		Works._chair(parts, foot + Vector3(side * 0.95, 0, 0), -side)
	parts.fine = 1.0


static func _dice_table(parts: PartMesh) -> void:
	var foot := Vector3(DICE.x, FLOOR, DICE.y)
	parts.block(foot + Vector3(0, 0.74, 0), Vector3(1.3, 0.08, 1.1), Halls.DARK)
	parts.block(foot + Vector3(0, 0.79, 0), Vector3(1.16, 0.02, 0.96), Color("7d2a30"))
	for x: float in [-0.56, 0.56]:
		for z: float in [-0.46, 0.46]:
			parts.block(foot + Vector3(x, 0.36, z), Vector3(0.1, 0.72, 0.1), Halls.DARK)
	var top: Vector3 = foot + Vector3(0, 0.8, 0)
	parts.rod(top + Vector3(-0.22, 0, -0.1), top + Vector3(-0.22, 0.03, -0.1), 0.2, Halls.GOLD)
	parts.rod(top + Vector3(-0.22, 0.03, -0.1), top + Vector3(-0.22, 0.25, -0.1), 0.16, LACQUER, 0.0, 0.11)
	for step in 3:
		parts.block(top + Vector3(0.14 + step * 0.13, 0.04, 0.16 - 0.1 * (step % 2)), Vector3.ONE * 0.08, Color("f6efdf"), 0.0, Vector3(0, step * 0.7, 0))
	for step in 5:
		parts.ball(top + Vector3(0.3 + 0.07 * (step % 3), 0.03, -0.26 + 0.07 * (step / 3)), Vector3(0.035, 0.03, 0.035), Color("8fe0c8"), 0.4)


## A post by the road with a cloth that shows a steaming cup.
static func _sign(parts: PartMesh) -> void:
	var foot := Vector3(SIGN.x, 0, SIGN.y)
	parts.block(foot + Vector3(0, 0.12, 0), Vector3(0.6, 0.24, 0.6), Halls.PALE_STONE)
	parts.rod(foot, foot + Vector3(0, 3.7, 0), 0.09, Halls.WOOD)
	parts.ball(foot + Vector3(0, 3.78, 0), Vector3(0.13, 0.17, 0.13), Halls.GOLD)
	parts.rod(foot + Vector3(-0.1, 3.4, 0), foot + Vector3(1.25, 3.4, 0), 0.05, Halls.DARK)
	var cloth: Vector3 = foot + Vector3(0.68, 2.5, 0)
	parts.block(cloth, Vector3(1.0, 1.7, 0.04), Color("f0e2c0"))
	for high: float in [-0.8, 0.8]:
		parts.block(cloth + Vector3(0, high, 0), Vector3(1.0, 0.12, 0.06), LACQUER)
	for face: float in [-1.0, 1.0]:
		var at: Vector3 = cloth + Vector3(0, -0.1, face * 0.04)
		parts.block(at, Vector3(0.5, 0.2, 0.03), LACQUER)
		parts.block(at + Vector3(0, -0.14, 0), Vector3(0.36, 0.1, 0.03), LACQUER)
		parts.block(at + Vector3(0, -0.24, 0), Vector3(0.6, 0.05, 0.03), LACQUER)
		for step in 3:
			parts.block(at + Vector3(-0.15 + step * 0.15, 0.27, 0), Vector3(0.04, 0.2, 0.03), LACQUER, 0.0, Vector3(0, 0, 0.25 if step % 2 else -0.25))
	Halls.hanging_lamp(parts, foot + Vector3(-0.35, 3.3, 0), Halls.GLOW)
	parts.rod(foot + Vector3(-0.45, 3.4, 0), foot + Vector3(0.0, 3.4, 0), 0.04, Halls.DARK)
