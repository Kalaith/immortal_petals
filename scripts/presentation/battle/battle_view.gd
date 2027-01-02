extends Node3D
## The battlefield as it is seen: the land, the strongholds, everyone on it,
## the camera and the effects. It reads the simulation and never changes it.
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")
const Crags = preload("res://scripts/presentation/world/crags.gd")
const Ramparts = preload("res://scripts/presentation/world/ramparts.gd")
const Town = preload("res://scripts/presentation/world/town.gd")
const Lamps = preload("res://scripts/presentation/battle/lamps.gd")
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const CrowdView = preload("res://scripts/presentation/battle/crowd_view.gd")
const Detail = preload("res://scripts/presentation/world/detail.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Warnings = preload("res://scripts/presentation/battle/warnings.gd")
const Drums = preload("res://scripts/presentation/battle/drums.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const Pairs = preload("res://scripts/rules/battle/pairs.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")
const WaveView = preload("res://scripts/presentation/battle/wave_view.gd")
const Drowned = preload("res://scripts/presentation/world/drowned.gd")
const BellView = preload("res://scripts/presentation/battle/bell_view.gd")
const MirrorView = preload("res://scripts/presentation/battle/mirror_view.gd")
const HoldView = preload("res://scripts/presentation/battle/hold_view.gd")
const Marsh = preload("res://scripts/presentation/world/marsh.gd")
const Tombs = preload("res://scripts/presentation/world/tombs.gd")
const Clouds = preload("res://scripts/presentation/world/clouds.gd")
const GustView = preload("res://scripts/presentation/battle/gust_view.gd")
const VentView = preload("res://scripts/presentation/battle/vent_view.gd")
const PatchView = preload("res://scripts/presentation/battle/patch_view.gd")
const PropView = preload("res://scripts/presentation/battle/prop_view.gd")
const PostView = preload("res://scripts/presentation/battle/post_view.gd")
const FindView = preload("res://scripts/presentation/battle/find_view.gd")
const PetalView = preload("res://scripts/presentation/battle/petal_view.gd")
const StormView = preload("res://scripts/presentation/battle/storm_view.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const RING_TONE := Color("fff0c0")
const Shake = preload("res://addons/hatchery/fx/shake.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Layout = preload("res://scripts/rules/battle/layout.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")

const OURS := Color("7fb6ff")
const THEIRS := Color("e2493b")
## Seconds after the win before the dance begins: weapons lowered, sisters running in.
const DANCE_AT: float = 0.9
## Sisters this near run to her side to dance; any further off dance where they are.
const GATHER_REACH: float = 25.0
const GATHER_PACE: float = 12.0
## Seconds between two sparks struck by our soldiers.
const SPARK_GAP: float = 0.08

var sim: RefCounted
var camera := Camera3D.new()
var fx := Fx.new()
var crowd: CrowdView
var relief := preload("res://scripts/presentation/battle/relief_view.gd").new()
var juniors := preload("res://scripts/presentation/battle/junior_view.gd").new()
var bands := preload("res://scripts/presentation/battle/band_view.gd").new()
var _ring: MeshInstance3D
var _ring_seen: float = 0.0
var drums := Drums.new()
var waves := WaveView.new()
var struck := preload("res://scripts/presentation/battle/struck_view.gd").new()
var brush := preload("res://scripts/presentation/battle/brush_view.gd").new()
var patches := PatchView.new()
var vents := VentView.new()
var wind := GustView.new()
var bells := BellView.new()
var hold := HoldView.new()
var mirror := MirrorView.new()
var props := PropView.new()
var petals := PetalView.new()
var posts := PostView.new()
var finds := FindView.new()
## What is seen of a land that is dark.
var lamps := Lamps.new()
var storm: StormView
var shake := Shake.new(4)
## What sinks when it comes between her and the eye.
var clear := ClearView.new()
var yaw: float = 0.0
var pitch: float = -0.36
var distance: float = 8.2
## 0 with room to breathe, 1 in the thick of a hundred: the camera rises and
## draws back so the whole press of them is seen.
var press: float = 0.0
## How far the camera has leaned in on a finishing blow.
var lean: float = 0.0
## Slow circling after the battle is decided.
var ending: float = 0.0
## Fighter -> where she dances, once the battle is won.
var dancers: Dictionary = {}
var _dance_facing := 0.0

## Fighter -> Figure.
var _figures: Dictionary = {}
## Officer -> {hit index: {node, hit}}, the marks on the ground.
var _warnings: Dictionary = {}
var _camps: Array[Dictionary] = []
var _barrier: MeshInstance3D
var _focus := Vector3.ZERO
## When one of our soldiers last struck a spark.
var _sparked: float = -1.0
var _sun: DirectionalLight3D
## The slopes between the roads, where the ground is partly shut.
var _lie: Lie


func _init(battle: RefCounted) -> void:
	sim = battle
	name = "BattleView"


func _ready() -> void:
	var theme: String = sim.land.theme
	_sun = Scenery.light(self, theme)
	if sim.trial.is_empty():
		_build_land(theme)
	else:
		storm = StormView.new()
		add_child(storm)
		storm.build(sim, _sun)
	add_child(lamps)
	lamps.build(sim)
	add_child(posts)
	for index in sim.camps.size():
		_build_camp(index)
	posts.build_gates(sim, clear, _look("roof"))
	posts.build_sights(sim, clear)
	add_child(finds)
	finds.build(sim, clear)
	crowd = CrowdView.new(_look("cloth"), _look("trim"), sim.rules.company.rank)
	crowd.befriend(sim.friends)
	add_child(crowd)
	add_child(bands)
	add_child(juniors)
	add_child(fx)
	add_child(drums)
	add_child(waves)
	add_child(brush)
	add_child(struck)
	add_child(patches)
	add_child(vents)
	vents.build(sim)
	add_child(wind)
	wind.build(sim, _all_cloths(), _silk(_look("trim")), clear)
	add_child(bells)
	bells.build(sim, clear)
	add_child(hold)
	hold.build(sim, clear)
	add_child(relief)
	relief.build(sim)
	add_child(mirror)
	mirror.build(sim)
	add_child(props)
	props.build(sim)
	add_child(petals)
	camera.fov = 62.0
	camera.far = 260.0
	camera.current = true
	add_child(camera)
	Scenery.petals(camera, theme)
	_focus = Vector3(sim.hero.pos.x, 1.5, sim.hero.pos.y)
	draw_state(1.0, 0.016)


func _build_land(theme: String) -> void:
	var rounds: Array[Vector3] = []
	var paths: Array[Vector4] = []
	var last: Vector2 = sim.hero.pos
	for camp: Dictionary in sim.camps:
		if camp.kind == "band":
			continue
		rounds.append(Vector3(camp.pos.x, camp.pos.y, float(camp.radius)))
		if camp.optional:
			paths.append(Vector4(camp.pos.x, camp.pos.y, paths[0].z if not paths.is_empty() else 0.0, paths[0].w if not paths.is_empty() else 0.0))
			continue
		paths.append(Vector4(last.x, last.y, camp.pos.x, camp.pos.y))
		last = camp.pos
	var river := Vector2(sim.land.river[0], sim.land.river[1]) if sim.land.has("river") else Vector2.ZERO
	if sim.ground != null:
		# The slopes as they are with every gate open.
		_lie = Lie.new(sim.land, Lie.Ground.of(sim.land))
		paths.clear()
	Scenery.ground(self, theme, rounds, paths, sim.half, river, _lie)
	Scenery.peaks(self, theme, maxf(sim.half.x, sim.half.y))
	var taken: Array[Vector3] = rounds.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme)
	var rocks: Array = []
	for rock: Vector3 in sim.obstacles:
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rock.z, rock.z * 0.62, rock.z)), Vector3(rock.x, 0, rock.y)))
		taken.append(rock)
	for path in paths:
		for step in 9:
			var at: Vector2 = Vector2(path.x, path.y).lerp(Vector2(path.z, path.w), step / 8.0)
			taken.append(Vector3(at.x, at.y, 3.2))
	if river != Vector2.ZERO:
		for step in 26:
			var x: float = -sim.half.x - 8.0 + step * 4.2
			taken.append(Vector3(x, river.x + sin(x * 0.07) * 3.0, 4.6))
	var stones: MultiMeshInstance3D = Plants.plant(Scenery.THEMES[theme].get("edges", {}).get("rock", "rock"), rocks)
	add_child(stones)
	_watch_copies(stones, rocks, true)
	if sim.ground != null and sim.ground.shut == "street":
		var town := Town.new()
		town.build(self, _lie, sim.solids, clear)
		taken.append_array(town.taken)
	if theme == "lake" and _lie != null:
		Drowned.build(self, _lie, _look("roof"), clear)
	if not sim.front.is_empty():
		taken.append_array(HoldView.taken(sim.land))
	if theme == "marsh" and _lie != null:
		Marsh.build(self, _lie, _look("roof"), clear)
	if theme == "cloud" and _lie != null:
		Clouds.build(self, _lie, _look("roof"), clear)
	if theme == "moon" and _lie != null:
		Tombs.build(self, _lie, clear)
	if theme == "gorge" and _lie != null:
		taken.append_array(Crags.build(self, _lie, Scenery.colour(theme, "peaks"), clear))
	if _lie != null and sim.land.has("walls"):
		taken.append_array(Ramparts.build(self, sim.land, _lie, _look("roof"), clear))
	for patch: Array in Scenery.grow(self, theme, sim.half, taken, river, 110, _lie):
		_watch_copies(patch[0], patch[1], false)
	Landmarks.build(self, theme, sim.half, river, _lie)


## Measured from the mesh itself; a crown's outermost twigs hide nobody.
func _watch_copies(planted: MultiMeshInstance3D, places: Array, stays: bool) -> void:
	var box: AABB = planted.multimesh.mesh.get_aabb()
	clear.add_copies(planted.multimesh, places, Vector2.ONE * minf(box.size.x, box.size.z) * (0.5 if stays else 0.4), box.end.y, stays)


func _build_camp(index: int) -> void:
	var camp: Dictionary = sim.camps[index]
	var root := Node3D.new()
	root.position = Vector3(camp.pos.x, 0, camp.pos.y)
	add_child(root)
	var cloths: Array[ShaderMaterial] = []
	if camp.kind == "band":
		_camps.append({"root": root, "cloths": cloths, "edge": null, "taken": false})
		return
	var wide: float = camp.radius
	var post: bool = camp.kind == "outpost"
	for step in 2 if post else 6:
		var angle: float = TAU * (step + 0.5) / (2.0 if post else 6.0)
		var banner: Array[MeshInstance3D] = Buildings.banner(4.6)
		banner[0].position = Vector3(sin(angle), 0, cos(angle)) * wide
		root.add_child(banner[0])
		clear.add(banner[0], Vector2(1.2, 0.3), 4.8, false)
		var silk: ShaderMaterial = _silk(_look("cloth"))
		banner[1].material_override = silk
		cloths.append(silk)
	var back := Vector3(0, 0, -wide - 3.5)
	var roof: Color = _look("roof")
	if post:
		posts.build_tower(root, clear, wide, roof)
	elif camp.kind == "seat":
		var keep: MeshInstance3D = Buildings.hall(12.0, 7.0, 4.2, roof, false, int(sim.land.look.storeys))
		keep.position = back + Vector3(0, 0, -3.0)
		root.add_child(keep)
		clear.add(keep, Vector2(6.0, 3.5), keep.get_aabb().end.y, true)
		_barrier = _shield()
		root.add_child(_barrier)
	elif camp.optional:
		var shrine: MeshInstance3D = Buildings.hall(5.0, 4.2, 3.0, roof, false)
		shrine.position = back
		root.add_child(shrine)
		clear.add(shrine, Vector2(2.5, 2.1), shrine.get_aabb().end.y, true)
	else:
		var gate: MeshInstance3D = Buildings.gate(6.5, 4.6, roof)
		gate.position = back + Vector3(0, 0, 2.5)
		root.add_child(gate)
		clear.add(gate, Vector2(4.2, 1.1), gate.get_aabb().end.y, false)
	for at: Vector2 in [] if post or not sim.climb.is_empty() else Layout.tents(sim, camp):
		var side: float = signf(at.x - camp.pos.x)
		var tent: MeshInstance3D = Buildings.tent(_look("cloth"))
		tent.position = Vector3(at.x - camp.pos.x, 0, at.y - camp.pos.y)
		tent.rotation.y = -side * 1.2
		root.add_child(tent)
		clear.add(tent, Vector2(1.9, 1.9), tent.get_aabb().end.y, true)
	for side: float in [] if post else [-1.0, 1.0]:
		var lamp: MeshInstance3D = Buildings.lantern()
		lamp.position = Vector3(side * 3.2, 0, wide + 0.6)
		root.add_child(lamp)
		clear.add(lamp, Vector2(0.4, 0.4), 1.7, false)
	var rack: MeshInstance3D = Buildings.rack()
	rack.position = Vector3(wide * 0.7, 0, -wide * 0.95)
	root.add_child(rack)
	clear.add(rack, Vector2(1.1, 0.3), 2.2, false)
	var edge := MeshInstance3D.new()
	edge.mesh = Fx.sector(wide - 0.25, wide, 360.0)
	var mark := StandardMaterial3D.new()
	mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.albedo_color = Color(THEIRS, 0.75)
	edge.material_override = mark
	edge.position.y = 0.05
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(edge)
	_camps.append({"root": root, "cloths": cloths, "edge": mark, "taken": false})


## A colour of the land's own: of its people's cloth, their trim or their roofs.
## The summit has neither people nor roofs.
func _look(key: String) -> Color:
	return Color(sim.land.get("look", {}).get(key, "808080"))


func _all_cloths() -> Array:
	var found: Array = []
	for camp: Dictionary in _camps:
		found.append_array(camp.get("cloths", []))
	return found


static func _silk(colour: Color) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = preload("res://scripts/presentation/shaders/banner.gdshader")
	made.set_shader_parameter("tint", Color(colour, 0.92))
	made.set_shader_parameter("gust", 0.16)
	return made


static func _shield() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 2.6
	dome.height = 5.2
	node.mesh = dome
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_color = Color("ffb13d", 0.16)
	paint.rim_enabled = true
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# --- Every frame --------------------------------------------------------------

func figure_of(one: Fighter) -> Figure:
	if not _figures.has(one):
		var look: Dictionary = one.info.look if one.team == Fighter.OURS else Catalog.look_of(one.info)
		var weapon: String = one.info.weapon
		var made := Figure.new(look, weapon, int(one.stats.get("realm", 0)), int(one.stats.get("grade", 0)), int(one.stats.get("cue", 0)), Edges.place(one.disciple, one.stats.get("edge", "")))
		made.scale = Vector3.ONE * (1.06 if one.disciple != "" else float(one.info.scale))
		if one.team == Fighter.OURS:
			made.carry_light()
		add_child(made)
		_figures[one] = made
	return _figures[one]


func draw_state(blend: float, delta: float) -> void:
	for one: Fighter in sim.fighters:
		if not one.info.has("heart"):
			_draw_fighter(one, blend, delta)
	if sim.ward != null:
		_draw_fighter(sim.ward, blend, delta)
	if storm != null:
		storm.show_state(sim, fx, delta)
		for one: Fighter in _figures:
			_figures[one].visible = sim.fighters.has(one)
	mirror.show_state(sim, figure_of, delta)
	if _barrier != null:
		_barrier.visible = sim.commander.shielded
		_barrier.global_position = figure_of(sim.commander).global_position + Vector3(0, 1.2, 0)
		_barrier.rotation.y += delta
	fx.advance(delta)
	_draw_ring(delta)
	drums.show_state(sim, blend, delta)
	waves.show_state(sim)
	brush.show_state(sim, camera)
	struck.show_state(sim, fx, delta)
	patches.show_state(sim, fx, delta)
	vents.show_state(sim, delta)
	wind.show_state(sim, delta)
	bells.show_state(sim, delta)
	hold.show_state(sim, delta)
	relief.show_state(sim, delta)
	props.show_state(sim, delta)
	petals.show_state(sim, blend, delta)
	posts.show_state(sim, delta)
	finds.show_state(sim, delta)
	lamps.show_state(blend, delta)
	_aim_camera(blend, delta)
	clear.update(sim.hero.prev.lerp(sim.hero.pos, blend), camera.position, delta)
	# After the camera has moved: only those it sees are drawn.
	bands.show_state(sim, blend)
	juniors.show_state(sim, blend, delta, ending if not dancers.is_empty() else 0.0)
	crowd.show_state(sim, blend, Fx.TONES, camera, ending if not dancers.is_empty() else 0.0)


func _draw_fighter(one: Fighter, blend: float, delta: float) -> void:
	var body: Figure = figure_of(one)
	if dancers.has(one):
		_draw_dancer(one, body, delta)
		return
	var at: Vector2 = one.prev.lerp(one.pos, blend)
	body.position = Vector3(at.x, 0, at.y)
	body.rotation.y = lerp_angle(body.rotation.y, atan2(one.dir.x, one.dir.y), 1.0 - exp(-22.0 * delta))
	match one.state:
		"attack":
			var hits: Array = one.move.hits
			var floats: bool = one.move_kind == "secret"
			body.strike(one.move.pose, one.time, maxf(float(hits[0].at), 0.05), float(one.move.t), floats)
		"windup":
			body.hold_windup(one.move.pose, one.time / float(one.move.windup))
		"dodge":
			body.hold(body.Poses.DODGE, 30.0)
		"hurt":
			body.hold(body.Poses.HURT, 30.0)
		"stunned":
			body.hold(body.Poses.STUNNED, 9.0)
		"thrown":
			body.hold(body.Poses.HURT, 30.0)
			body.position.y = sin(clampf(one.time / 0.5, 0.0, 1.0) * PI) * 1.1
		"yielded", "struck":
			body.hold_kneel()
		"turning":
			# Drawn in, then thrown wide open.
			if one.time < 0.45:
				body.hold(body.Poses.STUNNED, 12.0)
			else:
				body.hold(body.Poses.STRIKE.cast, 16.0)
		"bow":
			body.hold(body.Poses.BOW, 7.0)
		"free" when one == sim.ward and sim.way.hiding:
			body.hold_kneel()
		"down":
			body.hold_down()
		_:
			body.hold_walk(one.velocity.length(), delta, false, false, one.lightness > 0.4)
	body.position.y += mirror.depth(one)
	if one.info.has("shade"):
		body.tint(Color(0.72, 0.74, 1.0, 0.72 + 0.1 * sin(sim.clock * 3.0)))
	elif one.state == "struck":
		body.tint(Color(Fx.TONES.ink, 0.9))
	elif one.chill > 0.0:
		body.tint(Color(0.55, 0.85, 1.0, 0.4))
	elif one.burn > 0.0:
		body.tint(Color(1.0, 0.45, 0.15, 0.3))
	elif one.turned and one.standing():
		body.tint(Color(_second_tone(one), 0.2 + 0.1 * sin(sim.clock * 6.0)))
	else:
		body.tint(MirrorView.PALE if one.info.has("water") else Color(0, 0, 0, 0))
	body.advance(delta)
	_draw_warning(one, body)


## The ground of a duel, drawn for as long as it is fought.
func _draw_ring(delta: float) -> void:
	if _ring == null:
		if sim.duel.is_empty():
			return
		_ring = MeshInstance3D.new()
		_ring.mesh = Fx.sector(float(sim.duel.radius) - 0.18, float(sim.duel.radius), 360.0)
		_ring.material_override = Fx._paint(Fx.DECAL, {"tone": RING_TONE, "fill": 1.0, "alpha": 0.0})
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	if not sim.duel.is_empty():
		_ring.position = Vector3(sim.duel.middle.x, 0.07, sim.duel.middle.y)
	_ring_seen = move_toward(_ring_seen, 0.0 if sim.duel.is_empty() else 0.9, delta * 1.5)
	_ring.visible = _ring_seen > 0.0
	_ring.material_override.set_shader_parameter("alpha", _ring_seen)


## The colour of a commander's second half: of the element, if one is borrowed.
static func _second_tone(one: Fighter) -> Color:
	return Fx.TONES[one.element] if one.info.second.get("borrows", false) else Color(one.info.second.tint)


## Every disciple on the winning side, one who has just yielded to it included,
## with the sisters either side of the leader as the camera sees them.
func _gather_dancers() -> void:
	_dance_facing = yaw
	dancers[sim.hero] = sim.hero.pos
	var side: float = 1.0
	for one: Fighter in sim.fighters:
		var ours: bool = one.team == Fighter.OURS and one.standing()
		if one.is_hero or one.disciple == "" or not (ours or one.state == "yielded"):
			continue
		dancers[one] = one.pos
		if one.pos.distance_to(sim.hero.pos) > GATHER_REACH:
			continue
		var spot: Vector2 = sim.hero.pos + to_field(Vector2(side * 2.7, -0.7))
		if _open_ground(spot):
			dancers[one] = spot
			side = -side if side > 0.0 else -side + 1.0


func _open_ground(at: Vector2) -> bool:
	for solid: Vector3 in sim.solids:
		if at.distance_to(Vector2(solid.x, solid.y)) < solid.z + 0.5:
			return false
	return true


func _draw_dancer(one: Fighter, body: Figure, delta: float) -> void:
	var spot := Vector3(dancers[one].x, 0, dancers[one].y)
	var way: Vector3 = spot - body.position
	# Hold the line of the stage. Following the camera here would drag both feet.
	var facing: float = _dance_facing
	if way.length() > 0.05:
		body.position = body.position.move_toward(spot, GATHER_PACE * delta)
		facing = atan2(way.x, way.z)
		body.hold_walk(7.0, delta)
	elif ending < DANCE_AT - (.22 if body.actor != null else 0.0):
		body.hold_walk(0.0, delta)
	else:
		# Begin blending out of guard on the pickup, before the weight shifts.
		body.hold_dance(Catalog.disciple(one.disciple).dance, ending - DANCE_AT)
	body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-9.0 * delta))
	body.tint(Color(0, 0, 0, 0))
	body.advance(delta)


## A mark for every hit of an officer's move still to come.
func _draw_warning(one: Fighter, body: Figure) -> void:
	var shown: Dictionary = _warnings.get_or_add(one, {})
	var coming: Array[Dictionary] = Warnings.marks(one)
	for index: int in shown.keys():
		if not coming.any(func(mark: Dictionary) -> bool: return mark.index == index and shown[index].hit == mark.hit):
			shown[index].node.queue_free()
			shown.erase(index)
	for mark in coming:
		if not shown.has(mark.index):
			shown[mark.index] = {"node": fx.warning(mark.hit), "hit": mark.hit}
		var node: MeshInstance3D = shown[mark.index].node
		var at: Vector2 = mark.pos - one.pos
		node.position = body.position + Vector3(at.x, 0.07 + 0.01 * int(mark.index), at.y)
		node.rotation.y = atan2(mark.dir.x, mark.dir.y)
		var paint: ShaderMaterial = node.material_override
		paint.set_shader_parameter("fill", mark.fill)
		paint.set_shader_parameter("alpha", mark.alpha)


func _aim_camera(blend: float, delta: float) -> void:
	var at: Vector2 = sim.hero.prev.lerp(sim.hero.pos, blend)
	var want := Vector3(at.x, 1.5, at.y)
	# Carried across the land, she is found again at once.
	_focus = want if _focus.distance_to(want) > 20.0 else _focus.lerp(want, 1.0 - exp(-14.0 * delta))
	if ending > 0.0:
		ending += delta
		if dancers.is_empty():
			yaw += delta * .25
			distance = lerpf(distance, 5.2, 1.0 - exp(-1.5 * delta))
			pitch = lerpf(pitch, -.12, 1.0 - exp(-1.5 * delta))
		else:
			# Come down to the dancers and leave space for the high sweep.
			yaw += delta * .115 * cos(ending * .9)
			var stand_off := 5.9 if dancers.size() > 3 else 4.31
			distance = lerpf(distance, stand_off, 1.0 - exp(-2.45 * delta))
			pitch = lerpf(pitch, -.085, 1.0 - exp(-2.2 * delta))
	elif sim.locked != null:
		var apart: Vector2 = sim.locked.pos - at
		if apart.length() > 1.0:
			yaw = lerp_angle(yaw, atan2(-apart.x, -apart.y), 1.0 - exp(-5.0 * delta))
	var about: int = 0
	for one in sim.soldiers_near(at, 13.0):
		about += one.team
	press = lerpf(press, clampf((about - 25) / 65.0, 0.0, 1.0) if ending <= 0.0 else 0.0, 1.0 - exp(-1.6 * delta))
	var finishing: bool = sim.hero.state == "attack" and sim.hero.move_kind == "finish"
	lean = lerpf(lean, 1.0 if finishing else 0.0, 1.0 - exp(-(9.0 if finishing else 3.0) * delta))
	var far: float = (distance + press * 6.0) * (1.0 - 0.42 * lean)
	shake.step(delta)
	var turn := Basis.from_euler(Vector3(maxf(pitch - press * 0.3 * (1.0 - lean), -1.25), yaw, 0))
	camera.basis = turn
	camera.position = _focus + turn.z * far + turn.x * 0.3 + Vector3(0, 0.35, 0)
	if not dancers.is_empty():
		camera.position -= (turn.x * .3 + Vector3.UP * .44) * smoothstep(0, 1.32, ending)
	camera.position.y = maxf(camera.position.y, 0.5 if _lie == null else 0.6 + _lie.rise(Vector2(camera.position.x, camera.position.z)))
	camera.h_offset = shake.offset.x * 0.02
	camera.v_offset = shake.offset.y * 0.02
	_sun.directional_shadow_max_distance = Detail.reach(42.0) + far


## A steering push (right, down) turned into a battlefield direction.
func to_field(push: Vector2) -> Vector2:
	var right: Vector3 = Basis(Vector3.UP, yaw).x
	var back: Vector3 = Basis(Vector3.UP, yaw).z
	return Vector2(right.x, right.z) * push.x + Vector2(back.x, back.z) * push.y


# --- Events -------------------------------------------------------------------

## Shows one simulation event.
func react(event: Dictionary) -> void:
	match event.kind:
		"release":
			_show_hit(event)
		"hit":
			if event.who != null:
				if not event.who.info.has("heart"):
					figure_of(event.who).flash()
				fx.spark(event.pos, event.element, true)
			elif event.big or randf() < 0.5:
				fx.spark(event.pos, event.element, event.big)
			if event.big and event.by.is_hero:
				shake.add(0.07)
		"hurt":
			figure_of(sim.hero).flash()
			shake.add(0.4 if event.big else 0.14)
		"finish":
			fx.pillar(event.who.pos, Fx.TONES[sim.hero.element], 1.2, 0.9)
			fx.ring(event.who.pos, 7.0, Color("fff3c9"), 0.5)
			shake.add(0.6)
		"mended", "remedy":
			fx.pillar(event.pos, Color("a8e6b0"), 1.2, 0.9)
		"riposte":
			fx.ring(event.pos, 2.4, Fx.TONES[sim.hero.element], 0.3)
		"reaction":
			_show_reaction(event)
		"prop":
			fx.burst(event.pos, event.radius, "fire")
			fx.ring(event.pos, event.radius * 1.25, Fx.TONES.fire, 0.5)
			if event.what == "jar":
				fx.burst(event.pos, event.radius * 0.5, "fire")
				fx.pillar(event.pos, Fx.TONES.fire, 1.4, 0.7)
				shake.add(0.5)
		"vent":
			vents.burst(event.pos, sim)
			if event.pos.distance_to(sim.hero.pos) < 24.0:
				fx.burst(event.pos, event.radius, "fire")
				shake.add(0.1)
		"gust":
			if Gust.open_to(sim, sim.hero.pos):
				shake.add(0.25)
		"blown_off":
			fx.burst(event.from, 2.0, "wind")
			fx.ring(event.pos, 3.0, Fx.TONES.wind, 0.6)
			shake.add(0.5)
		"bell_struck":
			bells.struck(event.pos, sim)
			fx.spark(event.pos, "none", event.big)
			if event.by.is_hero:
				shake.add(0.08)
		"toll":
			for step in 3:
				fx.ring(event.pos, 9.0 + step * 6.0, BellView.TONE, 0.7 + step * 0.4, 0.8)
		"bell_broken":
			bells.broken(event.pos, sim)
			fx.pillar(event.pos, BellView.TONE, 2.0, 1.4)
			shake.add(0.7)
		"drained":
			fx.ring(event.pos, 2.2, BellView.TONE, 0.6)
		"tithed":
			fx.ring(event.who.pos, 2.4, BellView.TONE, 0.5)
		"washed":
			fx.ring(event.pos, 2.9, Fx.TONES[event.element], 0.4)
		"thrown_down":
			fx.burst(event.pos, 1.0, "steam" if event.how == "river" else "wind" if event.how == "cloud" else "none")
		"bloom", "bloom_lost":
			fx.ring(sim.hero.pos, 3.4, Fx.TONES[sim.hero.element] if event.kind == "bloom" else Color("9a8f9a"), 0.5)
		"bolt":
			storm.bolt(fx, event.pos, event.radius)
			shake.add(0.12)
		"storm":
			fx.ring(Vector2.ZERO, sim.summit, StormView.TONE, 1.2)
		"heart_down", "heart_up":
			var spot: Vector2 = event.who.pos if event.has("who") else event.pos
			fx.pillar(spot, StormView.TONE, 2.2, 1.2)
			fx.ring(spot, 6.0, StormView.TONE, 0.6)
			shake.add(0.5)
		"shade":
			fx.pillar(event.who.pos, Color("dfe4ff"), 1.8, 1.4)
			fx.ring(event.who.pos, 3.6, Color("dfe4ff"), 0.7)
		"wave":
			shake.add(0.25)
		"second":
			var tone: Color = _second_tone(event.who)
			fx.pillar(event.who.pos, tone, 2.2, 1.6)
			for step in 3:
				fx.ring(event.who.pos, float(sim.rules.second.radius) * (0.6 + step * 0.35), tone, 0.5 + step * 0.25)
			shake.add(0.8)
		"struck", "restored":
			fx.burst(event.who.pos, 2.2, "ink" if event.kind == "struck" else event.who.element)
			fx.ring(event.who.pos, 4.0, Fx.TONES[event.who.element], 0.6)
		"bowed":
			fx.ring(sim.duel.middle, sim.duel.radius, RING_TONE, 0.9)
		"called":
			fx.ring(event.who.pos, 2.4, Fx.TONES[event.who.element], 0.35)
		"changed":
			fx.ring(event.who.pos, 4.0, Fx.TONES[event.who.element], 0.5)
			fx.pillar(event.who.pos, Color(event.who.info.look.glow), 0.9, 0.8)
		"warded":
			fx.spark(event.pos, "none", false)
		"charge", "followed":
			# A whole company strikes at once: a few sparks tell it, and leave room for hers.
			if sim.clock - _sparked >= SPARK_GAP or sim.clock < _sparked:
				_sparked = sim.clock
				fx.spark(event.pos, "thunder" if event.kind == "followed" else "none", event.kind == "charge")
		"drum_silenced":
			fx.ring(event.pos, float(sim.rules.drum.radius), Drums.TONE, 0.6)
		"turned":
			fx.spark(event.pos, "none", event.back)
		"perfect":
			fx.ring(event.pos, 3.0, Color("fff3c9"), 0.4)
		"burst":
			fx.burst(event.pos, event.radius, event.element)
		"blocked":
			fx.spark(event.who.pos, "fire", true)
		"stunned":
			fx.ring(event.who.pos, 2.6, Color("ffe08a"), 0.5)
			shake.add(0.25)
		"cast":
			fx.ring(sim.hero.pos, 4.0 if event.what == "art" else 8.0, Fx.TONES[sim.hero.element], 0.6)
		"captured":
			take_camp(event.camp)
		"shield_down":
			fx.pillar(event.who.pos, Color("ffb13d"), 3.0, 2.2)
			shake.add(0.5)
		"yielded", "beaten":
			fx.pillar(event.who.pos, Color("fff3c9"), 1.4, 1.4)
			shake.add(0.5)
		"won":
			_gather_dancers()
		"rescued":
			fx.pillar(event.who.pos, Color(event.who.info.look.glow), 2.0, 2.4)


## Each meeting of two elements has a look of its own.
func _show_reaction(event: Dictionary) -> void:
	match event.what:
		"leap":
			if event.path.size() > 1:
				fx.leap(event.path, Color("8f5cff"))
			for at: Vector2 in event.path:
				fx.burst(at, 0.9, "thunder")
		"steam":
			fx.burst(event.pos, event.radius, "steam")
			fx.ring(event.pos, event.radius * 1.2, Color.WHITE, 0.5, 0.6)
		"spread":
			fx.burst(event.pos, event.radius, "fire")
			fx.ring(event.pos, event.radius * 1.3, Fx.TONES.wind, 0.5)
		"shatter":
			for step in 3:
				fx.burst(event.pos + event.dir * (1.5 + step * 2.0), 1.0 + step * 0.5, "frost")
			fx.slash(event.pos, event.dir, event.radius, 110.0, "slash_r", "frost", 0.35)
	shake.add(0.16)


func take_camp(index: int) -> void:
	var camp: Dictionary = _camps[index]
	camp.taken = true
	for silk: ShaderMaterial in camp.cloths:
		silk.set_shader_parameter("tint", Color(Color("4f86d9"), 0.92))
	camp.edge.albedo_color = Color(OURS, 0.75)
	fx.pillar(sim.camps[index].pos, OURS, 4.0, 2.6)
	fx.ring(sim.camps[index].pos, sim.camps[index].radius, OURS, 1.0)


func _show_hit(event: Dictionary) -> void:
	var one: Fighter = event.who
	var hit: Dictionary = event.hit
	var element: String = Pairs.element(one, hit) if hit.get("element", false) else "none"
	var reach: float = event.reach
	match hit.shape:
		"arc":
			fx.slash(one.pos, one.dir, float(hit.range) * reach, float(hit.angle), event.pose, element)
			if element != "none":
				var middle: Vector2 = one.pos + one.dir * float(hit.range) * reach * 0.55
				fx.burst(middle, float(hit.range) * reach * 0.42, element)
		"line":
			fx.thrust(one.pos, one.dir, float(hit.range) * reach, float(hit.width), element)
			if element != "none":
				for step in 3:
					fx.burst(one.pos + one.dir * float(hit.range) * (0.35 + step * 0.3), 1.1, element)
		"circle":
			var middle: Vector2 = one.pos + one.dir * float(hit.ahead)
			var wide: float = float(hit.radius) * reach
			if event.pose == "spin" or event.pose == "slash_r":
				fx.slash(one.pos, one.dir, wide, 340.0, "spin", element, 0.34)
			elif event.pose in ["rise", "overhead"]:
				fx.slash(one.pos, one.dir, 3.4, 170.0, event.pose, element)
			fx.ring(middle, wide, Fx.TONES[element], 0.42)
			if element != "none":
				fx.burst(middle, wide, element)
			if event.what != "light" and one.is_hero:
				shake.add(0.3 if event.what == "secret" else 0.16)
		"stroke":
			var from: Vector2 = Strokes.from(one, hit)
			var to: Vector2 = Strokes.to(one, hit)
			fx.thrust(from, from.direction_to(to), from.distance_to(to), float(hit.width) * 1.6, "ink")
			shake.add(0.2)
		"bolt":
			if event.pose in ["slash_r", "slash_l"]:
				fx.slash(one.pos, one.dir, 1.9, 130.0, event.pose, one.element if one.team == Fighter.OURS else "none")
