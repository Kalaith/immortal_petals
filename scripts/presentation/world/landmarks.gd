extends RefCounted
## What stands beyond the edge of each land, never in the way of the fight: the
## pass's great wall, the vale's pagodas, the ford's cottages and bridges. Each
## is one plain mesh without a shadow.
const Wayside = preload("res://scripts/presentation/world/wayside.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")
const Terrain = preload("res://scripts/presentation/world/terrain.gd")


## Where a land's landmarks stand: (x, z, turn).
static func spots(theme: String, half: Vector2) -> Array[Vector3]:
	match theme:
		"maple":
			return [Vector3(0, -half.y - 17.0, 0)]
		"bamboo":
			return [Vector3(-half.x - 20.0, -half.y * 0.55, 0.3), Vector3(half.x + 26.0, -half.y * 0.1, -0.4), Vector3(half.x * 0.2, -half.y - 34.0, 0)]
		"willow":
			return [Vector3(-half.x - 17.0, -24, 0.9), Vector3(-half.x - 23.0, -36, 0.5), Vector3(half.x + 18.0, -30, -0.8),
				Vector3(half.x + 24.0, -42, -1.2), Vector3(-14, -half.y - 20.0, 0.1), Vector3(13, -half.y - 24.0, -0.2)]
		"night":
			# A town beyond its wall of trees: houses all round, and one great tower.
			var found: Array[Vector3] = [Vector3(half.x * 0.15, -half.y - 30.0, 0.0)]
			for step in 7:
				var along: float = lerpf(-0.9, 0.9, step / 6.0) * half.y
				found.append(Vector3(-half.x - 17.0 - 5.0 * (step % 2), along, PI * 0.5))
				found.append(Vector3(half.x + 17.0 + 5.0 * ((step + 1) % 2), along, -PI * 0.5))
			return found
		"salt":
			return [Vector3(-half.x - 22.0, -half.y * 0.4, 0.4), Vector3(half.x + 20.0, half.y * 0.15, -0.5), Vector3(half.x * 0.4, -half.y - 24.0, 0.1),
				Vector3(-half.x - 30.0, half.y * 0.5, 1.0), Vector3(-half.x * 0.5, -half.y - 32.0, -0.2)]
		"snow":
			return [Vector3(0, -half.y - 26.0, 0), Vector3(-half.x - 18.0, -half.y * 0.2, 0.4), Vector3(half.x + 20.0, half.y * 0.3, -0.5)]
		"lake":
			return [Vector3(0, -half.y - 30.0, 0), Vector3(-half.x - 22.0, half.y * 0.1, 0.3), Vector3(half.x + 24.0, -half.y * 0.4, -0.4)]
		"ember":
			return [Vector3(half.x * 0.2, -half.y - 24.0, 0.5), Vector3(-half.x - 18.0, half.y * 0.2, 0.3), Vector3(half.x + 20.0, -half.y * 0.1, -0.4)]
		"marsh":
			return [Vector3(half.x * 0.18, -half.y - 20.0, 0.3), Vector3(-half.x - 24.0, -half.y * 0.1, 0.5), Vector3(half.x + 22.0, half.y * 0.2, -0.5)]
		"cloud":
			return [Vector3(0, -half.y - 26.0, 0), Vector3(-half.x - 20.0, -half.y * 0.3, 0.3), Vector3(half.x + 22.0, half.y * 0.1, -0.3), Vector3(-half.x - 26.0, half.y * 0.6, 0.5)]
		"moon":
			return [Vector3(0, -half.y - 22.0, 0), Vector3(-half.x - 20.0, half.y * 0.15, 0.4), Vector3(half.x + 20.0, half.y * 0.15, -0.4)]
		"sect":
			return [Vector3(-half.x - 14.0, -half.y - 20.0, 0.4)]
	return []


## Whether a tree at `at` would grow through a landmark.
static func covers(theme: String, at: Vector2, half: Vector2) -> bool:
	for spot in spots(theme, half):
		if theme == "maple":
			if absf(at.y - spot.y) < 9.0:
				return true
		elif at.distance_to(Vector2(spot.x, spot.y)) < 8.5:
			return true
	return false


static func build(root: Node3D, theme: String, half: Vector2, river := Vector2.ZERO, lie: Lie = null) -> void:
	var places: Array[Vector3] = spots(theme, half)
	match theme:
		"maple":
			_stand(root, _great_wall(half.x + 62.0), places[0], half, river, lie)
		"bamboo":
			for index in places.size():
				_stand(root, _pagoda(6 - index, 7.0 - index * 0.5, Color("46586c")), places[index], half, river, lie)
		"willow":
			var cottage: ArrayMesh = _cottage()
			for place in places:
				_stand(root, cottage, place, half, river, lie)
			if river == Vector2.ZERO:
				return
			var bridge: ArrayMesh = _bridge(river.y * 2.0 + 5.0)
			for side: float in [-1.0, 1.0]:
				var x: float = side * (half.x + 9.0)
				_stand(root, bridge, Vector3(x, river.x + sin(x * 0.07) * 3.0, 0), half, river)
		"night":
			_stand(root, _pagoda(5, 8.0, Color("3c5a5c")), places[0], half, river, lie)
			var houses: Array[ArrayMesh] = [_town_house(0), _town_house(1), _town_house(2)]
			for index in range(1, places.size()):
				_stand(root, houses[index % 3], places[index], half, river, lie)
		"salt":
			var heaps: ArrayMesh = _salt_heaps()
			var pump: ArrayMesh = _salt_mill()
			for index in places.size():
				_stand(root, pump if index in [1, 4] else heaps, places[index], half, river, lie)
		"snow":
			for index in places.size():
				_stand(root, _pagoda(7 - index * 2, 7.0 - index, Color("566b7a")), places[index], half, river, lie)
		"lake":
			for index in places.size():
				_stand(root, _pagoda(8 - index, 8.0 - index, Color("4c5f5e")), places[index], half, river, lie)
		"ember":
			var bell := PartMesh.new()
			Wayside.casting(bell, 9.0)
			_stand(root, bell.commit(), places[0], half, river, lie)
			for index in [1, 2]:
				_stand(root, _furnace(), places[index], half, river, lie)
		"marsh":
			# The great bell, where it went down.
			var sunk := PartMesh.new()
			Wayside.bell(sunk, 8.0)
			_stand(root, sunk.commit(), places[0], half, river, lie)
			var node: Node3D = root.get_child(root.get_child_count() - 1)
			node.position.y = 15.0
			node.rotation = Vector3(0.3, places[0].z, 0.42)
			for index in [1, 2]:
				_stand(root, _pagoda(4, 6.0, Color("6d6350")), places[index], half, river, lie)
		"cloud":
			for index in places.size():
				_stand(root, _pagoda(9 - index, 9.0 - index, Color("5d7aa0")), places[index], half, river, lie)
		"moon":
			_stand(root, _pagoda(5, 9.0, Color("46536b")), places[0], half, river, lie)
			for index in [1, 2]:
				_stand(root, _pagoda(3, 6.0, Color("46536b")), places[index], half, river, lie)
		"sect":
			_stand(root, _pagoda(6, 6.5, Color("3f7a78")), places[0], half, river)


static func _stand(root: Node3D, mesh: ArrayMesh, place: Vector3, half: Vector2, river: Vector2, lie: Lie = null) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Buildings.material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at := Vector2(place.x, place.y)
	node.position = Vector3(place.x, Terrain.rise(at, half, river) if lie == null else lie.rise(at), place.y)
	node.rotation.y = place.z
	root.add_child(node)


## The wall that shuts the pass, `reach` metres to either side of its gatehouse.
static func _great_wall(reach: float) -> ArrayMesh:
	var parts := PartMesh.new()
	var brick := Color("a3765f")
	var cap := Color("7c5549")
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 2.0, 0), Vector3(reach * 2.0, 15.0, 5.0), brick)
	parts.block(Vector3(0, 9.8, 2.6), Vector3(reach * 2.0, 0.5, 0.5), cap)
	for step in int(reach / 1.6):
		for side: float in [-1.0, 1.0]:
			parts.block(Vector3(side * (step + 0.5) * 1.6, 10.4, 2.3), Vector3(0.9, 1.0, 0.5), brick)
	for x: float in [-78.0, -44.0, 44.0, 78.0]:
		parts.grain = PartMesh.MASONRY
		parts.block(Vector3(x, 4.0, 0.5), Vector3(9.0, 19.0, 8.0), brick.darkened(0.08))
		_storey(parts, Vector3(x, 13.5, 0.5), 7.0, 5.6, 2.6, Color("b9802f"))
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 4.5, 1.0), Vector3(24.0, 20.0, 9.0), brick.darkened(0.08))
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 3.0, 5.55), Vector3(6.0, 9.0, 0.2), Color("4a2026"))
	for row in 4:
		for column in 6:
			parts.block(Vector3(-2.3 + column * 0.92, 1.0 + row * 1.7, 5.7), Vector3(0.22, 0.22, 0.14), Buildings.GOLD)
	_storey(parts, Vector3(0, 14.5, 1.0), 19.0, 7.0, 3.6, Color("c28a2e"))
	_storey(parts, Vector3(0, 20.2, 1.0), 13.0, 5.0, 2.6, Color("c28a2e"))
	return parts.commit()


## One storey: walls, lit windows to the front and a tiled roof.
static func _storey(parts: PartMesh, at: Vector3, wide: float, deep: float, tall: float, tiles: Color) -> void:
	parts.grain = PartMesh.PLAIN
	parts.block(at + Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep), Buildings.WOOD)
	var count: int = maxi(int(wide / 2.0), 2)
	for column in count:
		var x: float = lerpf(-wide, wide, (column + 0.5) / count) * 0.5
		for side: float in [-1.0, 1.0]:
			parts.block(at + Vector3(x, tall * 0.5, side * (deep * 0.5 + 0.03)), Vector3(wide / count * 0.6, tall * 0.55, 0.06), Color("ffd489"), 0.5)
	parts.grain = PartMesh.TILES
	parts.add(Buildings.roof_mesh(wide + 2.6, deep + 2.6, tall * 0.75, maxf(wide - deep, 0.0) + 0.8, tall * 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0, tall, 0)), tiles)
	parts.grain = PartMesh.PLAIN


static func _pagoda(storeys: int, wide: float, tiles: Color) -> ArrayMesh:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, -1.0, 0), Vector3(wide + 3.0, 4.0, wide + 3.0), Buildings.STONE)
	var high: float = 1.0
	for storey in storeys:
		var across: float = wide * (1.0 - storey * 0.11)
		var tall: float = 3.0 - storey * 0.2
		_storey(parts, Vector3(0, high, 0), across, across, tall, tiles)
		high += tall * 1.45
	parts.rod(Vector3(0, high - 0.4, 0), Vector3(0, high + 3.2, 0), 0.16, Buildings.GOLD, 0.2, 0.03)
	parts.ball(Vector3(0, high + 0.9, 0), Vector3(0.45, 0.35, 0.45), Buildings.GOLD, 0.2)
	return parts.commit()


static func _cottage() -> ArrayMesh:
	var parts := PartMesh.new()
	parts.block(Vector3(0, 0.6, 0), Vector3(7.0, 4.0, 4.6), Buildings.PLASTER.darkened(0.08))
	for x: float in [-3.5, -1.2, 1.2, 3.5]:
		parts.block(Vector3(x, 1.0, 2.33), Vector3(0.2, 3.2, 0.1), Buildings.DARK_WOOD)
	parts.block(Vector3(0, 1.0, 2.35), Vector3(1.4, 2.2, 0.08), Buildings.DARK_WOOD)
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 2.35, 1.4, 2.35), Vector3(1.1, 0.9, 0.08), Color("ffd489"), 0.4)
	parts.add(Buildings.roof_mesh(8.8, 6.6, 2.3, 4.6, 0.15), Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0)), Color("a98a55"))
	return parts.commit()


## A humped stone bridge, lying north to south.
static func _bridge(long: float) -> ArrayMesh:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	for step in 12:
		var share: float = (step + 0.5) / 12.0
		var high: float = sin(share * PI) * 2.2
		var z: float = (share - 0.5) * long
		var thick: float = 0.8 if absf(share - 0.5) < 0.27 else high + 1.0
		parts.block(Vector3(0, high - thick * 0.5 + 0.3, z), Vector3(4.0, thick, long / 12.0 + 0.05), Buildings.STONE)
		for side: float in [-1.0, 1.0]:
			parts.block(Vector3(side * 1.9, high + 0.7, z), Vector3(0.22, 0.8 if step % 3 else 1.2, long / 12.0), Buildings.STONE.lightened(0.1))
	return parts.commit()


## Two storeys over a shop, its windows lit and lamps along the eaves.
static func _town_house(kind: int) -> ArrayMesh:
	var parts := PartMesh.new()
	var wide: float = [9.0, 7.5, 11.0][kind]
	var tiles: Color = [Color("45566a"), Color("4d6460"), Color("5a5266")][kind]
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, -1.0, 0), Vector3(wide + 1.4, 4.0, 8.0), Buildings.STONE)
	_storey(parts, Vector3(0, 1.0, 0), wide, 6.5, 3.2, tiles)
	_storey(parts, Vector3(0, 5.4, 0), wide * 0.78, 5.0, 2.7, tiles)
	for step in 4:
		var x: float = lerpf(-0.5, 0.5, step / 3.0) * (wide + 1.0)
		parts.rod(Vector3(x, 4.0, 4.3), Vector3(x, 3.6, 4.3), 0.03, Buildings.DARK_WOOD)
		parts.ball(Vector3(x, 3.25, 4.3), Vector3(0.34, 0.42, 0.34), Color("ff9a4a") if (step + kind) % 2 else Color("ffcf7a"), 0.85)
	return parts.commit()


## Raked salt waiting for carts, with a shed beside it.
static func _salt_heaps() -> ArrayMesh:
	var parts := PartMesh.new()
	for heap: Array in [[Vector3(-3.5, 0, 0), 2.6], [Vector3(1.2, 0, 1.6), 2.0], [Vector3(-0.6, 0, -3.2), 2.3], [Vector3(4.2, 0, -1.6), 1.6]]:
		parts.rod(heap[0] - Vector3(0, 1.0, 0), heap[0] + Vector3(0, heap[1] * 1.15, 0), heap[1] * 1.35, Color("f6f3ec"), 0.0, 0.12)
	parts.block(Vector3(6.6, 1.4, 2.0), Vector3(3.4, 3.2, 2.8), Buildings.PLASTER.darkened(0.14))
	parts.add(Buildings.roof_mesh(4.8, 4.2, 1.5, 1.6, 0.1), Transform3D(Basis.IDENTITY, Vector3(6.6, 3.0, 2.0)), Color("9c8458"))
	return parts.commit()


## A wind pump with four cloth sails, over its shed.
static func _furnace() -> ArrayMesh:
	var parts := PartMesh.new()
	parts.grain = PartMesh.MASONRY
	parts.rod(Vector3(0, -2.0, 0), Vector3(0, 15.0, 0), 5.2, Color("57474a"), 0.0, 2.6)
	parts.grain = PartMesh.PLAIN
	parts.ring(Vector3(0, 15.0, 0), 2.6, 0.5, Color("3b3236"))
	parts.ball(Vector3(0, 15.1, 0), Vector3(2.3, 0.5, 2.3), Color("ffb04a"), 1.8)
	for turn: float in [0.0, 2.1, 4.2]:
		parts.ball(Vector3(sin(turn) * 4.5, 2.6, cos(turn) * 4.5), Vector3(1.0, 1.5, 1.0), Color("ff6a2a"), 1.5)
	return parts.commit()


static func _salt_mill() -> ArrayMesh:
	var parts := PartMesh.new()
	parts.rod(Vector3(0, -1.0, 0), Vector3(0, 7.0, 0), 1.9, Buildings.PLASTER.darkened(0.1), 0.0, 1.2)
	parts.rod(Vector3(0, 7.0, 0), Vector3(0, 8.6, 0), 1.6, Color("8a6a48"), 0.0, 0.1)
	parts.rod(Vector3(0, 6.6, 0.6), Vector3(0, 6.6, 2.0), 0.2, Buildings.DARK_WOOD)
	for sail in 4:
		var turn: float = sail * PI * 0.5 + 0.35
		var out := Vector3(sin(turn), cos(turn), 0)
		var side := Vector3(out.y, -out.x, 0)
		parts.rod(Vector3(0, 6.6, 1.9), Vector3(0, 6.6, 1.9) + out * 5.2, 0.09, Buildings.DARK_WOOD)
		parts.block(Vector3(0, 6.6, 1.95) + out * 3.3 + side * 0.65, Vector3(1.2, 3.4, 0.05), Color("e9dcc0"), 0.0, Vector3(0, 0, -turn))
	return parts.commit()
