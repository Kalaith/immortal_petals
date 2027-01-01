extends RefCounted
## What stands between the roads of Moonlit Tombs: leaning stones close to the
## edge, a few of them with a lamp still lit, and behind them burial mounds and
## the banner poles of every sect that paid.
const Lie = preload("res://scripts/presentation/world/lie.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Drowned = preload("res://scripts/presentation/world/drowned.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")

const STONES: Dictionary = {"from": 1.4, "to": 7.5, "apart": 2.9, "share": 0.8}
const MOUNDS: Dictionary = {"from": 6.5, "to": 26.0, "apart": 9.0, "share": 0.5}
const BANNERS: Dictionary = {"from": 3.0, "to": 20.0, "apart": 10.0, "share": 0.45}
const STONE := Color("98a2b0")
## The sects that paid, by their colours.
const CLOTHS: Array[Color] = [Color("7f4a58"), Color("46688c"), Color("5f7a5c")]


static func build(root: Node3D, lie: Lie, clear: ClearView) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tombs")
	var stones: Array[Vector2] = Drowned._spots(lie, rng, STONES)
	for kind in 4:
		_plant(root, _stone(kind), _every(stones, kind, 4), rng, lie, clear, 0.13, Vector2(0.6, 0.3))
	_plant(root, _mound(), Drowned._spots(lie, rng, MOUNDS), rng, lie, clear, 0.03, Vector2(2.2, 2.2))
	var poles: Array[Vector2] = Drowned._spots(lie, rng, BANNERS)
	for kind in CLOTHS.size():
		_plant(root, _banner(CLOTHS[kind]), _every(poles, kind, CLOTHS.size()), rng, lie, clear, 0.1, Vector2(0.6, 0.3))


static func _every(spots: Array[Vector2], kind: int, of: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for index in spots.size():
		if index % of == kind:
			found.append(spots[index])
	return found


static func _plant(root: Node3D, parts: PartMesh, spots: Array[Vector2], rng: RandomNumberGenerator, lie: Lie, clear: ClearView, lean: float, half: Vector2) -> void:
	var mesh: ArrayMesh = parts.commit()
	var beds: Dictionary = {}
	for at in spots:
		# They face south, as graves do, more or less.
		var turn := Basis.from_euler(Vector3(rng.randf_range(-lean, lean), rng.randf_range(-0.35, 0.35), rng.randf_range(-lean, lean))).scaled(Vector3.ONE * rng.randf_range(0.85, 1.3))
		beds.get_or_add(Vector2i((at / Drowned.PATCH).floor()), []).append(Transform3D(turn, Vector3(at.x, lie.rise(at) - 0.12, at.y)))
	for bed: Vector2i in beds:
		var planted: MultiMeshInstance3D = Instances.build(mesh, beds[bed])
		planted.material_override = Buildings.material()
		planted.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(planted)
		clear.add_copies(planted.multimesh, beds[bed], half, mesh.get_aabb().end.y, false)


static func _stone(kind: int) -> PartMesh:
	var parts := PartMesh.new()
	var tall: float = [1.9, 1.4, 2.5, 1.7][kind]
	var tone: Color = STONE.darkened(0.06 * kind)
	parts.block(Vector3(0, 0.14, 0), Vector3(1.3, 0.28, 0.8), tone.darkened(0.2))
	parts.block(Vector3(0, tall * 0.5 + 0.2, 0), Vector3(0.85, tall, 0.24), tone)
	if kind % 2 == 0:
		# A little roof, and the name that was on it.
		parts.block(Vector3(0, tall + 0.28, 0), Vector3(1.15, 0.16, 0.5), tone.darkened(0.28))
		parts.block(Vector3(0, tall + 0.42, 0), Vector3(0.7, 0.14, 0.32), tone.darkened(0.28))
	else:
		parts.ball(Vector3(0, tall + 0.18, 0), Vector3(0.42, 0.26, 0.12), tone)
	parts.block(Vector3(0, tall * 0.55 + 0.2, 0.125), Vector3(0.34, tall * 0.62, 0.02), tone.darkened(0.2))
	if kind == 3:
		parts.rod(Vector3(0.75, 0, 0.3), Vector3(0.75, 0.5, 0.3), 0.07, tone.darkened(0.25))
		parts.block(Vector3(0.75, 0.66, 0.3), Vector3(0.28, 0.3, 0.28), Color("cfe4ff"), 1.5)
		parts.block(Vector3(0.75, 0.88, 0.3), Vector3(0.44, 0.1, 0.44), tone.darkened(0.3))
	return parts


static func _mound() -> PartMesh:
	var parts := PartMesh.new()
	parts.ball(Vector3(0, 0, 0), Vector3(2.5, 1.7, 2.5), Color("5f6f72"))
	parts.ring(Vector3(0, 0.15, 0), 2.45, 0.2, STONE.darkened(0.15))
	parts.block(Vector3(0, 0.95, 2.35), Vector3(1.5, 1.7, 0.35), STONE.darkened(0.08))
	parts.block(Vector3(0, 0.75, 2.55), Vector3(0.8, 1.15, 0.06), Color("262c38"))
	parts.block(Vector3(0, 1.9, 2.35), Vector3(2.0, 0.22, 0.7), STONE.darkened(0.3))
	return parts


static func _banner(cloth: Color) -> PartMesh:
	var parts := PartMesh.new()
	parts.rod(Vector3(0, 0, 0), Vector3(0, 5.2, 0), 0.07, Color("4b4650"))
	parts.rod(Vector3(-0.1, 4.95, 0), Vector3(1.25, 4.95, 0), 0.05, Color("4b4650"))
	# Worn through lower down, where the wind has had it longest.
	parts.block(Vector3(0.62, 3.9, 0), Vector3(1.05, 2.0, 0.04), cloth)
	parts.block(Vector3(0.36, 2.65, 0), Vector3(0.5, 0.6, 0.04), cloth.darkened(0.12), 0.0, Vector3(0, 0, 0.06))
	parts.block(Vector3(0.62, 4.1, 0.03), Vector3(0.5, 0.5, 0.02), cloth.lightened(0.4))
	return parts
