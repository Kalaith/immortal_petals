extends Node3D
## The sanctuary on its mountain shelf: the courtyard and its plum tree, the
## halls as they are raised, and everyone who lives here going about her day.
## Those who live here are `folk`.
## It grows with the campaign: each captured land adds trees, lanterns and
## banners, and the works done on the grounds (run.works) fill its corners.
const Chapters = preload("res://scripts/rules/chapters.gd")
const Keepsakes = preload("res://scripts/presentation/world/keepsakes.gd")
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")
const Smithy = preload("res://scripts/presentation/world/smithy.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")
const TeaHouse = preload("res://scripts/presentation/world/tea_house.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const SectClear = preload("res://scripts/presentation/sect/sect_clear.gd")
const Folk = preload("res://scripts/presentation/sect/folk.gd")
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
const MASTER_LOOK: Dictionary = {
	"model": "master", "robe": "fffcf3", "trim": "a0b7be", "under": "192838", "sash": "366b6a",
	"hair": "10101c", "hair_style": "topknot", "glow": "c0efe3", "eyes": "40261e", "build": "robe"
}
## Where each place stands: [middle, turn, where the master stands to use it].
const PLACES: Dictionary = {
	"meditation": [Vector2(0, -18), 0.0, Vector2(0, -11.4)],
	"alchemy": [Vector2(20, -7), -PI * 0.5, Vector2(14.6, -7)],
	"forge": [Vector2(-20, -7), PI * 0.5, Vector2(-14.6, -7)],
	"lodge": [Vector2(18, 11), -PI * 0.5, Vector2(12.4, 11)],
	"map": [Vector2(-8, 13), 0.0, Vector2(-8, 15)],
	"grounds": [Vector2(8, 14.5), 0.0, Vector2(8, 16.3)],
	"yard": [Vector2(-9.7, 3.0), PI * 0.5, Vector2(-8.3, 3.0)],
	"dice": [Vector2(12.6, 35.7), -PI * 0.5, Vector2(11.15, 35.7)],
}
## Where the annals are asked for, once the scripture pagoda stands.
const BOOKS := Vector2(-16.0, -14.6)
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
	"sit": [Vector2(-3.2, -9.4), Vector2(3.2, -9.4), Vector2(5.6, 2.5), Vector2(-5.6, 4.2), Vector2(0.4, -3.4)],
	"train": [Vector2(-12.6, 3.8), Vector2(-12.2, 11), Vector2(-9.4, 5.2)],
	"stroll": [Vector2(6, 8), Vector2(-5, 7), Vector2(9, -4.6), Vector2(-9, -3.6), Vector2(2, 12), Vector2(10, 4), Vector2(12.6, -1.5), Vector2(-12.6, -2), Vector2(-3, -6.6), Vector2(12.5, 7), Vector2(1.6, 27.4), Vector2(-2, 35)],
}
const MASTER_PACE: float = 5.4
## Lands held at which the court is full.
const GROWN: int = 3
## What each later chapter leaves behind, by how many are over: [(x, z, turn)], and the
## room it takes.
const KEEPSAKES: Dictionary = {
	2: {"what": "bell", "at": [Vector3(-9.2, -12.6, 0.5)], "wide": 1.7},
	3: {"what": "stele", "at": [Vector3(9.2, -12.6, -0.5)], "wide": 1.2},
	4: {"what": "lion", "at": [Vector3(-5.4, 26.4, 0.0), Vector3(5.4, 26.4, 0.0)], "wide": 1.0},
}

var run: RefCounted
var camera := Camera3D.new()
var fx := Fx.new()
var master: Figure
var master_at := Vector2(0, 15)
var master_dir := Vector2(0, -1)
var folk: Folk
## Everyone but the master, by id: see folk.gd.
var people: Dictionary:
	get:
		return folk.people
var yaw: float = 0.0
var pitch: float = -0.3
## The forge once it is raised, or null.
var smithy: Smithy = null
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
var _floors: Dictionary = {}
## What sinks out of the way of the camera.
var sight := SectClear.new()
var _land: Node3D = null
var _pond: Node3D = null
var _tea: Node3D = null
## What lies over the whole court, and never sinks.
var _spread: Array[Node] = []
## Every chair there is: {home, at, table, rise}.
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
	folk = Folk.new(self)
	add_child(folk)
	_light_the_sky()
	camera.fov = 52.0
	camera.far = 260.0
	camera.current = true
	add_child(camera)
	Scenery.petals(self, "sect", Vector3(26, 9, 26), 160).position.y = 6.0


## One who has ascended is a star over the court, seen past the plum from the
## gate, its light falling before the hall.
func _light_the_sky() -> void:
	var gone: Array = run.Ascension.gone(run)
	for index in gone.size():
		var tone := Color(Catalog.disciple(gone[index]).look.glow)
		var at := Vector3([10.2, -8.6, 13.0][index % 3], 5.6, -6.0)
		for step in 4:
			var node := MeshInstance3D.new()
			if step < 3:
				var ball := SphereMesh.new()
				ball.radius = [0.28, 0.62, 1.15][step]
				ball.height = ball.radius * 2.0
				node.mesh = ball
				node.position = at
			else:
				var beam := CylinderMesh.new()
				beam.top_radius = 0.16
				beam.bottom_radius = 1.1
				beam.height = at.y
				beam.cap_top = false
				beam.cap_bottom = false
				node.mesh = beam
				node.position = at * Vector3(1, 0.5, 1)
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.disable_fog = true
			paint.albedo_color = Color(tone.lerp(Color.WHITE, 0.85 if step == 0 else 0.0), [1.0, 0.5, 0.25, 0.3][step])
			if step > 0:
				paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			node.material_override = paint
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)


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
	if folk != null:
		folk.ways = null
	_blocks.clear()
	_seats.clear()
	var rounds: Array[Vector3] = [Vector3(0, 1, 9.5), Vector3(-14, 7.5, 5.0)]
	_spread.clear()
	var paint: ShaderMaterial = Scenery.ground(_land, "sect", rounds, PATHS, EDGE)
	_spread.append_array(_land.get_children())
	paint.set_shader_parameter("paved", 1.0 if run.works.has("avenue") else 0.0)
	_build_court()
	_build_works()
	_build_tea_house()
	_build_groves()
	_build_map_table()
	_stand(Works.plan_stand(), PLACES.grounds[0])
	_blocks.append(Vector3(PLACES.grounds[0].x, PLACES.grounds[0].y, 1.1))
	_stand(Works.striking_post(), PLACES.yard[0], PLACES.yard[1])
	_blocks.append(Vector3(PLACES.yard[0].x, PLACES.yard[0].y, 0.6))
	_watch_the_land()


## Everything on the land sinks out of the camera's way but the ground itself,
## the strings and poles that run over the whole court, and the tea house and the
## pond's roof, which see to themselves.
func _watch_the_land() -> void:
	sight.forget("land")
	sight.forget("pavilion")
	for node in _land.get_children():
		if node == _tea or _spread.has(node):
			continue
		if node == _pond:
			sight.add("pavilion", _pond.get_node("Pavilion"), null, _pond.transform)
		else:
			sight.add_each("land", node)


## Stands something on the land.
func _stand(node: Node3D, at: Vector2, turn: float = 0.0) -> Node3D:
	node.position = Vector3(at.x, 0, at.y)
	node.rotation.y = turn
	_land.add_child(node)
	return node


## The court grows with the lands of the first chapter; each later one that is
## over sets one thing of its own in it.
func _build_court() -> void:
	var held: int = mini(run.captured.size(), GROWN)
	# The old plum tree, in fuller flower with every land won back.
	_stand(Plants.plant("old_plum", [Transform3D(Basis.from_scale(Vector3.ONE * (1.45 + held * 0.2)), Vector3(0, 0.2, 0))]), Vector2(0, 1))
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
	_build_keepsakes(Chapters.behind(run))


func _build_keepsakes(over: int) -> void:
	for count: int in KEEPSAKES:
		if over >= count:
			for spot: Vector3 in KEEPSAKES[count].at:
				_stand(Keepsakes.make(KEEPSAKES[count].what), Vector2(spot.x, spot.y), spot.z)
				_blocks.append(Vector3(spot.x, spot.y, KEEPSAKES[count].wide))


func _build_works() -> void:
	_pond = null
	for id: String in run.works:
		var at: Vector2 = WORKS[id].plot
		match id:
			"avenue":
				_spread.append(_stand(Works.avenue(), at))
			"garden":
				_stand(Works.garden(), at)
			"lanterns":
				_spread.append(_stand(Works.lanterns(), at))
			"pond":
				_pond = _stand(Works.pond(), at)
				for index in 2:
					_seats.append({"home": "pond", "at": at + Works.seat(index), "table": at + Works.ISLET, "rise": at + Works.rise_spot(), "door": at + Works.ashore()})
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
		_seats.append({"home": "tea", "at": tea_spot(one.at), "table": tea_spot(one.table), "rise": tea_spot(one.rise)})
	for z: float in [28.5, 37.0]:
		for side: float in [-1.0, 1.0]:
			_stand(Buildings.lantern(), Vector2(side * 2.8, z))


## A spot in a hall's own space, out in the world.
static func hall_spot(id: String, at: Vector2) -> Vector2:
	return PLACES[id][0] + at.rotated(-PLACES[id][1])


## A spot in the tea house, out in the world, and back again.
static func tea_spot(at: Vector2) -> Vector2:
	return TEA_AT + at.rotated(-TEA_TURN)


static func _in_tea_house(at: Vector2) -> Vector2:
	return (at - TEA_AT).rotated(TEA_TURN)


## Trees inside the walls and the belt beyond, clear of everything built.
func _build_groves() -> void:
	var held: int = mini(run.captured.size(), GROWN)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var taken: Array[Vector3] = [Vector3(0, 1, 9.8), Vector3(-14, 7.5, 5.4), Vector3(TEA_AT.x, TEA_AT.y, 8.0), Vector3(6, 38, 3), Vector3(6, 27, 3), Vector3(-9, 31, 6), Vector3(-9, 39, 6)]
	for id: String in PLACES:
		taken.append(Vector3(PLACES[id][0].x, PLACES[id][0].y, 7.5 if id not in ["map", "grounds", "yard", "dice"] else 1.8))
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
	folk.gather()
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
				smithy = Smithy.new(Color("8a4a3c"))
				root.add_child(smithy)
			"lodge":
				root.add_child(Halls.lodge(Color("7a5a86")))
				solid.append(Vector3(3.2, 5.0, 1.2))
	sight.forget(id)
	sight.add(id, root, _floor_of(id, solid))
	_hall_blocks[id] = []
	for spot in solid:
		var at: Vector3 = root.transform * Vector3(spot.x, 0, spot.y)
		_hall_blocks[id].append(Vector3(at.x, at.z, spot.z))
	if folk != null:
		folk.ways = null
		folk.gather()
	if fresh:
		fx.pillar(PLACES[id][0], Color("ffe2a8"), 5.0, 2.2)
		fx.ring(PLACES[id][0], 8.0, Color("ffe2a8"), 1.0)


## The stone a hall stands on, for when the rest has sunk out of sight.
func _floor_of(id: String, solid: Array[Vector3]) -> Node3D:
	if _floors.has(id):
		_floors[id].queue_free()
	var reach := Vector2.ZERO
	for spot in solid:
		if spot.z > 2.0:
			reach = reach.max(Vector2(absf(spot.x), absf(spot.y)) + Vector2.ONE * spot.z * 0.82)
	var parts := preload("res://scripts/presentation/world/part_mesh.gd").new()
	parts.block(Vector3(0, 0.07, 0), Vector3(reach.x * 2.0, 0.14, reach.y * 2.0), Buildings.STONE.darkened(0.1))
	parts.block(Vector3(0, 0.15, 0), Vector3(reach.x * 2.0 - 0.7, 0.06, reach.y * 2.0 - 0.7), Buildings.STONE)
	_floors[id] = _place(Buildings.node(parts), PLACES[id][0], PLACES[id][1])
	return _floors[id]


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
	folk.welcome(id)


func transform_disciple(id: String) -> void:
	folk.transform_disciple(id)


func summon(id: String, at: Vector2, doing: String, towards := Vector2(0, 1)) -> void:
	folk.summon(id, at, doing, towards)


func dismiss(id: String) -> void:
	folk.dismiss(id)


func advance(delta: float, push: Vector2, speaking: bool = false) -> void:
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
	elif speaking:
		master.hold(Figure.Poses.TALK)
	else:
		master.hold_walk(push.length() * MASTER_PACE, delta, true)
	master.advance(delta)
	folk.advance(delta)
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


## The two chairs at the table of one, or [] while anybody sits there.
func table_of(index: int) -> Array:
	var both: Array = _seats.filter(func(one: Dictionary) -> bool: return one.table == _seats[index].table)
	return both if both.size() == 2 and not both.any(func(one: Dictionary) -> bool: return folk.sits_at(one.at)) else []


## Seats two at a table, with the master standing by it.
func serve(pair: Array, chairs: Array) -> void:
	for index in 2:
		var chair: Dictionary = chairs[index]
		folk.seat(pair[index], chair, TeaHouse.FLOOR if chair.home == "tea" else Works.ISLET_HIGH)
	master_at = chairs[0].rise
	master_dir = master_at.direction_to(chairs[0].table)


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


# --- Finding and looking ------------------------------------------------------

## What the master can use from where they stand: {kind, id} or {}.
func within_reach() -> Dictionary:
	if seat >= 0:
		return {"kind": "place", "id": "stand"}
	var found: Dictionary = {}
	var best: float = 2.6
	for index in _seats.size():
		var far: float = master_at.distance_to(_seats[index].at)
		if far < minf(best, 1.7) and not folk.sits_at(_seats[index].at):
			best = far
			found = {"kind": "place", "id": "seat", "seat": index}
	for id: String in people:
		var far: float = folk.away_from(id, master_at)
		if far < best:
			best = far
			found = {"kind": "person", "id": id}
	for id: String in PLACES:
		var far: float = master_at.distance_to(PLACES[id][2]) - 0.6
		if far < best:
			best = far
			found = {"kind": "place", "id": id}
	if run.works.has("pagoda") and master_at.distance_to(BOOKS) - 0.6 < best:
		found = {"kind": "place", "id": "pagoda"}
	return found


## Turns two people to face each other for a talk.
func face(id: String) -> void:
	folk.hail(id, master_at)
	master_dir = -people[id].dir


## Holds the camera on a person's face, from the side the sun is on.
func look_at_person(id: String) -> void:
	var who: Dictionary = people[id]
	var at := Vector3(who.pos.x, who.figure.position.y + (0.85 if who.doing == "sit" else 1.35), who.pos.y)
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
	sight.mute = "pavilion" if _pond != null and Works.on_deck(master_at - WORKS.pond.plot) else ""
	sight.update(Vector3(master_at.x, _floor, master_at.y), _eye, gaze.is_empty(), delta)
	TeaHouse.open_to(_tea, _tea.transform.affine_inverse() * _eye, indoors)
	camera.look_at(at)


func to_field(push: Vector2) -> Vector2:
	return (Vector2(cos(yaw), -sin(yaw)) * push.x + Vector2(sin(yaw), cos(yaw)) * push.y).limit_length(1.0)
