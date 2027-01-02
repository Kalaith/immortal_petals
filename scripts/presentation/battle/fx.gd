extends Node3D
## What the eye gets from a blow: sweeps, rings, ice, fire and wind, warnings
## on the ground and pillars of light. Each effect is a node that plays itself
## out and is freed; meshes are built once per shape.
const SLASH: Shader = preload("res://scripts/presentation/shaders/slash.gdshader")
const DECAL: Shader = preload("res://scripts/presentation/shaders/decal.gdshader")
const BURST: Shader = preload("res://scripts/presentation/shaders/burst.gdshader")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

const TONES: Dictionary = {
	"none": Color("fff1d0"), "frost": Color("86d2ff"), "fire": Color("ff7a2a"), "wind": Color("7df0b4"), "thunder": Color("a882ff"),
	"steam": Color("dfeef2"), "ink": Color("2a2138"),
}
const CORES: Dictionary = {
	"none": Color("ffffff"), "frost": Color("f2fbff"), "fire": Color("ffe27a"), "wind": Color("f1ffe6"), "thunder": Color("f8f2ff"),
	"steam": Color("ffffff"), "ink": Color("6a5f8c"),
}
## Never more than this many at once; the oldest give way.
const MOST: int = 46

static var _meshes: Dictionary = {}
var _playing: Array[Dictionary] = []


## Runs `step(share)` on `node` for `life` seconds, then frees it.
func _play(node: Node3D, life: float, step: Callable) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	step.call(0.0)
	_playing.append({"node": node, "life": life, "age": 0.0, "step": step})
	if _playing.size() > MOST:
		_playing[0].node.queue_free()
		_playing.remove_at(0)


func advance(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for one in _playing:
		one.age += delta
		if one.age >= one.life:
			one.node.queue_free()
			continue
		one.step.call(one.age / one.life)
		kept.append(one)
	_playing = kept


static func _paint(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	return made


## A flat fan or ring on the ground plane: from `inner` to `outer`, `angle`
## degrees wide about +Z. UV.x runs round it, UV.y outwards.
static func sector(inner: float, outer: float, angle: float) -> ArrayMesh:
	var key: String = "sector|%.1f|%.1f|%.0f" % [inner, outer, angle]
	if not _meshes.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps: int = maxi(int(angle / 8.0), 6)
		for step in steps + 1:
			var share: float = float(step) / steps
			var turn: float = deg_to_rad(angle) * (share - 0.5)
			for edge in 2:
				tool.set_uv(Vector2(share, edge))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(sin(turn), 0, cos(turn)) * (outer if edge == 1 else inner))
		for step in steps:
			for index: int in [0, 1, 2, 2, 1, 3]:
				tool.add_index(step * 2 + index)
		_meshes[key] = tool.commit()
	return _meshes[key]


## A strip from the origin along +Z.
static func strip(long: float, wide: float) -> ArrayMesh:
	var key: String = "strip|%.1f|%.1f" % [long, wide]
	if not _meshes.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			tool.set_uv(corner)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3((corner.x - 0.5) * wide, 0, corner.y * long))
		for index: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(index)
		_meshes[key] = tool.commit()
	return _meshes[key]


static func _at(pos: Vector2, high: float) -> Vector3:
	return Vector3(pos.x, high, pos.y)


static func _facing(dir: Vector2) -> float:
	return atan2(dir.x, dir.y)


## A weapon's sweep. `pose` tips and turns it to match the body.
func slash(pos: Vector2, dir: Vector2, reach: float, angle: float, pose: String, element: String, life: float = 0.24) -> void:
	var node := MeshInstance3D.new()
	node.mesh = sector(reach * 0.45, reach, angle)
	var paint: ShaderMaterial = _paint(SLASH, {"tone": TONES[element], "strength": 1.3})
	node.material_override = paint
	node.position = _at(pos, 1.15)
	node.rotation.y = _facing(dir)
	match pose:
		"slash_l":
			node.scale.x = -1.0
			node.rotation.z = -0.18
		"slash_r", "spin":
			node.rotation.z = 0.18
		"rise", "overhead":
			node.rotate_object_local(Vector3.BACK, PI * 0.5)
			if pose == "overhead":
				node.scale.x = -1.0
	_play(node, life, func(share: float) -> void: paint.set_shader_parameter("age", share))


## A thrust: a long bright needle.
func thrust(pos: Vector2, dir: Vector2, reach: float, wide: float, element: String) -> void:
	for tilt: float in [0.0, PI * 0.5]:
		var node := MeshInstance3D.new()
		node.mesh = strip(1.0, 1.0)
		var paint: ShaderMaterial = _paint(SLASH, {"tone": TONES[element], "strength": 1.2})
		node.material_override = paint
		node.position = _at(pos + dir * 0.6, 1.15)
		node.rotation.y = _facing(dir)
		node.rotate_object_local(Vector3.BACK, tilt)
		_play(node, 0.2, func(share: float) -> void:
			node.scale = Vector3(wide * 0.3 * (1.0 - share), 1.0, reach * minf(share * 4.0 + 0.3, 1.0))
			paint.set_shader_parameter("age", 0.35 + share * 0.6))


## A ring running out along the ground.
func ring(pos: Vector2, radius: float, tone: Color, life: float = 0.45, high: float = 0.08) -> void:
	var node := MeshInstance3D.new()
	node.mesh = sector(0.01, radius, 360.0)
	var paint: ShaderMaterial = _paint(DECAL, {"tone": tone})
	node.material_override = paint
	node.position = _at(pos, high)
	_play(node, life, func(share: float) -> void:
		paint.set_shader_parameter("wave", 0.15 + 0.85 * sqrt(share))
		paint.set_shader_parameter("alpha", 1.0 - share * share))


## The element itself breaking out over a circle.
func burst(pos: Vector2, radius: float, element: String) -> void:
	var count: int = clampi(int(radius * radius * 0.9), 8, 90)
	var places: Array = []
	var seeds := PackedColorArray()
	for i in count:
		var angle: float = i * 2.39996
		var out: float = radius * sqrt((i + 0.5) / count)
		var at := Vector3(sin(angle) * out, 0, cos(angle) * out)
		var size: float = randf_range(0.7, 1.25) * clampf(radius / 6.0, 0.6, 1.5)
		var turn := Basis(Vector3.UP, angle)
		if element == "frost":
			turn = turn * Basis(Vector3.RIGHT, randf_range(0.1, 0.5))
			places.append(Transform3D(turn.scaled(Vector3.ONE * size), at))
			seeds.append(Color(out / radius, 0, 0, 0))
		elif element == "thunder":
			# Jagged forks standing where it struck, gone almost at once.
			places.append(Transform3D(turn.scaled(Vector3(size, size * randf_range(0.7, 1.5), size)), at))
			seeds.append(Color(out / radius, 0, 0, 0))
		elif element == "fire":
			places.append(Transform3D(turn.scaled(Vector3.ONE * size * 0.95), at))
			seeds.append(Color(randf(), randf_range(1.2, 3.4), randf_range(0.0, 0.9), randf()))
		else:
			places.append(Transform3D(turn.scaled(Vector3.ONE * size), at))
			seeds.append(Color(randf(), randf_range(1.5, 4.2), randf_range(-2.0, 0.5), 1.0))
	var node: MultiMeshInstance3D = Instances.build(_piece(element), places, [], seeds)
	var paint: ShaderMaterial = _paint(BURST, {"tone": TONES[element], "core": CORES[element], "grow": 1.0 if element in ["frost", "thunder"] else 0.0})
	node.material_override = paint
	node.position = _at(pos, 0.02)
	_play(node, {"frost": 0.95, "thunder": 0.34}.get(element, 0.62), func(share: float) -> void: paint.set_shader_parameter("age", share))


static func _piece(element: String) -> Mesh:
	if not _meshes.has(element):
		match element:
			"frost":
				var shard := CylinderMesh.new()
				shard.top_radius = 0.0
				shard.bottom_radius = 0.24
				shard.height = 1.5
				shard.radial_segments = 5
				shard.rings = 1
				var tool := SurfaceTool.new()
				tool.append_from(shard, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.7, 0)))
				_meshes[element] = tool.commit()
			"thunder":
				var tool := SurfaceTool.new()
				var from := Vector3.ZERO
				for bend: Vector3 in [Vector3(0.22, 0.55, 0.05), Vector3(-0.12, 0.95, -0.08), Vector3(0.18, 1.6, 0.1), Vector3(0.0, 2.3, 0.0)]:
					var limb := CylinderMesh.new()
					limb.top_radius = 0.035
					limb.bottom_radius = 0.06
					limb.height = from.distance_to(bend)
					limb.radial_segments = 4
					limb.rings = 1
					tool.append_from(limb, 0, Transform3D(Basis(Quaternion(Vector3.UP, from.direction_to(bend))), (from + bend) * 0.5))
					from = bend
				_meshes[element] = tool.commit()
			"wind":
				var leaf := SphereMesh.new()
				leaf.radius = 0.5
				leaf.height = 0.09
				leaf.radial_segments = 8
				leaf.rings = 4
				var tool := SurfaceTool.new()
				tool.append_from(leaf, 0, Transform3D(Basis.from_scale(Vector3(0.28, 1, 1.5)), Vector3(0.5, 0.3, 0)))
				_meshes[element] = tool.commit()
			_:
				var flame := SphereMesh.new()
				flame.radius = 0.42
				flame.height = 1.0
				flame.radial_segments = 8
				flame.rings = 5
				_meshes[element] = flame
	return _meshes[element]


## Lightning along the ground from body to body, in crooked steps.
func leap(path: PackedVector2Array, tone: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in path.size() - 1:
		var from: Vector3 = _at(path[index], 1.1)
		var to: Vector3 = _at(path[index + 1], 1.1)
		var last: Vector3 = from
		for step in 5:
			var next: Vector3 = from.lerp(to, (step + 1) / 5.0)
			if step < 4:
				next += Vector3(randf_range(-0.45, 0.45), randf_range(-0.4, 0.5), randf_range(-0.45, 0.45))
			var wide: Vector3 = (next - last).cross(Vector3.UP).normalized() * 0.09
			for side: Vector3 in [wide, Vector3.UP * 0.09]:
				for corner: Vector3 in [last - side, last + side, next + side, last - side, next + side, next - side]:
					tool.add_vertex(corner)
			last = next
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Laid over and not added: on sand or snow added light is only white.
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.albedo_color = tone
	node.material_override = paint
	# It flickers twice and is gone.
	_play(node, 0.3, func(share: float) -> void: paint.albedo_color.a = (1.0 - share) * (0.35 if share > 0.3 and share < 0.5 else 1.0))


## Sparks where a blow meets a body.
func spark(pos: Vector2, element: String, big: bool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = sector(0.05, 1.0, 360.0)
	var paint: ShaderMaterial = _paint(DECAL, {"tone": CORES[element] if big else TONES[element]})
	node.material_override = paint
	node.position = _at(pos, 1.1)
	node.rotation = Vector3(randf_range(0.6, 2.2), randf() * TAU, 0)
	var size: float = 1.3 if big else 0.7
	_play(node, 0.16, func(share: float) -> void:
		node.scale = Vector3.ONE * size * (0.4 + share)
		paint.set_shader_parameter("wave", 1.0)
		paint.set_shader_parameter("alpha", 1.0 - share))


## A column of light: a capture, a rescue, a breakthrough.
func pillar(pos: Vector2, tone: Color, radius: float = 1.6, life: float = 1.8) -> void:
	var node := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 26.0
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 24
	node.mesh = tube
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.albedo_color = Color(tone, 0.14)
	node.material_override = paint
	node.position = _at(pos, 13.0)
	_play(node, life, func(share: float) -> void:
		var girth: float = radius * (1.0 - pow(1.0 - minf(share * 5.0, 1.0), 3.0)) * (1.0 - share * 0.55)
		node.scale = Vector3(girth, 1.0, girth)
		paint.albedo_color.a = 0.15 * (1.0 - share * share))


## A warning under an enemy's coming blow. The caller fills and frees it.
func warning(hit: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	match hit.shape:
		"arc":
			node.mesh = sector(0.3, float(hit.range), float(hit.angle))
		"line":
			node.mesh = strip(float(hit.range), float(hit.width))
		"circle":
			node.mesh = sector(0.01, float(hit.radius), 360.0)
		"stroke":
			node.mesh = strip(Vector2(hit.from[0], hit.from[1]).distance_to(Vector2(hit.to[0], hit.to[1])), float(hit.width))
		"wave":
			node.mesh = sector(0.01, 2.4, 360.0)
		"bolt":
			node.mesh = sector(0.8, 9.0, maxf(float(hit.spread) * (int(hit.count) - 1), 12.0))
	node.material_override = _paint(DECAL, {"tone": Color("ff4a2e"), "alpha": 0.75})
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
