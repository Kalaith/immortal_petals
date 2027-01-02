extends RefCounted
## The lie of a land whose ground is partly shut (rules/battle/ground.gd): flat
## wherever anyone can walk, with a step up at the edge of every road, slopes
## between them and hills beyond. Also the maps the ground is painted by.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")

## Metres of hill worked out past the field, and the squares it is done in.
const MARGIN: float = 26.0
const COARSE: float = 2.0
## The reach of the whole mesh from the middle, as far as the camera sees.
const WIDE: float = 264.0
## How far about a road and a water the painted maps tell of.
const TOLD: float = 5.0
## The floor under the water of a mirror land's courts (mirror_view.gd), and how
## wide the stones about it are, under which the ground falls to it.
const BOWL: float = 2.6
const RIM: float = 2.2

var ground: Ground
var half := Vector2.ZERO
var waters: Array = []
var roads: Array = []
## (x, z, radius) of every sunken court.
var bowls: Array[Vector3] = []
var _far := PackedFloat32Array()
var _corner := Vector2.ZERO
var _across: int = 0
var _down: int = 0


func _init(land: Dictionary, open: Ground) -> void:
	ground = open
	half = Balance.vec(land.half)
	waters = land.get("waters", [])
	roads = land.get("roads", [])
	for court: Dictionary in land.strongholds + [land.commander] if land.has("mirror") else []:
		bowls.append(Vector3(court.pos[0], court.pos[1], float(court.radius)))
	_corner = -half - Vector2.ONE * MARGIN
	_across = ceili((half.x + MARGIN) * 2.0 / COARSE) + 1
	_down = ceili((half.y + MARGIN) * 2.0 / COARSE) + 1
	_far.resize(_across * _down)
	for y in _down:
		for x in _across:
			var deep: float = ground.inside(_corner + Vector2(x, y) * COARSE)
			_far[y * _across + x] = -deep if deep > -Ground.PAD + 0.6 else 999.0
	# Twice across, there and back: each square a step further than its neighbour.
	for y in range(1, _down):
		for x in range(1, _across - 1):
			var at: int = y * _across + x
			_far[at] = minf(_far[at], minf(minf(_far[at - 1], _far[at - _across]) + 2.0, minf(_far[at - _across - 1], _far[at - _across + 1]) + 2.83))
	for y in range(_down - 2, -1, -1):
		for x in range(_across - 2, 0, -1):
			var at: int = y * _across + x
			_far[at] = minf(_far[at], minf(minf(_far[at + 1], _far[at + _across]) + 2.0, minf(_far[at + _across - 1], _far[at + _across + 1]) + 2.83))


## Metres from open ground; below 0 within it.
func out(at: Vector2) -> float:
	var spot: Vector2 = (at - _corner) / COARSE
	var held: Vector2 = spot.clamp(Vector2(1.0, 1.0), Vector2(_across - 2.01, _down - 2.01))
	var x: int = int(held.x)
	var y: int = int(held.y)
	var index: int = y * _across + x
	var found: float = lerpf(lerpf(_far[index], _far[index + 1], held.x - x), lerpf(_far[index + _across], _far[index + _across + 1], held.x - x), held.y - y)
	return found + spot.distance_to(held) * COARSE


## Metres from the nearest water's edge; below 0 in it.
func to_water(at: Vector2) -> float:
	var found: float = 999.0
	for water: Dictionary in waters:
		for index in water.points.size() - 1:
			found = minf(found, Ground.to_line(at, Balance.vec(water.points[index]), Balance.vec(water.points[index + 1])) - float(water.width) * 0.5)
	return found


## Height of the ground. No more than 3 m within 10 m of a road, so that the
## camera behind her always stands clear of it.
func rise(at: Vector2) -> float:
	var off: float = out(at)
	if off <= 0.0:
		for bowl: Vector3 in bowls:
			var inside: float = bowl.z + RIM - at.distance_to(Vector2(bowl.x, bowl.y))
			if inside > 0.0:
				return -BOWL * smoothstep(0.0, RIM * 0.6, inside) - 0.1
		return 0.0
	var swell: float = 0.5 + 0.28 * sin(at.x * 0.047 + 1.3) + 0.22 * sin(at.y * 0.061 + at.x * 0.023)
	if ground.shut == "street":
		# A town is flat as far as its houses go.
		return 0.06 * smoothstep(0.0, 0.4, off) + smoothstep(34.0, 90.0, off) * (4.0 + 15.0 * swell)
	if ground.shut == "lake":
		# A stone kerb, still water, and a shore a long way off.
		return -0.55 * smoothstep(0.0, 1.0, off) + smoothstep(36.0, 100.0, off) * (5.0 + 15.0 * swell)
	if ground.shut == "cloud":
		# Over the edge at once, and then the tops of clouds as far as can be seen.
		return -1.5 * smoothstep(0.0, 0.8, off) + smoothstep(4.0, 30.0, off) * (1.1 * swell - 0.3) + smoothstep(40.0, 130.0, off) * 9.0 * swell
	var step: float = 2.1 if ground.shut == "cliff" else 0.5
	var high: float = step * smoothstep(0.0, 1.9, off) + 0.8 * smoothstep(2.0, 10.0, off) + smoothstep(10.0, 62.0, off) * (4.0 + 15.0 * swell)
	return high if waters.is_empty() else high * smoothstep(0.5, 9.0, to_water(at))


## Fine over the field, coarse beyond it.
func mesh() -> ArrayMesh:
	var columns: PackedFloat32Array = _lines(half.x)
	var rows: PackedFloat32Array = _lines(half.y)
	var wide: int = columns.size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var corners := PackedInt32Array()
	points.resize(wide * rows.size())
	normals.resize(points.size())
	for y in rows.size():
		for x in wide:
			points[y * wide + x] = Vector3(columns[x], rise(Vector2(columns[x], rows[y])), rows[y])
	for y in rows.size():
		for x in wide:
			var west: Vector3 = points[y * wide + maxi(x - 1, 0)]
			var east: Vector3 = points[y * wide + mini(x + 1, wide - 1)]
			var north: Vector3 = points[maxi(y - 1, 0) * wide + x]
			var south: Vector3 = points[mini(y + 1, rows.size() - 1) * wide + x]
			normals[y * wide + x] = (south - north).cross(east - west).normalized()
	for y in rows.size() - 1:
		for x in wide - 1:
			var a: int = y * wide + x
			corners.append_array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


static func _lines(reach: float) -> PackedFloat32Array:
	var fine: float = ceilf((reach + 12.0) / 2.0) * 2.0
	var found := PackedFloat32Array()
	var at: float = -fine
	while at <= fine:
		found.append(at)
		at += 2.0
	var step: float = 4.0
	while at < WIDE:
		found.append(at)
		found.insert(0, -at)
		step = minf(step * 1.5, 24.0)
		at += step
	return found


## Tells the ground's paint where is open, where the carts go and where is wet.
func paint(onto: ShaderMaterial) -> void:
	var size := Vector2(ground.across, ground.down)
	onto.set_shader_parameter("shut", {"cliff": 1.0, "thicket": 2.0, "street": 3.0, "lake": 4.0, "cloud": 5.0}[ground.shut])
	onto.set_shader_parameter("lie_corner", Vector2(ground.corner) - Vector2.ONE * 0.5)
	onto.set_shader_parameter("lie_size", size)
	onto.set_shader_parameter("open_map", _map(ground.depth))
	onto.set_shader_parameter("road_map", _map(strips(roads, false)))
	onto.set_shader_parameter("water_map", _map(strips(waters, true)))


func _map(grid: PackedFloat32Array) -> ImageTexture:
	var image := Image.create_from_data(ground.across, ground.down, false, Image.FORMAT_RF, grid.to_byte_array())
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)


## Metres from the middle of the nearest of some lines, or from its edge.
func strips(lines: Array, edge: bool) -> PackedFloat32Array:
	var grid := PackedFloat32Array()
	grid.resize(ground.across * ground.down)
	grid.fill(TOLD)
	for line: Dictionary in lines:
		var wide: float = float(line.width) * 0.5 if edge else 0.0
		for index in line.points.size() - 1:
			var a: Vector2 = Balance.vec(line.points[index])
			var b: Vector2 = Balance.vec(line.points[index + 1])
			var from := Vector2i((a.min(b) - Vector2.ONE * (wide + TOLD)).floor()) - ground.corner
			var to := Vector2i((a.max(b) + Vector2.ONE * (wide + TOLD)).ceil()) - ground.corner
			for y in range(maxi(from.y, 0), mini(to.y, ground.down - 1) + 1):
				for x in range(maxi(from.x, 0), mini(to.x, ground.across - 1) + 1):
					var far: float = Ground.to_line(Vector2(x + ground.corner.x, y + ground.corner.y), a, b) - wide
					grid[y * ground.across + x] = minf(grid[y * ground.across + x], far)
	return grid
