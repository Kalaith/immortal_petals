extends RefCounted
## What people work with: brooms, hammers, trays. Like a weapon, a tool points
## along the hand's +Z; what takes both hands hangs before the chest instead.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")

const WOOD := Color("8a623f")
const STRAW := Color("d9b56a")
const IRON := Color("6a7280")
const HELD := Vector3(0, -0.05, 0)


## The tool a task calls for, put into the figure's hands, or null.
static func give(figure: Node3D, task: String) -> MeshInstance3D:
	var parts := PartMesh.new()
	parts.fine = 0.7
	var bone: String = "hand_r"
	match task:
		"sweep":
			_shaft(parts, -0.55, 0.75)
			parts.rod(HELD + Vector3(0, 0, 0.72), HELD + Vector3(0, 0, 1.12), 0.035, STRAW, 0.0, 0.13)
			parts.rod(HELD + Vector3(0, 0, 0.78), HELD + Vector3(0, 0, 0.82), 0.062, Color("a8483c"))
		"rake":
			_shaft(parts, -0.55, 1.08)
			parts.block(HELD + Vector3(0, 0, 1.08), Vector3(0.52, 0.04, 0.04), WOOD)
			for step in 6:
				parts.block(HELD + Vector3(-0.23 + step * 0.092, -0.05, 1.1), Vector3(0.02, 0.1, 0.02), WOOD.darkened(0.2))
		"hammer":
			_shaft(parts, -0.08, 0.3)
			parts.block(HELD + Vector3(0, 0, 0.32), Vector3(0.09, 0.2, 0.09), IRON)
		"stir":
			_shaft(parts, -0.35, 0.8)
			parts.ball(HELD + Vector3(0, 0, 0.84), Vector3(0.07, 0.03, 0.1), WOOD)
		"light":
			_shaft(parts, -0.5, 2.0)
			parts.rod(HELD + Vector3(0, 0, 2.0), HELD + Vector3(0, 0, 2.1), 0.03, IRON)
			parts.ball(HELD + Vector3(0, 0, 2.16), Vector3(0.04, 0.04, 0.08), Color("ffb84a"), 2.0)
		"offer":
			for step in 3:
				var out := Vector3((step - 1) * 0.02, 0, 0)
				parts.rod(HELD + out, HELD + out * 2.0 + Vector3(0, 0, 0.34), 0.006, Color("a8483c"))
				parts.ball(HELD + out * 2.0 + Vector3(0, 0, 0.345), Vector3.ONE * 0.011, Color("ff8a3c"), 2.0)
		"read":
			bone = "torso"
			var at := Vector3(0, 0.2, 0.36)
			parts.block(at, Vector3(0.34, 0.01, 0.24), Color("f4e8c8"), 0.0, Vector3(-0.6, 0, 0))
			for side: float in [-1.0, 1.0]:
				parts.rod(at + Vector3(side * 0.18, -0.08, -0.12), at + Vector3(side * 0.18, 0.08, 0.12), 0.022, Color("8b2f35"))
		"serve":
			bone = "torso"
			var at := Vector3(0, 0.13, 0.37)
			parts.block(at, Vector3(0.44, 0.02, 0.28), Color("7a2f2c"))
			parts.ball(at + Vector3(-0.08, 0.07, 0), Vector3(0.075, 0.06, 0.075), Color("5f9fb0"))
			parts.rod(at + Vector3(-0.02, 0.06, 0), at + Vector3(0.05, 0.11, 0), 0.014, Color("5f9fb0"))
			for step in 2:
				parts.rod(at + Vector3(0.14, 0.01, -0.06 + step * 0.12), at + Vector3(0.14, 0.05, -0.06 + step * 0.12), 0.02, Color("f4f0e6"), 0.0, 0.03)
		"feed":
			bone = "torso"
			parts.rod(Vector3(0.1, 0.12, 0.3), Vector3(0.1, 0.19, 0.3), 0.05, Color("b0694a"), 0.0, 0.1)
			parts.ball(Vector3(0.1, 0.19, 0.3), Vector3(0.085, 0.02, 0.085), STRAW)
		_:
			return null
	return figure._put(bone, parts)


static func _shaft(parts: PartMesh, from: float, to: float) -> void:
	parts.rod(HELD + Vector3(0, 0, from), HELD + Vector3(0, 0, to), 0.016, WOOD)
