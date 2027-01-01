extends RefCounted
## The lie of the land: flat wherever anyone can walk, rising into foothills
## beyond, with the river's valley left open.

## Metres past the field's edge that stay level; the camera can back out there.
const LEVEL: float = 10.0
const WIDE: float = 520.0
const SQUARES: int = 64


## Height of the ground at (x, z). `river` as in Scenery.ground.
static func rise(at: Vector2, half: Vector2, river := Vector2.ZERO) -> float:
	var out: float = Vector2(maxf(absf(at.x) - half.x, 0.0), maxf(absf(at.y) - half.y, 0.0)).length()
	var swell: float = 0.5 + 0.28 * sin(at.x * 0.047 + 1.3) + 0.22 * sin(at.y * 0.061 + at.x * 0.023)
	var high: float = smoothstep(LEVEL, 80.0, out) * (5.0 + 17.0 * swell)
	if river.y > 0.0:
		var bank: float = absf(at.y - river.x - sin(at.x * 0.07) * 3.0)
		high *= smoothstep(river.y + 3.0, river.y + 30.0, bank)
	return high


static func mesh(half: Vector2, river := Vector2.ZERO) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var square: float = WIDE / SQUARES
	for row in SQUARES + 1:
		for column in SQUARES + 1:
			var at := Vector2(column, row) * square - Vector2.ONE * WIDE * 0.5
			tool.add_vertex(Vector3(at.x, rise(at, half, river), at.y))
	for row in SQUARES:
		for column in SQUARES:
			var a: int = row * (SQUARES + 1) + column
			for index: int in [a, a + 1, a + SQUARES + 1, a + 1, a + SQUARES + 2, a + SQUARES + 1]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
