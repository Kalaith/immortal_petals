extends Node3D
## The lamps of a dark land. Every street belongs to the nearest place, and its
## lamps, its windows and whoever stands in it are seen once that place is ours.
## Until then only the place's own few lamps burn. What is dark is only the
## picture: soldiers see and are struck there as anywhere.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Instances = preload("res://addons/hatchery/draw/instances.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")

## Metres to a square of the map of light.
const SQUARE: float = 2.0
const MARGIN: float = 24.0
## Metres between lamps along one side of a street.
const APART: float = 11.0
const POOL: float = 11.0
## The light in a street whose lamps are lit, away from any of them, and at a
## place that is not yet ours.
const FLOOR: float = 0.5
const THEIRS: float = 0.36
## Metres a second at which the light runs out from a place that has fallen.
const SPREAD: float = 26.0
## How near her a soldier is seen in the dark.
const NEAR: float = 15.0

var sim: RefCounted
var _corner := Vector2.ZERO
var _across: int = 0
var _down: int = 0
## By square: whose it is, how lit it is when that place is ours, and now.
var _quarters := PackedInt32Array()
var _full := PackedFloat32Array()
var _shown := PackedFloat32Array()
var _places: Array[int] = []
## {camp, out}: light still on its way.
var _running: Array[Dictionary] = []
var _lit: Dictionary = {}
var _texture: ImageTexture
var _clock: int = 0


func build(battle: RefCounted) -> void:
	sim = battle
	if not dark(sim.land):
		return
	for index in sim.camps.size():
		if sim.camps[index].kind != "band":
			_places.append(index)
	_corner = -sim.half - Vector2.ONE * MARGIN
	_across = ceili((sim.half.x + MARGIN) * 2.0 / SQUARE)
	_down = ceili((sim.half.y + MARGIN) * 2.0 / SQUARE)
	var lamps: Array[Transform3D] = _stand()
	_measure(lamps)
	_texture = ImageTexture.create_from_image(_image())
	RenderingServer.global_shader_parameter_set("lamp_map", _texture)
	RenderingServer.global_shader_parameter_set("lamp_lie", Vector4(_corner.x, _corner.y, _across * SQUARE, _down * SQUARE))
	RenderingServer.global_shader_parameter_set("lamp_her", sim.hero.pos)
	RenderingServer.global_shader_parameter_set("night", 1.0)
	_string_up()


static func dark(land: Dictionary) -> bool:
	return land.get("dark", false)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("night", 0.0)


## Lamp posts on the kerbs of every road, left and right in turn.
func _stand() -> Array[Transform3D]:
	var ground: Ground = Ground.of(sim.land)
	var found: Array[Transform3D] = []
	for road: Dictionary in sim.land.get("roads", []):
		for index in road.points.size() - 1:
			var a: Vector2 = Balance.vec(road.points[index])
			var b: Vector2 = Balance.vec(road.points[index + 1])
			var way: Vector2 = a.direction_to(b)
			var count: int = int(a.distance_to(b) / APART)
			for step in count:
				var side: Vector2 = way.orthogonal() * (1.0 if step % 2 else -1.0)
				var at: Vector2 = a.lerp(b, (step + 0.5) / count) + side * (float(road.width) * 0.5 + 0.1)
				# Only where the road really has an edge.
				if absf(ground.inside(at)) < 0.5:
					found.append(Transform3D(Basis(Vector3.UP, atan2(-side.x, -side.y)), Vector3(at.x, 0, at.y)))
	var many: MultiMeshInstance3D = Instances.build(_post(), found)
	many.material_override = Buildings.material()
	add_child(many)
	return found


static func _post() -> ArrayMesh:
	var parts := PartMesh.new()
	parts.rod(Vector3.ZERO, Vector3(0, 3.5, 0), 0.08, Buildings.DARK_WOOD)
	parts.rod(Vector3(0, 3.3, 0), Vector3(0, 3.5, 0.95), 0.05, Buildings.DARK_WOOD)
	_lantern(parts, Vector3(0, 2.95, 0.85), 1.25, Color("ffb45a"))
	return parts.commit()


static func _lantern(parts: PartMesh, at: Vector3, size: float, glow: Color) -> void:
	parts.ball(at, Vector3(0.27, 0.32, 0.27) * size, glow, 1.1)
	for end: float in [-1.0, 1.0]:
		parts.rod(at + Vector3(0, 0.27 * end * size, 0), at + Vector3(0, 0.35 * end * size, 0), 0.13 * size, Buildings.GOLD)
	parts.rod(at - Vector3(0, 0.35 * size, 0), at - Vector3(0, 0.62 * size, 0), 0.02, Color("c8402e"))


## Lines of lanterns from eave to eave, high over the streets.
func _string_up() -> void:
	var found: Array[Transform3D] = []
	for road: Dictionary in sim.land.get("roads", []):
		for index in road.points.size() - 1:
			var a: Vector2 = Balance.vec(road.points[index])
			var b: Vector2 = Balance.vec(road.points[index + 1])
			var way: Vector2 = a.direction_to(b)
			var count: int = int(a.distance_to(b) / 15.0)
			for step in range(1, count):
				var at: Vector2 = a.lerp(b, step / float(count))
				if _places.any(func(camp: int) -> bool: return sim.camps[camp].pos.distance_to(at) < float(sim.camps[camp].radius) + 2.0):
					continue
				var turn := Basis(Vector3.UP, atan2(way.x, way.y)).scaled_local(Vector3((float(road.width) + 1.6) / 10.0, 1, 1))
				found.append(Transform3D(turn, Vector3(at.x, 0, at.y)))
	var parts := PartMesh.new()
	parts.fine = 0.7
	var last := Vector3(-5.0, 9.9, 0)
	for step in range(1, 9):
		var x: float = lerpf(-5.0, 5.0, step / 8.0)
		var next := Vector3(x, 9.1 + 0.8 * pow(x / 5.0, 2.0), 0)
		parts.rod(last, next, 0.025, Buildings.DARK_WOOD)
		if step < 8:
			_lantern(parts, next - Vector3(0, 0.42, 0), 0.85, [Color("ff7a42"), Color("ffc766"), Color("ffe2a0")][step % 3])
		last = next
	var many: MultiMeshInstance3D = Instances.build(parts.commit(), found)
	many.material_override = Buildings.material()
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)


func _measure(lamps: Array[Transform3D]) -> void:
	_quarters.resize(_across * _down)
	_full.resize(_across * _down)
	_shown.resize(_across * _down)
	for y in _down:
		for x in _across:
			var index: int = y * _across + x
			var at: Vector2 = _corner + (Vector2(x, y) + Vector2.ONE * 0.5) * SQUARE
			_quarters[index] = nearest(at)
			_full[index] = FLOOR
	for lamp in lamps:
		var middle: Vector2 = Vector2(lamp.origin.x, lamp.origin.z) + Vector2(lamp.basis.z.x, lamp.basis.z.z) * 1.5
		_shine(_full, middle, POOL, 1.0)
	for camp in _places:
		_shine(_full, sim.camps[camp].pos, float(sim.camps[camp].radius) + 9.0, 1.6)
		_shine(_shown, sim.camps[camp].pos, float(sim.camps[camp].radius) + 6.0, THEIRS * 1.8)
		for index in _shown.size():
			_shown[index] = minf(_shown[index], THEIRS)
	_shine(_shown, Balance.vec(sim.land.start), 20.0, 1.0)


## Brightens a round of a map, fading to its edge.
func _shine(map: PackedFloat32Array, middle: Vector2, radius: float, most: float) -> void:
	var from := Vector2i(((middle - Vector2.ONE * radius - _corner) / SQUARE).floor()).max(Vector2i.ZERO)
	var to := Vector2i(((middle + Vector2.ONE * radius - _corner) / SQUARE).ceil()).min(Vector2i(_across, _down))
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var far: float = middle.distance_to(_corner + (Vector2(x, y) + Vector2.ONE * 0.5) * SQUARE)
			var index: int = y * _across + x
			map[index] = clampf(maxf(map[index], most * (1.0 - far / radius)), 0.0, 1.0)


func _image() -> Image:
	return Image.create_from_data(_across, _down, false, Image.FORMAT_RF, _shown.to_byte_array())


## The place a spot belongs to: an index into the simulation's camps.
func nearest(at: Vector2) -> int:
	var found: int = -1
	var best: float = INF
	for camp in _places:
		var far: float = sim.camps[camp].pos.distance_squared_to(at)
		if far < best:
			best = far
			found = camp
	return found


## Whether the map may tell of someone there.
func seen(at: Vector2) -> bool:
	if _places.is_empty() or at.distance_squared_to(sim.hero.pos) < NEAR * NEAR:
		return true
	var spot := Vector2i(((at - _corner) / SQUARE).floor()).clamp(Vector2i.ZERO, Vector2i(_across - 1, _down - 1))
	return sim.camps[_quarters[spot.y * _across + spot.x]].taken


func show_state(blend: float, delta: float) -> void:
	if _places.is_empty():
		return
	RenderingServer.global_shader_parameter_set("lamp_her", sim.hero.prev.lerp(sim.hero.pos, blend))
	for camp in _places:
		if sim.camps[camp].taken and not _lit.has(camp):
			_lit[camp] = true
			_running.append({"camp": camp, "out": 0.0})
	if _running.is_empty():
		return
	for run: Dictionary in _running:
		run.out += delta * SPREAD
	_clock += 1
	# The map is worked out afresh on every other frame while light runs.
	if _clock % 2 == 0:
		return
	for run: Dictionary in _running:
		var middle: Vector2 = sim.camps[run.camp].pos
		for index in _quarters.size():
			if _quarters[index] == run.camp and _shown[index] < _full[index]:
				var at: Vector2 = _corner + Vector2(index % _across + 0.5, index / _across + 0.5) * SQUARE
				_shown[index] = maxf(_shown[index], _full[index] * clampf((run.out - middle.distance_to(at)) / 7.0, 0.0, 1.0))
	_running = _running.filter(func(run: Dictionary) -> bool: return run.out < 110.0)
	# A texture already given to every shader is not read again: give a new one.
	_texture = ImageTexture.create_from_image(_image())
	RenderingServer.global_shader_parameter_set("lamp_map", _texture)
