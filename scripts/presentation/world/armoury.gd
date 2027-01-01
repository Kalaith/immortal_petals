extends RefCounted
## The weapons, built into a figure's hands. A weapon points along the hand's
## +Z; poses turn the hand to aim it.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")

const STEEL := Color("dfe8f2")
const GRIP := Color("3a2b28")


static func arm(figure: Node3D, weapon: String, glow: Color, trim: Color, realm: int) -> void:
	var lit: float = 0.25 + 0.55 * realm
	match weapon:
		"jian":
			figure.weapons.append(figure._put("hand_r", _jian(glow, trim, lit)))
		"glaive":
			figure.weapons.append(figure._put("hand_r", _glaive(glow, trim, lit)))
		"fans":
			figure.weapons.append(figure._put("hand_r", _fan(glow, trim, lit)))
			figure.weapons.append(figure._put("hand_l", _fan(glow, trim, lit)))
		"sabre":
			figure.weapons.append(figure._put("hand_r", _sabre(trim)))
		"bell":
			figure.weapons.append(figure._put("hand_r", _bell(glow, trim)))


static func _jian(glow: Color, trim: Color, lit: float) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.1), at + Vector3(0, 0, 0.07), 0.013, GRIP)
	parts.ball(at + Vector3(0, 0, -0.11), Vector3.ONE * 0.019, trim, 0.2)
	parts.block(at + Vector3(0, 0, 0.08), Vector3(0.02, 0.1, 0.025), trim, 0.2)
	parts.block(at + Vector3(0, 0, 0.52), Vector3(0.008, 0.034, 0.86), STEEL.lerp(glow, 0.35), lit)
	parts.rod(at + Vector3(0, 0, 0.95), at + Vector3(0, 0, 1.03), 0.017, STEEL.lerp(glow, 0.35), lit, 0.001)
	parts.tube([at + Vector3(0, 0, -0.11), at + Vector3(0, -0.1, -0.13), at + Vector3(0, -0.24, -0.14)], [0.005, 0.01, 0.013], trim, 0.0, 0.5)
	return parts


static func _glaive(glow: Color, trim: Color, lit: float) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.85), at + Vector3(0, 0, 0.95), 0.016, Color("4a1d1a"))
	parts.rod(at + Vector3(0, 0, -0.95), at + Vector3(0, 0, -0.83), 0.006, trim, 0.1, 0.022)
	parts.ring(at + Vector3(0, 0, 0.95), 0.03, 0.014, trim, 0.2, Vector3(PI * 0.5, 0, 0))
	# The blade curves forward and broadens before its point.
	var steps: int = 7
	for step in steps:
		var share: float = float(step) / (steps - 1)
		var tall: float = 0.07 + sin(share * PI * 0.8) * 0.08
		var size := Vector3(0.011, tall * (1.0 - share * 0.55), 0.1)
		parts.block(at + Vector3(0, 0.02 + share * share * 0.13, 1.0 + share * 0.5), size, STEEL.lerp(glow, 0.3), lit, Vector3(-share * 0.55, 0, 0))
	parts.tube([at + Vector3(0, -0.02, 0.94), at + Vector3(0, -0.12, 0.93), at + Vector3(0, -0.25, 0.92)], [0.014, 0.024, 0.01], Color("c92f2f"), 0.0, 0.5)
	return parts


static func _fan(glow: Color, trim: Color, lit: float) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	var ribs: int = 11
	for rib in ribs:
		var angle: float = lerpf(-1.15, 1.15, float(rib) / (ribs - 1))
		var out := Vector3(0, sin(angle), cos(angle))
		parts.rod(at, at + out * 0.37, 0.005, trim, 0.1, 0.003)
		var leaf := BoxMesh.new()
		leaf.size = Vector3(0.006, 0.085, 0.22)
		parts.add(leaf, Transform3D(Basis(Vector3.RIGHT, -angle), at + out * 0.25), Color("fdfbef").lerp(glow, 0.25 if rib % 2 else 0.5), lit * 0.7)
	parts.ball(at, Vector3.ONE * 0.016, trim, 0.3)
	return parts


static func _sabre(trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.12), at + Vector3(0, 0, 0.08), 0.017, GRIP)
	parts.ring(at + Vector3(0, 0, -0.15), 0.028, 0.008, trim)
	parts.block(at + Vector3(0, 0, 0.09), Vector3(0.05, 0.1, 0.02), trim)
	for step in 6:
		var share: float = step / 5.0
		parts.block(at + Vector3(0, share * share * 0.09, 0.18 + share * 0.66), Vector3(0.014, 0.065 + share * 0.045, 0.16), STEEL, 0.05, Vector3(-share * 0.25, 0, 0))
	return parts


static func _bell(glow: Color, trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.85), at + Vector3(0, 0, 0.9), 0.017, Color("2a2430"))
	parts.ring(at + Vector3(0, 0, 1.05), 0.15, 0.013, trim, 0.3, Vector3(0, 0, PI * 0.5))
	parts.rod(at + Vector3(0, 0, 0.93), at + Vector3(0, 0, 1.12), 0.085, trim, 0.1, 0.04)
	parts.ball(at + Vector3(0, 0, 0.92), Vector3.ONE * 0.03, glow, 1.6)
	return parts
