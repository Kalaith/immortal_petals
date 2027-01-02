extends Node3D
## A named person, built in code from a `look` (colours, hair, robe or armour),
## a weapon and a cultivation realm: disciples, officers and the sect's master.
## Each bone is one mesh; cloth and hair stream in the shader. The owner places
## the node and calls one of the `hold_*` / `strike` methods and `advance`
## every frame.
##
## Breaking through shows: at Foundation a gold crown, a drifting shawl and lit
## trim; at Core Formation a halo and brighter air around her; at Nascent Soul
## lotus petals behind it and three lights that go round her.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const LianModel = preload("res://scripts/presentation/world/lian_model.gd")
const NamedModel = preload("res://scripts/presentation/world/named_model.gd")
const Poses = preload("res://scripts/presentation/world/poses.gd")
const Gaits = preload("res://scripts/presentation/world/gaits.gd")
const Dances = preload("res://scripts/presentation/world/dances.gd")
const Implements = preload("res://scripts/presentation/world/implements.gd")
const Armoury = preload("res://scripts/presentation/world/armoury.gd")
const StepCues = preload("res://scripts/presentation/world/step_cues.gd")
const WeaponGrades = preload("res://scripts/presentation/world/weapon_grades.gd")
const FIGURE_SHADER: Shader = preload("res://scripts/presentation/shaders/figure.gdshader")
const INK_SHADER: Shader = preload("res://scripts/presentation/shaders/figure_ink.gdshader")

## Metres from the eye beyond which the ink line is a fraction of a pixel.
const INK_REACH: float = 32.0

const SKIN := Color("f6d9c6")
const BONES: Dictionary = {
	"hips": ["body", Vector3(0, 0.92, 0)], "torso": ["hips", Vector3(0, 0.03, 0)], "head": ["torso", Vector3(0, 0.47, 0.0)],
	"arm_r": ["torso", Vector3(-0.165, 0.38, 0)], "fore_r": ["arm_r", Vector3(0, -0.25, 0)], "hand_r": ["fore_r", Vector3(0, -0.25, 0)],
	"arm_l": ["torso", Vector3(0.165, 0.38, 0)], "fore_l": ["arm_l", Vector3(0, -0.25, 0)], "hand_l": ["fore_l", Vector3(0, -0.25, 0)],
	"leg_r": ["hips", Vector3(-0.085, -0.04, 0)], "shin_r": ["leg_r", Vector3(0, -0.42, 0)],
	"leg_l": ["hips", Vector3(0.085, -0.04, 0)], "shin_l": ["leg_l", Vector3(0, -0.42, 0)],
	"skirt": ["hips", Vector3(0, 0.05, 0)],
}

const RIGS := {
	"lian": "res://assets/characters/lian_ruoxue/lian.tscn",
	"hong": "res://assets/characters/hong/hong.tscn",
	"su": "res://assets/characters/su/su.tscn",
	"mei": "res://assets/characters/mei/mei.tscn",
	"master": "res://assets/characters/master/master.tscn"
}
var actor: Node3D

var _axe: RefCounted
var weapon: String = "none"
## The grade of steel her weapon is of (weapon_grades.gd).
var grade: int = 0
## The edge it was given, 1 or 2, or 0 (edges.gd).
var edge: int = 0
var look: Dictionary = {}
var realm: int = 0
var bones: Dictionary = {}
var surface: ShaderMaterial
var halo: Node3D = null
var shawl: MeshInstance3D
## The lights that go round her at Nascent Soul.
var _lights: Node3D = null
## What shows of her step within the realm, and its mesh (step_cues.gd).
var cue: int = 0
var _cue: MeshInstance3D = null
var seated_legs: Node3D = null
var hand_surface: ShaderMaterial = null
var relaxed_hand: MeshInstance3D = null
var gripping_hand: MeshInstance3D = null
var hand_pairs: Array = []
## The weapon's nodes, put away while she sits.
var weapons: Array[Node3D] = []

## What she works with, and the task it is for.
var tool: MeshInstance3D = null
var task: String = ""

## The ink lines of body and hands, taken off when far away.
var _ink: ShaderMaterial
var _hand_ink: Material = null
var _turns: Dictionary = {}
var _wanted: Dictionary = {}
var _rate: float = 14.0
var _body: Node3D
var _lift: float = 0.0
var _lean := Vector3.ZERO
var _spin: float = 0.0
var _seat: float = 0.0
var _unarmed: bool = false
## The tool is in hand, and the weapon put by.
var _busy: bool = false
## The robe over the knees, in place of the skirt while in a chair.
var _lap: MeshInstance3D = null
var _in_chair: bool = false
## How far through her dance she is, 0..1, or -1.
var _dance: float = -1.0
var _travel := Vector3.ZERO
var _contacts: Array[MeshInstance3D] = []
var _stride: float = 0.0
var _clock: float = 0.0
var _drag := Vector3.ZERO
var _last := Vector3.INF
var _flash: float = 0.0


func _init(with_look: Dictionary, with_weapon: String = "none", at_realm: int = 0, of_grade: int = 0, with_cue: int = 0, of_edge: int = 0) -> void:
	look = with_look
	weapon = with_weapon
	realm = at_realm
	grade = of_grade
	cue = with_cue
	edge = of_edge
	surface = ShaderMaterial.new()
	surface.shader = FIGURE_SHADER
	surface.set_shader_parameter("rim", Color(look.glow) if realm > 0 else Color("fff0dc"))
	surface.set_shader_parameter("rim_power", 0.3 + 0.25 * realm)
	var line := ShaderMaterial.new()
	line.shader = INK_SHADER
	surface.next_pass = line
	_ink = line
	_body = Node3D.new()
	add_child(_body)
	bones["body"] = _body
	for bone: String in BONES:
		var node := Node3D.new()
		node.position = BONES[bone][1]
		bones[BONES[bone][0]].add_child(node)
		bones[bone] = node
		_turns[bone] = Vector3.ZERO
	_dress()
	if hand_surface != null:
		_hand_ink = hand_surface.next_pass
	hold(Poses.idle(weapon))
	for bone: String in _turns:
		_turns[bone] = _wanted.get(bone, Vector3.ZERO)
	_clock = randf() * 10.0


## Seen however dark the land is.
func carry_light() -> void:
	for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var paint := node.material_override as ShaderMaterial
		if paint != null and paint.shader == FIGURE_SHADER:
			paint.set_shader_parameter("own_light", 1.0)


# --- Building -----------------------------------------------------------------

func _put(bone: String, parts: PartMesh, inked: bool = true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = parts.commit()
	node.material_override = surface
	if not inked:
		var plain: ShaderMaterial = surface.duplicate()
		plain.next_pass = null
		node.material_override = plain
	bones[bone].add_child(node)
	return node


func _dress() -> void:
	var robe := Color(look.robe)
	var trim := Color(look.trim)
	var under := Color(look.under)
	var sash := Color(look.sash)
	var armoured: bool = look.get("build", "") == "armour"
	var male: bool = look.has("build")
	var lit: float = 0.35 * realm
	if RIGS.has(look.get("model", "")):
		if look.model == "lian" and "--classic-lian" in OS.get_cmdline_user_args():
			LianModel.dress(self)
		else:
			actor = (load(RIGS[look.model]) as PackedScene).instantiate()
			_body.add_child(actor)
			actor.setup(realm)
			if actor.equipment != null:
				weapons.append(actor.equipment)
				WeaponGrades.mount(self, Color(look.glow), grade, edge)
			if realm > 0:
				var crown := PartMesh.new()
				for step in 5:
					var angle := (step-2)*0.42
					var base := Vector3(sin(angle)*0.078,0.215,cos(angle)*0.081)
					crown.rod(base,base+Vector3(sin(angle)*0.018,0.065-absf(step-2)*0.012,0),0.007,Color("f5bd66"),0.2,0.002)
				crown.ball(Vector3(0,0.25,0.087),Vector3.ONE*0.009,Color("abe8ff"),0.7)
				var mount := BoneAttachment3D.new()
				actor.skeleton.add_child(mount)
				mount.bone_name = "Head"
				var ornament := _put("head",crown)
				ornament.reparent(mount,false)
	elif look.get("model") == "shan":
		preload("res://scripts/presentation/world/shan.gd").dress(self)
		if weapon == "axe":
			_axe = preload("res://scripts/presentation/world/axe_motion.gd").new()
	elif look.has("model"):
		NamedModel.dress(self)
	else:
		_torso(robe, trim, under, sash, armoured, male, lit)
		_head(male)
		for side in ["r", "l"]:
			_arm(side, robe, trim, under, armoured, lit)
			_leg(side, under)
		_skirt(robe, trim, under, sash, armoured, lit)
	if actor == null:
		Armoury.arm(self, weapon, Color(look.glow), trim, realm, grade, edge)
	if realm >= 1:
		_shawl(trim)
	if realm >= 2:
		_halo()
	if realm >= 3:
		_lotus()
	if cue > 0:
		_cue = _shining(StepCues.parts(cue, Color(look.glow)))
		add_child(_cue)


func _torso(robe: Color, trim: Color, under: Color, sash: Color, armoured: bool, male: bool, lit: float) -> void:
	var parts := PartMesh.new()
	var wide: float = 1.14 if male else 1.0
	parts.tube([Vector3(0, -0.06, 0), Vector3(0, 0.08, 0), Vector3(0, 0.24, 0.012), Vector3(0, 0.36, 0.0), Vector3(0, 0.43, -0.005)],
		[Vector2(0.135, 0.105) * wide, Vector2(0.115, 0.09) * wide, Vector2(0.142, 0.118) * wide, Vector2(0.155, 0.095) * wide, Vector2(0.07, 0.06)], robe)
	parts.tube([Vector3(0, 0.40, 0), Vector3(0, 0.52, 0.008)], [Vector2(0.05, 0.048), Vector2(0.043, 0.043)], SKIN)
	# Crossed collar, left over right.
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(side * 0.055, 0.455, -0.02), Vector3(side * 0.05, 0.38, 0.088), Vector3(-side * 0.03, 0.22, 0.128), Vector3(-side * 0.07, 0.10, 0.098)],
			[Vector2(0.02, 0.012), Vector2(0.021, 0.012), Vector2(0.021, 0.012), Vector2(0.018, 0.01)], trim if side > 0 else under, lit * 0.6)
	# The waist sash, its knot and two long ends.
	parts.tube([Vector3(0, 0.0, 0), Vector3(0, 0.1, 0)], [Vector2(0.132, 0.106) * wide, Vector2(0.126, 0.102) * wide], sash)
	parts.ball(Vector3(0.03, 0.05, 0.115), Vector3(0.03, 0.025, 0.02), trim, lit)
	if armoured:
		parts.tube([Vector3(0, 0.1, 0.0), Vector3(0, 0.26, 0.012), Vector3(0, 0.38, 0.0)], [Vector2(0.15, 0.125), Vector2(0.18, 0.15), Vector2(0.17, 0.11)], trim)
		for side: float in [-1.0, 1.0]:
			for step in 3:
				parts.ball(Vector3(side * (0.2 + step * 0.025), 0.41 - step * 0.05, 0), Vector3(0.085, 0.04, 0.105), trim if step % 2 == 0 else robe, 0.0, Vector3(0, 0, -side * 0.5))
		parts.ball(Vector3(0, 0.27, 0.155), Vector3(0.05, 0.05, 0.02), sash)
	elif realm >= 1:
		for side: float in [-1.0, 1.0]:
			parts.ball(Vector3(side * 0.165, 0.405, 0), Vector3(0.07, 0.03, 0.075), trim, lit, Vector3(0, 0, -side * 0.35))
	_put("torso", parts)


func _arm(side: String, robe: Color, trim: Color, under: Color, armoured: bool, lit: float) -> void:
	var upper := PartMesh.new()
	upper.ball(Vector3(0, 0.005, 0), Vector3(0.062, 0.058, 0.06), robe)
	upper.tube([Vector3(0, 0.0, 0), Vector3(0, -0.12, 0), Vector3(0, -0.27, 0)], [0.058, 0.055, 0.05], robe)
	_put("arm_" + side, upper)
	var fore := PartMesh.new()
	fore.ball(Vector3.ZERO, Vector3.ONE * 0.05, robe)
	if armoured:
		fore.tube([Vector3.ZERO, Vector3(0, -0.22, 0)], [0.05, 0.043], under)
		fore.tube([Vector3(0, -0.06, 0), Vector3(0, -0.2, 0)], [0.06, 0.052], trim)
	else:
		# A wide sleeve that hangs and streams from the wrist.
		fore.tube([Vector3(0, 0, 0), Vector3(0, -0.1, -0.01), Vector3(0, -0.235, -0.055)], [Vector2(0.05, 0.05), Vector2(0.055, 0.075), Vector2(0.065, 0.15)], robe, 0.0, 0.32, trim)
		fore.tube([Vector3(0, -0.228, -0.052), Vector3(0, -0.243, -0.057)], [Vector2(0.069, 0.157), Vector2(0.069, 0.157)], trim, lit)
		fore.tube([Vector3(0, -0.1, 0), Vector3(0, -0.25, 0)], [0.036, 0.03], under)
	_put("fore_" + side, fore)
	var hand := PartMesh.new()
	hand.ball(Vector3(0, -0.035, 0), Vector3(0.027, 0.045, 0.032), SKIN)
	hand.ball(Vector3(0, -0.06, 0.018), Vector3(0.022, 0.026, 0.022), SKIN)
	_put("hand_" + side, hand)


func _leg(side: String, under: Color) -> void:
	var thigh := PartMesh.new()
	thigh.tube([Vector3(0, 0.02, 0), Vector3(0, -0.2, 0), Vector3(0, -0.43, 0)], [0.078, 0.068, 0.05], under.lerp(Color.WHITE, 0.35))
	_put("leg_" + side, thigh)
	var shin := PartMesh.new()
	shin.tube([Vector3(0, 0.02, 0), Vector3(0, -0.15, -0.008), Vector3(0, -0.40, 0)], [0.05, 0.052, 0.036], Color("f4efe6"))
	shin.tube([Vector3(0, -0.2, 0), Vector3(0, -0.42, 0)], [0.056, 0.044], under.darkened(0.45))
	shin.ball(Vector3(0, -0.435, 0.045), Vector3(0.042, 0.035, 0.095), under.darkened(0.45))
	_put("shin_" + side, shin)


func _skirt(robe: Color, trim: Color, under: Color, sash: Color, armoured: bool, lit: float) -> void:
	var parts := PartMesh.new()
	if armoured:
		parts.skirt([Vector3(0.14, 0.04, 0.11), Vector3(0.2, -0.2, 0.18), Vector3(0.25, -0.5, 0.24)], 8, 0.05, robe, under, 0.25)
		for side: float in [-1.0, 1.0]:
			for step in 3:
				parts.block(Vector3(side * (0.17 + step * 0.025), -0.07 - step * 0.11, 0.03), Vector3(0.03, 0.12, 0.2), trim if step % 2 == 0 else sash, 0.0, Vector3(0, 0, side * 0.2))
	else:
		parts.skirt([Vector3(0.128, 0.03, 0.1), Vector3(0.165, -0.1, 0.145), Vector3(0.23, -0.42, 0.215), Vector3(0.33, -0.86, 0.32)], 9, 0.07, under.lerp(Color.WHITE, 0.45), under, 0.3)
		# The outer robe opens over it and sweeps up at the front.
		parts.skirt([Vector3(0.138, 0.035, 0.11), Vector3(0.185, -0.1, 0.16), Vector3(0.265, -0.4, 0.245), Vector3(0.375, -0.79, 0.37)], 7, 0.09, robe, trim, 0.45, 0.42)
		if realm >= 1:
			parts.ring(Vector3(0, -0.02, 0), 0.155, 0.008, trim, lit + 0.3)
	for side: float in [0.0, 0.055]:
		parts.tube([Vector3(0.01 + side, -0.005, 0.135), Vector3(0.015 + side, -0.13, 0.31), Vector3(0.02 + side, -0.3, 0.42), Vector3(0.03 + side, -0.5 - side, 0.45)],
			[Vector2(0.02, 0.006), Vector2(0.024, 0.006), Vector2(0.027, 0.006), Vector2(0.03, 0.005)], sash, 0.0, 0.5, trim)
	_put("skirt", parts)


func _head(male: bool) -> void:
	var skin := PartMesh.new()
	var hair := Color(look.hair)
	skin.ball(Vector3(0, 0.118, 0.006), Vector3(0.094, 0.112, 0.1), SKIN)
	skin.ball(Vector3(0, 0.062, 0.022), Vector3(0.062, 0.058, 0.068), SKIN)
	skin.ball(Vector3(0, 0.098, 0.106), Vector3(0.008, 0.013, 0.011), SKIN)
	var eyes := Color(look.eyes)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.039, 0.113, 0.091)
		var turn := Vector3(0, side * 0.36, 0)
		skin.ball(at, Vector3(0.0225, 0.0195 if not male else 0.012, 0.007), Color("fffaf5"), 0.15, turn)
		skin.ball(at + Vector3(0, -0.001, 0.0035), Vector3(0.0145, 0.0178 if not male else 0.011, 0.006), eyes, 0.25, turn)
		skin.ball(at + Vector3(0, -0.001, 0.0062), Vector3(0.006, 0.0085, 0.005), Color("15101c"), 0.0, turn)
		skin.ball(at + Vector3(0.005, 0.006, 0.0095), Vector3(0.0036, 0.0036, 0.003), Color.WHITE, 1.0)
		skin.block(at + Vector3(side * 0.002, 0.0175, 0.003), Vector3(0.047, 0.006, 0.008), Color("1a1018"), 0.0, turn + Vector3(0, 0, side * (0.12 if male else -0.07)))
		skin.block(at + Vector3(side * 0.001, 0.037, 0.001), Vector3(0.034, 0.004 if not male else 0.01, 0.006), hair.lightened(0.12), 0.0, turn + Vector3(0, 0, side * (-0.02 if not male else 0.24)))
		if not male:
			skin.ball(Vector3(side * 0.053, 0.082, 0.078), Vector3(0.016, 0.009, 0.005), Color("f2b4a4"), 0.0, Vector3(0, side * 0.6, 0))
			skin.ball(Vector3(side * 0.098, 0.065, 0.0), Vector3(0.006, 0.02, 0.006), Color(look.trim), 0.3)
	skin.ball(Vector3(0, 0.061, 0.0895), Vector3(0.0155, 0.0052, 0.005), Color("c9485a") if not male else Color("a8715f"))
	# A cinnabar mark between the brows.
	if not male:
		skin.ball(Vector3(0, 0.153, 0.1005), Vector3(0.0045, 0.009, 0.003), Color(look.glow) if realm > 0 else Color("c9323a"), 0.8 if realm > 0 else 0.2)
	_hair(skin, hair, male)
	_put("head", skin)


func _hair(parts: PartMesh, hair: Color, male: bool) -> void:
	var shine: Color = hair.lightened(0.14)
	var trim := Color(look.trim)
	var style: String = look.hair_style
	parts.ball(Vector3(0, 0.142, -0.018), Vector3(0.108, 0.108, 0.108), hair)
	# Swept bangs, parted off centre, and locks before the ears.
	for lock: Array in [[-0.062, 0.15, -0.55], [-0.032, 0.172, -0.25], [0.02, 0.172, 0.28], [0.058, 0.155, 0.6]]:
		parts.ball(Vector3(lock[0], lock[1] + 0.02, 0.08), Vector3(0.033, 0.045, 0.022), hair if lock[2] < 0 else shine, 0.0, Vector3(-0.35, 0, lock[2]))
	if not male:
		for side: float in [-1.0, 1.0]:
			parts.tube([Vector3(side * 0.09, 0.16, 0.05), Vector3(side * 0.1, 0.05, 0.062), Vector3(side * 0.092, -0.12, 0.07), Vector3(side * 0.085, -0.24, 0.08)], [Vector2(0.016, 0.02), Vector2(0.014, 0.018), Vector2(0.011, 0.014), Vector2(0.003, 0.004)], hair, 0.0, 0.3)
	match style:
		"long", "crown":
			parts.tube([Vector3(0, 0.15, -0.07), Vector3(0, 0.0, -0.115), Vector3(0, -0.28, -0.14), Vector3(0, -0.62, -0.16)], [Vector2(0.088, 0.05), Vector2(0.105, 0.045), Vector2(0.1, 0.032), Vector2(0.045, 0.012)], hair, 0.0, 0.75, shine)
			parts.ball(Vector3(0, 0.25, -0.05), Vector3(0.045, 0.035, 0.045), hair)
			parts.rod(Vector3(-0.1, 0.24, -0.05), Vector3(0.1, 0.265, -0.05), 0.005, trim, 0.3)
			parts.ball(Vector3(0.1, 0.265, -0.05), Vector3.ONE * 0.014, trim, 0.4)
		"ponytail":
			parts.ball(Vector3(0, 0.235, -0.075), Vector3(0.042, 0.042, 0.042), hair)
			parts.ring(Vector3(0, 0.245, -0.085), 0.034, 0.011, trim, 0.3, Vector3(-0.8, 0, 0))
			parts.tube([Vector3(0, 0.26, -0.1), Vector3(0, 0.27, -0.18), Vector3(0, 0.05, -0.25), Vector3(0, -0.34, -0.24)], [Vector2(0.03, 0.03), Vector2(0.056, 0.045), Vector2(0.062, 0.04), Vector2(0.01, 0.008)], hair, 0.0, 0.85, Color("7a2a1c"))
		"loops":
			for side: float in [-1.0, 1.0]:
				parts.ring(Vector3(side * 0.075, 0.262, -0.03), 0.05, 0.016, hair, 0.0, Vector3(PI * 0.5, 0, -side * 0.45))
				parts.ball(Vector3(side * 0.052, 0.225, -0.01), Vector3.ONE * 0.018, trim, 0.4)
				parts.tube([Vector3(side * 0.06, 0.21, -0.06), Vector3(side * 0.09, 0.02, -0.09), Vector3(side * 0.095, -0.3, -0.1)], [Vector2(0.007, 0.007), Vector2(0.012, 0.004), Vector2(0.014, 0.003)], trim, 0.15, 0.9)
			parts.tube([Vector3(0, 0.15, -0.07), Vector3(0, -0.02, -0.11), Vector3(0, -0.3, -0.125), Vector3(0, -0.5, -0.13)], [Vector2(0.085, 0.045), Vector2(0.095, 0.04), Vector2(0.075, 0.028), Vector2(0.02, 0.01)], hair, 0.0, 0.7, shine)
		"topknot":
			parts.ball(Vector3(0, 0.265, -0.03), Vector3(0.038, 0.045, 0.038), hair)
			parts.tube([Vector3(0, 0.235, -0.03), Vector3(0, 0.255, -0.03)], [0.04, 0.04], trim)
			if look.get("build", "") == "robe":
				parts.tube([Vector3(0, 0.07, 0.085), Vector3(0, -0.04, 0.1), Vector3(0, -0.16, 0.09)], [Vector2(0.03, 0.018), Vector2(0.03, 0.015), Vector2(0.004, 0.004)], hair, 0.0, 0.25)
		"hat":
			var brim := CylinderMesh.new()
			brim.bottom_radius = 0.36
			brim.top_radius = 0.02
			brim.height = 0.17
			brim.radial_segments = 20
			parts.add(brim, Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), trim)
			parts.ring(Vector3(0, 0.166, 0), 0.355, 0.009, trim.darkened(0.3))
	if style == "crown" or (realm >= 1 and not male):
		var gold := Color("f0c65a")
		for step in 5:
			var angle: float = (step - 2) * 0.42
			var tall: float = 0.085 - absf(step - 2) * 0.018
			parts.rod(Vector3(sin(angle) * 0.085, 0.225, cos(angle) * 0.06 - 0.01), Vector3(sin(angle) * 0.105, 0.225 + tall, cos(angle) * 0.07 - 0.015), 0.011, gold, 0.5, 0.002)
		parts.ball(Vector3(0, 0.243, 0.062), Vector3.ONE * 0.013, Color(look.glow), 1.6)


## Silk that hangs in the air behind her: it holds itself up.
func _shawl(trim: Color) -> void:
	var parts := PartMesh.new()
	var silk: Color = trim.lerp(Color(look.glow), 0.5)
	for side: float in [-1.0, 1.0]:
		parts.tube([Vector3(0, 0.66, -0.3), Vector3(side * 0.26, 0.56, -0.26), Vector3(side * 0.36, 0.28, -0.1), Vector3(side * 0.33, -0.1, -0.1), Vector3(side * 0.42, -0.55, -0.22)],
			[Vector2(0.03, 0.005), Vector2(0.045, 0.006), Vector2(0.05, 0.006), Vector2(0.05, 0.006), Vector2(0.03, 0.005)], silk, 0.45, 0.55, Color(look.glow), Vector3(0, 0.3, 1))
	shawl = _put("torso", parts, false)
	shawl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _halo() -> void:
	halo = Node3D.new()
	halo.position = Vector3(0, 0.55, -0.24)
	bones.torso.add_child(halo)
	var parts := PartMesh.new()
	var glow := Color(look.glow)
	parts.ring(Vector3.ZERO, 0.38, 0.008, glow, 2.2, Vector3(PI * 0.5, 0, 0))
	parts.ring(Vector3.ZERO, 0.3, 0.004, Color("fff3c9"), 2.2, Vector3(PI * 0.5, 0, 0))
	for step in 12:
		var out := Vector3(sin(TAU * step / 12.0), cos(TAU * step / 12.0), 0)
		parts.rod(out * 0.39, out * (0.5 if step % 3 == 0 else 0.44), 0.012, glow, 2.2, 0.001)
	halo.add_child(_shining(parts))


## Nascent Soul: lotus petals open behind the halo, and three small lights go
## round her, for the soul that has woken.
func _lotus() -> void:
	var glow := Color(look.glow)
	var petals := PartMesh.new()
	for ring in 2:
		for step in 8:
			var turn: float = TAU * (step + 0.5 * ring) / 8.0
			var out := Vector3(sin(turn), cos(turn), 0)
			var side := Vector3(out.y, -out.x, 0)
			var long: float = 0.27 - 0.07 * ring
			petals.tube([out * 0.5, out * (0.5 + long * 0.5) + Vector3(0, 0, -0.02), out * (0.5 + long)],
				[Vector2(0.012, 0.004), Vector2(0.06, 0.006), Vector2(0.002, 0.002)], glow.lerp(Color.WHITE, 0.25 * ring), 1.1, 0.0, null, side)
	halo.add_child(_shining(petals))
	_lights = Node3D.new()
	_lights.position = Vector3(0, 0.95, 0)
	add_child(_lights)
	var lights := PartMesh.new()
	for step in 3:
		for behind in 5:
			var turn: float = TAU * step / 3.0 - behind * 0.16
			lights.ball(Vector3(sin(turn) * 0.72, 0.12 * sin(turn * 2.0 + step), cos(turn) * 0.72), Vector3.ONE * (0.042 - behind * 0.008), glow.lerp(Color.WHITE, 0.5 - behind * 0.1), 2.2)
	_lights.add_child(_shining(lights))


func _shining(parts: PartMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = parts.commit()
	node.material_override = surface.duplicate()
	(node.material_override as ShaderMaterial).next_pass = null
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# --- Holding and moving -------------------------------------------------------

func hold(pose: Dictionary, rate: float = 12.0) -> void:
	if _axe != null:
		_axe.reset()
	_wanted = pose
	_rate = rate
	_lift = 0.0
	_lean = Vector3.ZERO
	_spin = 0.0
	_seat = 0.0
	_in_chair = false
	_busy = false
	_dance = -1.0


## Standing or running at `pace` metres a second.
func hold_walk(pace: float, delta: float, calm: bool = false, carrying: bool = false, light: bool = false) -> void:
	if actor != null:
		actor.speed = pace
		actor.light = light
	_unarmed = calm
	if pace < 0.3:
		hold(Poses.idle("none" if calm else weapon), 9.0)
		return
	var gait: String = Gaits.of(pace, light)
	_stride = fposmod(_stride + pace * delta * TAU / float(Gaits.LENGTH[gait]), TAU)
	var at: float = _stride / TAU
	var swing: float = sin(_stride)
	var pose: Dictionary = (Poses.LIGHT if light else Poses.run(weapon) if gait == "run" and not calm else Poses.idle("none" if calm else weapon)).duplicate()
	if carrying and tool != null:
		pose = Poses.carry(task).duplicate()
	elif gait == "run" and not calm:
		# The free arm swings against the legs; the one with the weapon gives a little.
		pose["arm_l"] = pose.get("arm_l", Vector3.ZERO) - Vector3(swing * 30.0, 0, 0)
		pose["arm_r"] = pose.get("arm_r", Vector3.ZERO) + Vector3(swing * 9.0, 0, 0)
	for side: String in ["r", "l"]:
		var leg: Vector3 = Gaits.leg(gait, side, at)
		pose["leg_" + side] = Vector3(-leg.x, 0, 0)
		pose["shin_" + side] = Vector3(leg.y, 0, 0)
	if not light:
		pose["torso"] = Vector3(clampf(pace * 2.2, 0.0, 16.0), swing * -7.0, 0)
	hold(pose, 34.0)
	_busy = carrying and tool != null
	_lift = Gaits.rise(gait, at) if actor == null else 0.0


## Gives her the tool for a task, kept from then on.
func equip(for_task: String) -> void:
	task = for_task
	tool = Implements.give(self, task)
	if tool != null:
		tool.visible = false


## At her task, `time` seconds in. True in the second half of the motion.
func hold_task(time: float) -> bool:
	var work: Dictionary = Poses.TASK[task]
	var second: bool = fmod(time, float(work.beat)) >= float(work.beat) * float(work.at)
	hold(work.b if second else work.a, work.rate[1 if second else 0])
	_unarmed = true
	_busy = tool != null
	return second


func hold_sit() -> void:
	hold(Poses.SIT, 7.0)
	_seat = 1.0


## On a chair whose seat is half a metre up.
func hold_chair() -> void:
	if _lap == null and actor == null:
		var cloth := PartMesh.new()
		cloth.tube([Vector3(0, 0.03, -0.08), Vector3(0, 0.0, 0.1), Vector3(0, -0.025, 0.36), Vector3(0, -0.09, 0.47), Vector3(0, -0.24, 0.5), Vector3(0, -0.41, 0.51)],
			[Vector2(0.14, 0.1), Vector2(0.175, 0.105), Vector2(0.185, 0.09), Vector2(0.19, 0.085), Vector2(0.2, 0.08), Vector2(0.225, 0.085)], Color(look.robe))
		_lap = _put("hips", cloth)
	hold(Poses.CHAIR, 9.0)
	_unarmed = true
	_lift = -0.38
	_in_chair = true


func hold_kneel() -> void:
	hold(Poses.KNEEL, 7.0)
	_lift = -0.42
	_seat = 0.55


func hold_down() -> void:
	hold({"arm_r": Vector3(-20, 0, -50), "arm_l": Vector3(-30, 0, 60), "leg_l": Vector3(-20, 0, 0), "shin_l": Vector3(35, 0, 0)}, 6.0)
	_lean = Vector3(-86, 0, 0)
	_lift = 0.0 if actor != null else -0.78


## Gathering an attack; `share` 0..1 of the wait.
func hold_windup(pose: String, share: float) -> void:
	if actor != null:
		_unarmed = false
		actor.hit = "ready_" + pose
		actor.hit_phase = share
	hold(Poses.WINDUP[pose], 9.0)
	_lift = -0.05 * share
	if _axe != null:
		_unarmed = false
		_axe.swing(pose, share, 0.0)


## An attack `time` seconds in, landing at `lands`, over at `total`.
func strike(pose: String, time: float, lands: float, total: float, floats: bool = false) -> void:
	if actor != null:
		_unarmed = false
		actor.strike(pose,time,lands,total,floats)
	var ready: Dictionary = Poses.WINDUP[pose]
	var done: Dictionary = Poses.STRIKE[pose]
	if time < lands * 0.55:
		hold(ready, 26.0)
	elif time < maxf(total * 0.72, lands + 0.1):
		hold(done, 38.0)
	else:
		hold(Poses.idle(weapon), 14.0)
	if _axe != null:
		_unarmed = false
		var wind := 1.0 if lands < .2 else minf(time / maxf(lands*.52,.01),1)
		var cut := clampf((time-lands*.52)/maxf(.01,lands*.48),0,1)
		_axe.swing(pose,wind,cut,smoothstep(lands,total,time))
	if pose == "spin":
		_spin = 360.0 * clampf((time - lands * 0.4) / maxf(total * 0.75 - lands * 0.4, 0.1), 0.0, 1.0)
		if total > 0.85:
			_spin *= 2.0
	if pose == "rise":
		_lift = sin(clampf(time / total, 0.0, 1.0) * PI) * 0.45
	if floats:
		_lift = sin(clampf(time / total, 0.0, 1.0) * PI) * 1.1


## A dance of victory, `time` seconds in; `who` is whose steps they are (`dance`
## in disciples.json).
func hold_dance(who: String, time: float) -> void:
	var step: Dictionary = Dances.at(who, time)
	hold(step.pose, 20.0)
	_unarmed = false
	_spin = step.turn
	_lift = step.lift
	_dance = clampf(time / Dances.length(who), 0.0, 1.0)
	_travel = step.get("travel", Vector3.ZERO)


func flash() -> void:
	_flash = 1.0


func tint(colour: Color) -> void:
	surface.set_shader_parameter("tint", colour)
	if hand_surface != null:
		hand_surface.set_shader_parameter("tint", colour)


func _draw_ink(here: Vector3) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var near: bool = camera == null or camera.global_position.distance_squared_to(here) < INK_REACH * INK_REACH
	if near == (surface.next_pass != null):
		return
	surface.next_pass = _ink if near else null
	if hand_surface != null:
		hand_surface.next_pass = _hand_ink if near else null


## Eases every bone towards the pose held and streams the cloth.
func advance(delta: float) -> void:
	_clock += delta
	var ease_by: float = 1.0 - exp(-_rate * delta)
	for bone: String in _turns:
		if bone == "skirt":
			continue
		_turns[bone] = (_turns[bone] as Vector3).lerp(_wanted.get(bone, Vector3.ZERO), ease_by)
		var turn: Vector3 = _turns[bone]
		if bone == "torso":
			turn.x += sin(_clock * 1.7) * 1.2
		bones[bone].rotation_degrees = turn
	if bones.has("apron"):
		var forward := minf(0, minf(bones.leg_r.rotation.x, bones.leg_l.rotation.x))
		bones.apron.rotation.x = lerpf(bones.apron.rotation.x,forward*.84,ease_by)
	if _axe != null and not _unarmed and not _busy and _seat == 0:
		_axe.solve(bones, weapons[0], delta, _clock, _dance)
	if _dance >= 0 and actor != null:
		# A second easing pass here would drag the planted foot around the pivot.
		_body.position = _travel
	else:
		_body.position.x = 0.0
		_body.position.y = lerpf(_body.position.y, _lift - _seat * 0.68 if _seat == 1.0 else _lift, 1.0 - exp(-16.0 * delta))
	_body.rotation_degrees = Vector3(lerpf(_body.rotation_degrees.x, _lean.x, 1.0 - exp(-7.0 * delta)), _spin, 0)
	if actor != null and _dance < 0:
		# Rotate around the hips when falling, keeping the support point on the field.
		var lean := _body.rotation.x
		_body.position.z = -0.9*sin(lean)
		if absf(lean)>0.01:
			_body.position.y = (1.0-cos(lean))*0.13
	var folded: Vector3 = Vector3(1.0 + _seat * 0.75, 1.0 - _seat * 0.72, 1.0 + _seat * 0.75)
	bones.skirt.scale = bones.skirt.scale.lerp(folded, 1.0 - exp(-9.0 * delta))
	bones.skirt.visible = not _in_chair
	if _lap != null:
		_lap.visible = _in_chair
	if halo != null:
		halo.rotation.z += delta * 0.4
	if _lights != null:
		_lights.rotation.y += delta * 0.9
	if _cue != null:
		_cue.rotation.y += delta * 0.6
	for node in weapons:
		node.visible = _seat < 1.0 and not _unarmed
	if tool != null:
		tool.visible = _busy
	if gripping_hand != null and relaxed_hand != null:
		var armed: bool = weapon == "jian" and _seat < 1.0 and not _unarmed
		gripping_hand.visible = armed
		relaxed_hand.visible = not armed
	for pair: Array in hand_pairs:
		var armed: bool = _seat < 1.0 and (not _unarmed or (_busy and tool.get_parent() == bones.hand_r))
		pair[0].visible = not armed
		pair[1].visible = armed
	for side in ["leg_r", "leg_l"]:
		bones[side].visible = _seat < 1.0
	if seated_legs != null:
		seated_legs.visible = _seat == 1.0
	var here: Vector3 = global_position
	if _last != Vector3.INF and delta > 0.0:
		var pull: Vector3 = (_last - here) / delta * 0.055
		_drag = _drag.lerp(pull.limit_length(0.42), 1.0 - exp(-8.0 * delta))
	_last = here
	surface.set_shader_parameter("drag", _drag)
	_ink.set_shader_parameter("drag", _drag)
	_draw_ink(here)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		surface.set_shader_parameter("flash", _flash * 0.7)
	if hand_surface != null:
		hand_surface.set_shader_parameter("flash", _flash * 0.7)
	if actor != null:
		actor.animate(self,delta)
		if _dance >= 0:
			_show_contacts()
		elif not _contacts.is_empty():
			for shadow in _contacts:
				shadow.queue_free()
			_contacts.clear()


## The field's broad shadow misses the bit of shade under a sole. Let it
## follow the roll from heel to toe, fading away as soon as the foot lifts.
func _show_contacts() -> void:
	if _contacts.is_empty():
		var fade := GradientTexture2D.new()
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(.5, .5)
		fade.fill_to = Vector2(.5, 1)
		fade.gradient = Gradient.new()
		fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		for i in 2:
			var shadow := MeshInstance3D.new()
			var shape := PlaneMesh.new()
			shape.size = Vector2(.26, .39)
			shadow.mesh = shape
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_texture = fade
			shadow.material_override = mat
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(shadow)
			_contacts.append(shadow)
	var skel: Skeleton3D = actor.skeleton
	var frame := global_transform.affine_inverse() * skel.global_transform
	for i in 2:
		var bone := skel.find_bone("RightFoot" if i == 0 else "LeftFoot")
		var rest := skel.get_bone_global_rest(bone)
		var skin := frame * skel.get_bone_global_pose(bone) * rest.affine_inverse()
		var heel := skin * Vector3(rest.origin.x, 0, -.03)
		var toe := skin * Vector3(rest.origin.x, 0, .15)
		var roll := smoothstep(0, .105, heel.y - toe.y)
		var point := heel.lerp(toe, .5 + .42 * roll)
		var shadow := _contacts[i]
		shadow.position = Vector3(point.x, .009, point.z)
		shadow.rotation.y = atan2(skin.basis.z.x, skin.basis.z.z)
		shadow.scale.z = 1.0 - .4 * roll
		var mat := shadow.material_override as StandardMaterial3D
		var weight := 1.0 - smoothstep(0, .155, minf(heel.y, toe.y))
		mat.albedo_color = Color(.12, .064, .082, weight * .46)
