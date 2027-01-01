extends Node3D
## The bell's rings as they run out: a low wall of light with its gaps, and a
## bright band on the ground under it, so that it shows through a crowd.
const TONE := Color("c8a0ff")
const TALL: float = 1.5

## [{wave, node}]: a wave is known by being the same dictionary.
var _shown: Array[Dictionary] = []


func show_state(sim: RefCounted) -> void:
	for one in _shown:
		if not sim.waves.any(func(wave: Dictionary) -> bool: return is_same(wave, one.wave)):
			one.node.queue_free()
	_shown = _shown.filter(func(one: Dictionary) -> bool: return not one.node.is_queued_for_deletion())
	for wave: Dictionary in sim.waves:
		var node: MeshInstance3D = null
		for one in _shown:
			if is_same(one.wave, wave):
				node = one.node
		if node == null:
			node = _start(wave)
			_shown.append({"wave": wave, "node": node})
		var wide: float = maxf(float(wave.radius), 0.05)
		node.scale = Vector3(wide, 1.0, wide)
		node.transparency = clampf((wide / float(wave.range) - 0.8) * 4.0, 0.0, 0.9)


func _start(wave: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _ring_mesh(wave)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.disable_fog = true
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(wave.middle.x, 0.06, wave.middle.y)
	add_child(node)
	return node


## A ring one metre out, made larger as it goes.
static func _ring_mesh(wave: Dictionary) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 144
	for step in steps:
		var angles: Array[float] = [TAU * step / steps, TAU * (step + 1) / steps]
		var middle: float = (angles[0] + angles[1]) * 0.5
		if wave.gaps.any(func(gap: float) -> bool: return absf(angle_difference(gap, middle)) <= float(wave.wide)):
			continue
		var ends: Array[Vector3] = []
		for angle in angles:
			ends.append(Vector3(cos(angle), 0, sin(angle)))
		var up := Vector3(0, TALL, 0)
		var clear := Color(TONE, 0.0)
		_quad(tool, [ends[0], ends[1], ends[1] + up, ends[0] + up], [Color(TONE, 0.85), Color(TONE, 0.85), clear, clear])
		_quad(tool, [ends[0] * 0.86, ends[1] * 0.86, ends[1], ends[0]], [clear, clear, Color(Color.WHITE, 0.9), Color(Color.WHITE, 0.9)])
	return tool.commit()


static func _quad(tool: SurfaceTool, corners: Array, colours: Array) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(colours[index])
		tool.add_vertex(corners[index])
