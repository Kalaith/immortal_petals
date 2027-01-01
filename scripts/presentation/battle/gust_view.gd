extends Node3D
## The wind of Cloud Stair: stone pillars along the bridges, each with a long
## ribbon that lifts the way it is about to blow, the banners of every camp with
## them, and white streaks on the air round her while it does.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")

const STONE := Color("dfe3ea")
const TALL: float = 3.7

var _cloths: Array = []
var _streaks: CPUParticles3D = null
var _pull: float = 0.0


## `cloths` are the camps' own banners (ShaderMaterial).
func build(sim: RefCounted, cloths: Array, ribbon: ShaderMaterial, clear: ClearView) -> void:
	if sim.air.is_empty():
		return
	_cloths = cloths + [ribbon]
	var column: ArrayMesh = _pillar()
	for at: Vector2 in sim.air.pillars:
		var node := MeshInstance3D.new()
		node.mesh = column
		node.material_override = Buildings.material()
		node.position = Vector3(at.x, 0, at.y)
		add_child(node)
		clear.add(node, Vector2(0.8, 0.8), TALL, true)
		var banner: Array[MeshInstance3D] = Buildings.banner(4.6)
		banner[1].material_override = ribbon
		banner[0].position = Vector3(at.x, 0.4, at.y)
		add_child(banner[0])
		clear.add(banner[0], Vector2(1.2, 0.3), 5.0, false)
	_streaks = CPUParticles3D.new()
	var line := BoxMesh.new()
	line.size = Vector3(0.035, 2.6, 0.035)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1, 1, 1, 0.5)
	line.material = paint
	_streaks.mesh = line
	_streaks.amount = 90
	_streaks.lifetime = 0.9
	_streaks.local_coords = false
	_streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_streaks.emission_box_extents = Vector3(17, 1.7, 17)
	_streaks.particle_flag_align_y = true
	_streaks.gravity = Vector3.ZERO
	_streaks.spread = 2.0
	_streaks.emitting = false
	add_child(_streaks)


func show_state(sim: RefCounted, delta: float) -> void:
	if sim.air.is_empty():
		return
	var lifted: float = Gust.lifted(sim)
	var blows: bool = lifted >= 1.0
	var way := Vector3(sim.air.way.x, 0, sim.air.way.y)
	_pull = move_toward(_pull, 1.0 if blows else lifted * 0.7, delta * 2.5)
	for cloth: ShaderMaterial in _cloths:
		cloth.set_shader_parameter("drag", (way * 9.0 + Vector3.UP * 3.6) * _pull)
		cloth.set_shader_parameter("gust", 0.16 + 0.5 * _pull)
	_streaks.emitting = lifted > 0.15
	_streaks.position = Vector3(sim.hero.pos.x, 2.0, sim.hero.pos.y) - way * (9.0 if blows else 3.0)
	_streaks.direction = way if way != Vector3.ZERO else Vector3.RIGHT
	_streaks.initial_velocity_min = 24.0 if blows else 5.0
	_streaks.initial_velocity_max = 32.0 if blows else 8.0
	_streaks.mesh.material.albedo_color.a = 0.6 if blows else 0.3


static func _pillar() -> ArrayMesh:
	var parts := PartMesh.new()
	parts.block(Vector3(0, 0.2, 0), Vector3(1.9, 0.4, 1.9), STONE.darkened(0.16))
	parts.rod(Vector3(0, 0.4, 0), Vector3(0, TALL - 0.4, 0), 0.68, STONE)
	for high: float in [0.55, 1.9, TALL - 0.45]:
		parts.ring(Vector3(0, high, 0), 0.7, 0.09, Color("c9a45a"))
	parts.block(Vector3(0, TALL - 0.2, 0), Vector3(1.7, 0.35, 1.7), STONE.darkened(0.08))
	parts.ball(Vector3(0, TALL + 0.15, 0), Vector3(0.5, 0.32, 0.5), STONE)
	return parts.commit()
