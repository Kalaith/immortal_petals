extends RefCounted
## Keeps the master in sight at the sanctuary, as clear_view.gd does in battle:
## what stands between the master and the camera sinks, and rises again after.
##
## A hall is open beneath and its eaves reach far past its walls, so what hides
## the master is asked of the shapes themselves, by a few lines from the eye.
## Feet are not concerned: what is solid stays solid (sect_view.gd `_clear`).
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")

## On the master, above the ground: what has to be seen, and how far to each side
## of it is looked as well. What has sunk waits for more room before it rises.
const HEIGHTS: Array[float] = [0.9, 1.6]
const WIDE: float = 0.22
const WIDE_SUNK: float = 0.7

## By key, each a list of {node, left, scale, low, now, shapes: [{mesh, back}]}: `scale` is
## the node's when whole, `back` leads from the world into a mesh's own space.
var _things: Dictionary = {}


## Takes up everything in `node`, already in its place, in place of what `key`
## named before. It sinks as one into the ground, and `left`, if there is one,
## is shown in its place for as long as it has.
func add(key: String, node: Node3D, left: Node3D = null) -> void:
	if left != null:
		left.visible = false
	var shapes: Array[Dictionary] = []
	var tall: float = 0.0
	for mesh: MeshInstance3D in _meshes(node):
		var to_node: Transform3D = Transform3D.IDENTITY
		var step: Node = mesh
		while step != node:
			to_node = (step as Node3D).transform * to_node
			step = step.get_parent()
		tall = maxf(tall, (to_node * mesh.mesh.get_aabb()).end.y)
		shapes.append({"mesh": mesh.mesh.generate_triangle_mesh(), "back": (node.transform * to_node).affine_inverse()})
	if not _things.has(key):
		_things[key] = []
	if not shapes.is_empty() and tall > HEIGHTS[0]:
		_things[key].append({"node": node, "left": left, "scale": node.scale, "low": ClearView.GONE, "now": 1.0, "shapes": shapes})


## Forgets what `key` named: it is being taken down.
func forget(key: String) -> void:
	_things.erase(key)


## How much of `key` stands, 0 to 1: the least of its parts.
func standing(key: String) -> float:
	return _things.get(key, []).reduce(func(least: float, one: Dictionary) -> float: return minf(least, one.now), 1.0)


## `feet` is where the master stands. Not `watched`, as in a fixed look at
## something, everything rises.
func update(feet: Vector3, eye: Vector3, watched: bool, delta: float) -> void:
	var rate: float = 1.0 - exp(-ClearView.RATE * delta)
	for key: String in _things:
		for one: Dictionary in _things[key]:
			var target: float = one.low if watched and hides(one, feet, eye, WIDE if one.now >= 1.0 else WIDE_SUNK) else 1.0
			if one.now == target:
				continue
			one.now = target if absf(one.now - target) < 0.004 else lerpf(one.now, target, rate)
			one.node.scale = one.scale * Vector3(1.0, one.now, 1.0)
			one.node.visible = one.now > one.low
			if one.left != null:
				one.left.visible = one.now < 0.5


## Whether a thing, standing whole, would come between the eye and the master.
static func hides(one: Dictionary, feet: Vector3, eye: Vector3, wide: float) -> bool:
	var aside: Vector3 = (feet - eye).cross(Vector3.UP).normalized() * wide
	for high in HEIGHTS:
		for side: float in [0.0, -1.0, 1.0]:
			if crosses(one, eye, feet + Vector3.UP * high + aside * side):
				return true
	return false


static func crosses(one: Dictionary, from: Vector3, to: Vector3) -> bool:
	return one.shapes.any(func(shape: Dictionary) -> bool: return not shape.mesh.intersect_segment(shape.back * from, shape.back * to).is_empty())


static func _meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D and node.mesh != null:
		found.append(node)
	for child in node.get_children():
		found.append_array(_meshes(child))
	return found
