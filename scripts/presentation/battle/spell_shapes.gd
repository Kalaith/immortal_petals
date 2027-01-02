extends RefCounted
## The meshes that attacks are drawn with, each built once: flat fans and strips,
## crystals, petals, lightning, whirling ribbons and a bird.

## Different bolts of lightning to choose from, so no two in a volley match.
const BOLTS: int = 5

static var _meshes: Dictionary = {}


static func _kept(key: String, make: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = make.call()
	return _meshes[key]


## A flat fan or ring on the ground plane: from `inner` to `outer`, `angle`
## degrees wide about +Z. UV.x runs round it, UV.y outwards.
static func sector(inner: float, outer: float, angle: float) -> ArrayMesh:
	return _kept("sector|%.1f|%.1f|%.0f" % [inner, outer, angle], func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps: int = maxi(int(angle / 6.0), 6)
		for step in steps + 1:
			var share: float = float(step) / steps
			var turn: float = deg_to_rad(angle) * (share - 0.5)
			for edge in 2:
				tool.set_uv(Vector2(share, edge))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(sin(turn), 0, cos(turn)) * (outer if edge == 1 else inner))
		for step in steps:
			for index: int in [0, 1, 2, 2, 1, 3]:
				tool.add_index(step * 2 + index)
		return tool.commit())


## A strip from the origin along +Z.
static func strip(long: float, wide: float) -> ArrayMesh:
	return _kept("strip|%.1f|%.1f" % [long, wide], func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			tool.set_uv(corner)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3((corner.x - 0.5) * wide, 0, corner.y * long))
		for index: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(index)
		return tool.commit())


## The head of a thrust: a strip along +Z whose UV.x runs along it and UV.y from
## both sides in, so that the sweep's shader lays its bright edge down the middle.
static func needle() -> ArrayMesh:
	return _kept("needle", func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			for step in 12:
				var from: float = step / 12.0
				var to: float = (step + 1) / 12.0
				for corner: Vector2 in [Vector2(from, 0), Vector2(to, 0), Vector2(from, 1), Vector2(from, 1), Vector2(to, 0), Vector2(to, 1)]:
					tool.set_uv(corner)
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Vector3(side * 0.5 * (1.0 - corner.y), 0, corner.x))
		return tool.commit())


## An upright quad standing on the origin.
static func tongue() -> Mesh:
	return _kept("tongue", func() -> QuadMesh:
		var quad := QuadMesh.new()
		quad.center_offset = Vector3(0, 0.5, 0)
		return quad)


static func mote() -> Mesh:
	return _kept("mote", func() -> QuadMesh: return QuadMesh.new())


## What an element throws up in solid pieces.
static func piece(element: String) -> Mesh:
	return _kept("piece|" + element, {"frost": _crystal, "lotus": _ice_petal}.get(element, _puff))


static func _puff() -> SphereMesh:
	var puff := SphereMesh.new()
	puff.radius = 0.42
	puff.height = 0.8
	puff.radial_segments = 8
	puff.rings = 5
	return puff


static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, middle: Vector3) -> void:
	var out: Vector3 = (b - a).cross(c - a).normalized()
	if out.dot((a + b + c) / 3.0 - middle) < 0.0:
		out = -out
	for corner: Vector3 in [a, b, c]:
		tool.set_normal(out)
		tool.add_vertex(corner)


## A cluster of cut crystals: a tall one and two leaning from its foot.
static func _crystal() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for one: Array in [[Vector3.ZERO, Vector3(0.05, 1.5, 0.0), 0.2], [Vector3(0.16, 0, 0.06), Vector3(0.52, 0.85, 0.16), 0.13], [Vector3(-0.14, 0, -0.08), Vector3(-0.4, 0.66, -0.26), 0.12]]:
		var foot: Vector3 = one[0]
		var tip: Vector3 = one[1]
		var shoulder: Vector3 = foot.lerp(tip, 0.66)
		for side in 5:
			var out: Array[Vector3] = []
			for corner in 2:
				var turn: float = TAU * (side + corner) / 5.0
				out.append(Vector3(cos(turn), 0, sin(turn)) * float(one[2]))
			_triangle(tool, foot + out[0] * 0.75, foot + out[1] * 0.75, shoulder + out[0], foot.lerp(tip, 0.3))
			_triangle(tool, foot + out[1] * 0.75, shoulder + out[1], shoulder + out[0], foot.lerp(tip, 0.3))
			_triangle(tool, shoulder + out[0], shoulder + out[1], tip, shoulder)
	return tool.commit()


## One petal of a lotus of ice, standing and hollow towards -Z.
static func _ice_petal() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for step in 6:
		var high: float = step / 5.0
		var half: float = 0.4 * pow(sin(minf(high * 0.86 + 0.14, 1.0) * PI), 0.75) if step < 5 else 0.0
		var bend: float = 0.3 * high * high
		rows.append([Vector3(-half, high * 1.5, bend), Vector3(0, high * 1.5, bend + half * 0.55), Vector3(half, high * 1.5, bend)])
	for step in 5:
		for side in 2:
			_triangle(tool, rows[step][side], rows[step][side + 1], rows[step + 1][side], Vector3(0, 0.7, -2))
			_triangle(tool, rows[step][side + 1], rows[step + 1][side + 1], rows[step + 1][side], Vector3(0, 0.7, -2))
	return tool.commit()


static func _ribbon(tool: SurfaceTool, points: Array[Vector3], across: Callable) -> void:
	for index in points.size() - 1:
		var shares: Array[float] = [float(index) / (points.size() - 1), float(index + 1) / (points.size() - 1)]
		var wide: Array[Vector3] = [across.call(shares[0], points[index]), across.call(shares[1], points[index + 1])]
		for corner: Array in [[0, -1], [0, 1], [1, -1], [1, -1], [0, 1], [1, 1]]:
			tool.set_uv(Vector2(shares[corner[0]], 0.5 + 0.5 * corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(points[index + int(corner[0])] + wide[corner[0]] * float(corner[1]))


## A bolt out of the sky to the origin, with forks that do not reach the ground.
static func bolt(which: int, thick: float = 1.0) -> ArrayMesh:
	which = posmod(which, BOLTS)
	return _kept("bolt|%d|%.1f" % [which, thick], func() -> ArrayMesh:
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + which
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var points: Array[Vector3] = [Vector3.ZERO]
		while points.back().y < 24.0:
			var last: Vector3 = points.back()
			points.append(Vector3(last.x * 0.75 + rng.randf_range(-0.8, 0.8), last.y + rng.randf_range(0.8, 2.0), last.z * 0.75 + rng.randf_range(-0.8, 0.8)))
		var forks: Array = [points]
		for fork in 4:
			var from: Vector3 = points[2 + fork]
			var way := Vector3(rng.randf_range(-1, 1), -0.35, rng.randf_range(-1, 1)).normalized()
			var limb: Array[Vector3] = [from]
			for step in 4:
				limb.append(limb.back() + way * rng.randf_range(0.4, 0.8) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.2), rng.randf_range(-0.3, 0.3)))
			forks.append(limb)
		for line: Array[Vector3] in forks:
			var half: float = (0.34 if line == points else 0.16) * thick
			for side: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
				_ribbon(tool, line, func(share: float, _at: Vector3) -> Vector3: return side * half * (1.0 - share * (0.45 if line == points else 0.9)))
		return tool.commit())


## Ribbons winding up round a funnel one metre high and one out at its top.
static func whirl() -> ArrayMesh:
	return _kept("whirl", func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for band in 9:
			var points: Array[Vector3] = []
			var low: float = (band % 5) * 0.17
			for step in 19:
				var share: float = step / 18.0
				var turn: float = band * 2.39996 - share * 3.6
				var high: float = low + share * 0.3
				points.append(Vector3(cos(turn), 0, sin(turn)) * (0.34 + 0.66 * pow(high, 0.8)) + Vector3.UP * high)
			_ribbon(tool, points, func(_share: float, _at: Vector3) -> Vector3: return Vector3.UP * (0.035 + 0.012 * (band % 3)))
		return tool.commit())


## A bird flying along +Z, about four metres from wing to wing. UV.x is how far
## out along the wing, UV.y how far back from its leading edge; the shader cuts the
## feathers out of it. The tail is in UV.x below nothing.
static func bird() -> ArrayMesh:
	return _kept("bird", func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			_sheet(tool, 14, func(out: float, back: float) -> Vector3:
				var lead := Vector3(side * 2.1 * out, 0.3 * sin(out * PI), 0.3 + 0.55 * sin(out * PI * 0.72) - out * out * 0.5)
				return lead + Vector3(side * 0.35 * out * back, -0.12 * back, -back * (0.75 + 0.75 * sin(out * PI * 0.85 + 0.35))), func(out: float) -> float: return out)
			# Half of the body, from the beak to the root of the tail.
			for corner: Array in [[Vector3(0, 0.14, 1.3), 0.0], [Vector3(side * 0.2, 0.05, 0.5), 0.1], [Vector3(0, 0.2, -0.8), 0.35]]:
				tool.set_uv(Vector2(0, corner[1]))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corner[0])
		for plume: float in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			var long: float = 2.9 - absf(plume) * 0.45
			_sheet(tool, 2, func(out: float, back: float) -> Vector3:
				var wide: float = 0.1 + 0.16 * sin(back * PI * 0.8)
				return Vector3((out - 0.5) * 2.0 * wide + plume * (0.08 + 0.3 * back * back), 0.05 - 0.2 * back, -0.3 - long * back), func(_out: float) -> float: return -0.05)
		return tool.commit())


## A surface from `place(across, back)`, both 0 to 1, with `named(across)` its UV.x.
static func _sheet(tool: SurfaceTool, across: int, place: Callable, named: Callable) -> void:
	for column in across:
		for line in 5:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
				var out: float = float(column + corner.x) / across
				var back: float = (line + corner.y) / 5.0
				tool.set_uv(Vector2(named.call(out), back))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(place.call(out, back))


## A thrown fan in flight along +Z, a metre from side to side: its cutting edge
## and the three currents behind it. Its see-through is in the vertex colours.
static func thrown() -> ArrayMesh:
	return _kept("thrown", func() -> ArrayMesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for step in 16:
			var ends: Array = []
			for corner in 2:
				var share: float = (step + corner) / 16.0
				var turn: float = deg_to_rad(150.0) * (share - 0.5)
				var thick: float = 0.5 * pow(sin(clampf(share, 0.02, 0.98) * PI), 0.8)
				var out := Vector3(sin(turn), 0, cos(turn))
				ends.append([out * (1.0 - thick), out * (1.0 - thick * 0.25), out])
			for band in 2:
				var tones: Array = [Color(0.8, 0.8, 0.8, 0.0), Color(1, 1, 1, 0.85), Color(1.6, 1.6, 1.6, 1.0)]
				for corner: Array in [[0, 0], [1, 0], [0, 1], [0, 1], [1, 0], [1, 1]]:
					tool.set_color(tones[band + corner[1]])
					tool.set_normal(Vector3.UP)
					tool.add_vertex(ends[corner[0]][band + corner[1]])
		for side: float in [-0.72, 0.0, 0.72]:
			var root := Vector3(side, 0, 0.55 if side == 0.0 else 0.35)
			for corner: Array in [[root + Vector3(-0.07, 0, 0), 0.7], [root + Vector3(0.07, 0, 0), 0.7], [root + Vector3(-side * 0.3, 0, -2.3), 0.0]]:
				tool.set_color(Color(1.2, 1.2, 1.2, corner[1]))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corner[0])
		return tool.commit())
