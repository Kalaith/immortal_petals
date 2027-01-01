extends Node3D
## The vents of a quarry: a ring of broken rock round a red throat, a mark that
## fills before each burst, and a tongue of fire.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const Vents = preload("res://scripts/rules/battle/vents.gd")

const TONE := Color("ff5a24")
## Seconds the fire stands, and how high.
const STANDS: float = 0.75
const HIGH: float = 5.5

## [{mark, paint, throat, glow, fire, left}], in the order of the simulation's.
var _shown: Array[Dictionary] = []


func build(sim: RefCounted) -> void:
	for vent: Dictionary in sim.vents:
		var root := Node3D.new()
		root.position = Vector3(vent.pos.x, 0, vent.pos.y)
		add_child(root)
		root.add_child(_rim(float(vent.radius)))
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = TONE
		var throat: MeshInstance3D = _flat(Fx.sector(0.01, float(vent.radius) * 0.42, 360.0), glow, 0.05)
		root.add_child(throat)
		var paint: ShaderMaterial = Fx._paint(Fx.DECAL, {"tone": TONE, "fill": 0.0, "alpha": 0.0})
		root.add_child(_flat(Fx.sector(0.01, float(vent.radius), 360.0), paint, 0.075))
		var fire := Node3D.new()
		for layer in 3:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.05
			cone.bottom_radius = float(vent.radius) * (0.62 - layer * 0.17)
			cone.height = HIGH * (1.0 - layer * 0.22)
			cone.radial_segments = 9
			cone.rings = 1
			var flame := StandardMaterial3D.new()
			flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			flame.albedo_color = [Color(1.0, 0.33, 0.1, 0.5), Color(1.0, 0.58, 0.16, 0.7), Color(1.0, 0.9, 0.55, 0.9)][layer]
			var tongue: MeshInstance3D = _flat(cone, flame, cone.height * 0.5)
			fire.add_child(tongue)
		fire.visible = false
		root.add_child(fire)
		_shown.append({"paint": paint, "glow": glow, "fire": fire, "left": 0.0})


func burst(at: Vector2, sim: RefCounted) -> void:
	for index in _shown.size():
		if sim.vents[index].pos == at:
			_shown[index].left = STANDS


func show_state(sim: RefCounted, delta: float) -> void:
	for index in _shown.size():
		var one: Dictionary = _shown[index]
		var mark: float = Vents.marked(sim, sim.vents[index])
		one.paint.set_shader_parameter("fill", mark)
		one.paint.set_shader_parameter("alpha", 0.95 if mark > 0.0 else 0.0)
		one.glow.albedo_color = Color("2b2426") if Vents.cold(sim, sim.vents[index]) else Color("8f2a1a").lerp(Color("ffb04a"), mark)
		one.left = maxf(one.left - delta, 0.0)
		one.fire.visible = one.left > 0.0
		if one.left > 0.0:
			var share: float = 1.0 - one.left / STANDS
			var wide: float = 1.0 - share * share * 0.85
			one.fire.scale = Vector3(wide, minf(share * 7.0 + 0.1, 1.0) * (1.0 - 0.35 * share), wide)
			one.fire.rotation.y += delta * 9.0


static func _flat(mesh: Mesh, paint: Material, high: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = high
	return node


static func _rim(radius: float) -> MeshInstance3D:
	var parts := PartMesh.new()
	for step in 11:
		var turn: float = TAU * step / 11.0
		var at := Vector3(sin(turn), 0, cos(turn)) * radius * 0.5
		parts.block(at + Vector3(0, 0.06, 0), Vector3(0.55 + 0.16 * (step % 3), 0.2 + 0.06 * (step % 2), 0.4), Color("3a3236").lightened(0.07 * (step % 3)), 0.0, Vector3(0.2 * (step % 2), turn, 0.12))
	return Buildings.node(parts, false)
