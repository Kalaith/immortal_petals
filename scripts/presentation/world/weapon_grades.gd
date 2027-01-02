extends RefCounted
## What the finer grades of steel add to a disciple's weapon: spirit steel a
## line of her own light laid into the blade and a collar below it, immortal
## steel gold along the edges, a second collar and a jewel between small wings.
## The edge she chose (edges.gd) shows on any of them.
## Drawn in the weapon's own space: x through the blade, y across it, z along it.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")

enum {MORTAL, SPIRIT, IMMORTAL}
const GOLD := Color("ffd27a")
const BRIGHT := Color("f6fbff")
const COPPER := Color("ff7a4a")

## Where each weapon carries it. `line` runs up the middle of the blade as
## (across, along), `half` is half the blade's breadth at each of its points,
## `deep` half its thickness, `mid` how far its middle lies off the shaft. A
## fan has the radii of its `arcs` about a pivot `from` instead of a line.
const JIAN: Dictionary = {"line": [Vector2(0, 0.17), Vector2(0, 0.55), Vector2(0, 0.94)], "half": [0.021, 0.02, 0.016], "deep": 0.007, "mid": 0.0, "collar": 0.165, "girth": 0.027}
const GLAIVE: Dictionary = {"line": [Vector2(-0.01, 0.86), Vector2(-0.005, 0.98), Vector2(0.012, 1.08), Vector2(0.046, 1.16), Vector2(0.09, 1.23)], "half": [0.05, 0.065, 0.075, 0.066, 0.045], "deep": 0.008, "mid": -0.0035, "collar": 0.79, "girth": 0.036}
const FAN: Dictionary = {"from": 0.117, "arcs": [0.17, 0.32], "wide": 1.1, "deep": 0.012, "mid": -0.009, "collar": 0.06, "girth": 0.021}
## The same for the weapons built in armoury.gd, which some figures and the
## forge's page carry.
const BUILT: Dictionary = {
	"jian": {"line": [Vector2(0, 0.14), Vector2(0, 0.55), Vector2(0, 0.92)], "half": [0.017, 0.017, 0.017], "deep": 0.0055, "mid": 0.0, "collar": 0.115, "girth": 0.024},
	"glaive": {"line": [Vector2(0.02, 0.98), Vector2(0.034, 1.16), Vector2(0.065, 1.3), Vector2(0.11, 1.42)], "half": [0.04, 0.055, 0.05, 0.035], "deep": 0.007, "mid": 0.0, "collar": 0.9, "girth": 0.032},
	"fans": {"from": 0.075, "arcs": [0.16, 0.35], "wide": 1.1, "deep": 0.006, "mid": 0.0, "collar": 0.03, "girth": 0.019},
	"greatsabre": {"line": [Vector2(0.002, 0.18), Vector2(0.03, 0.66), Vector2(0.075, 0.97)], "half": [0.055, 0.085, 0.1], "deep": 0.011, "mid": 0.0, "collar": 0.145, "girth": 0.05},
}
## The modelled weapons: weapon -> what hangs from which bone, and how it lies there.
const MODELLED: Dictionary = {
	"jian": [{"bone": "Sword", "shape": JIAN, "across": Vector3(0.656, 0, -0.755), "along": Vector3(0, 1, 0), "at": Vector3.ZERO}],
	"glaive": [{"bone": "Sword", "shape": GLAIVE, "across": Vector3(0.407, 0, 0.914), "along": Vector3(0, 1, 0), "at": Vector3.ZERO}],
	"fans": [
		{"bone": "Sword", "shape": FAN, "across": Vector3(0.407, 0, 0.914), "along": Vector3(0, 1, 0), "at": Vector3.ZERO},
		{"bone": "LeftHand", "shape": FAN, "mirrored": true, "across": Vector3(0.5923, 0.0674, 0.8029), "along": Vector3(-0.0382, 0.9977, -0.0556), "at": Vector3(-0.0211, 0.0737, -0.028)},
	],
}


## Dresses the weapon in a modelled figure's hands.
static func mount(figure: Node3D, glow: Color, grade: int, edge: int = 0) -> void:
	if grade <= MORTAL and edge == 0:
		return
	for place: Dictionary in MODELLED.get(figure.weapon, []):
		var parts := PartMesh.new()
		var along: Vector3 = place.along.normalized()
		var across: Vector3 = (place.across - along * place.across.dot(along)).normalized()
		var shape: Dictionary = place.shape
		if place.has("mirrored"):
			shape = shape.duplicate()
			shape.mid = -float(shape.mid)
		dress(parts, shape, Vector3.ZERO, glow, grade, edge)
		var node: MeshInstance3D = figure._put("hand_r", parts, false)
		var hand := BoneAttachment3D.new()
		figure.actor.skeleton.add_child(hand)
		hand.bone_name = place.bone
		node.reparent(hand, false)
		node.transform = Transform3D(Basis(across.cross(along), across, along), place.at)
		figure.weapons.append(node)


static func dress(parts: PartMesh, shape: Dictionary, at: Vector3, glow: Color, grade: int, edge: int = 0) -> void:
	_edge(parts, shape, at, edge)
	if grade <= MORTAL:
		return
	var metal: Color = GOLD if grade == IMMORTAL else glow.lerp(Color("e8eef6"), 0.55)
	var middle: float = shape.mid
	for face: float in [-1.0, 1.0]:
		var out: float = middle + face * float(shape.deep)
		if shape.has("arcs"):
			_arc(parts, shape, at, out, shape.arcs[0], glow, 0.9 if grade == SPIRIT else 1.3)
			if grade == IMMORTAL:
				_arc(parts, shape, at, out, shape.arcs[1], GOLD, 0.45)
		else:
			for step in shape.line.size() - 1:
				var from: Vector2 = shape.line[step]
				var to: Vector2 = shape.line[step + 1]
				parts.rod(at + Vector3(out, from.x, from.y), at + Vector3(out, to.x, to.y), 0.0035, glow, 0.9 if grade == SPIRIT else 1.3, 0.0035 if step < shape.line.size() - 2 else 0.001)
	if grade == IMMORTAL and shape.has("line"):
		for side: float in [-1.0, 1.0]:
			for step in shape.line.size() - 1:
				var from: Vector2 = shape.line[step] + Vector2(side * float(shape.half[step]), 0)
				var to: Vector2 = shape.line[step + 1] + Vector2(side * float(shape.half[step + 1]), 0)
				parts.rod(at + Vector3(middle, from.x, from.y), at + Vector3(middle, to.x, to.y), 0.0042, GOLD, 0.45)
	_collar(parts, shape, at, metal, glow, grade)


## The first of a weapon's two edges is ground bright along one side, the second
## has three studs of red copper down the blade.
static func _edge(parts: PartMesh, shape: Dictionary, at: Vector3, edge: int) -> void:
	if edge == 0:
		return
	var middle: float = shape.mid
	if edge == 1:
		if shape.has("arcs"):
			for face: float in [-1.0, 1.0]:
				_arc(parts, shape, at, middle + face * float(shape.deep), shape.arcs[1] + 0.012, BRIGHT, 1.5, 0.006)
			return
		for step in shape.line.size() - 1:
			var from: Vector2 = shape.line[step] + Vector2(float(shape.half[step]) + 0.003, 0)
			var to: Vector2 = shape.line[step + 1] + Vector2(float(shape.half[step + 1]) + 0.003, 0)
			parts.rod(at + Vector3(middle, from.x, from.y), at + Vector3(middle, to.x, to.y), 0.0075, BRIGHT, 1.5)
		return
	for stud in 3:
		var spot := Vector3.ZERO
		if shape.has("arcs"):
			var angle: float = (stud - 1) * float(shape.wide) * 0.55
			var out: float = lerpf(shape.arcs[0], shape.arcs[1], 0.55)
			spot = Vector3(0, sin(angle) * out, float(shape.from) + cos(angle) * out)
		else:
			var along: float = (stud + 0.6) / 3.0 * (shape.line.size() - 1)
			var step: int = mini(int(along), shape.line.size() - 2)
			var on: Vector2 = (shape.line[step] as Vector2).lerp(shape.line[step + 1], along - step)
			spot = Vector3(0, on.x, on.y)
		for face: float in [-1.0, 1.0]:
			parts.ball(at + spot + Vector3(middle + face * float(shape.deep), 0, 0), Vector3(0.012, 0.018, 0.018), COPPER, 0.9)


static func _arc(parts: PartMesh, shape: Dictionary, at: Vector3, out: float, radius: float, colour: Color, lit: float, thick: float = 0.0035) -> void:
	var last := Vector3.INF
	for step in 13:
		var angle: float = lerpf(-float(shape.wide), float(shape.wide), step / 12.0)
		var here: Vector3 = at + Vector3(out, sin(angle) * radius, float(shape.from) + cos(angle) * radius)
		if last != Vector3.INF:
			parts.rod(last, here, thick, colour, lit)
		last = here


static func _collar(parts: PartMesh, shape: Dictionary, at: Vector3, metal: Color, glow: Color, grade: int) -> void:
	var middle: Vector3 = at + Vector3(0, 0, shape.collar)
	var girth: float = shape.girth
	var flat := Vector3(PI * 0.5, 0, 0)
	parts.ring(middle, girth, 0.006, metal, 0.25, flat)
	if grade < IMMORTAL:
		return
	parts.ring(middle + Vector3(0, 0, 0.022), girth * 0.9, 0.004, metal, 0.35, flat)
	for side: float in [-1.0, 1.0]:
		# Two small wings swept towards the point, and a jewel on either face.
		parts.tube([middle + Vector3(0, side * girth * 0.8, 0), middle + Vector3(0, side * girth * 1.9, 0.02), middle + Vector3(0, side * girth * 2.3, 0.075)], [0.008, 0.0065, 0.001], GOLD, 0.35)
		parts.ball(middle + Vector3(side * girth, 0, 0.011), Vector3.ONE * 0.0095, glow, 1.5)
