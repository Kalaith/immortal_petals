extends Node3D
## The rings of Mirror Lake, as they are seen: each a sunken floor under a clear
## sheet of water with pale slabs about it. She and the one she fights have a
## double hanging from their feet: a second figure, copied bone for bone each
## frame, so no light or blow ever comes from it. A reflection stands under the
## water until she is come for, rises for her duel and goes down after it.
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")
const WATER: Shader = preload("res://scripts/presentation/shaders/glass_water.gdshader")

const DEPTH: float = Lie.BOWL - 0.08
const SLABS: int = 44
## Rings in the water kept at once; the shader has as many.
const RINGS: int = 16
## Seconds between two steps that mark the water.
const STEP: float = 0.34
const RISE_SECONDS: float = 0.75
## How long she kneels before she goes down again.
const KNEELS: float = 1.5
## What lies over a double, and what over one who is a reflection herself.
const UNDER := Color(0.3, 0.5, 0.58, 0.42)
const PALE := Color(0.66, 0.88, 0.95, 0.38)

var _courts: Array = []
var _paint: ShaderMaterial
var _rings := PackedVector4Array()
var _next: int = 0
var _now: float = 0.0
## Fighter -> {root, pairs, bones}.
var _doubles: Dictionary = {}
## Reflection -> {up: 0 under the water to 1 on it, kneels}.
var _risen: Dictionary = {}
var _steps: Dictionary = {}


func build(sim: RefCounted) -> void:
	if not sim.land.has("mirror"):
		return
	_courts = sim.camps
	_rings.resize(RINGS)
	_paint = ShaderMaterial.new()
	_paint.shader = WATER
	_paint.render_priority = -1
	for camp: Dictionary in _courts:
		var wide: float = camp.radius
		var at := Vector3(camp.pos.x, 0, camp.pos.y)
		_lay(_disc(wide + 0.1), _paint, at)
		_lay(_bowl(wide), _flat(), at)
		_lay(_slabs(wide), _stone(), at)


## How far below the ground `one` is drawn, in metres.
func depth(one: Fighter) -> float:
	return -DEPTH * (1.0 - smoothstep(0.0, 1.0, _risen[one].up)) if _risen.has(one) else 0.0


func show_state(sim: RefCounted, figure_of: Callable, delta: float) -> void:
	if _courts.is_empty():
		return
	_now += delta
	for one: Fighter in sim.fighters:
		var reflection: bool = one.info.has("water")
		if not reflection and not one.is_hero:
			continue
		var body: Figure = figure_of.call(one)
		if reflection:
			_rise(one, body, delta)
		_mark_steps(one, delta)
		if not _doubles.has(one):
			_doubles[one] = _double(body)
		var double: Dictionary = _doubles[one]
		double.root.visible = body.visible and depth(one) > -0.02 and _on_water(one.pos)
		if double.root.visible:
			_follow(double)
	_paint.set_shader_parameter("rings", _rings)
	_paint.set_shader_parameter("now", _now)


func _rise(one: Fighter, body: Figure, delta: float) -> void:
	var state: Dictionary = _risen.get_or_add(one, {"up": 0.0, "kneels": 0.0})
	var was: float = state.up
	if one.state == "yielded":
		state.kneels += delta
	var wanted: float = 1.0 if one.awake and state.kneels < KNEELS else 0.0
	state.up = move_toward(was, wanted, delta / RISE_SECONDS)
	if (was <= 0.0 or was >= 1.0) and state.up != was:
		for step in 3:
			_ring(one.pos, 1.0, step * 0.16)
	body.visible = state.kneels < KNEELS or state.up > 0.0


func _mark_steps(one: Fighter, delta: float) -> void:
	_steps[one] = _steps.get(one, 0.0) + delta * clampf(one.velocity.length() / 5.0, 0.0, 1.6)
	if _steps[one] > STEP and depth(one) > -0.02 and _on_water(one.pos):
		_steps[one] = 0.0
		_ring(one.pos, 0.55)


func _ring(at: Vector2, strong: float, later: float = 0.0) -> void:
	_rings[_next] = Vector4(at.x, at.y, _now + later, strong)
	_next = (_next + 1) % RINGS


func _on_water(at: Vector2) -> bool:
	return _courts.any(func(camp: Dictionary) -> bool: return at.distance_to(camp.pos) < float(camp.radius))


# --- Doubles ------------------------------------------------------------------

func _double(body: Figure) -> Dictionary:
	var made := Figure.new(body.look, body.weapon, body.realm, body.grade, body.cue, body.edge)
	var root := Node3D.new()
	root.scale = Vector3(1, -1, 1)
	add_child(root)
	root.add_child(made)
	made.tint(UNDER)
	for node: GeometryInstance3D in made.find_children("*", "GeometryInstance3D", true, false):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mine: Array = [body] + body.find_children("*", "Node3D", true, false)
	var its: Array = [made] + made.find_children("*", "Node3D", true, false)
	var pairs: Array = []
	for index in mini(mine.size(), its.size()):
		pairs.append([mine[index], its[index]])
	return {"root": root, "pairs": pairs}


static func _follow(double: Dictionary) -> void:
	for pair: Array in double.pairs:
		pair[1].transform = pair[0].transform
		pair[1].visible = pair[0].visible
		if pair[0] is Skeleton3D:
			for bone in pair[0].get_bone_count():
				pair[1].set_bone_pose(bone, pair[0].get_bone_pose(bone))


# --- The rings ----------------------------------------------------------------

func _lay(mesh: Mesh, paint: Material, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


static func _flat() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


static func _stone() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


static func _spoke(turn: float, far: float, high: float) -> Vector3:
	return Vector3(sin(turn) * far, high, cos(turn) * far)


static func _disc(wide: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for step in 48:
		for corner: Vector3 in [Vector3.ZERO, _spoke(TAU * (step + 1) / 48.0, wide, 0), _spoke(TAU * step / 48.0, wide, 0)]:
			tool.add_vertex(corner)
	return tool.commit()


## The dark under the water: a floor and the slope round it, paler to the top.
## It leans in, or the coarse ground behind it would show through.
static func _bowl(wide: float) -> ArrayMesh:
	var low := Color("24414f")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in 48:
		var from: float = TAU * step / 48.0
		var to: float = TAU * (step + 1) / 48.0
		var wall: Array = [[_spoke(from, wide - 1.9, -DEPTH), low], [_spoke(to, wide - 1.9, -DEPTH), low], [_spoke(to, wide, 0), Color("54798a")], [_spoke(from, wide, 0), Color("54798a")]]
		for corner: Array in [[Vector3(0, -DEPTH, 0), low.darkened(0.25)], wall[1], wall[0], wall[0], wall[1], wall[2], wall[0], wall[2], wall[3]]:
			tool.set_color(corner[1])
			tool.add_vertex(corner[0])
	return tool.commit()


## Pale slabs about the water, hiding where the ground falls away.
static func _slabs(wide: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for row: Array in [[wide - 0.3, wide + 1.2], [wide + 1.2, wide + Lie.RIM + 0.4]]:
		for step in SLABS:
			tool.set_color(Color("b9bfc0").darkened(rng.randf_range(0.0, 0.1)))
			var from: float = TAU * (step + 0.04) / SLABS
			var to: float = TAU * (step + 0.96) / SLABS
			var corners: Array = [_spoke(from, row[0] + 0.05, 0.03), _spoke(to, row[0] + 0.05, 0.03), _spoke(to, row[1] - 0.05, 0.03), _spoke(from, row[1] - 0.05, 0.03)]
			for index: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[index])
		# What shows between them.
		tool.set_color(Color("87929a"))
		for step in 48:
			var corners: Array = [_spoke(TAU * step / 48.0, row[0], 0.015), _spoke(TAU * (step + 1) / 48.0, row[0], 0.015), _spoke(TAU * (step + 1) / 48.0, row[1], 0.015), _spoke(TAU * step / 48.0, row[1], 0.015)]
			for index: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(corners[index])
	return tool.commit()
