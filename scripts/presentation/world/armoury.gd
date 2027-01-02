extends RefCounted
## The weapons, built into a figure's hands. A weapon points along the hand's
## +Z; poses turn the hand to aim it.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Grades = preload("res://scripts/presentation/world/weapon_grades.gd")

const STEEL := Color("dfe8f2")
const GRIP := Color("3a2b28")


static func arm(figure: Node3D, weapon: String, glow: Color, trim: Color, realm: int, grade: int = 0, edge: int = 0) -> void:
	var made: PartMesh = piece(weapon, glow, trim, 0.25 + 0.55 * realm, grade, edge)
	if made == null:
		return
	figure.weapons.append(figure._put("hand_l" if weapon == "bow" else "hand_r", made))
	if weapon == "fans":
		figure.weapons.append(figure._put("hand_l", piece(weapon, glow, trim, 0.25 + 0.55 * realm, grade, edge)))


## One weapon by itself, `lit` with its owner's glow and of this grade of steel and edge;
## null for bare hands.
static func piece(weapon: String, glow: Color, trim: Color, lit: float, grade: int = 0, edge: int = 0) -> PartMesh:
	if weapon == "axe":
		return preload("res://scripts/presentation/world/shan.gd").axe(grade, edge, glow)
	var parts: PartMesh = _plain(weapon, glow, trim, lit)
	if Grades.BUILT.has(weapon):
		Grades.dress(parts, Grades.BUILT[weapon], Vector3(0, -0.05, 0), glow, grade, edge)
	return parts


static func _plain(weapon: String, glow: Color, trim: Color, lit: float) -> PartMesh:
	match weapon:
		"jian":
			return _jian(glow, trim, lit)
		"glaive":
			return _glaive(glow, trim, lit)
		"fans":
			return _fan(glow, trim, lit)
		"brush":
			return _brush(glow, trim)
		"staff":
			return _staff(trim)
		"hammer":
			return _hammer(glow, trim, lit)
		"greatsabre":
			return _greatsabre(glow, trim, lit)
		"sabre":
			return _sabre(trim)
		"bell":
			return _bell(glow, trim)
		"abacus":
			return _abacus(glow, trim)
		"bow":
			return _bow(trim)
	return null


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
	var at := Vector3(0, -0.05, 0.075)
	parts.rod(Vector3(0,-0.05,-0.065),at,0.013,GRIP)
	var ribs: int = 11
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Continuous silk fan leaf, triangulated with alternating rib/fold relief.
	for face: int in 2:
		for i: int in 21:
			var angle: float = lerpf(-1.15,1.15,float(i)/20)
			var out := Vector3(0,sin(angle),cos(angle))
			var x: float = (0.004 if i%2==0 else -0.003)+(0.001 if face==0 else -0.001)
			sheet.add_vertex(at+out*0.13+Vector3(x,0,0))
			sheet.add_vertex(at+out*0.37+Vector3(x,0,0))
		for i: int in 20:
			var a: int = face*42+i*2
			var order: Array = [a,a+1,a+2,a+1,a+3,a+2]
			if face>0: order.reverse()
			for index: int in order: sheet.add_index(index)
	sheet.generate_normals()
	parts.add(sheet.commit(),Transform3D.IDENTITY,Color("fdfbef").lerp(glow,0.3),lit*0.6)
	for rib: int in ribs:
		var angle: float = lerpf(-1.15,1.15,float(rib)/(ribs-1))
		var out := Vector3(0,sin(angle),cos(angle))
		parts.rod(at+Vector3(0.004,0,0),at+out*0.37+Vector3(0.004,0,0),0.003,trim,0.1,0.002)
		parts.rod(at+Vector3(-0.004,0,0),at+out*0.37+Vector3(-0.004,0,0),0.003,trim,0.1,0.002)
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


## A writing brush as long as a spear, its hair wet to the root.
static func _brush(glow: Color, trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.9), at + Vector3(0, 0, 0.95), 0.018, Color("5a2f2a"))
	parts.ring(at + Vector3(0, 0, -0.94), 0.04, 0.008, trim, 0.1)
	parts.rod(at + Vector3(0, 0, 0.9), at + Vector3(0, 0, 1.08), 0.05, trim, 0.1)
	parts.rod(at + Vector3(0, 0, 1.08), at + Vector3(0, 0, 1.2), 0.055, Color("e9dfc9"), 0.0, 0.085)
	parts.rod(at + Vector3(0, 0, 1.2), at + Vector3(0, 0, 1.52), 0.085, Color("1f1a2a").lerp(glow, 0.06), 0.05, 0.004)
	return parts


## For striking a casting out of its mould: a head as big as a bucket.
static func _hammer(glow: Color, trim: Color, lit: float) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.6), at + Vector3(0, 0, 1.0), 0.02, Color("4a3226"))
	parts.rod(at + Vector3(0, 0, -0.16), at + Vector3(0, 0, 0.16), 0.025, GRIP)
	parts.block(at + Vector3(0, 0, 1.08), Vector3(0.24, 0.5, 0.26), Color("4b4650"))
	for side: float in [-1.0, 1.0]:
		parts.block(at + Vector3(0, side * 0.24, 1.08), Vector3(0.28, 0.06, 0.3), trim, 0.1)
		parts.block(at + Vector3(0, side * 0.285, 1.08), Vector3(0.22, 0.03, 0.24), Color("6a5a55").lerp(glow, 0.7), 0.5 + lit)
	return parts


## Plain ash, bound where the hands go.
static func _staff(trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.95), at + Vector3(0, 0, 1.15), 0.018, Color("8a6a48"))
	for z: float in [-0.9, -0.3, 0.35, 1.1]:
		parts.rod(at + Vector3(0, 0, z - 0.05), at + Vector3(0, 0, z + 0.05), 0.022, trim)
	return parts


## As long as she is to the shoulder and a hand broad, with a long grip, a ring
## at its end and nine small rings along the back of the blade.
static func _greatsabre(glow: Color, trim: Color, lit: float) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.24), at + Vector3(0, 0, 0.1), 0.017, GRIP)
	parts.ring(at + Vector3(0, 0, -0.275), 0.034, 0.008, trim, 0.2, Vector3(0, 0, PI * 0.5))
	parts.block(at + Vector3(0, 0.01, 0.115), Vector3(0.055, 0.16, 0.025), trim, 0.1)
	var steel: Color = STEEL.darkened(0.12).lerp(glow, 0.1)
	# Back and edge as two curves, broadest a little before the point.
	var back := PackedVector2Array()
	var edge := PackedVector2Array()
	for step in 13:
		var share: float = step / 12.0
		var rise: float = share * share * 0.12
		var broad: float = 0.055 + 0.055 * smoothstep(0.0, 0.8, share)
		back.append(Vector2(0.13 + share * 1.06, rise - broad * (1.0 if share < 0.85 else lerpf(1.0, -0.9, (share - 0.85) / 0.15))))
		edge.append(Vector2(0.13 + share * 1.06, rise + broad))
	parts.add(_blade(back, edge, 0.0, 0.84, 0.010, 0.010), Transform3D(Basis.IDENTITY, at), steel, 0.05)
	# The edge holds the light.
	parts.add(_blade(back, edge, 0.84, 1.0, 0.010, 0.001), Transform3D(Basis.IDENTITY, at), STEEL.lerp(glow, 0.4), lit)
	for step: int in [2, 4, 6, 8]:
		parts.ring(at + Vector3(0, back[step].y - 0.012, back[step].x), 0.02, 0.005, trim, 0.1, Vector3(0, 0, PI * 0.5))
	parts.tube([at + Vector3(0, 0, -0.3), at + Vector3(0, -0.13, -0.32), at + Vector3(0, -0.3, -0.33)], [0.006, 0.014, 0.008], trim, 0.0, 0.5)
	return parts


## The part of a blade between two shares of the way from its back to its edge,
## so thick at either; points are (along, across).
static func _blade(back: PackedVector2Array, edge: PackedVector2Array, from: float, to: float, thick_from: float, thick_to: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index in back.size() - 1:
		var ring: Array = []
		for step: int in [index, index + 1]:
			var a: Vector2 = back[step].lerp(edge[step], from)
			var b: Vector2 = back[step].lerp(edge[step], to)
			ring.append([Vector3(thick_from, a.y, a.x), Vector3(thick_to, b.y, b.x), Vector3(-thick_to, b.y, b.x), Vector3(-thick_from, a.y, a.x)])
		for side in 4:
			var next: int = (side + 1) % 4
			for corner: Vector3 in [ring[0][side], ring[1][next], ring[0][next], ring[0][side], ring[1][side], ring[1][next]]:
				tool.add_vertex(corner)
	tool.index()
	tool.generate_normals()
	return tool.commit()


## A merchant's abacus on a short haft, its beads alight.
static func _abacus(glow: Color, trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.1), at + Vector3(0, 0, 0.14), 0.017, GRIP)
	for z: float in [0.16, 0.66]:
		parts.block(at + Vector3(0, 0, z), Vector3(0.035, 0.34, 0.035), trim, 0.15)
	for y: float in [-0.16, 0.05, 0.16]:
		parts.block(at + Vector3(0, y, 0.41), Vector3(0.03, 0.025, 0.5), trim, 0.15)
	for row in 6:
		var z: float = 0.22 + row * 0.076
		parts.rod(at + Vector3(0, -0.16, z), at + Vector3(0, 0.16, z), 0.005, STEEL)
		for bead: float in [-0.12, -0.08, -0.04 + 0.05 * (row % 2), 0.1]:
			parts.ball(at + Vector3(0, bead, z), Vector3(0.026, 0.017, 0.026), glow, 0.9)
	return parts


## Held in the left hand, its back to what is shot at.
static func _bow(trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var bends: Array[Vector3] = []
	for step in 9:
		var along: float = (step - 4) * 0.25
		bends.append(Vector3(0, -0.06 + 0.2 * along * along, 0.62 * along))
	for step in 8:
		parts.rod(bends[step], bends[step + 1], 0.019 - absf(step - 3.5) * 0.002, Color("6b4630"))
	parts.rod(Vector3(0, -0.06, -0.08), Vector3(0, -0.06, 0.08), 0.024, trim)
	parts.rod(bends[0], bends[8], 0.004, Color("f2ead8"))
	return parts


static func _bell(glow: Color, trim: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0, -0.05, 0)
	parts.rod(at + Vector3(0, 0, -0.85), at + Vector3(0, 0, 0.9), 0.017, Color("2a2430"))
	parts.ring(at + Vector3(0, 0, 1.05), 0.15, 0.013, trim, 0.3, Vector3(0, 0, PI * 0.5))
	parts.rod(at + Vector3(0, 0, 0.93), at + Vector3(0, 0, 1.12), 0.085, trim, 0.1, 0.04)
	parts.ball(at + Vector3(0, 0, 0.92), Vector3.ONE * 0.03, glow, 1.6)
	return parts
