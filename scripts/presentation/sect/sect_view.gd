extends Node3D
## The sanctuary on its mountain shelf: the courtyard and its plum tree, the
## halls as they are raised, and everyone who lives here going about her day.
## It grows with the campaign: each captured land adds trees, lanterns and
## banners, and the works done on the grounds (run.works) fill its corners.
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")
const TeaHouse = preload("res://scripts/presentation/world/tea_house.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

const ROOF := Color("3f6f86")
## Where people may walk: the courtyard, the gateway and the road outside.
const YARD := Rect2(-28, -22.5, 56, 45)
const GATEWAY := Rect2(-2.6, 22.0, 5.2, 4.0)
const ROAD := Rect2(-5, 25.5, 21.4, 13.5)
## The tea house below the gate, its front to the road: its middle and turn.
const TEA_AT := Vector2(13, 32.5)
const TEA_TURN: float = -PI * 0.5
## Where the land beyond the walls begins.
const EDGE := Vector2(31, 26)
const MASTER_LOOK: Dictionary = {"model": "master", "robe": "77808c", "trim": "c9a86a", "under": "3c424c", "sash": "3a3f48", "hair": "b9b6b2", "hair_style": "hat", "glow": "fff0c9", "eyes": "54606c", "build": "robe"}
## Where each place stands: [middle, turn, where the master stands to use it].
const PLACES: Dictionary = {
	"meditation": [Vector2(0, -18), 0.0, Vector2(0, -11.4)],
	"alchemy": [Vector2(20, -7), -PI * 0.5, Vector2(14.6, -7)],
	"forge": [Vector2(-20, -7), PI * 0.5, Vector2(-14.6, -7)],
	"lodge": [Vector2(18, 11), -PI * 0.5, Vector2(12.4, 11)],
	"map": [Vector2(-8, 13), 0.0, Vector2(-8, 15)],
	"grounds": [Vector2(8, 14.5), 0.0, Vector2(8, 16.3)],
	"dice": [Vector2(12.6, 35.7), -PI * 0.5, Vector2(11.15, 35.7)],
}
const PATHS: Array[Vector4] = [Vector4(0, 45, 0, -12), Vector4(0, 32.5, 7.5, 32.5), Vector4(0, -5, 15, -7), Vector4(0, -5, -15, -7), Vector4(0, 9, 13, 11), Vector4(0, 13, -8, 14)]
## Each work's middle, the room it keeps clear of trees (0 for none), and where
## it is seen from when it is finished.
const WORKS: Dictionary = {
	"avenue": {"plot": Vector2.ZERO, "clear": 0.0, "from": Vector3(0, 10.5, 20), "at": Vector3(0, 0, 1)},
	"garden": {"plot": Vector2(-20, 17.8), "clear": 7.4, "from": Vector3(-10.5, 5.5, 24.5), "at": Vector3(-20, 0.4, 17)},
	"lanterns": {"plot": Vector2.ZERO, "clear": 0.0, "from": Vector3(0, 3.6, 22.5), "at": Vector3(0, 5.2, 4)},
	"pond": {"plot": Vector2(20, -18), "clear": 7.0, "from": Vector3(12.2, 5.2, -9.8), "at": Vector3(20, 0.8, -17.6)},
	"quarters": {"plot": Vector2(17, 20), "clear": 0.0, "from": Vector3(-15, 19, 35), "at": Vector3(9, 0, 0)},
	"pagoda": {"plot": Vector2(-20, -18), "clear": 5.5, "from": Vector3(-6.5, 5, 9), "at": Vector3(-18.5, 10.5, -18)},
}
## The disciples' quarters: (x, z, turn), two by the gate and the rest outside.
const HOUSES: Array[Vector3] = [
	Vector3(13.2, 20.3, PI), Vector3(22.4, 20.3, PI), Vector3(-10, -32.5, 0.1), Vector3(9.5, -33.5, -0.1), Vector3(20, -31.5, -0.3),
	Vector3(-29, -32.5, 0.5), Vector3(30, -33.5, -0.6), Vector3(36.5, -12, -1.5), Vector3(38, -1.5, -1.6), Vector3(36.5, 10, -1.7),
	Vector3(-37, -10, 1.5), Vector3(-38, 2, 1.6), Vector3(-36.5, 13, 1.7),
]
const SPOTS: Dictionary = {
	"sit": [Vector2(-3.2, -9.4), Vector2(3.2, -9.4), Vector2(5.6, 2.5)],
	"train": [Vector2(-15, 5), Vector2(-11.5, 8), Vector2(-16.5, 10)],
	"stroll": [Vector2(6, 8), Vector2(-5, 7), Vector2(9, -3), Vector2(-9, -2), Vector2(2, 12), Vector2(10, 4)],
}
const MASTER_PACE: float = 5.4

var run: RefCounted
var camera := Camera3D.new()
var fx := Fx.new()
var master: Figure
var master_at := Vector2(0, 15)
var master_dir := Vector2(0, -1)
## id -> {figure, pos, dir, doing, left, spot}
var people: Dictionary = {}
var yaw: float = 0.0
var pitch: float = -0.3
## A fixed look at something: {from, at}, or empty to follow the master.
var gaze: Dictionary = {}
## The chair the master sits on, by its place in `_seats`, or -1.
var seat: int = -1

## Set once the keys are let go after sitting down, so that the walk which
## brought the master here doesn't lift them out again.
var _rested: bool = false
## How high the ground under the master is.
var _floor: float = 0.0

var _halls: Dictionary = {}
var _land: Node3D = null
var _pond: Node3D = null
var _tea: Node3D = null
## Every chair there is: {at, table, rise}.
var _seats: Array[Dictionary] = []
## Circles nobody walks through (x, z, radius): the grounds', and each hall's.
var _blocks: Array[Vector3] = []
var _hall_blocks: Dictionary = {}
var _focus := Vector3(0, 1.5, 15)
var _eye := Vector3.INF
## The camera's distance behind the master.
var _far: float = 8.0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(campaign: RefCounted) -> void:
	run = campaign
	name = "SectView"


func _ready() -> void:
	_rng.randomize()
	Scenery.light(self, "sect", 60.0)
	Scenery.peaks(self, "sect", 42.0, 26)
	_lay_out()
	for id: String in ["meditation", "alchemy", "forge", "lodge"]:
		raise(id, false)
	add_child(fx)
	master = Figure.new(MASTER_LOOK, "none")
	master.scale = Vector3.ONE * 1.05
	add_child(master)
	for id: String in run.roster:
		welcome(id)
	for id: String in run.guests:
		welcome(id)
	for id: String in Catalog.hosts():
		_employ(id)
	camera.fov = 52.0
	camera.far = 260.0
	camera.current = true
	add_child(camera)
	Scenery.petals(self, "sect", Vector3(26, 9, 26), 160).position.y = 6.0


func _place(node: Node3D, at: Vector2, turn: float = 0.0) -> Node3D:
	node.position = Vector3(at.x, 0, at.y)
	node.rotation.y = turn
	add_child(node)
	return node


## The ground and all that grows or stands on it but the halls, as the campaign
## and the works done have made it. Laid out afresh when a work is finished.
func _lay_out() -> void:
	if _land != null:
		_land.queue_free()
	_land = Node3D.new()
	add_child(_land)
	_blocks.clear()
	_seats.clear()
	var rounds: Array[Vector3] = [Vector3(0, 1, 9.5), Vector3(-14, 7.5, 5.0)]
	var paint: ShaderMaterial = Scenery.ground(_land, "sect", rounds, PATHS, EDGE)
	paint.set_shader_parameter("paved", 1.0 if run.works.has("avenue") else 0.0)
	_build_court()
	_build_works()
	_build_tea_house()
	_build_groves()
	_build_map_table()
	_stand(Works.plan_stand(), PLACES.grounds[0])
	_blocks.append(Vector3(PLACES.grounds[0].x, PLACES.grounds[0].y, 1.1))


## Stands something on the land.
func _stand(node: Node3D, at: Vector2, turn: float = 0.0) -> Node3D:
	node.position = Vector3(at.x, 0, at.y)
	node.rotation.y = turn
	_land.add_child(node)
	return node


func _build_court() -> void:
	var held: int = run.captured.size()
	# The old plum tree, in fuller flower with every land won back.
	_stand(Plants.plant("plum", [Transform3D(Basis.from_scale(Vector3.ONE * (1.45 + held * 0.2)), Vector3(0, 0.2, 0))]), Vector2(0, 1))
	_stand(Works.planter(2.3), Vector2(0, 1))
	_blocks.append(Vector3(0, 1, 2.3))
	_stand(Halls.gate(7.5, 5.2, ROOF), Vector2(0, 24))
	for side: float in [-1.0, 1.0]:
		_blocks.append(Vector3(side * 3.75, 24, 0.8))
		_land.add_child(Halls.wall(Vector3(side * 7.2, 0, 24), Vector3(side * 29.0, 0, 24), 1.9))
		_land.add_child(Halls.wall(Vector3(side * 29.0, 0, 24), Vector3(side * 29.0, 0, -24), 1.9))
	_land.add_child(Halls.wall(Vector3(-29, 0, -24), Vector3(29, 0, -24), 1.9))
	for step in 4 + held * 2:
		var side: float = -1.0 if step % 2 == 0 else 1.0
		_stand(Buildings.lantern(), Vector2(side * 2.6, 20.0 - (step / 2) * 6.6 if step < 6 else -9.0 + (step - 6) * 2.0))
	for step in held * 2:
		var banner: Array[MeshInstance3D] = Buildings.banner(4.8)
		banner[1].material_override = preload("res://scripts/presentation/battle/battle_view.gd")._silk(Color("d95f86"))
		_stand(banner[0], Vector2((-1.0 if step % 2 == 0 else 1.0) * 10.5, 10.5 - (step / 2) * 9.0), 0.0 if step % 2 else PI)
	_stand(Buildings.rack(), Vector2(-19, 8), PI * 0.5)
	# Mats for sitting in quiet company.
	for spot: Vector2 in SPOTS.sit:
		var mat := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.62
		disc.bottom_radius = 0.66
		disc.height = 0.12
		mat.mesh = disc
		mat.material_override = preload("res://addons/hatchery/draw/model_kit.gd").material(Color("c9a25c"))
		_stand(mat, spot).position.y = 0.06


func _build_works() -> void:
	_pond = null
	for id: String in run.works:
		var at: Vector2 = WORKS[id].plot
		match id:
			"avenue":
				_stand(Works.avenue(), at)
			"garden":
				_stand(Works.garden(), at)
			"lanterns":
				_stand(Works.lanterns(), at)
			"pond":
				_pond = _stand(Works.pond(), at)
				for index in 2:
					_seats.append({"at": at + Works.seat(index), "table": at + Works.ISLET, "rise": at + Works.rise_spot()})
			"pagoda":
				_stand(Halls.pagoda(Color("3f7a78")), at)
			"quarters":
				var kinds: Array[MeshInstance3D] = [Halls.house(0), Halls.house(1), Halls.house(2)]
				for index in HOUSES.size():
					_stand(kinds[index] if index < 3 else kinds[index % 3].duplicate(), Vector2(HOUSES[index].x, HOUSES[index].y), HOUSES[index].z)
					_blocks.append(Vector3(HOUSES[index].x, HOUSES[index].y, 3.5))
		for spot in Works.blocks(id):
			_blocks.append(Vector3(at.x + spot.x, at.y + spot.y, spot.z))


func _build_tea_house() -> void:
	_tea = _stand(TeaHouse.build(), TEA_AT, TEA_TURN)
	for spot in TeaHouse.blocks():
		var at: Vector2 = tea_spot(Vector2(spot.x, spot.y))
		_blocks.append(Vector3(at.x, at.y, spot.z))
	for one in TeaHouse.seats():
		_seats.append({"at": tea_spot(one.at), "table": tea_spot(one.table), "rise": tea_spot(one.rise)})
	for z: float in [28.5, 37.0]:
		for side: float in [-1.0, 1.0]:
			_stand(Buildings.lantern(), Vector2(side * 2.8, z))


## A spot in the tea house, out in the world, and back again.
static func tea_spot(at: Vector2) -> Vector2:
	return TEA_AT + at.rotated(-TEA_TURN)


static func _in_tea_house(at: Vector2) -> Vector2:
	return (at - TEA_AT).rotated(TEA_TURN)


## Trees inside the walls and the belt beyond, clear of everything built.
func _build_groves() -> void:
	var held: int = run.captured.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var taken: Array[Vector3] = [Vector3(0, 1, 9.8), Vector3(-14, 7.5, 5.4), Vector3(TEA_AT.x, TEA_AT.y, 8.0), Vector3(6, 38, 3), Vector3(6, 27, 3), Vector3(-9, 31, 6), Vector3(-9, 39, 6)]
	for id: String in PLACES:
		taken.append(Vector3(PLACES[id][0].x, PLACES[id][0].y, 7.5 if id not in ["map", "grounds", "dice"] else 1.8))
	for id: String in run.works:
		if float(WORKS[id].clear) > 0.0:
			taken.append(Vector3(WORKS[id].plot.x, WORKS[id].plot.y, WORKS[id].clear))
	if run.works.has("quarters"):
		for home in HOUSES:
			taken.append(Vector3(home.x, home.y, 4.6))
	var groves: Dictionary = {"plum": [], "pine": []}
	for step in 14 + held * 7:
		var angle: float = rng.randf() * TAU
		var at := Vector3(sin(angle) * rng.randf_range(23, 27.5), 0, cos(angle) * rng.randf_range(18, 22))
		var kind: String = "plum" if rng.randf() < 0.4 + held * 0.15 else "pine"
		var tree: Transform3D = Plants.place(at, rng.randf_range(0.8, 1.15), rng)
		if (at.z > 16.0 and absf(at.x) < 10.0) or not Scenery._clear(at, taken, 0.8):
			continue
		groves[kind].append(tree)
		_blocks.append(Vector3(at.x, at.z, 0.5))
	for kind: String in groves:
		if not groves[kind].is_empty():
			_land.add_child(Plants.plant(kind, groves[kind]))
	# No grass on the paths.
	for path in PATHS:
		var from := Vector2(path.x, path.y)
		var to := Vector2(path.z, path.w)
		for step in int(from.distance_to(to) / 2.0) + 1:
			var at: Vector2 = from.move_toward(to, step * 2.0)
			taken.append(Vector3(at.x, at.y, 2.9))
	Scenery.grow(_land, "sect", EDGE, taken, Vector2.ZERO, 90)
	Landmarks.build(_land, "sect", EDGE)


## A work just finished: the grounds as they are now, with a light on the place.
func finish_work(id: String) -> void:
	_lay_out()
	var at: Vector2 = WORKS[id].plot
	fx.pillar(at, Color("ffe2a8"), 4.0, 2.2)
	fx.ring(at, 9.0, Color("ffe2a8"), 1.2)
	gaze = {"from": WORKS[id].from, "at": WORKS[id].at}


## Stands a building up as it is now: a hall, or the stones of one.
func raise(id: String, fresh: bool) -> void:
	if _halls.has(id):
		_halls[id].queue_free()
	var level: int = int(run.buildings[id])
	var root := Node3D.new()
	_halls[id] = root
	_place(root, PLACES[id][0], PLACES[id][1])
	# Circles in the building's own space.
	var solid: Array[Vector3] = [Vector3(0, 0, 4.3)]
	if level == 0:
		_ruin(root)
	else:
		match id:
			"meditation":
				root.add_child(Halls.meditation(level, ROOF))
				solid = [Vector3(-5, 0, 5.2), Vector3(0, 0, 5.2), Vector3(5, 0, 5.2), Vector3(-3.6, 6.3, 0.6), Vector3(3.6, 6.3, 0.6)]
				if level > 1:
					solid.append_array([Vector3(-10.4, -0.6, 3.3), Vector3(10.4, -0.6, 3.3)])
				for side: float in [-1.0, 1.0]:
					root.add_child(Works.plume(Vector3(side * 3.6, 1.1, 6.3), Color("f4eef6"), 0.1, 0.7))
			"alchemy":
				root.add_child(Halls.alchemy(Color("4f8a6a")))
				var pot: MeshInstance3D = Buildings.cauldron()
				pot.position.y = 0.5
				root.add_child(pot)
				root.add_child(Works.plume(Vector3(0, 1.9, 0), Color("a8f0cc"), 0.14, 0.5))
				solid.append_array([Vector3(-4.9, 2.2, 0.8), Vector3(4.9, 2.2, 0.8)])
			"forge":
				root.add_child(Halls.forge(Color("8a4a3c")))
				var anvil: MeshInstance3D = Buildings.anvil()
				anvil.position = Vector3(0, 0.44, 0.9)
				root.add_child(anvil)
				root.add_child(Works.plume(Vector3(0, 7.8, -2.3), Color("d8d3d6"), 0.4, 1.0))
			"lodge":
				root.add_child(Halls.lodge(Color("7a5a86")))
				solid.append(Vector3(3.2, 5.0, 1.2))
	_hall_blocks[id] = []
	for spot in solid:
		var at: Vector3 = root.transform * Vector3(spot.x, 0, spot.y)
		_hall_blocks[id].append(Vector3(at.x, at.z, spot.z))
	if fresh:
		fx.pillar(PLACES[id][0], Color("ffe2a8"), 5.0, 2.2)
		fx.ring(PLACES[id][0], 8.0, Color("ffe2a8"), 1.0)


static func _ruin(root: Node3D) -> void:
	var parts := preload("res://scripts/presentation/world/part_mesh.gd").new()
	var stone: Color = Buildings.STONE.darkened(0.12)
	parts.block(Vector3(0, 0.15, 0), Vector3(7.0, 0.3, 6.0), stone)
	for step in 6:
		var x: float = -2.8 + (step % 3) * 2.8
		var z: float = -2.3 if step < 3 else 2.3
		parts.rod(Vector3(x, 0.3, z), Vector3(x, 0.6 + (step * 37 % 11) * 0.13, z), 0.19, Buildings.DARK_WOOD)
	parts.block(Vector3(0.8, 0.45, 0.4), Vector3(3.6, 0.2, 0.25), Buildings.DARK_WOOD, 0.0, Vector3(0, 0.5, 0.06))
	parts.ball(Vector3(-1.5, 0.3, 0.9), Vector3(0.8, 0.2, 0.6), Color("7fa668"))
	root.add_child(Buildings.node(parts))


func _build_map_table() -> void:
	var parts := preload("res://scripts/presentation/world/part_mesh.gd").new()
	parts.block(Vector3(0, 0.42, 0), Vector3(2.2, 0.84, 1.3), Buildings.DARK_WOOD)
	parts.block(Vector3(0, 0.88, 0), Vector3(2.5, 0.1, 1.6), Buildings.WOOD)
	parts.block(Vector3(0, 0.95, 0), Vector3(2.1, 0.03, 1.25), Color("efe0bd"), 0.15)
	for spot: Vector3 in [Vector3(-0.5, 1.03, 0.3), Vector3(0.1, 1.03, -0.05), Vector3(0.7, 1.03, -0.35)]:
		parts.rod(spot - Vector3(0, 0.08, 0), spot + Vector3(0, 0.16, 0), 0.05, Color("c9323a"), 0.3, 0.01)
	_stand(Buildings.node(parts), PLACES.map[0])
	_blocks.append(Vector3(PLACES.map[0].x, PLACES.map[0].y, 1.2))


# --- People -------------------------------------------------------------------

func welcome(id: String) -> void:
	if people.has(id):
		return
	var place: int = people.size()
	var at: Vector2 = SPOTS.stroll[place]
	people[id] = {"figure": _body(id), "pos": at, "dir": Vector2(0, 1), "doing": "stroll", "left": 1.0 + place, "spot": at, "beat": 0.0}


## Puts someone to work at the tea house.
func _employ(id: String) -> void:
	var made := Figure.new(Catalog.host(id).look)
	made.scale = Vector3.ONE * 1.05
	add_child(made)
	var at: Vector2 = tea_spot(TeaHouse.POST)
	people[id] = {"figure": made, "pos": at, "spot": at, "beat": 0.0}
	_tend(people[id])


func _tend(who: Dictionary) -> void:
	who.merge({"doing": "tend", "left": 9999.0, "dir": Vector2(0, 1).rotated(-TEA_TURN)}, true)


func _body(id: String) -> Figure:
	var info: Dictionary = Catalog.disciple(id)
	var made := Figure.new(info.look, info.weapon, run.realm_of(id))
	made.scale = Vector3.ONE * 1.05
	add_child(made)
	return made


## Her body again, as her new realm dresses it.
func transform_disciple(id: String) -> void:
	people[id].figure.queue_free()
	people[id].figure = _body(id)


## Sits her before the hall for a breakthrough, or calls her to a talk.
func summon(id: String, at: Vector2, doing: String, towards := Vector2(0, 1)) -> void:
	people[id].merge({"pos": at, "spot": at, "doing": doing, "left": 9999.0, "dir": towards}, true)


func dismiss(id: String) -> void:
	people[id].left = 0.5


func advance(delta: float, push: Vector2) -> void:
	_clock += delta
	if seat >= 0:
		_rested = _rested or push.length() < 0.1
		if _rested and push.length() > 0.3:
			stand_up()
		else:
			push = Vector2.ZERO
	if push.length() > 0.1:
		master_dir = master_dir.slerp(push.normalized(), 1.0 - exp(-12.0 * delta)) if master_dir.dot(push) > -0.95 * push.length() else push.normalized()
		master_at = _step(master_at, master_at + push * MASTER_PACE * delta)
	_floor = lerpf(_floor, ground_under(master_at), 1.0 - exp(-18.0 * delta))
	master.position = Vector3(master_at.x, _floor, master_at.y)
	master.rotation.y = atan2(master_dir.x, master_dir.y)
	if seat >= 0:
		master.hold_chair()
	else:
		master.hold_walk(push.length() * MASTER_PACE * 0.72, delta, true)
	master.advance(delta)
	for id: String in people:
		_live(id, people[id], delta)
	if _pond != null:
		Works.swim(_pond, _clock)
	fx.advance(delta)
	_look(delta)


## A step by the master, who alone may cross the pond's bridge.
func _step(from: Vector2, to: Vector2) -> Vector2:
	if _pond != null:
		var middle: Vector2 = WORKS.pond.plot
		var found: Vector2 = Works.tread(from - middle, to - middle)
		if found != Vector2.INF:
			return found + middle
	return _clear(to)


func ground_under(at: Vector2) -> float:
	if at.y > ROAD.position.y:
		return TeaHouse.floor_height(_in_tea_house(at))
	var spot: Vector2 = at - WORKS.pond.plot
	return Works.deck_height(spot) if _pond != null and Works.on_deck(spot) else 0.0


func sit_down(index: int) -> void:
	seat = index
	_rested = false
	master_at = _seats[index].at
	master_dir = master_at.direction_to(_seats[index].table)


func stand_up() -> void:
	master_at = _seats[seat].rise
	seat = -1


func _clear(at: Vector2) -> Vector2:
	at = _pushed(at, _blocks)
	for id: String in _hall_blocks:
		at = _pushed(at, _hall_blocks[id])
	# Held to whichever of the open places is nearest.
	var found := Vector2.INF
	for place: Rect2 in [YARD, GATEWAY, ROAD]:
		var near: Vector2 = at.clamp(place.position, place.end)
		if found == Vector2.INF or near.distance_squared_to(at) < found.distance_squared_to(at):
			found = near
	return found


static func _pushed(at: Vector2, circles: Array) -> Vector2:
	for spot: Vector3 in circles:
		var middle := Vector2(spot.x, spot.y)
		var gap: float = spot.z + 0.45
		if at.distance_to(middle) < gap:
			at = middle + middle.direction_to(at) * gap
	return at


func _live(id: String, who: Dictionary, delta: float) -> void:
	var body: Figure = who.figure
	var apart: Vector2 = who.spot - who.pos
	who.left -= delta
	who.beat += delta
	if apart.length() > 0.15:
		who.dir = apart.normalized()
		who.pos = _clear(who.pos + who.dir * minf(2.1 * delta, apart.length()))
		body.hold_walk(2.1, delta, true)
		# Something solid in the way: settle where she is.
		if who.left < -14.0:
			who.spot = who.pos
	else:
		_settle(who, body, delta)
		if who.left <= 0.0:
			_plan(id, who)
	body.position = Vector3(who.pos.x, 0.06 if who.doing == "sit" and apart.length() <= 0.15 else ground_under(who.pos), who.pos.y)
	body.rotation.y = lerp_angle(body.rotation.y, atan2(who.dir.x, who.dir.y), 1.0 - exp(-9.0 * delta))
	body.advance(delta)


func _settle(who: Dictionary, body: Figure, delta: float) -> void:
	match who.doing:
		"sit":
			who.dir = Vector2(0, 1)
			body.hold_sit()
		"train":
			var beat: float = fmod(who.beat, 1.25)
			var moves: Array = ["slash_r", "slash_l", "thrust", "spin", "overhead"]
			if beat < 0.8:
				body._unarmed = false
				body.strike(moves[int(who.beat / 1.25) % moves.size()], beat, 0.28, 0.8)
			else:
				body.hold_walk(0.0, delta)
		"talk":
			body._unarmed = true
			body.hold(body.Poses.TALK if sin(_clock * 1.3 + who.pos.x) > 0.0 else body.Poses.idle("none"), 5.0)
		_:
			body.hold_walk(0.0, delta, true)


## What she does next: sit, train, walk somewhere, or seek out a sister.
func _plan(id: String, who: Dictionary) -> void:
	if Catalog.hosts().has(id):
		_tend(who)
		return
	var others: Array = people.keys().filter(func(other: String) -> bool: return other != id and people[other].doing in ["stroll", "talk"])
	var resting: bool = run.guests.has(id)
	var choice: int = _rng.randi() % 4
	who.left = _rng.randf_range(9.0, 18.0)
	who.beat = 0.0
	if choice == 3 and not others.is_empty():
		var other: Dictionary = people[others[_rng.randi() % others.size()]]
		who.doing = "talk"
		who.spot = other.pos + (other.pos as Vector2).direction_to(who.pos) * 1.5
		other.doing = "talk"
		other.spot = other.pos
		other.left = who.left
		who.dir = (who.spot as Vector2).direction_to(other.pos)
		other.dir = -who.dir
		return
	who.doing = ["stroll", "sit", "train"][0 if choice == 3 else choice] if not resting else ("sit" if choice < 2 else "stroll")
	var spots: Array = SPOTS[who.doing].filter(func(spot: Vector2) -> bool:
		for other: String in people:
			if other != id and (people[other].spot as Vector2).distance_to(spot) < 1.2:
				return false
		return true)
	who.spot = spots[_rng.randi() % spots.size()] if not spots.is_empty() else who.pos


# --- Finding and looking ------------------------------------------------------

## What the master can use from where they stand: {kind, id} or {}.
func within_reach() -> Dictionary:
	if seat >= 0:
		return {"kind": "place", "id": "stand"}
	var found: Dictionary = {}
	var best: float = 2.6
	for index in _seats.size():
		var far: float = master_at.distance_to(_seats[index].at)
		if far < minf(best, 1.7):
			best = far
			found = {"kind": "place", "id": "seat", "seat": index}
	for id: String in people:
		var far: float = master_at.distance_to(people[id].pos)
		if far < best:
			best = far
			found = {"kind": "person", "id": id}
	for id: String in PLACES:
		var far: float = master_at.distance_to(PLACES[id][2]) - 0.6
		if far < best:
			best = far
			found = {"kind": "place", "id": id}
	return found


## Turns two people to face each other for a talk.
func face(id: String) -> void:
	var who: Dictionary = people[id]
	who.spot = who.pos
	who.doing = "talk"
	who.left = 9999.0
	who.dir = (who.pos as Vector2).direction_to(master_at)
	master_dir = -who.dir


## Holds the camera on a person's face, from the side the sun is on.
func look_at_person(id: String) -> void:
	var who: Dictionary = people[id]
	var at := Vector3(who.pos.x, ground_under(who.pos) + 1.35, who.pos.y)
	var side: Vector2 = (who.dir as Vector2).rotated(0.55)
	gaze = {"from": at + Vector3(side.x, 0.1, side.y) * 2.7, "at": at}


func _look(delta: float) -> void:
	var want := Vector3(master_at.x, _floor + 1.5, master_at.y)
	if seat >= 0:
		# Turns about the table, so that no post stands before the master.
		var table: Vector2 = _seats[seat].table
		want = Vector3(table.x, _floor + 1.0, table.y)
	_focus = _focus.lerp(want, 1.0 - exp(-10.0 * delta))
	var indoors: bool = TeaHouse.inside(_in_tea_house(master_at))
	_far = lerpf(_far, 5.2 if seat >= 0 else 6.2 if indoors else 8.0, 1.0 - exp(-5.0 * delta))
	if _pond != null:
		# The roof would hide the master from a camera looking down on it.
		var under: bool = gaze.is_empty() and master_at.distance_to(WORKS.pond.plot + Works.ISLET) < 2.4
		_pond.get_node("Pavilion/Roof").visible = not (under and pitch < -0.42)
	var turn := Basis.from_euler(Vector3(pitch, yaw, 0))
	var from: Vector3 = _focus + turn.z * _far
	from.y = maxf(from.y, 0.6)
	if indoors:
		# The sect's wall runs close behind the house.
		from.z = maxf(from.z, ROAD.position.y + 0.3)
	var at: Vector3 = _focus
	if not gaze.is_empty():
		from = gaze.from
		at = gaze.at
	if _eye == Vector3.INF:
		_eye = from
	# A cut to a talk, a glide otherwise.
	_eye = _eye.lerp(from, 1.0 - exp(-(7.0 if not gaze.is_empty() else 14.0) * delta))
	camera.position = _eye
	TeaHouse.open_to(_tea, _tea.transform.affine_inverse() * _eye, indoors)
	camera.look_at(at)


func to_field(push: Vector2) -> Vector2:
	return (Vector2(cos(yaw), -sin(yaw)) * push.x + Vector2(sin(yaw), cos(yaw)) * push.y).limit_length(1.0)
