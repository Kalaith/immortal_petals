extends MultiMeshInstance3D
## A banner in the colour of its land over each band that has come to help
## (friends.gd), carried by the first of them still standing.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const MOST: int = 16
const POLE := Color("3a2c26")


func _init() -> void:
	var parts := PartMesh.new()
	# On his back, over his left shoulder, the silk hanging from a crossbar.
	parts.rod(Vector3(0.12, 0.95, -0.2), Vector3(0.12, 3.15, -0.2), 0.025, POLE)
	parts.rod(Vector3(-0.22, 3.05, -0.2), Vector3(0.46, 3.05, -0.2), 0.02, POLE)
	parts.block(Vector3(0.12, 2.5, -0.2), Vector3(0.6, 1.05, 0.025), Color.WHITE)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = parts.commit(false)
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-140, -2, -140), Vector3(280, 20, 280))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	material_override = paint


func show_state(sim: RefCounted, blend: float) -> void:
	var shown: int = 0
	var carried: Dictionary = {}
	for one: Trooper in sim.troops if not sim.friends.is_empty() else []:
		if one.band < 0 or carried.has(one.band) or one.state == Trooper.DEAD or one.state == Trooper.TUMBLE or shown >= MOST:
			continue
		carried[one.band] = true
		var at: Vector2 = one.prev.lerp(one.pos, blend)
		var sway: float = sin(sim.clock * 2.1 + one.slot) * 0.05
		multimesh.set_instance_transform(shown, Transform3D(Basis(Vector3.UP, atan2(one.dir.x, one.dir.y)) * Basis(Vector3.BACK, sway), Vector3(at.x, one.height, at.y)))
		multimesh.set_instance_color(shown, Color(sim.friends[one.band].cloth))
		shown += 1
	multimesh.visible_instance_count = shown
