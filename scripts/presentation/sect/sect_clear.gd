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

## Lines out of the six that must be cut before something is in the way: a pole
## or the edge of a leaf is not.
const ENOUGH: int = 3
## Further from the court's middle than this nothing is looked at.
const LAND: float = 46.0

## By key, each a list of {node, left, many, index, place, scale, now, middle,
## round, shapes: [{mesh, back}]}: `scale` is the node's when whole, `back` leads
## from the world into a mesh's own space, and all of it is within `round` of
## `middle`. A tree is one copy, `index` of `many`, at `place`, and has no node.
var _things: Dictionary = {}
## A key left alone for now: the master stands inside it.
var mute: String = ""


## Takes up everything in `node`, already in its place, in place of what `key`
## named before. It sinks as one into the ground, and `left`, if there is one,
## is shown in its place for as long as it has.
func add(key: String, node: Node3D, left: Node3D = null, base := Transform3D.IDENTITY) -> void:
	if left != null:
		left.visible = false
	var shapes: Array[Dictionary] = []
	var all := AABB()
	for mesh: MeshInstance3D in _meshes(node):
		var to_node: Transform3D = Transform3D.IDENTITY
		var step: Node = mesh
		while step != node:
			to_node = (step as Node3D).transform * to_node
			step = step.get_parent()
		var there: Transform3D = base * node.transform * to_node
		var box: AABB = there * mesh.mesh.get_aabb()
		all = box if shapes.is_empty() else all.merge(box)
		shapes.append({"mesh": mesh.mesh.generate_triangle_mesh(), "back": there.affine_inverse()})
	_keep(key, {"node": node, "left": left, "scale": node.scale, "shapes": shapes}, all)


## The same for all that stands in `root`, each thing of it by itself: a plain
## node is only what holds the others together.
func add_each(key: String, root: Node, base := Transform3D.IDENTITY) -> void:
	if root is MultiMeshInstance3D:
		_add_copies(key, root, base * root.transform)
	elif root is MeshInstance3D:
		add(key, root, null, base)
	elif root is Node3D:
		for child in root.get_children():
			add_each(key, child, base * root.transform)


func _add_copies(key: String, many: MultiMeshInstance3D, base: Transform3D) -> void:
	var places: Array = many.get_meta("places", [])
	for index in places.size():
		var there: Transform3D = base * places[index]
		if Vector2(there.origin.x, there.origin.z).length() < LAND:
			_keep(key, {"node": null, "left": null, "many": many.multimesh, "index": index, "place": places[index], "shapes": [{"mesh": many.multimesh.mesh.generate_triangle_mesh(), "back": there.affine_inverse()}]}, there * many.multimesh.mesh.get_aabb())


func _keep(key: String, one: Dictionary, box: AABB) -> void:
	if not _things.has(key):
		_things[key] = []
	if one.shapes.is_empty() or box.end.y < HEIGHTS[0]:
		return
	one.merge({"now": 1.0, "middle": box.get_center(), "round": box.size.length() * 0.5})
	_things[key].append(one)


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
			var whole: bool = one.now >= 1.0
			var hidden: bool = watched and key != mute and hides(one, feet, eye, WIDE if whole else WIDE_SUNK, ENOUGH if whole else 1)
			var target: float = ClearView.GONE if hidden else 1.0
			if one.now == target:
				continue
			one.now = target if absf(one.now - target) < 0.004 else lerpf(one.now, target, rate)
			_show(one)


static func _show(one: Dictionary) -> void:
	if one.node == null:
		one.many.set_instance_transform(one.index, ClearView.sunk_to(one.place, one.now, false))
		return
	one.node.scale = one.scale * Vector3(1.0, one.now, 1.0)
	one.node.visible = one.now > ClearView.GONE
	if one.left != null:
		one.left.visible = one.now < 0.5


## Whether a thing, standing whole, would come between the eye and the master:
## whether it cuts `enough` of the lines.
static func hides(one: Dictionary, feet: Vector3, eye: Vector3, wide: float, enough: int = ENOUGH) -> bool:
	var chest: Vector3 = feet + Vector3.UP * HEIGHTS[0]
	if Geometry3D.get_closest_point_to_segment(one.middle, eye, chest).distance_to(one.middle) > float(one.round) + 1.0:
		return false
	var aside: Vector3 = (feet - eye).cross(Vector3.UP).normalized() * wide
	var cut: int = 0
	for high in HEIGHTS:
		for side: float in [0.0, -1.0, 1.0]:
			if crosses(one, eye, feet + Vector3.UP * high + aside * side):
				cut += 1
				if cut >= enough:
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
