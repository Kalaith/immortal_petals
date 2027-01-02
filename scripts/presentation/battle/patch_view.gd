extends Node3D
## Burning and frozen ground: a stain with a clear edge, and flames or shards
## that keep breaking out of it.
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const AGAIN: float = 0.8

## [{patch, node, paint, next}]: a patch is known by being the same dictionary.
var _shown: Array[Dictionary] = []


func show_state(sim: RefCounted, fx: Fx, delta: float) -> void:
	for one in _shown:
		if not sim.patches.any(func(patch: Dictionary) -> bool: return is_same(patch, one.patch)):
			one.node.queue_free()
	_shown = _shown.filter(func(one: Dictionary) -> bool: return not one.node.is_queued_for_deletion())
	for patch: Dictionary in sim.patches:
		if not _shown.any(func(one: Dictionary) -> bool: return is_same(one.patch, patch)):
			_shown.append(_start(patch))
	for one in _shown:
		var patch: Dictionary = one.patch
		one.paint.set_shader_parameter("alpha", minf(minf(float(patch.age) * 2.0, float(patch.left)), 1.0) * 0.8)
		one.next -= delta
		if one.next <= 0.0 and float(patch.left) > 0.6:
			one.next = AGAIN
			fx.burst(patch.pos, float(patch.radius) * 0.85, patch.element, true)


func _start(patch: Dictionary) -> Dictionary:
	var node := MeshInstance3D.new()
	node.mesh = Fx.sector(0.01, float(patch.radius), 360.0)
	var paint: ShaderMaterial = Fx._paint(Fx.DECAL, {"tone": Fx.TONES[patch.element], "fill": 1.0, "alpha": 0.0})
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(patch.pos.x, 0.065, patch.pos.y)
	add_child(node)
	return {"patch": patch, "node": node, "paint": paint, "next": 0.0}
