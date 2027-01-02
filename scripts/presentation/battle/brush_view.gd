extends Node3D
## The character a commander writes (strokes.gd), standing in the air over them
## while the brush moves: each stroke is drawn from its beginning to its end,
## and goes out as the same stroke lands on the ground.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")

const INK := Color("1d1830")
const EDGE := Color("d8fff0")
## Metres in the air for one on the ground, and how high the middle of it hangs.
const SCALE: float = 0.3
const HIGH: float = 4.5

var _shown: Dictionary = {}


func show_state(sim: RefCounted, camera: Camera3D) -> void:
	for one: Fighter in _shown.keys():
		if Strokes.coming(one).is_empty():
			_shown[one].queue_free()
			_shown.erase(one)
	for one: Fighter in sim.fighters:
		var left: int = Strokes.coming(one).size() if one.team == Fighter.THEIRS else 0
		if left == 0:
			continue
		if not _shown.has(one):
			_shown[one] = _write(one.move.hits)
		var sign: Node3D = _shown[one]
		sign.position = Vector3(one.pos.x, HIGH, one.pos.y)
		sign.rotation.y = camera.global_rotation.y
		var drawn: float = one.time / float(one.move.windup) * sign.get_child_count() if one.state == "windup" else 99.0
		for index in sign.get_child_count():
			var share: float = clampf(drawn - index, 0.0, 1.0)
			var stroke: Node3D = sign.get_child(index)
			stroke.visible = share > 0.01 and index >= sign.get_child_count() - left
			stroke.scale = Vector3(1.0, maxf(share, 0.01), 1.0)


func _write(hits: Array) -> Node3D:
	var sign := Node3D.new()
	add_child(sign)
	for hit: Dictionary in hits:
		var from: Vector2 = Balance.vec(hit.from) * SCALE
		var to: Vector2 = Balance.vec(hit.to) * SCALE
		var stroke := Node3D.new()
		stroke.position = Vector3(from.x, -from.y, sign.get_child_count() * 0.02)
		# Its own y runs down the stroke.
		stroke.rotation.z = Vector2(to.x - from.x, from.y - to.y).angle() - PI * 0.5
		sign.add_child(stroke)
		var wide: float = float(hit.width) * SCALE
		stroke.add_child(_ribbon(from.distance_to(to), wide * 1.0, EDGE, -0.01))
		stroke.add_child(_ribbon(from.distance_to(to), wide * 0.72, INK, 0.0))
	return sign


## Pressed down at the start, thin in the middle, and lifted to a point.
static func _ribbon(long: float, wide: float, tone: Color, back: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step in 13:
		var share: float = step / 12.0
		var half: float = wide * 0.5 * (0.62 + 0.38 * cos(share * 5.0)) * (1.0 - pow(share, 6.0)) * smoothstep(-0.12, 0.05, share)
		tool.add_vertex(Vector3(-half, share * long, back))
		tool.add_vertex(Vector3(half, share * long, back))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.albedo_color = tone
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
