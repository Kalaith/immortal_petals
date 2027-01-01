extends Node3D
## The watchtower of an outpost, and the gates across the roads: two leaves
## that swing back to the road's edges when the one who opens them has fallen.
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Wayside = preload("res://scripts/presentation/world/wayside.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")

const TALL: float = 2.7
const SWING: float = 1.75

## By gate: {leaves: [left, right], open (0 to 1)}.
var _gates: Array[Dictionary] = []


## Stands on posts.gd's circle (layout.gd `add_buildings`), at the back of the camp.
func build_tower(root: Node3D, clear: ClearView, wide: float, roof: Color) -> void:
	var parts := PartMesh.new()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			parts.rod(Vector3(x * 1.15, 0, z * 1.15), Vector3(x * 0.85, 4.4, z * 0.85), 0.12, Buildings.DARK_WOOD)
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(-1.1, 0.4, side * 1.1), Vector3(0.95, 2.6, side * 1.0), 0.06, Buildings.WOOD)
		parts.rod(Vector3(side * 1.1, 0.4, 1.1), Vector3(side * 1.0, 2.6, -0.95), 0.06, Buildings.WOOD)
	parts.block(Vector3(0, 4.45, 0), Vector3(2.6, 0.18, 2.6), Buildings.WOOD)
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 1.22, 4.9, 0), Vector3(0.1, 0.75, 2.5), Buildings.WOOD.darkened(0.15))
		parts.block(Vector3(0, 4.9, side * 1.22), Vector3(2.5, 0.75, 0.1), Buildings.WOOD.darkened(0.15))
		for other: float in [-1.0, 1.0]:
			parts.rod(Vector3(side * 1.1, 4.5, other * 1.1), Vector3(side * 1.1, 6.3, other * 1.1), 0.07, Buildings.DARK_WOOD)
	parts.ball(Vector3(0, 5.7, 0), Vector3(0.24, 0.3, 0.24), Color("ffcf7a"), 0.9)
	Buildings.roof(parts, Vector3(0, 6.25, 0), 3.6, 3.6, 1.3, roof, 0.1)
	var tower: MeshInstance3D = Buildings.node(parts)
	tower.position = Vector3(0, 0, -wide + 0.5)
	root.add_child(tower)
	clear.add(tower, Vector2(1.3, 1.3), 7.2, true)


func build_gates(sim: RefCounted, clear: ClearView, roof: Color) -> void:
	for gate: Dictionary in sim.gates:
		var root := Node3D.new()
		root.position = Vector3(gate.pos.x, 0, gate.pos.y)
		root.rotation.y = atan2(gate.dir.x, gate.dir.y)
		add_child(root)
		var wide: float = gate.width + 0.6
		var frame: MeshInstance3D = Buildings.gate(wide, 5.4, roof)
		root.add_child(frame)
		clear.add(frame, Vector2(wide * 0.5 + 1.0, 1.1), frame.get_aabb().end.y, false)
		var leaves: Array[MeshInstance3D] = []
		for side: float in [-1.0, 1.0]:
			var leaf: MeshInstance3D = Buildings.node(_leaf(wide * 0.5 - 0.1, side))
			leaf.position.x = side * wide * 0.5
			root.add_child(leaf)
			leaves.append(leaf)
		_gates.append({"leaves": leaves, "open": 0.0})


## Carts and shrines by the road, turned the way it runs.
func build_sights(sim: RefCounted, clear: ClearView) -> void:
	for sight: Dictionary in sim.land.get("sights", []):
		var node: MeshInstance3D = Buildings.node(Wayside.parts(sight.kind))
		node.position = Vector3(sight.pos[0], 0, sight.pos[1])
		node.rotation.y = float(sight.get("turn", 0.0))
		add_child(node)
		clear.add(node, Vector2(1.0, 0.8), node.get_aabb().end.y, true)
	for bridge: Dictionary in sim.land.get("bridges", []):
		var deck: MeshInstance3D = Buildings.node(Wayside.bridge(float(bridge.length), float(bridge.width)))
		deck.position = Vector3(bridge.at[0], 0, bridge.at[1])
		deck.rotation.y = atan2(float(bridge.along[0]), float(bridge.along[1]))
		add_child(deck)


## Stakes bound by two beams, hung from its outer end.
func _leaf(long: float, side: float) -> PartMesh:
	var parts := PartMesh.new()
	var count: int = int(long / 0.42)
	for step in count:
		var x: float = -side * (step + 0.5) * long / count
		var tall: float = TALL - 0.16 * (step % 2)
		parts.rod(Vector3(x, 0.05, 0), Vector3(x, tall, 0), 0.19, Buildings.WOOD.darkened(0.08 * (step % 3)))
		parts.rod(Vector3(x, tall, 0), Vector3(x, tall + 0.4, 0), 0.19, Buildings.WOOD.lightened(0.15), 0.0, 0.01)
	for high: float in [0.7, 1.9]:
		parts.block(Vector3(-side * long * 0.5, high, 0.22), Vector3(long, 0.22, 0.12), Buildings.DARK_WOOD)
	return parts


func show_state(sim: RefCounted, delta: float) -> void:
	for index in _gates.size():
		var gate: Dictionary = _gates[index]
		var wanted: float = 1.0 if sim.gates[index].open else 0.0
		if gate.open == wanted:
			continue
		gate.open = move_toward(gate.open, wanted, delta / 1.4)
		var turn: float = smoothstep(0.0, 1.0, gate.open) * SWING
		gate.leaves[0].rotation.y = -turn
		gate.leaves[1].rotation.y = turn
