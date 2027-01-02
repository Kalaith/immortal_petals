extends Node3D
## What the eye gets from a blow: sweeps, rings, ice, fire, wind and lightning,
## what flies off and what stays on the ground, warnings and pillars of light.
## Each effect is a node that plays itself out and is freed. Which attack is shown
## by which of them is decided in spells.gd; the meshes are in spell_shapes.gd.
const SLASH: Shader = preload("res://scripts/presentation/shaders/slash.gdshader")
const DECAL: Shader = preload("res://scripts/presentation/shaders/decal.gdshader")
const BURST: Shader = preload("res://scripts/presentation/shaders/burst.gdshader")
const FLAMES: Shader = preload("res://scripts/presentation/shaders/flames.gdshader")
const MOTES: Shader = preload("res://scripts/presentation/shaders/motes.gdshader")
const SCAR: Shader = preload("res://scripts/presentation/shaders/scar.gdshader")
const STREAMER: Shader = preload("res://scripts/presentation/shaders/streamer.gdshader")
const FIREBIRD: Shader = preload("res://scripts/presentation/shaders/firebird.gdshader")
const MAPS: Dictionary = {
	SLASH: {
		"slash_brush": preload("res://assets/textures/spells/slash_brush.png"),
		"slash_wisps": preload("res://assets/textures/spells/slash_wisps.png"),
		"noise_brush": preload("res://assets/textures/spells/noise_brush.png"),
		"ink_stroke": preload("res://assets/textures/spells/ink_stroke.png"),
	},
	FLAMES: {
		"flame_sheet": preload("res://assets/textures/spells/flame_sheet.png"),
		"noise_erode": preload("res://assets/textures/spells/noise_erode.png"),
	},
	MOTES: {
		"motes_sheet": preload("res://assets/textures/spells/motes_sheet.png"),
		"dust_puffs": preload("res://assets/textures/spells/dust_puffs.png"),
		"hit_star": preload("res://assets/textures/spells/hit_star.png"),
	},
	SCAR: {
		"noise_erode": preload("res://assets/textures/spells/noise_erode.png"),
	},
	STREAMER: {
		"slash_wisps": preload("res://assets/textures/spells/slash_wisps.png"),
		"lightning_strip": preload("res://assets/textures/spells/lightning_strip.png"),
		"noise_flow": preload("res://assets/textures/spells/noise_flow.png"),
	},
	BURST: {
		"ice_facets": preload("res://assets/textures/spells/ice_facets.png"),
		"lotus_petal": preload("res://assets/textures/spells/lotus_petal.png"),
	},
	FIREBIRD: {
		"firebird_body": preload("res://assets/textures/spells/firebird_body.png"),
		"firebird_wing": preload("res://assets/textures/spells/firebird_wing.png"),
	},
}
const GROUND: Array[Texture2D] = [
	preload("res://assets/textures/spells/ground_cracks.png"),
	preload("res://assets/textures/spells/ground_frost.png"),
	preload("res://assets/textures/spells/ground_scorch.png"),
	preload("res://assets/textures/spells/ground_wind.png"),
	preload("res://assets/textures/spells/ground_lightning.png"),
]
const CIRCLES: Dictionary = {
	"frost": preload("res://assets/textures/spells/circle_frost.png"),
	"fire": preload("res://assets/textures/spells/circle_fire.png"),
	"wind": preload("res://assets/textures/spells/circle_wind.png"),
	"thunder": preload("res://assets/textures/spells/circle_thunder.png"),
}

const Instances = preload("res://addons/hatchery/draw/instances.gd")
const Shapes = preload("res://scripts/presentation/battle/spell_shapes.gd")
const Detail = preload("res://scripts/presentation/world/detail.gd")

## "foe" is a plain blow of theirs: never the colour of one of ours.
const TONES: Dictionary = {
	"none": Color("fff1d0"), "frost": Color("86d2ff"), "fire": Color("ff7a2a"), "wind": Color("7df0b4"), "thunder": Color("a882ff"), "earth": Color("df8634"),
	"steam": Color("dfeef2"), "ink": Color("2a2138"), "foe": Color("ff8660"),
}
const CORES: Dictionary = {
	"none": Color("ffffff"), "frost": Color("f2fbff"), "fire": Color("ffe27a"), "wind": Color("f1ffe6"), "thunder": Color("f8f2ff"), "earth": Color("ffe6a2"),
	"steam": Color("ffffff"), "ink": Color("6a5f8c"), "foe": Color("fff0dc"),
}
## The side of a piece of ice that is turned from the light.
const DEEP := Color("62a6e0")
const DUST := Color("b9a58a")
## The numbers the shaders know an element's sweep and its mark on the ground by.
const SWEEPS: Dictionary = {"frost": 1, "fire": 2, "wind": 3, "thunder": 4, "earth": 0, "ink": 5}
const SCARS: Dictionary = {"none": 0, "foe": 0, "frost": 1, "fire": 2, "wind": 3, "thunder": 4, "earth": 0}
const CIRCLE: int = 5
enum {STREAK, PETAL, SNOW, EMBER, LEAF, PUFF, RAIN}
## Never more than this many at once; the oldest give way, small ones first.
const MOST: int = 72
## Different handfuls of sparks that hits choose from.
const HANDFULS: int = 5

static var _sparks: Dictionary = {}
var _playing: Array[Dictionary] = []


## Runs `step(share)` on `node` for `life` seconds, then frees it.
func _play(node: Node3D, life: float, step: Callable, small: bool = false) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	step.call(0.0)
	_playing.append({"node": node, "life": life, "age": 0.0, "step": step, "small": small})
	if _playing.size() > MOST:
		var gone: int = maxi(_playing.find_custom(func(one: Dictionary) -> bool: return one.small), 0)
		_playing[gone].node.queue_free()
		_playing.remove_at(gone)


func advance(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for one in _playing:
		one.age += delta
		if one.age >= one.life:
			one.node.queue_free()
			continue
		one.step.call(one.age / one.life)
		kept.append(one)
	_playing = kept


static func _paint(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	values.merge(MAPS.get(shader, {}))
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	return made


static func sector(inner: float, outer: float, angle: float) -> ArrayMesh:
	return Shapes.sector(inner, outer, angle)


static func strip(long: float, wide: float) -> ArrayMesh:
	return Shapes.strip(long, wide)


static func _at(pos: Vector2, high: float) -> Vector3:
	return Vector3(pos.x, high, pos.y)


static func _facing(dir: Vector2) -> float:
	return atan2(dir.x, dir.y)


## A weapon's sweep. `pose` tips and turns it to match the body; `grows` carries
## it outwards as it goes, for one that leaves the blade.
func slash(pos: Vector2, dir: Vector2, reach: float, angle: float, pose: String, element: String, life: float = 0.3, high: float = 1.15, grows: float = 0.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = sector(reach * 0.36, reach, angle)
	var paint: ShaderMaterial = _paint(SLASH, {"tone": TONES[element], "core": CORES[element], "kind": SWEEPS.get(element, 0), "strength": 1.25, "stretch": deg_to_rad(angle) * 1.6})
	node.material_override = paint
	node.position = _at(pos, high)
	node.rotation.y = _facing(dir)
	match pose:
		"slash_l":
			node.scale.x = -1.0
			node.rotation.z = -0.18
		"slash_r", "spin":
			node.rotation.z = 0.18
		"rise", "overhead":
			node.rotate_object_local(Vector3.BACK, PI * 0.5)
			if pose == "overhead":
				node.scale.x = -1.0
	var full: Vector3 = node.scale
	_play(node, life, func(share: float) -> void:
		paint.set_shader_parameter("age", share)
		if grows > 0.0:
			node.scale = full * (1.0 - grows + grows * sqrt(share)))


## A thrust: a long bright needle, in two blades that cross.
func thrust(pos: Vector2, dir: Vector2, reach: float, wide: float, element: String) -> void:
	for tilt: float in [0.0, PI * 0.5]:
		var node := MeshInstance3D.new()
		node.mesh = Shapes.needle()
		var paint: ShaderMaterial = _paint(SLASH, {"tone": TONES[element], "core": CORES[element], "kind": SWEEPS.get(element, 0), "strength": 1.3, "stretch": reach * 0.6})
		node.material_override = paint
		node.position = _at(pos + dir * 0.4, 1.15)
		node.rotation.y = _facing(dir)
		node.rotate_object_local(Vector3.BACK, tilt)
		_play(node, 0.28, func(share: float) -> void:
			node.scale = Vector3(wide * (0.85 if tilt == 0.0 else 0.5) * (1.0 - share * share), 1.0, reach * minf(share * 4.0 + 0.3, 1.0))
			paint.set_shader_parameter("age", 0.5 + share * 0.5))


## A ring running out along the ground; backwards, it closes in.
func ring(pos: Vector2, radius: float, tone: Color, life: float = 0.45, high: float = 0.08, inwards: bool = false) -> void:
	var node := MeshInstance3D.new()
	node.mesh = sector(0.0, 1.0, 360.0)
	var paint: ShaderMaterial = _paint(DECAL, {"tone": tone})
	node.material_override = paint
	node.position = _at(pos, high)
	node.scale = Vector3(radius, 1.0, radius)
	_play(node, life, func(share: float) -> void:
		paint.set_shader_parameter("wave", 0.15 + 0.85 * (1.0 - share * share if inwards else 1.0 - pow(1.0 - share, 2.5)))
		paint.set_shader_parameter("alpha", 1.0 - share * share))


## What stays on the ground for a moment: cracks, frost, ash, a wind's track or
## lightning's. `angle` in degrees about `dir` for a blow that did not go all round.
func scar(pos: Vector2, radius: float, element: String, life: float = 1.3, dir: Vector2 = Vector2.DOWN, angle: float = 360.0) -> void:
	_mark(pos, radius, {"tone": Color("3b2c22") if SCARS.get(element, 0) == 0 else TONES[element], "core": CORES[element], "kind": SCARS.get(element, 0), "wide": deg_to_rad(angle)}, life, dir)


func _mark(pos: Vector2, radius: float, values: Dictionary, life: float, dir: Vector2, follow: RefCounted = null) -> void:
	var node := MeshInstance3D.new()
	node.mesh = sector(0.0, 1.0, 360.0)
	if values.kind != CIRCLE:
		values.mark = GROUND[values.kind]
	values.merge({"size": radius, "seed": randf()})
	var paint: ShaderMaterial = _paint(SCAR, values)
	node.material_override = paint
	node.position = _at(pos, randf_range(0.045, 0.06))
	node.scale = Vector3(radius, 1.0, radius)
	node.rotation.y = _facing(dir)
	# Under everything else that lies there.
	paint.render_priority = -1
	_play(node, life, func(share: float) -> void:
		paint.set_shader_parameter("age", share)
		if follow != null:
			node.position = Vector3(follow.pos.x, node.position.y, follow.pos.y))


## The circle a technique is cast from; it goes where its caster goes.
func circle(one: RefCounted, radius: float, element: String, life: float) -> void:
	_mark(one.pos, radius, {"tone": TONES[element], "core": CORES[element], "kind": CIRCLE, "mark": CIRCLES.get(element, CIRCLES.frost)}, life, Vector2.DOWN, one)


## A handful of small things in flight from a circle of `radius` round `at`.
## `how`: speed and rise (metres travelled), fall, size, long, swirl, pull, life,
## wait, high (how high they start), dir and angle (to throw them one way).
func scatter(at: Vector3, count: int, shape: int, tone: Color, core: Color, radius: float, how: Dictionary = {}) -> void:
	if Detail.simple:
		count = ceili(count * 0.5)
	var places: Array = []
	var throws := PackedColorArray()
	var size: float = how.get("size", 0.16)
	var speed: float = how.get("speed", 1.5)
	var dir: Vector2 = how.get("dir", Vector2.DOWN)
	var half: float = deg_to_rad(float(how.get("angle", 360.0))) * 0.5
	for i in count:
		var turn: float = _facing(dir) + half * (fposmod(i * 1.236068, 2.0) - 1.0)
		var out := Vector3(sin(turn), 0, cos(turn))
		var far: float = sqrt((i + 0.5) / count)
		var start: Vector3 = out * radius * far + Vector3.UP * randf() * float(how.get("high", 0.4))
		places.append(Transform3D(Basis.from_scale(Vector3.ONE * size * randf_range(0.6, 1.3)), start))
		var thrown: Vector3 = out * speed * randf_range(0.5, 1.2) + Vector3.UP * float(how.get("rise", 0.8)) * randf_range(0.5, 1.3)
		throws.append(Color(thrown.x, thrown.y, thrown.z, randf()))
	_fly(at, Instances.build(Shapes.mote(), places, [], throws), shape, tone, core, how, radius + speed + absf(float(how.get("rise", 0.8))) + float(how.get("high", 0.4)) + 1.0)


func _fly(at: Vector3, node: MultiMeshInstance3D, shape: int, tone: Color, core: Color, how: Dictionary, reach: float, small: bool = false) -> void:
	var paint: ShaderMaterial = _paint(MOTES, {
		"tone": tone, "core": core, "shape": shape, "impact": small, "fall": float(how.get("fall", 0.0)), "swirl": float(how.get("swirl", 0.0)),
		"pull": float(how.get("pull", 0.0)), "long": float(how.get("long", 1.0)), "wait": float(how.get("wait", 0.25)),
	})
	node.material_override = paint
	# The shader carries them out of the box they start in.
	node.custom_aabb = AABB(-Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
	node.position = at
	_play(node, how.get("life", 0.7), func(share: float) -> void: paint.set_shader_parameter("age", share), small)


## Places spread evenly over a circle, or over a fan of `angle` degrees about
## `dir`: x and y on the ground from the middle, z the share of the way out.
static func spots(radius: float, count: int, dir: Vector2 = Vector2.DOWN, angle: float = 360.0) -> PackedVector3Array:
	var found := PackedVector3Array()
	for i in count:
		var far: float = sqrt((i + 0.5) / count)
		var turn: float = _facing(dir) + deg_to_rad(angle) * (fposmod(i * 0.618034, 1.0) - 0.5)
		found.append(Vector3(sin(turn) * radius * far, cos(turn) * radius * far, far))
	return found


## Places along a line from the middle, a little to either side by turns.
static func row(dir: Vector2, reach: float, wide: float, count: int) -> PackedVector3Array:
	var found := PackedVector3Array()
	for i in count:
		var share: float = (i + 0.7) / count
		var at: Vector2 = dir * reach * share + dir.orthogonal() * wide * 0.3 * (1.0 if i % 2 == 0 else -1.0) * randf_range(0.3, 1.0)
		found.append(Vector3(at.x, at.y, share))
	return found


## The element itself breaking out over a circle. `slight` leaves out what flies
## off and what stays on the ground.
func burst(pos: Vector2, radius: float, element: String, slight: bool = false) -> void:
	var close: float = 1.5 if element == "fire" else 0.9
	break_out(pos, spots(radius, clampi(int(radius * radius * close), 7, 84)), radius, element)
	if not slight and SCARS.has(element):
		scar(pos, radius * 1.1, element)
	if not slight:
		fly_off(pos, radius, element)


## What an element throws into the air over a circle.
func fly_off(pos: Vector2, radius: float, element: String, dir: Vector2 = Vector2.DOWN, angle: float = 360.0) -> void:
	var count: int = clampi(int(radius * 7.0), 8, 60)
	var how: Dictionary = {"dir": dir, "angle": angle}
	match element:
		"earth":
			scatter(_at(pos, 0.15), count, EMBER, TONES.earth, CORES.earth, radius, how.merged({"size": 0.19, "speed": 2.5, "rise": 4.5, "fall": 9.5, "life": 0.85, "high": 0.4}))
		"frost":
			scatter(_at(pos, 0.3), count, SNOW, Color("bfe6ff"), Color.WHITE, radius, how.merged({"size": 0.17, "speed": 0.9, "rise": 2.0, "fall": 0.8, "life": 1.2, "high": 1.0}))
		"fire":
			scatter(_at(pos, 0.2), count, EMBER, TONES.fire, Color("fff0b0"), radius, how.merged({"size": 0.13, "speed": 0.8, "rise": 3.2, "swirl": 0.5, "life": 1.1, "high": 0.8}))
		"wind":
			scatter(_at(pos, 0.3), count, LEAF, TONES.wind, CORES.wind, radius, how.merged({"size": 0.3, "speed": 1.2, "rise": 2.2, "swirl": 2.4, "life": 0.95, "high": 0.8}))
		"thunder":
			scatter(_at(pos, 0.3), count, STREAK, TONES.thunder, CORES.thunder, radius * 0.8, how.merged({"size": 0.16, "long": 3.5, "speed": 2.2, "rise": 2.0, "fall": 1.6, "life": 0.5, "high": 0.5}))


## The body of an element at each of `where` (see `spots`), nearest first.
func break_out(pos: Vector2, where: PackedVector3Array, radius: float, element: String) -> void:
	match element:
		"fire":
			_flames(pos, where, radius)
		"thunder":
			_bolts(pos, where, radius)
		"wind":
			whirl(pos, radius, 1.1 + radius * 0.34, 0.7)
		_:
			_pieces(pos, where, radius, element)


func _pieces(pos: Vector2, where: PackedVector3Array, radius: float, element: String) -> void:
	var places: Array = []
	var seeds := PackedColorArray()
	var grounded: bool = element in ["frost", "earth"]
	for spot in where:
		var turn: float = atan2(spot.x, spot.y)
		var size: float = randf_range(0.7, 1.25) * clampf(radius / 5.0, 0.55, 1.5)
		var basis := Basis(Vector3.UP, turn)
		if grounded:
			# Taller towards the rim, and leaning the way the blow went.
			size *= 0.65 + 0.55 * spot.z
			basis = basis * Basis(Vector3.RIGHT, randf_range(0.12, 0.5)) * Basis(Vector3.UP, randf() * TAU)
			if element == "earth":
				basis = basis.scaled_local(Vector3(1.12,randf_range(.48,.89),.84))
			seeds.append(Color(spot.z, 0, 0, 0))
		else:
			seeds.append(Color(randf(), randf_range(1.5, 4.2), randf_range(-2.0, 0.5), 1.0))
		places.append(Transform3D(basis.scaled(Vector3.ONE * size), Vector3(spot.x, 0, spot.y)))
	_stand(pos, element, places, seeds, element, 1.05 if grounded else 0.62)


## Solid pieces at `places`, in the colours of `element`.
func _stand(pos: Vector2, piece: String, places: Array, seeds: PackedColorArray, element: String, life: float) -> void:
	var node: MultiMeshInstance3D = Instances.build(Shapes.piece(piece), places, [], seeds)
	var paint: ShaderMaterial = _paint(BURST, {"tone": TONES[element], "core": CORES[element], "stone": element == "earth", "deep": DEEP, "lotus": piece == "lotus", "grow": 1.0 if element in ["earth", "frost"] else 0.0})
	node.material_override = paint
	node.position = _at(pos, 0.02)
	_play(node, life, func(share: float) -> void: paint.set_shader_parameter("age", share))


func _flames(pos: Vector2, where: PackedVector3Array, radius: float) -> void:
	var places: Array = []
	var seeds := PackedColorArray()
	for index in where.size():
		if Detail.simple and index % 2 == 1:
			continue
		var spot: Vector3 = where[index]
		var wide: float = randf_range(0.7, 1.4) * clampf(radius / 5.0, 0.6, 1.15)
		places.append(Transform3D(Basis.from_scale(Vector3(wide, wide * randf_range(1.4, 2.3), wide)), Vector3(spot.x, 0, spot.y)))
		var out: Vector2 = Vector2(spot.x, spot.y).normalized() * 0.5
		seeds.append(Color(spot.z, randf(), out.x, out.y))
	var node: MultiMeshInstance3D = Instances.build(Shapes.tongue(), places, [], seeds)
	var paint: ShaderMaterial = _paint(FLAMES, {})
	node.material_override = paint
	node.position = _at(pos, 0.02)
	node.custom_aabb = AABB(Vector3(-1, -0.1, -1) * (radius + 4.0), Vector3(2, 1, 2) * (radius + 4.0))
	_play(node, 0.85, func(share: float) -> void: paint.set_shader_parameter("age", share))


## Bolts out of the sky, fewer than the places there are: one to every seven.
func _bolts(pos: Vector2, where: PackedVector3Array, radius: float) -> void:
	var places: Array = []
	var seeds := PackedColorArray()
	var every: int = 7 if radius > 1.5 else maxi(where.size(), 1)
	for index in range(0, where.size(), every):
		var thick: float = clampf(radius / 5.0, 0.45, 1.2) * randf_range(0.7, 1.1)
		places.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(thick, 1.0 if radius > 1.5 else 0.2, thick)), Vector3(where[index].x, 0, where[index].y)))
		seeds.append(Color(float(index) / where.size(), 0, 0, 0))
	strike(pos, places, seeds, 0.42, 0.35)


## Lightning at `places`, one after the other over `wait` of its `life`.
func strike(pos: Vector2, places: Array, seeds: PackedColorArray, life: float, wait: float, thick: float = 1.0) -> void:
	var node: MultiMeshInstance3D = Instances.build(Shapes.bolt(randi(), thick), places, [], seeds)
	var paint: ShaderMaterial = _paint(STREAMER, {"tone": TONES.thunder, "core": CORES.thunder, "wait": wait})
	node.material_override = paint
	node.position = _at(pos, 0.02)
	_play(node, life, func(share: float) -> void: paint.set_shader_parameter("age", share))


## Ribbons of wind turning round a funnel; `draws` closes it in as it turns.
func whirl(pos: Vector2, radius: float, tall: float, life: float, draws: bool = false, element: String = "wind") -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.whirl()
	var paint: ShaderMaterial = _paint(STREAMER, {"tone": TONES[element], "core": CORES[element], "flow": 1.0})
	node.material_override = paint
	node.position = _at(pos, 0.1)
	var start: float = randf() * TAU
	_play(node, life, func(share: float) -> void:
		var out: float = lerpf(1.0, 0.35, share * share) if draws else lerpf(0.45, 1.0, sqrt(share))
		node.scale = Vector3(radius * out, tall * (0.6 + 0.4 * sqrt(share)), radius * out)
		node.rotation.y = start - share * life * 9.0
		paint.set_shader_parameter("age", share))


## A lotus of ice opening from the ground, its petals in rings out to `radius`.
func lotus(pos: Vector2, radius: float, rings: int, life: float) -> void:
	var places: Array = []
	var seeds := PackedColorArray()
	for ring_at in rings:
		var share: float = float(ring_at + 1) / rings
		var count: int = 6 + ring_at * 4
		var size: float = radius * (0.3 + 0.1 * share) * (1.0 if rings > 1 else 1.2)
		for index in count:
			var basis: Basis = Basis(Vector3.UP, TAU * (index + 0.5 * (ring_at % 2)) / count) * Basis(Vector3.RIGHT, 0.25 + 0.65 * share)
			places.append(Transform3D(basis.scaled(Vector3.ONE * size * 0.8), basis.z * radius * 0.42 * share * Vector3(1, 0, 1)))
			seeds.append(Color(share, 0, 0, 0))
	_stand(pos, "lotus", places, seeds, "frost", life)


## A bird of fire from one place to another, nose first. `size` 1 is four metres
## from wing to wing.
func bird(from: Vector3, to: Vector3, size: float, life: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.bird()
	var paint: ShaderMaterial = _paint(FIREBIRD, {})
	node.material_override = paint
	var ahead: Vector3 = from.direction_to(to)
	node.basis = Basis.looking_at(ahead, Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT, true)
	var still: Basis = node.basis
	_play(node, life, func(share: float) -> void:
		node.position = from.lerp(to, share * share * 0.6 + share * 0.4)
		node.basis = still.scaled(Vector3.ONE * size * (0.5 + 0.5 * minf(share * 3.0, 1.0)))
		paint.set_shader_parameter("beat", share * life * 16.0)
		paint.set_shader_parameter("alpha", minf(minf(share * 6.0, 1.0), (1.0 - share) * 7.0)))


## Lightning along the ground from body to body, in crooked steps.
func leap(path: PackedVector2Array, tone: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in path.size() - 1:
		var from: Vector3 = _at(path[index], 1.1)
		var to: Vector3 = _at(path[index + 1], 1.1)
		var last: Vector3 = from
		for step in 5:
			var next: Vector3 = from.lerp(to, (step + 1) / 5.0)
			if step < 4:
				next += Vector3(randf_range(-0.45, 0.45), randf_range(-0.4, 0.5), randf_range(-0.45, 0.45))
			var wide: Vector3 = (next - last).cross(Vector3.UP).normalized() * 0.09
			for side: Vector3 in [wide, Vector3.UP * 0.09]:
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
					tool.set_uv(Vector2((step + corner.x) / 5.0, corner.y))
					tool.add_vertex((last if corner.x == 0 else next) + side * (corner.y * 2 - 1) * 2.0)
			last = next
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var paint: ShaderMaterial = _paint(STREAMER, {"tone": tone, "core": Color.WHITE})
	node.material_override = paint
	_play(node, 0.3, func(share: float) -> void: paint.set_shader_parameter("age", share))


## Sparks where a blow meets a body: a handful of streaks in every direction. The
## handfuls are kept and turned at random, as dozens may be wanted at once.
func spark(pos: Vector2, element: String, big: bool) -> void:
	var variant: int = randi() % HANDFULS
	var key: String = "%s|%d" % [big, variant]
	if not _sparks.has(key):
		var places: Array = []
		var throws := PackedColorArray()
		# The first quad flashes at the centre while the rest fly out.
		places.append(Transform3D(Basis.from_scale(Vector3.ONE * (1.5 if big else 0.9)), Vector3.ZERO))
		throws.append(Color(variant % 4, 0, 0, 0))
		for i in 8 if big else 5:
			var way := Vector3(randfn(0, 1), randfn(0.25, 0.8), randfn(0, 1)).normalized()
			places.append(Transform3D(Basis.from_scale(Vector3.ONE * (0.14 if big else 0.1) * randf_range(0.6, 1.3)), way * 0.15))
			way *= 1.7 if big else 1.0
			throws.append(Color(way.x, way.y, way.z, randf()))
		_sparks[key] = Instances.build(Shapes.mote(), places, [], throws).multimesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = _sparks[key]
	node.rotation.y = randf() * TAU
	_fly(_at(pos, 1.1), node, STREAK, TONES[element], CORES[element], {"long": 3.2, "fall": 0.4, "life": 0.3 if big else 0.22, "wait": 0.1}, 3.0, true)


## A column of light: a capture, a rescue, a breakthrough.
func pillar(pos: Vector2, tone: Color, radius: float = 1.6, life: float = 1.8) -> void:
	var node := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 26.0
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 24
	node.mesh = tube
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.albedo_color = Color(tone, 0.14)
	node.material_override = paint
	node.position = _at(pos, 13.0)
	_play(node, life, func(share: float) -> void:
		var girth: float = radius * (1.0 - pow(1.0 - minf(share * 5.0, 1.0), 3.0)) * (1.0 - share * 0.55)
		node.scale = Vector3(girth, 1.0, girth)
		paint.albedo_color.a = 0.15 * (1.0 - share * share))


## A warning under an enemy's coming blow. The caller fills and frees it.
func warning(hit: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	match hit.shape:
		"arc":
			node.mesh = sector(0.3, float(hit.range), float(hit.angle))
		"line":
			node.mesh = strip(float(hit.range), float(hit.width))
		"circle":
			node.mesh = sector(0.01, float(hit.radius), 360.0)
		"stroke":
			node.mesh = strip(Vector2(hit.from[0], hit.from[1]).distance_to(Vector2(hit.to[0], hit.to[1])), float(hit.width))
		"wave":
			node.mesh = sector(0.01, 2.4, 360.0)
		"bolt":
			node.mesh = sector(0.8, 9.0, maxf(float(hit.spread) * (int(hit.count) - 1), 12.0))
	node.material_override = _paint(DECAL, {"tone": Color("ff4a2e"), "alpha": 0.75})
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
