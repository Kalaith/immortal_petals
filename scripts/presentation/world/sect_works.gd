extends RefCounted
## What the master can add to the grounds for its looks alone (balance.json
## `works`). Each returns one node to stand at the middle of its plot; `blocks`
## says what nobody walks through there, as circles (x, z, radius).
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")

## Rocks in the zen garden: (x, z, size).
const ROCKS: Array[Vector3] = [Vector3(-3.6, -1.3, 1.1), Vector3(-2.7, -2.2, 0.6), Vector3(0.4, 1.4, 0.8), Vector3(1.2, 1.9, 0.45), Vector3(3.9, -0.6, 0.9)]
const ISLAND := Vector3(1.4, -1.9, 1.5)
const GARDEN := Vector2(11.6, 8.0)
const POND := Vector2(5.3, 3.7)
## The pond's islet and its pavilion, and the way its bridge runs: from there
## towards the old plum in the middle of the court.
const ISLET := Vector2(1.5, -0.7)
const ISLET_HIGH: float = 0.35
const BRIDGE_WAY := Vector2(-0.737, 0.676)
## The bridge's foot and its far end, in metres from the islet's middle.
const BRIDGE_FOOT: float = 6.9
const BRIDGE_END: float = 1.6
## How far from the middle one may stand, on the bridge and under the roof.
const BRIDGE_HALF: float = 0.5
const ISLET_ROOM: float = 1.4
## The chairs stand this far either side of the table.
const SEAT_OUT: float = 0.85
## Poles of the lantern strings about the court, and the pairs on the avenue.
const COURT := Vector2(0, 1)
const COURT_FAR: float = 11.6
const AVENUE: Array[float] = [20.6, 14.6]
const AVENUE_HALF: float = 4.3


static func blocks(id: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	match id:
		"garden":
			for rock in ROCKS:
				found.append(Vector3(rock.x, rock.y, rock.z * 0.95))
			found.append(ISLAND)
			found.append(Vector3(-4.6, 2.7, 0.5))
		"pond":
			found.append_array([Vector3(-2.2, 0, 3.5), Vector3(0, 0, 3.9), Vector3(2.2, 0, 3.5)])
			# The bridge's railings where they stand ashore.
			var ashore: Vector2 = ISLET + BRIDGE_WAY * (BRIDGE_FOOT - 1.0)
			found.append(Vector3(ashore.x, ashore.y, 0.35))
		"pagoda":
			found.append(Vector3(0, 0, 4.2))
		"lanterns":
			for pole in _poles():
				found.append(Vector3(pole.x, pole.y, 0.25))
	return found


# --- The zen garden -----------------------------------------------------------

static func garden() -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bed := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = GARDEN
	bed.mesh = flat
	bed.position.y = 0.07
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/presentation/shaders/gravel.gdshader")
	var rings := PackedVector3Array()
	for rock in ROCKS + [ISLAND]:
		rings.append(Vector3(rock.x, rock.y, rock.z * (1.0 if rock != ISLAND else 1.1)))
	paint.set_shader_parameter("rock_count", rings.size())
	rings.resize(8)
	paint.set_shader_parameter("rocks", rings)
	bed.material_override = paint
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed)
	var stones: Array = []
	for rock in ROCKS:
		stones.append(Plants.place(Vector3(rock.x, 0.05, rock.y), rock.z * 0.85, rng))
	stones.append(Plants.place(Vector3(ISLAND.x + 1.0, 0.05, ISLAND.y + 0.5), 0.5, rng))
	root.add_child(Plants.plant("rock", stones))
	root.add_child(Plants.plant("pine", [Transform3D(Basis(Vector3.UP, 0.8).scaled(Vector3(0.72, 0.6, 0.72)), Vector3(ISLAND.x, 0.25, ISLAND.y))]))
	root.add_child(Plants.plant("bamboo", [Plants.place(Vector3(-5.2, 0, -3.3), 0.62, rng), Plants.place(Vector3(-5.3, 0, -1.2), 0.5, rng), Plants.place(Vector3(5.2, 0, -3.4), 0.55, rng)]))
	var parts := PartMesh.new()
	var moss := Color("7c9f58")
	parts.ball(Vector3(ISLAND.x, 0.05, ISLAND.y), Vector3(1.55, 0.34, 1.35), moss)
	parts.ball(Vector3(ROCKS[0].x + 0.5, 0.04, ROCKS[0].y + 0.3), Vector3(1.3, 0.16, 1.0), moss.darkened(0.06))
	parts.ball(Vector3(ROCKS[4].x, 0.04, ROCKS[4].y), Vector3(1.05, 0.14, 0.95), moss.lightened(0.05))
	# A kerb of dressed stone, open at the near corner for the stepping stones.
	var half: Vector2 = GARDEN * 0.5
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(0, 0.08, side * half.y), Vector3(GARDEN.x + 0.5, 0.2, 0.3), Halls.PALE_STONE)
		parts.block(Vector3(side * half.x, 0.08, 0), Vector3(0.3, 0.2, GARDEN.y), Halls.PALE_STONE)
	for step in 5:
		parts.rod(Vector3(5.1 - step * 0.95, 0.04, 2.9 - sin(step * 1.1) * 0.35), Vector3(5.1 - step * 0.95, 0.13, 2.9 - sin(step * 1.1) * 0.35), 0.4, Buildings.STONE)
	# Bamboo fence behind, tied at two heights.
	for side: int in 2:
		var long: float = GARDEN.x if side == 0 else GARDEN.y * 0.62
		for step in int(long / 0.26):
			var along: float = -long * 0.5 + step * 0.26
			var foot := Vector3(along, 0, -half.y - 0.35) if side == 0 else Vector3(-half.x - 0.35, 0, along - GARDEN.y * 0.19)
			parts.rod(foot, foot + Vector3(0, 1.35 + 0.06 * (step % 3), 0), 0.055, Color("b3a862").lerp(Color("8fa35a"), float(step % 4) / 4.0))
		for high: float in [0.45, 1.05]:
			if side == 0:
				parts.rod(Vector3(-long * 0.5, high, -half.y - 0.27), Vector3(long * 0.5, high, -half.y - 0.27), 0.05, Color("8a7a46"))
			else:
				parts.rod(Vector3(-half.x - 0.27, high, -long * 0.5 - GARDEN.y * 0.19), Vector3(-half.x - 0.27, high, long * 0.5 - GARDEN.y * 0.19), 0.05, Color("8a7a46"))
	# A basin fed by a bamboo spout, and a low bench to sit and look.
	var basin := Vector3(-4.6, 0, 2.7)
	parts.rod(basin, basin + Vector3(0, 0.5, 0), 0.5, Buildings.STONE, 0.0, 0.42)
	parts.ball(basin + Vector3(0, 0.5, 0), Vector3(0.33, 0.04, 0.33), Color("7fc0cc"), 0.2)
	parts.rod(basin + Vector3(-0.6, 0, 0), basin + Vector3(-0.6, 0.95, 0), 0.07, Color("8fa35a"))
	parts.rod(basin + Vector3(-0.72, 0.9, 0), basin + Vector3(-0.05, 0.72, 0), 0.055, Color("a4b866"))
	parts.block(Vector3(-0.6, 0.45, 4.7), Vector3(2.6, 0.12, 0.6), Color("a5734c"))
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(-0.6 + side, 0.2, 4.7), Vector3(0.2, 0.4, 0.5), Halls.DARK)
	root.add_child(Buildings.node(parts))
	var lamp: MeshInstance3D = Buildings.lantern(1.3)
	lamp.position = Vector3(4.9, 0, 1.2)
	root.add_child(lamp)
	return root


# --- The lotus pond -----------------------------------------------------------

## Carp are children named "Carp", swum by `swim`.
static func pond() -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 40
	water.mesh = disc
	water.scale = Vector3(POND.x, 1, POND.y)
	water.position.y = 0.1
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/presentation/shaders/pond.gdshader")
	water.material_override = paint
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	var rocks: Array = []
	for step in 30:
		var angle: float = TAU * step / 30.0
		var size: float = rng.randf_range(0.3, 0.58)
		# A gap where the bridge comes ashore.
		if absf(angle - 5.737) < 0.24:
			continue
		rocks.append(Plants.place(Vector3(sin(angle) * (POND.x + 0.15), 0, cos(angle) * (POND.y + 0.15)), size, rng))
	root.add_child(Plants.plant("rock", rocks))
	var parts := PartMesh.new()
	var leaf := Color("5f9a63")
	for step in 26:
		var angle: float = rng.randf() * TAU
		var far: float = rng.randf_range(0.45, 0.88)
		var at := Vector3(sin(angle) * POND.x * far, 0.13, cos(angle) * POND.y * far)
		var spot := Vector2(at.x, at.z)
		if spot.distance_to(ISLET) < 2.6 or spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, ISLET, ISLET + BRIDGE_WAY * BRIDGE_FOOT)) < 1.2:
			continue
		parts.ball(at, Vector3(0.42, 0.025, 0.4) * rng.randf_range(0.7, 1.25), leaf.lerp(Color("88b86a"), rng.randf()))
		if step % 2 == 0:
			_lotus(parts, at + Vector3(0.12, 0.06, 0.05), rng.randf_range(0.8, 1.3))
	var islet := Vector3(ISLET.x, 0, ISLET.y)
	parts.rod(islet, islet + Vector3(0, ISLET_HIGH, 0), 2.2, Buildings.STONE, 0.0, 2.0)
	_bridge(parts)
	root.add_child(Buildings.node(parts))
	_pavilion(root)
	for index in 5:
		var fish := PartMesh.new()
		var tint: Color = [Color("f0803c"), Color("fff1e0"), Color("e8503a"), Color("f5b04a"), Color("fff1e0")][index]
		fish.ball(Vector3.ZERO, Vector3(0.1, 0.05, 0.3), tint, 0.15)
		fish.ball(Vector3(0, 0, 0.1), Vector3(0.07, 0.055, 0.1), Color("e8503a"), 0.15)
		fish.ball(Vector3(0, 0, -0.34), Vector3(0.12, 0.015, 0.1), tint.darkened(0.1), 0.15)
		var carp: MeshInstance3D = Buildings.node(fish, false)
		carp.name = "Carp%d" % index
		root.add_child(carp)
	return root


## Takes the carp round their pond.
static func swim(root: Node3D, clock: float) -> void:
	for index in 5:
		var carp: Node3D = root.get_node_or_null("Carp%d" % index)
		if carp == null:
			return
		var way: float = -1.0 if index % 2 else 1.0
		var angle: float = way * clock * (0.16 + index * 0.02) + index * 1.9
		var share: float = 0.88 + 0.03 * sin(clock * 0.4 + index * 2.0)
		carp.position = Vector3(sin(angle) * POND.x * share, 0.125, cos(angle) * POND.y * share)
		var ahead := Vector2(cos(angle) * POND.x, -sin(angle) * POND.y) * way
		carp.rotation.y = atan2(ahead.x, ahead.y) + 0.16 * sin(clock * 5.0 + index)


static func _lotus(parts: PartMesh, at: Vector3, size: float) -> void:
	parts.fine = 0.5
	for ring in 2:
		for step in 6:
			var turn: float = TAU * (step + ring * 0.5) / 6.0
			var out := Vector3(sin(turn), 0, cos(turn))
			parts.ball(at + (out * (0.15 - ring * 0.06) + Vector3(0, 0.07 + ring * 0.06, 0)) * size, Vector3(0.055, 0.035, 0.13) * size, Color("f19ab8") if ring == 0 else Color("fbdde8"), 0.12, Vector3(-0.6 - ring * 0.4, turn, 0))
	parts.ball(at + Vector3(0, 0.1, 0) * size, Vector3(0.05, 0.05, 0.05) * size, Color("f2c25c"), 0.2)
	parts.fine = 1.0


## Six posts and a red roof over a tea table and two chairs. Its own +Z faces
## the bridge. What is overhead is a child named "Roof", so that it can be
## lifted away from a camera looking down.
static func _pavilion(root: Node3D) -> void:
	var base := Node3D.new()
	base.name = "Pavilion"
	base.position = Vector3(ISLET.x, ISLET_HIGH, ISLET.y)
	base.rotation.y = atan2(BRIDGE_WAY.x, BRIDGE_WAY.y)
	root.add_child(base)
	var parts := PartMesh.new()
	var above := PartMesh.new()
	for step in 6:
		var post: Vector3 = Halls._corner(step, 6, 1.75)
		var next: Vector3 = Halls._corner(step + 1, 6, 1.75)
		parts.rod(post, post + Vector3(0, 2.6, 0), 0.1, Halls.WOOD)
		Halls._beam(above, post + Vector3(0, 2.5, 0), next + Vector3(0, 2.5, 0), 0.2, Halls.TEAL)
		if step != 0:
			for high: float in [0.3, 0.62]:
				Halls._beam(parts, post + Vector3(0, high, 0), next + Vector3(0, high, 0), 0.08, Halls.WOOD)
	Halls.spire(above, Vector3(0, 2.62, 0), 2.6, 1.7, 6, Color("b0524a"))
	above.ball(Vector3(0, 4.42, 0), Vector3(0.17, 0.26, 0.17), Halls.GOLD, 0.2)
	Halls.hanging_lamp(above, Vector3(0, 2.5, 0), Halls.GLOW, 0.8)
	# The table, laid for tea.
	parts.rod(Vector3.ZERO, Vector3(0, 0.06, 0), 0.24, Halls.DARK)
	parts.rod(Vector3.ZERO, Vector3(0, 0.66, 0), 0.07, Halls.DARK)
	parts.rod(Vector3(0, 0.66, 0), Vector3(0, 0.72, 0), 0.4, Color("a5734c"))
	parts.fine = 0.7
	var glaze := Color("5f9fb0")
	parts.ball(Vector3(0.02, 0.8, -0.14), Vector3(0.1, 0.08, 0.1), glaze)
	parts.ball(Vector3(0.02, 0.89, -0.14), Vector3(0.025, 0.02, 0.025), Halls.GOLD)
	parts.rod(Vector3(0.1, 0.79, -0.14), Vector3(0.19, 0.86, -0.14), 0.018, glaze)
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * 0.24, 0.72, 0.08), Vector3(side * 0.24, 0.78, 0.08), 0.03, Halls.PALE_STONE, 0.0, 0.045)
		_chair(parts, Vector3(side * SEAT_OUT, 0, 0), -side)
	base.add_child(Buildings.node(parts))
	var roof: MeshInstance3D = Buildings.node(above)
	roof.name = "Roof"
	base.add_child(roof)


## A round-backed chair facing along X, `way` being 1 or -1.
static func _chair(parts: PartMesh, at: Vector3, way: float) -> void:
	parts.block(at + Vector3(0, 0.43, 0), Vector3(0.46, 0.06, 0.5), Color("96653f"))
	parts.block(at + Vector3(way * 0.01, 0.475, 0), Vector3(0.4, 0.04, 0.44), Color("b5485a"))
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.22, 0.22]:
			parts.rod(at + Vector3(x, 0, z), at + Vector3(x, 0.43 if x * way > 0.0 else 0.95, z), 0.022, Halls.DARK)
	var back: float = -way * 0.24
	parts.block(at + Vector3(back, 0.7, 0), Vector3(0.03, 0.46, 0.14), Color("96653f"))
	# One bent rail makes the back and both arms.
	var rail: Array[Vector3] = [Vector3(way * 0.2, 0.68, -0.27), Vector3(-way * 0.08, 0.72, -0.28), Vector3(back, 0.92, -0.17), Vector3(back * 1.1, 0.96, 0), Vector3(back, 0.92, 0.17), Vector3(-way * 0.08, 0.72, 0.28), Vector3(way * 0.2, 0.68, 0.27)]
	for step in rail.size() - 1:
		parts.rod(at + rail[step], at + rail[step + 1], 0.025, Halls.DARK)


## The planks' height, `share` of the way from the foot to the islet.
static func _arch(share: float) -> float:
	return lerpf(0.0, 0.3, share) + 0.06 + sin(share * PI) * 0.85


## A humped red footbridge.
static func _bridge(parts: PartMesh) -> void:
	var red := Color("b8402f")
	var side := Vector3(-BRIDGE_WAY.y, 0, BRIDGE_WAY.x) * 0.7
	var steps: int = 12
	var turn: float = atan2(-BRIDGE_WAY.x, -BRIDGE_WAY.y)
	var last := Vector3.INF
	for step in steps + 1:
		var share: float = float(step) / steps
		var flat: Vector2 = ISLET + BRIDGE_WAY * lerpf(BRIDGE_FOOT, BRIDGE_END, share)
		var at := Vector3(flat.x, _arch(share), flat.y)
		if last != Vector3.INF:
			var lean: float = -atan2(at.y - last.y, Vector2(at.x - last.x, at.z - last.z).length())
			parts.block((at + last) * 0.5, Vector3(1.4, 0.1, at.distance_to(last) + 0.04), Color("a5734c") if step % 2 else Color("96653f"), 0.0, Vector3(lean, turn, 0))
			for edge: float in [-1.0, 1.0]:
				parts.rod(last + side * edge + Vector3(0, 0.62, 0), at + side * edge + Vector3(0, 0.62, 0), 0.06, red)
				parts.rod(last + side * edge + Vector3(0, 0.3, 0), at + side * edge + Vector3(0, 0.3, 0), 0.035, red)
		if step % 3 == 0:
			for edge: float in [-1.0, 1.0]:
				parts.rod(at + side * edge, at + side * edge + Vector3(0, 0.76, 0), 0.075, red)
				parts.ball(at + side * edge + Vector3(0, 0.82, 0), Vector3(0.09, 0.11, 0.09), Halls.GOLD)
		last = at


# --- Walking over the pond (all in its own space) ------------------------------

## A spot on the bridge: (metres on from its foot, metres to the side).
static func _along(at: Vector2) -> Vector2:
	var from: Vector2 = at - ISLET
	return Vector2(BRIDGE_FOOT - from.dot(BRIDGE_WAY), from.dot(BRIDGE_WAY.orthogonal()))


static func on_deck(at: Vector2) -> bool:
	var spot: Vector2 = _along(at)
	return at.distance_to(ISLET) <= ISLET_ROOM + 0.02 or (spot.x >= 0.0 and spot.x <= BRIDGE_FOOT and absf(spot.y) <= BRIDGE_HALF + 0.02)


## Where a step from `from` to `to` ends while on the bridge or the islet, kept
## inside the railings; Vector2.INF when it is a step on the ground. The only
## way on or off is the bridge's foot.
static func tread(from: Vector2, to: Vector2) -> Vector2:
	var spot: Vector2 = _along(to)
	if spot.x < 0.0:
		return Vector2.INF
	if not on_deck(from) and (spot.x > 0.5 or absf(spot.y) > BRIDGE_HALF + 0.2):
		return Vector2.INF
	var inside: Vector2 = ISLET + (to - ISLET).limit_length(ISLET_ROOM)
	var bridge: Vector2 = ISLET + BRIDGE_WAY * (BRIDGE_FOOT - minf(spot.x, BRIDGE_FOOT - 1.0)) + BRIDGE_WAY.orthogonal() * clampf(spot.y, -BRIDGE_HALF, BRIDGE_HALF)
	var found: Vector2 = inside if inside.distance_to(to) <= bridge.distance_to(to) else bridge
	for thing: Vector3 in [Vector3(ISLET.x, ISLET.y, 0.62), _circle(seat(0), 0.5), _circle(seat(1), 0.5)]:
		var middle := Vector2(thing.x, thing.y)
		if found.distance_to(middle) < thing.z:
			found = middle + middle.direction_to(found) * thing.z
	return found


static func _circle(at: Vector2, far: float) -> Vector3:
	return Vector3(at.x, at.y, far)


## The floor underfoot at a spot on the deck.
static func deck_height(at: Vector2) -> float:
	var share: float = _along(at).x / (BRIDGE_FOOT - BRIDGE_END)
	return _arch(share) + 0.05 if share < 1.0 else ISLET_HIGH


## The open ground before the bridge.
static func ashore() -> Vector2:
	return ISLET + BRIDGE_WAY * (BRIDGE_FOOT + 0.6)


static func seat(index: int) -> Vector2:
	return ISLET + BRIDGE_WAY.orthogonal() * SEAT_OUT * (1.0 if index == 0 else -1.0)


## Where one stands on getting up: between the chairs and the bridge.
static func rise_spot() -> Vector2:
	return ISLET + BRIDGE_WAY * 1.0


# --- Lantern strings ----------------------------------------------------------

static func _poles() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for z in AVENUE:
		found.append_array([Vector2(-AVENUE_HALF, z), Vector2(AVENUE_HALF, z)])
	for step in 8:
		found.append(COURT + Vector2.from_angle(TAU * (step + 0.5) / 8.0) * COURT_FAR)
	return found


## Stands at the sect's own origin.
static func lanterns() -> Node3D:
	var parts := PartMesh.new()
	parts.fine = 0.6
	# High enough that the camera behind the master passes under the lamps.
	var high: float = 7.8
	for pole in _poles():
		var foot := Vector3(pole.x, 0, pole.y)
		parts.block(foot + Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.5), Halls.PALE_STONE)
		parts.rod(foot, foot + Vector3(0, high + 0.15, 0), 0.09, Halls.WOOD)
		parts.ball(foot + Vector3(0, high + 0.25, 0), Vector3(0.13, 0.17, 0.13), Halls.GOLD)
	for z in AVENUE:
		_string(parts, Vector3(-AVENUE_HALF, high, z), Vector3(AVENUE_HALF, high, z), 4)
	for side: float in [-1.0, 1.0]:
		_string(parts, Vector3(side * AVENUE_HALF, high, AVENUE[0]), Vector3(side * AVENUE_HALF, high, AVENUE[1]), 4)
	for step in 8:
		var a: Vector2 = COURT + Vector2.from_angle(TAU * (step + 0.5) / 8.0) * COURT_FAR
		var b: Vector2 = COURT + Vector2.from_angle(TAU * (step + 1.5) / 8.0) * COURT_FAR
		_string(parts, Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), 5)
	return Buildings.node(parts)


static func _string(parts: PartMesh, from: Vector3, to: Vector3, count: int) -> void:
	var last: Vector3 = from
	var pieces: int = count * 2
	for step in range(1, pieces + 1):
		var share: float = float(step) / pieces
		var next: Vector3 = from.lerp(to, share) - Vector3(0, sin(share * PI) * 0.65, 0)
		parts.rod(last, next, 0.018, Halls.DARK)
		if step % 2 == 1:
			Halls.hanging_lamp(parts, next - Vector3(0, 0.19, 0), [Halls.GLOW, Color("ff8f6a"), Color("ffc46a")][(step / 2) % 3], 0.95)
		last = next


# --- Smaller things -----------------------------------------------------------

## Clipped shrubs and blossom beds down both sides of the paved avenue.
static func avenue() -> Node3D:
	var parts := PartMesh.new()
	parts.fine = 0.6
	for step in 5:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * 3.35, 0, 22.0 - step * 2.5)
			parts.block(at + Vector3(0, 0.12, 0), Vector3(1.15, 0.24, 1.9), Halls.PALE_STONE)
			parts.block(at + Vector3(0, 0.22, 0), Vector3(0.95, 0.1, 1.7), Color("6b5240"))
			for bush in 3:
				var spot: Vector3 = at + Vector3(0.0, 0.42, (bush - 1) * 0.55)
				parts.ball(spot, Vector3(0.42, 0.34, 0.36), Color("6da45c").lerp(Color("88b86a"), (bush % 2) * 0.6))
				for bloom in 5:
					var out: Vector3 = Basis(Vector3.UP, bloom * 1.3 + bush) * Vector3(0, 0.22 + 0.06 * (bloom % 2), 0.25)
					parts.ball(spot + out, Vector3(0.09, 0.07, 0.09), [Color("f7b9cf"), Color("fff1e0"), Color("ee93b5")][(bloom + step) % 3], 0.12)
	return Buildings.node(parts)


## The stand by the gate that holds the plans: a little roof over a drawing.
static func plan_stand() -> Node3D:
	var parts := PartMesh.new()
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 1.25, 0.12, 0), Vector3(0.4, 0.24, 0.6), Halls.PALE_STONE)
		parts.rod(Vector3(side * 1.25, 0, 0), Vector3(side * 1.25, 2.35, 0), 0.09, Halls.WOOD)
	parts.block(Vector3(0, 1.35, 0), Vector3(2.4, 1.35, 0.1), Halls.DARK)
	parts.block(Vector3(0, 1.35, 0.07), Vector3(2.15, 1.12, 0.04), Color("efe0bd"), 0.15)
	# The plan itself: walls, a court, paths, a pond.
	var ink := Color("5a6f78")
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(0, 1.35 + side * 0.44, 0.1), Vector3(1.8, 0.03, 0.02), ink)
		parts.block(Vector3(side * 0.9, 1.35, 0.1), Vector3(0.03, 0.9, 0.02), ink)
		parts.block(Vector3(side * 0.6, 1.45, 0.1), Vector3(0.24, 0.18, 0.02), Color("b0524a"))
	parts.ring(Vector3(0, 1.32, 0.1), 0.2, 0.02, ink, 0.0, Vector3(PI * 0.5, 0, 0))
	parts.ball(Vector3(0, 1.32, 0.1), Vector3(0.09, 0.09, 0.02), Color("ee93b5"))
	parts.ball(Vector3(0.6, 1.1, 0.1), Vector3(0.18, 0.1, 0.02), Color("6fb3c4"))
	parts.block(Vector3(0, 1.66, 0.1), Vector3(0.5, 0.14, 0.02), ink)
	Buildings.roof(parts, Vector3(0, 2.35, 0), 3.3, 1.5, 0.7, Color("3f6f86"))
	return Buildings.node(parts)


## The wooden post in the yard that everyone learns to strike: arms at three
## heights, a leg, and a red cloth about its worn middle.
static func striking_post() -> Node3D:
	var parts := PartMesh.new()
	parts.rod(Vector3.ZERO, Vector3(0, 0.22, 0), 0.5, Halls.PALE_STONE, 0.0, 0.44)
	parts.rod(Vector3(0, 0.2, 0), Vector3(0, 2.1, 0), 0.17, Halls.WOOD)
	parts.ball(Vector3(0, 2.1, 0), Vector3(0.19, 0.1, 0.19), Halls.DARK)
	for arm: Vector3 in [Vector3(-0.28, 1.62, 0.62), Vector3(0.28, 1.54, 0.62), Vector3(0.0, 1.14, 0.66)]:
		parts.rod(Vector3(arm.x * 0.3, arm.y, 0), arm, 0.06, Halls.DARK, 0.0, 0.035)
	parts.rod(Vector3(0, 0.72, 0), Vector3(0, 0.6, 0.5), 0.07, Halls.DARK)
	parts.rod(Vector3(0, 0.6, 0.5), Vector3(0, 0.24, 0.56), 0.06, Halls.DARK)
	for high: float in [1.28, 1.36, 1.44]:
		parts.ring(Vector3(0, high, 0), 0.18, 0.04, Color("b8383f"))
	return Buildings.node(parts)


## A raised bed of dressed stone round the old plum.
static func planter(far: float) -> Node3D:
	var parts := PartMesh.new()
	parts.grain = PartMesh.VEINED_STONE
	for step in 8:
		var a: Vector3 = Halls._corner(step, 8, far)
		var b: Vector3 = Halls._corner(step + 1, 8, far)
		Halls._beam(parts, a + Vector3(0, 0.22, 0), b + Vector3(0, 0.22, 0), 0.44, Buildings.STONE)
		Halls._beam(parts, a + Vector3(0, 0.47, 0), b + Vector3(0, 0.47, 0), 0.5 * 0.9, Halls.PALE_STONE)
		parts.block(a + Vector3(0, 0.36, 0), Vector3(0.5, 0.74, 0.5), Halls.PALE_STONE, 0.0, Vector3(0, TAU * (step - 0.5) / 8.0, 0))
	parts.grain = PartMesh.PLAIN
	parts.rod(Vector3.ZERO, Vector3(0, 0.34, 0), far * 0.93, Color("86a860"))
	for step in 14:
		var out: Vector3 = Basis(Vector3.UP, step * 2.4) * Vector3(0, 0.36, 1.0 + 0.16 * (step % 5))
		parts.ball(out, Vector3(0.16, 0.06, 0.12), Color("f7b9cf"), 0.08)
	return Buildings.node(parts)


## Thin smoke or steam rising from `at`.
static func plume(at: Vector3, colour: Color, size: float = 0.35, rise: float = 1.1) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = size
	puff.height = size * 2.0
	puff.radial_segments = 8
	puff.rings = 4
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	puff.material = paint
	smoke.mesh = puff
	smoke.amount = 12
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.direction = Vector3(0.25, 1, 0)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.12, 0.05, 0)
	smoke.initial_velocity_min = rise * 0.8
	smoke.initial_velocity_max = rise * 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.5))
	grow.max_value = 2.0
	smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(colour, 0.0))
	fade.set_color(1, Color(colour, 0.0))
	fade.add_point(0.15, Color(colour, 0.4))
	smoke.color_ramp = fade
	smoke.position = at
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke
