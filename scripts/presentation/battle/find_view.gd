extends Node3D
## What waits at the ends of blind roads: each thing with a slow glint over it
## until it is taken, and a traveller who stands up when she comes.
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Wayside = preload("res://scripts/presentation/world/wayside.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")

const SHAPES: Dictionary = {"stones": "shrine", "herbs": "wreck", "spring": "spring"}
const TRAVELLER: Dictionary = {"model": "attendant", "build": "robe", "robe": "8c7a5e", "trim": "b9a77f", "under": "d8cdb4", "sash": "5d4a36", "hair": "3a2d25", "hair_style": "topknot", "glow": "ffe9b0", "eyes": "4a3a2c"}

## By find: {glint, body (a Figure, or null)}.
var _shown: Array[Dictionary] = []
var _clock: float = 0.0


func build(sim: RefCounted, clear: ClearView) -> void:
	for find: Dictionary in sim.finds:
		var at := Vector3(find.pos.x, 0, find.pos.y)
		var body: Figure = null
		if find.kind == "traveller":
			body = Figure.new(TRAVELLER, "none")
			body.position = at
			add_child(body)
		else:
			var thing: MeshInstance3D = Buildings.node(Wayside.parts(SHAPES[find.kind]))
			thing.position = at
			add_child(thing)
			clear.add(thing, Vector2(1.1, 0.9), thing.get_aabb().end.y, true)
		_shown.append({"glint": _glint(at), "body": body})


func _glint(at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var star := PrismMesh.new()
	star.size = Vector3(0.34, 0.34, 0.34)
	node.mesh = star
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("ffe08a")
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	add_child(node)
	return node


func show_state(sim: RefCounted, delta: float) -> void:
	_clock += delta
	for index in _shown.size():
		var find: Dictionary = sim.finds[index]
		var shown: Dictionary = _shown[index]
		shown.glint.visible = not find.taken
		shown.glint.position.y = 2.7 + 0.14 * sin(_clock * 2.0 + index)
		shown.glint.rotation = Vector3(PI, _clock * 1.3, 0)
		if shown.body == null:
			continue
		if find.taken:
			var way: Vector2 = find.pos.direction_to(sim.hero.pos)
			shown.body.rotation.y = lerp_angle(shown.body.rotation.y, atan2(way.x, way.y), 1.0 - exp(-5.0 * delta))
			shown.body.hold_walk(0.0, delta, true)
		else:
			shown.body.hold_sit()
		shown.body.advance(delta)
