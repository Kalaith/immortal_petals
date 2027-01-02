extends Node3D
## Where a sister struck from the register kneels (struck.gd): a ring to step
## into, whose inside drains as the ink dries, and a light to find it by.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const TONE := Color("9fd8c0")
const AGAIN: float = 1.1

var _ring: MeshInstance3D
var _next: float = 0.0


func show_state(sim: RefCounted, fx: Fx, delta: float) -> void:
	var one: Fighter = sim.commander
	var on: bool = one != null and one.struck != null
	if _ring != null:
		_ring.visible = on
	if not on:
		_next = 0.0
		return
	var plan: Dictionary = one.info.second.strikes
	if _ring == null:
		_ring = MeshInstance3D.new()
		_ring.mesh = Fx.sector(0.01, float(plan.near), 360.0)
		_ring.material_override = Fx._paint(Fx.DECAL, {"tone": TONE, "alpha": 0.9})
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	var at: Vector2 = one.struck.pos
	_ring.position = Vector3(at.x, 0.08, at.y)
	_ring.material_override.set_shader_parameter("fill", clampf(one.struck_left / float(plan.seconds), 0.0, 1.0))
	_next -= delta
	if _next <= 0.0:
		_next = AGAIN
		fx.pillar(at, TONE, 0.9, AGAIN * 1.3)
