extends Node3D
## The oil jars and braziers in the camps, each with a warm ring under it that
## says it can be used.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const TONE := Color("ff9a3c")

var _nodes: Array[Node3D] = []
var _rings: Array[ShaderMaterial] = []
var _clock: float = 0.0


func build(sim: RefCounted) -> void:
	for prop: Dictionary in sim.props.slice(_nodes.size()):
		var node: MeshInstance3D = _jar() if prop.kind == "jar" else _brazier()
		node.position = Vector3(prop.pos.x, 0, prop.pos.y)
		add_child(node)
		var ring := MeshInstance3D.new()
		ring.mesh = Fx.sector(0.01, 1.3, 360.0)
		var paint: ShaderMaterial = Fx._paint(Fx.DECAL, {"tone": TONE})
		ring.material_override = paint
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position.y = 0.06
		node.add_child(ring)
		_nodes.append(node)
		_rings.append(paint)


func show_state(sim: RefCounted, delta: float) -> void:
	_clock += delta
	# Some are set down in the middle of a battle.
	if sim.props.size() > _nodes.size():
		build(sim)
	for index in _nodes.size():
		_nodes[index].visible = not sim.props[index].used
		_rings[index].set_shader_parameter("alpha", 0.6 + 0.3 * sin(_clock * 3.0 + index))


## Three fat jars roped together, sealed with red cloth.
static func _jar() -> MeshInstance3D:
	var parts := PartMesh.new()
	for spot: Vector3 in [Vector3(0, 0, 0.42), Vector3(-0.42, 0, -0.24), Vector3(0.42, 0, -0.24)]:
		parts.ball(spot + Vector3(0, 0.55, 0), Vector3(0.42, 0.56, 0.42), Color("5b3322"))
		parts.ring(spot + Vector3(0, 0.62, 0), 0.41, 0.05, Color("d9b26a"))
		parts.ball(spot + Vector3(0, 1.08, 0), Vector3(0.26, 0.16, 0.26), Color("d8392b"), 0.25)
		parts.ring(spot + Vector3(0, 1.0, 0), 0.24, 0.04, Color("f2d48a"))
	return Buildings.node(parts)


static func _brazier() -> MeshInstance3D:
	var parts := PartMesh.new()
	var iron := Color("3a3438")
	for step in 3:
		var out := Vector3(sin(TAU * step / 3.0), 0, cos(TAU * step / 3.0))
		parts.rod(out * 0.62, out * 0.3 + Vector3(0, 1.1, 0), 0.06, iron)
	parts.ball(Vector3(0, 1.15, 0), Vector3(0.58, 0.28, 0.58), iron)
	parts.ring(Vector3(0, 1.25, 0), 0.56, 0.07, Color("b98d4c"))
	parts.ball(Vector3(0, 1.32, 0), Vector3(0.46, 0.2, 0.46), Color("ff7a2a"), 1.6)
	parts.ball(Vector3(0.05, 1.6, 0), Vector3(0.24, 0.42, 0.24), Color("ffc14d"), 2.0)
	parts.ball(Vector3(-0.14, 1.5, 0.08), Vector3(0.16, 0.3, 0.16), Color("ff8a35"), 1.8)
	return Buildings.node(parts)
