extends RefCounted
## The approved hand construction is reused but adapted to actual weapon shafts.
const Hands = preload("res://scripts/presentation/world/lian_hands.gd")

static func attach(figure: Node3D, skin: Color, quality: float) -> void:
	var material: ShaderMaterial = figure.surface.duplicate()
	var line: ShaderMaterial = figure.surface.next_pass.duplicate()
	line.set_shader_parameter("width",0.00085)
	line.set_shader_parameter("sink",0.0045)
	material.next_pass = line
	figure.hand_surface = material
	var radius: float = {"axe":0.019,"jian":0.013,"glaive":0.016,"sabre":0.017,"greatsabre":0.017,"staff":0.018,"hammer":0.02,"brush":0.018,"bell":0.017,"fans":0.013,"abacus":0.017}.get(figure.weapon,0.013)
	for side: String in ["r","l"]:
		var open: MeshInstance3D = figure._put("hand_"+side,Hands.relaxed(1.0 if side == "r" else -1.0,skin,quality))
		open.material_override = material
		open.name = "Relaxed_"+side
		if figure.weapon == "none" or (side == "l" and figure.weapon not in ["fans","axe"]):
			continue
		var grip: MeshInstance3D = figure._put("hand_"+side,Hands.held(radius,skin,quality))
		grip.material_override = material
		grip.name = "Gripping_"+side
		if side == "l":
			grip.scale.x = -1.0
		open.visible = false
		figure.hand_pairs.append([open,grip])
