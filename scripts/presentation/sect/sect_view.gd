extends Node3D
## The sanctuary on its mountain shelf: the courtyard and its plum tree, the
## halls as they are raised, and everyone who lives here going about her day.
## It grows with the campaign: each captured land adds trees, lanterns and
## banners. Also the title's backdrop.
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

const ROOF := Color("3f6f86")
const HALF := Vector2(30, 27)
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
}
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

var _halls: Dictionary = {}
var _solid: Array[Vector3] = []
var _focus := Vector3(0, 1.5, 15)
var _eye := Vector3.INF
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(campaign: RefCounted) -> void:
	run = campaign
	name = "SectView"


func _ready() -> void:
	_rng.randomize()
	Scenery.light(self, "sect", 60.0)
	var rounds: Array[Vector3] = [Vector3(0, 1, 9.5), Vector3(-14, 7.5, 5.0)]
	var paths: Array[Vector4] = [Vector4(0, 27, 0, -12), Vector4(0, -5, 15, -7), Vector4(0, -5, -15, -7), Vector4(0, 9, 13, 11), Vector4(0, 13, -8, 14)]
	Scenery.ground(self, "sect", rounds, paths, EDGE)
	Scenery.peaks(self, "sect", 42.0, 26)
	_build_grounds()
	for id: String in ["meditation", "alchemy", "forge", "lodge"]:
		raise(id, false)
	_build_map_table()
	add_child(fx)
	master = Figure.new(MASTER_LOOK, "none")
	master.scale = Vector3.ONE * 1.05
	add_child(master)
	for id: String in run.roster:
		welcome(id)
	for id: String in run.guests:
		welcome(id)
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


func _build_grounds() -> void:
	var held: int = run.captured.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	# The old plum tree, in fuller flower with every land won back.
	var tree: MultiMeshInstance3D = Plants.plant("plum", [Transform3D(Basis.from_scale(Vector3.ONE * (1.45 + held * 0.2)), Vector3.ZERO)])
	_place(tree, Vector2(0, 1))
	_solid.append(Vector3(0, 1, 1.1))
	var ring: MeshInstance3D = MeshInstance3D.new()
	var kerb := TorusMesh.new()
	kerb.inner_radius = 2.2
	kerb.outer_radius = 2.6
	ring.mesh = kerb
	ring.material_override = preload("res://addons/hatchery/draw/model_kit.gd").material(Buildings.STONE)
	_place(ring, Vector2(0, 1))
	_place(Buildings.gate(7.5, 5.2, ROOF), Vector2(0, 24))
	for side: float in [-1.0, 1.0]:
		_solid.append(Vector3(side * 3.75, 24, 0.8))
		add_child(Buildings.wall(Vector3(side * 5.0, 0, 24), Vector3(side * 29.0, 0, 24), 1.7))
		add_child(Buildings.wall(Vector3(side * 29.0, 0, 24), Vector3(side * 29.0, 0, -24), 1.7))
	add_child(Buildings.wall(Vector3(-29, 0, -24), Vector3(29, 0, -24), 1.7))
	for step in 4 + held * 2:
		var side: float = -1.0 if step % 2 == 0 else 1.0
		_place(Buildings.lantern(), Vector2(side * 2.6, 20.0 - (step / 2) * 6.6 if step < 6 else -9.0 + (step - 6) * 2.0))
	for step in held * 2:
		var banner: Array[MeshInstance3D] = Buildings.banner(4.8)
		banner[1].material_override = preload("res://scripts/presentation/battle/battle_view.gd")._silk(Color("d95f86"))
		_place(banner[0], Vector2((-1.0 if step % 2 == 0 else 1.0) * 10.5, 10.5 - (step / 2) * 9.0), 0.0 if step % 2 else PI)
	_place(Buildings.rack(), Vector2(-19, 8), PI * 0.5)
	# Mats for sitting in quiet company.
	for spot: Vector2 in SPOTS.sit:
		var mat := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.62
		disc.bottom_radius = 0.66
		disc.height = 0.12
		mat.mesh = disc
		mat.material_override = preload("res://addons/hatchery/draw/model_kit.gd").material(Color("c9a25c"))
		_place(mat, spot).position.y = 0.06
	var groves: Dictionary = {"plum": [], "pine": []}
	for step in 14 + held * 7:
		var angle: float = rng.randf() * TAU
		var at := Vector3(sin(angle) * rng.randf_range(23, 27.5), 0, cos(angle) * rng.randf_range(18, 22))
		if at.z > 16.0 and absf(at.x) < 8.0:
			continue
		if _near_place(Vector2(at.x, at.z)):
			continue
		groves["plum" if rng.randf() < 0.4 + held * 0.15 else "pine"].append(Plants.place(at, rng.randf_range(0.8, 1.15), rng))
		_solid.append(Vector3(at.x, at.z, 0.5))
	for kind: String in groves:
		if not groves[kind].is_empty():
			add_child(Plants.plant(kind, groves[kind]))
	var taken: Array[Vector3] = [Vector3(0, 1, 9.8), Vector3(-14, 7.5, 5.4)]
	for id: String in PLACES:
		taken.append(Vector3(PLACES[id][0].x, PLACES[id][0].y, 7.5))
	Scenery.grow(self, "sect", EDGE, taken, Vector2.ZERO, 90)
	Landmarks.build(self, "sect", EDGE)


func _near_place(at: Vector2) -> bool:
	for id: String in PLACES:
		if at.distance_to(PLACES[id][0]) < 8.0:
			return true
	return false


## Stands a building up as it is now: a hall, or the stones of one.
func raise(id: String, fresh: bool) -> void:
	if _halls.has(id):
		_halls[id].queue_free()
	var level: int = int(run.buildings[id])
	var root := Node3D.new()
	_halls[id] = root
	_place(root, PLACES[id][0], PLACES[id][1])
	if level == 0:
		_ruin(root)
	else:
		match id:
			"meditation":
				root.add_child(Buildings.hall(12.0, 6.5, 3.8, ROOF, false, level))
			"alchemy":
				root.add_child(Buildings.hall(6.4, 5.4, 3.2, Color("4f8a6a"), true))
				var pot: MeshInstance3D = Buildings.cauldron()
				pot.position.y = 0.4
				root.add_child(pot)
			"forge":
				root.add_child(Buildings.hall(6.4, 5.4, 3.0, Color("8a4a3c"), true))
				var anvil: MeshInstance3D = Buildings.anvil()
				anvil.position.y = 0.4
				root.add_child(anvil)
			"lodge":
				root.add_child(Buildings.hall(8.0, 5.4, 2.9, Color("7a5a86"), false))
	var size: float = 5.6 if id == "meditation" else 4.3
	_solid = _solid.filter(func(spot: Vector3) -> bool: return Vector2(spot.x, spot.y).distance_to(PLACES[id][0]) > 6.5)
	for step: float in ([-4.0, 0.0, 4.0] if id == "meditation" else [0.0]):
		_solid.append(Vector3(PLACES[id][0].x + step, PLACES[id][0].y, size - (1.2 if id == "meditation" else 0.0)))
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
	_place(Buildings.node(parts), PLACES.map[0])
	_solid.append(Vector3(PLACES.map[0].x, PLACES.map[0].y, 1.2))


# --- People -------------------------------------------------------------------

func welcome(id: String) -> void:
	if people.has(id):
		return
	var place: int = people.size()
	var at: Vector2 = SPOTS.stroll[place]
	people[id] = {"figure": _body(id), "pos": at, "dir": Vector2(0, 1), "doing": "stroll", "left": 1.0 + place, "spot": at, "beat": 0.0}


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
	if push.length() > 0.1:
		master_dir = master_dir.slerp(push.normalized(), 1.0 - exp(-12.0 * delta)) if master_dir.dot(push) > -0.95 * push.length() else push.normalized()
		master_at = _clear(master_at + push * MASTER_PACE * delta)
	master.position = Vector3(master_at.x, 0, master_at.y)
	master.rotation.y = atan2(master_dir.x, master_dir.y)
	master.hold_walk(push.length() * MASTER_PACE * 0.72, delta, true)
	master.advance(delta)
	for id: String in people:
		_live(id, people[id], delta)
	fx.advance(delta)
	_look(delta)


func _clear(at: Vector2) -> Vector2:
	for spot in _solid:
		var middle := Vector2(spot.x, spot.y)
		var gap: float = spot.z + 0.45
		if at.distance_to(middle) < gap:
			at = middle + middle.direction_to(at) * gap
	return at.clamp(-HALF + Vector2(2, 4.5), HALF - Vector2(2, 4.5))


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
	body.position = Vector3(who.pos.x, 0.06 if who.doing == "sit" and apart.length() <= 0.15 else 0.0, who.pos.y)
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
	var found: Dictionary = {}
	var best: float = 2.6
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
	var at := Vector3(who.pos.x, 1.35, who.pos.y)
	var side: Vector2 = (who.dir as Vector2).rotated(0.55)
	gaze = {"from": at + Vector3(side.x, 0.1, side.y) * 2.7, "at": at}


func _look(delta: float) -> void:
	var want := Vector3(master_at.x, 1.5, master_at.y)
	_focus = _focus.lerp(want, 1.0 - exp(-10.0 * delta))
	var turn := Basis.from_euler(Vector3(pitch, yaw, 0))
	var from: Vector3 = _focus + turn.z * 8.0
	from.y = maxf(from.y, 0.6)
	var at: Vector3 = _focus
	if not gaze.is_empty():
		from = gaze.from
		at = gaze.at
	if _eye == Vector3.INF:
		_eye = from
	# A cut to a talk, a glide otherwise.
	_eye = _eye.lerp(from, 1.0 - exp(-(7.0 if not gaze.is_empty() else 14.0) * delta))
	camera.position = _eye
	camera.look_at(at)


func to_field(push: Vector2) -> Vector2:
	return (Vector2(cos(yaw), -sin(yaw)) * push.x + Vector2(sin(yaw), cos(yaw)) * push.y).limit_length(1.0)
