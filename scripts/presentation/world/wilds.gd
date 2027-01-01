extends RefCounted
## What grows and lies between the roads of a land whose ground is partly shut:
## broken rock or thick bushes along every edge, trees back from it, and grass
## near where anyone walks. All by patches, so what is out of view costs nothing.
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")

const PATCH: float = 30.0
## Trees stand this far from open ground, where the camera never backs into one.
const TREES_FROM: float = 9.5
## Tufts to a square metre of open ground.
const GRASS: float = 0.2


## Returns the trees and bushes near a road by patches, as Scenery.grow does.
## `others` are the kinds this land has in place of rock, bush, grass or flower.
static func grow(root: Node3D, theme: String, trees: Array, grass: float, lie: Lie, taken: Array[Vector3], others: Dictionary = {}) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme) + 1
	var beds: Dictionary = {}
	var near: Dictionary = {}
	var edge: Vector2 = lie.half + Vector2.ONE * 22.0
	var gap: float = 6.2
	for row in int(edge.y * 2.0 / gap):
		for column in int(edge.x * 2.0 / gap):
			var at: Vector2 = (Vector2(column, row) + Vector2(rng.randf(), rng.randf())) * gap - edge
			var out: float = lie.out(at)
			if lie.ground.shut in ["lake", "cloud"]:
				break
			# A town has a tree here and there, in a yard.
			if lie.ground.shut == "street" and (rng.randf() < 0.55 or not _clear(at, taken, 0.8)):
				continue
			if out < (4.0 if lie.ground.shut == "street" else TREES_FROM) or out > 34.0 or rng.randf() < 0.2 or lie.to_water(at) < 2.0 or Landmarks.covers(theme, at, lie.half) or (theme == "maple" and not _clear(at, taken, 0.5)):
				continue
			_bed(near if out < 15.0 else beds, trees[rng.randi() % trees.size()], at, lie.rise(at) - 0.1, rng.randf_range(0.85, 1.45), rng)
	if lie.ground.shut not in ["street", "cloud"]:
		_edges(beds, theme, lie, taken, rng)
		_grass(beds, grass, lie, taken, rng)
	var planted: Array[Array] = []
	for bed: Array in near:
		planted.append([Plants.plant(bed[0], near[bed]), near[bed]])
		root.add_child(planted[-1][0])
	for bed: Array in beds:
		root.add_child(Plants.plant(others.get(bed[0], bed[0]), beds[bed], bed[0] in ["rock", "bush"]))
	return planted


static func _bed(beds: Dictionary, kind: String, at: Vector2, high: float, size: float, rng: RandomNumberGenerator) -> void:
	beds.get_or_add([kind, Vector2i((at / PATCH).floor())], []).append(Plants.place(Vector3(at.x, high, at.y), size, rng))


## Along every edge, close enough together that it reads as one.
static func _edges(beds: Dictionary, theme: String, lie: Lie, taken: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var cliff: bool = lie.ground.shut == "cliff"
	for y in range(1, lie.ground.down - 1):
		for x in range(1, lie.ground.across - 1):
			var deep: float = lie.ground.depth[y * lie.ground.across + x]
			if deep > -0.5 or deep < (-1.5 if cliff else -3.6) or rng.randf() > (0.42 if cliff else 0.34):
				continue
			var at := Vector2(x + lie.ground.corner.x, y + lie.ground.corner.y) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
			if lie.ground.shut in ["lake", "cloud"]:
				# Lily pads, gathered in some places and none in others.
				var thick: bool = theme == "marsh"
				if deep < -1.3 and sin(at.x * 0.13) + sin(at.y * 0.11 + 1.0) > (-0.9 if thick else 0.5):
					_bed(beds, "lotus", at, -0.5, rng.randf_range(0.8, 1.6) if thick else rng.randf_range(0.7, 1.3), rng)
				elif thick and deep > -1.6:
					_bed(beds, "reed", at, -0.55, rng.randf_range(0.8, 1.3), rng)
				continue
			var wet: float = lie.to_water(at)
			if wet < 0.4 or not _clear(at, taken, 0.5):
				continue
			if cliff and wet > 3.0 and rng.randf() < 0.8:
				_bed(beds, "rock", at, lie.rise(at) - 0.35, rng.randf_range(0.7, 1.55), rng)
			else:
				_bed(beds, "bush", at, lie.rise(at) - 0.1, rng.randf_range(0.7, 1.25), rng)


static func _grass(beds: Dictionary, share: float, lie: Lie, taken: Array[Vector3], rng: RandomNumberGenerator) -> void:
	var least: float = 0.6 if lie.ground.shut in ["lake", "cloud"] else -3.0
	var ruts: PackedFloat32Array = lie.strips(lie.roads, false)
	for y in lie.ground.down:
		for x in lie.ground.across:
			if ruts[y * lie.ground.across + x] < 3.0 or lie.ground.depth[y * lie.ground.across + x] < least or rng.randf() > GRASS * share:
				continue
			var at := Vector2(x + lie.ground.corner.x, y + lie.ground.corner.y) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
			if lie.to_water(at) > 0.6 and _clear(at, taken, -0.5):
				_bed(beds, "flower" if rng.randf() < 0.14 else "grass", at, lie.rise(at), rng.randf_range(0.7, 1.5), rng)


static func _clear(at: Vector2, taken: Array[Vector3], spare: float) -> bool:
	for spot in taken:
		if at.distance_squared_to(Vector2(spot.x, spot.y)) < (spot.z + spare) * (spot.z + spare):
			return false
	return true
