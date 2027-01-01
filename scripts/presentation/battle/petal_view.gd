extends Node3D
## Petals in her element's colour that gather round her as a streak grows, and
## circle her brightly once it has bloomed.
const Bloom = preload("res://scripts/rules/battle/bloom.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const COUNT: int = 18

var _petals: Array[MeshInstance3D] = []
var _paint := StandardMaterial3D.new()
var _clock: float = 0.0
var _out: float = 0.0
## What streams behind her while she runs light-footed.
var _trail := CPUParticles3D.new()


func _init() -> void:
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.disable_fog = true
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 0.12
	leaf.radial_segments = 8
	leaf.rings = 4
	for index in COUNT:
		var petal := MeshInstance3D.new()
		petal.mesh = leaf
		petal.material_override = _paint
		petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(petal)
		_petals.append(petal)
	var small := QuadMesh.new()
	small.size = Vector2(0.12, 0.07)
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tint.albedo_color = Color("ffd0e0")
	small.material = tint
	_trail.mesh = small
	_trail.amount = 46
	_trail.lifetime = 1.1
	_trail.local_coords = false
	_trail.emitting = false
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_trail.emission_box_extents = Vector3(0.35, 0.7, 0.35)
	_trail.position.y = 0.9
	_trail.gravity = Vector3(0, -0.5, 0)
	_trail.direction = Vector3.UP
	_trail.spread = 90.0
	_trail.initial_velocity_min = 0.3
	_trail.initial_velocity_max = 1.1
	_trail.particle_flag_rotate_y = true
	_trail.angle_max = 180.0
	_trail.angular_velocity_max = 240.0
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)


func show_state(sim: RefCounted, blend: float, delta: float) -> void:
	_clock += delta * (2.2 if sim.bloom else 1.3)
	var at: Vector2 = sim.hero.prev.lerp(sim.hero.pos, blend)
	position = Vector3(at.x, 0, at.y)
	_trail.emitting = sim.hero.lightness > 0.3 and sim.outcome.is_empty()
	_out = lerpf(_out, Bloom.share(sim) if sim.outcome.is_empty() else 0.0, 1.0 - exp(-6.0 * delta))
	var tone: Color = Fx.TONES[sim.hero.element]
	_paint.albedo_color = Color(tone.lerp(Color("ffd9e8"), 0.35), 0.95 if sim.bloom else 0.7)
	for index in COUNT:
		var petal: MeshInstance3D = _petals[index]
		petal.visible = _out * COUNT > index + 0.3
		if not petal.visible:
			continue
		var turn: float = _clock + index * 2.39996
		var far: float = 1.0 + 0.28 * sin(index * 1.7 + _clock * 0.6)
		petal.position = Vector3(cos(turn) * far, 0.5 + fmod(index * 0.37, 1.5) + sin(_clock * 1.4 + index) * 0.12, sin(turn) * far)
		petal.rotation = Vector3(_clock * 0.9 + index, -turn, index * 0.7)
		petal.scale = Vector3(0.14, 0.2, 0.24) * (1.35 if sim.bloom else 1.0)
