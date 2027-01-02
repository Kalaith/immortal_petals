extends RefCounted
## The land around a fight or the sect: sky, sun, mist, painted ground, peaks
## on the horizon and growing things. Each theme is a palette and a planting.
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Lie = preload("res://scripts/presentation/world/lie.gd")
const Wilds = preload("res://scripts/presentation/world/wilds.gd")
const Terrain = preload("res://scripts/presentation/world/terrain.gd")
const Landmarks = preload("res://scripts/presentation/world/landmarks.gd")
const GROUND: Shader = preload("res://scripts/presentation/shaders/ground.gdshader")
const SKY: Shader = preload("res://scripts/presentation/shaders/sky.gdshader")

const THEMES: Dictionary = {
	"willow": {"high": "5f9fd0", "low": "dcebe6", "mist": "cfe3e0", "sun": "fff0cf", "shade": "b6cbe2", "sun_turn": Vector3(-46, 38, 0),
		"grass_a": "8aaa64", "grass_b": "73985a", "earth": "cfb68a", "trees": ["willow", "willow", "plum"], "peaks": "6f8d9c", "petals": "dfeeb0", "grass": 2600},
	"bamboo": {"high": "7aa9b0", "low": "d8e8d8", "mist": "cfe0d2", "sun": "f4f6d8", "shade": "b4cbc8", "sun_turn": Vector3(-52, -30, 0),
		"grass_a": "769a66", "grass_b": "5f8760", "earth": "b8a982", "trees": ["bamboo", "bamboo", "bamboo", "pine"], "peaks": "5f807c", "petals": "b9dc8c", "grass": 2600},
	"maple": {"high": "d77f58", "low": "f6d9ab", "mist": "efcba3", "sun": "ffdca8", "shade": "c3aec6", "sun_turn": Vector3(-30, 52, 0),
		"grass_a": "a3915c", "grass_b": "8a7b50", "earth": "c99f74", "trees": ["maple", "maple", "pine"], "peaks": "8a5f70", "petals": "ef7a3e", "grass": 1900},
	"night": {"light": 0.78, "fog": 0.011, "high": "10152f", "low": "2b3560", "mist": "222a4c", "sun": "bccdff", "shade": "7f8fd0", "sun_turn": Vector3(-48, 32, 0),
		"grass_a": "62795e", "grass_b": "526a5b", "earth": "a8957c", "trees": ["pine", "plum", "pine"], "peaks": "39456e", "petals": "ffd890", "grass": 1500},
	"salt": {"light": 0.8, "high": "79aede", "low": "f3efe6", "mist": "ece7dd", "sun": "fff6e2", "shade": "c3cbe0", "sun_turn": Vector3(-58, 24, 0), "stone": "b9ae9c", "water": "8fc7cf",
		"grass_a": "d8d2c8", "grass_b": "c6c0ba", "earth": "b9a07c", "trees": ["scrub"], "peaks": "a7a3b0", "petals": "ffffff", "grass": 260, "edges": {"rock": "crust", "bush": "scrub", "grass": "scrub", "flower": "scrub"}},
	"snow": {"light": 0.84, "high": "8fa6c4", "low": "e6ebf0", "mist": "dde4ec", "sun": "fff2e0", "shade": "b9c6e0", "sun_turn": Vector3(-34, -28, 0), "stone": "8e98a4", "fog": 0.0075,
		"grass_a": "e3e9f0", "grass_b": "d2dbe6", "earth": "b4b9c0", "trees": ["snow_pine", "snow_pine", "snow_pine"], "peaks": "9aaac2", "petals": "ffffff", "grass": 0, "edges": {"rock": "snow_rock", "bush": "snow_rock", "grass": "scrub", "flower": "scrub"}},
	"lake": {"light": 0.86, "high": "6f9fae", "low": "ece6cf", "mist": "cfdcd6", "sun": "fff0cc", "shade": "b3c6d0", "sun_turn": Vector3(-36, 44, 0), "stone": "aeb0a2", "water": "3d7480", "fog": 0.0065,
		"grass_a": "8ba273", "grass_b": "76925f", "earth": "bdb396", "trees": ["willow", "pine", "willow"], "peaks": "6c8d92", "petals": "f6eed6", "grass": 2200},
	"mirror": {"light": 0.76, "high": "6f93b4", "low": "dcd6dc", "mist": "b9c8d4", "sun": "fff0dc", "shade": "aebcd8", "sun_turn": Vector3(-38, 40, 0), "stone": "b4bab9", "water": "5f8799", "fog": 0.0085,
		"grass_a": "96a9a2", "grass_b": "869b98", "earth": "aeb4b3", "trees": ["willow", "pine"], "peaks": "8297b0", "petals": "ffffff", "grass": 0},
	"marsh": {"light": 0.84, "high": "9fb0c6", "low": "f3dcd6", "mist": "dfd9de", "sun": "ffe7da", "shade": "b9bdd4", "sun_turn": Vector3(-28, 62, 0), "stone": "8f8878", "water": "53706a", "fog": 0.0095,
		"grass_a": "7f9270", "grass_b": "6b8164", "earth": "9c8c72", "trees": ["willow", "willow", "scrub"], "peaks": "8f9bb0", "petals": "f9cfdc", "grass": 2600},
	"dusk": {"light": 0.76, "high": "3f4a7c", "low": "f0a684", "mist": "a78a9c", "sun": "ffc08a", "shade": "a3a0cc", "sun_turn": Vector3(-22, 118, 0), "stone": "8f8590", "fog": 0.0075,
		"grass_a": "77906a", "grass_b": "647d62", "earth": "b39a80", "trees": ["plum", "plum", "pine"], "peaks": "5d6390", "petals": "f9b6cd", "grass": 2200},
	"moon": {"light": 0.82, "high": "0d1733", "low": "6b86b4", "mist": "46597c", "sun": "dbe8ff", "shade": "8296c8", "sun_turn": Vector3(-40, 24, 0), "stone": "8e98a8", "fog": 0.0085,
		"grass_a": "6d8087", "grass_b": "5b6e78", "earth": "a9aebb", "trees": ["pine", "charred", "pine"], "peaks": "33456b", "petals": "e6eeff", "grass": 1500},
	"cloud": {"light": 0.88, "high": "4f86c8", "low": "f8e6dc", "mist": "e6e6f0", "sun": "fff0d8", "shade": "bcc6e6", "sun_turn": Vector3(-44, -32, 0), "stone": "d3d2d6", "water": "7f97c8", "fog": 0.0062,
		"grass_a": "9db48c", "grass_b": "86a37c", "earth": "cfc8bd", "trees": ["pine", "plum"], "peaks": "93a4c6", "petals": "ffffff", "grass": 900},
	"jade": {"light": 0.76, "high": "6fa3b4", "low": "efe9d8", "mist": "cddad2", "sun": "fff2d8", "shade": "b2c8cc", "sun_turn": Vector3(-46, 28, 0), "stone": "b9c4b9", "water": "6f9c92", "fog": 0.007,
		"grass_a": "bcc4b8", "grass_b": "aeb8ad", "earth": "d2d2c4", "trees": ["pine", "plum"], "peaks": "88a5a4", "petals": "ffffff", "grass": 0},
	"ember": {"light": 0.72, "high": "2c2430", "low": "b5533a", "mist": "5e4145", "sun": "ffdcc0", "shade": "b3a0ae", "sun_turn": Vector3(-42, -36, 0), "stone": "6f6468", "water": "ff6a1e", "glow": 1.0, "fog": 0.009,
		"grass_a": "4c484e", "grass_b": "403b43", "earth": "6f6462", "trees": ["charred"], "peaks": "3f343c", "petals": "ff9a4a", "grass": 200, "edges": {"rock": "slag", "bush": "slag", "grass": "scrub", "flower": "scrub"}},
	"gorge": {"light": 0.95, "high": "4f8fc0", "low": "f6e2c2", "mist": "e9cfa9", "sun": "fff0cc", "shade": "c3b6cc", "sun_turn": Vector3(-40, -46, 0), "stone": "b5845f",
		"grass_a": "b79d66", "grass_b": "a68752", "earth": "d9a877", "trees": ["pine", "scrub", "pine"], "peaks": "b5704a", "petals": "ecd09a", "grass": 800, "edges": {"rock": "sandstone", "bush": "scrub", "flower": "scrub"}},
	"summit": {"light": 0.8, "high": "2b2f52", "low": "8d86b4", "mist": "a9a4c9", "sun": "e6dcff", "shade": "8f96c8", "sun_turn": Vector3(-50, 30, 0),
		"grass_a": "8d8a9c", "grass_b": "7d7a90", "earth": "9c98a8", "trees": ["plum"], "peaks": "565a82", "petals": "f9b6cd", "grass": 0},
	"sect": {"light": 0.84, "high": "6aa5d8", "low": "fbe6e4", "mist": "f2dde0", "sun": "fff0d6", "shade": "bfc7e6", "sun_turn": Vector3(-44, 34, 0),
		"grass_a": "93b878", "grass_b": "7ba86d", "earth": "d9c6a4", "trees": ["plum", "plum", "pine"], "peaks": "7c8cb0", "petals": "f9b6cd", "grass": 900},
}

## Metres across a patch of trees drawn together.
const PATCH: float = 24.0
## As many paths and rounds as ground.gdshader can take.
const MOST: int = 24
const WOOD_PATCH: float = 60.0


static func colour(theme: String, key: String) -> Color:
	return Color(THEMES[theme][key])


## Sky, sun and mist.
static func light(root: Node3D, theme: String, shadow_reach: float = 48.0) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = THEMES[theme].sun_turn
	sun.light_color = colour(theme, "sun")
	sun.light_energy = 0.5 * float(THEMES[theme].get("light", 1.0))
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = shadow_reach
	sun.shadow_bias = 0.06
	sun.shadow_opacity = 0.85
	root.add_child(sun)
	var air := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var paint := ShaderMaterial.new()
	paint.shader = SKY
	paint.set_shader_parameter("high", colour(theme, "high"))
	paint.set_shader_parameter("low", colour(theme, "low"))
	paint.set_shader_parameter("sun", colour(theme, "sun"))
	paint.set_shader_parameter("towards", sun.basis.z)
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = colour(theme, "shade")
	env.ambient_light_energy = 0.44 * float(THEMES[theme].get("light", 1.0))
	env.fog_enabled = true
	env.fog_light_color = colour(theme, "mist")
	env.fog_density = float(THEMES[theme].get("fog", 0.0045))
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.05
	air.environment = env
	root.add_child(air)
	return sun


## The painted ground. `camps` are (x, z, radius); `paths` join points; the land
## rises beyond `half`, or as `lie` has it where the ground is partly shut.
## Returns its material.
static func ground(root: Node3D, theme: String, camps: Array[Vector3], paths: Array[Vector4], half: Vector2, river := Vector2.ZERO, lie: Lie = null) -> ShaderMaterial:
	var paint: ShaderMaterial = ground_paint(theme, camps, paths, river)
	if lie != null:
		lie.paint(paint)
	var node := MeshInstance3D.new()
	node.mesh = Terrain.mesh(half, river) if lie == null else lie.mesh()
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return paint


static func ground_paint(theme: String, camps: Array[Vector3], paths: Array[Vector4], river := Vector2.ZERO) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GROUND
	for key in ["grass_a", "grass_b", "earth"]:
		paint.set_shader_parameter(key, colour(theme, key))
	for key in ["stone", "water"]:
		if THEMES[theme].has(key):
			paint.set_shader_parameter(key, colour(theme, key))
	paint.set_shader_parameter("molten", float(THEMES[theme].get("glow", 0.0)))
	var rows := PackedVector4Array(paths)
	rows.resize(MOST)
	var rounds := PackedVector3Array(camps)
	rounds.resize(MOST)
	paint.set_shader_parameter("paths", rows)
	paint.set_shader_parameter("path_count", mini(paths.size(), MOST))
	paint.set_shader_parameter("camps", rounds)
	paint.set_shader_parameter("camp_count", mini(camps.size(), MOST))
	paint.set_shader_parameter("river", river)
	return paint


## Karst peaks standing in the mist beyond the field.
static func peaks(root: Node3D, theme: String, clear: float, count: int = 22) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme)
	for step in count:
		var angle: float = TAU * step / count + rng.randf_range(-0.1, 0.1)
		var far: float = clear + rng.randf_range(18.0, 95.0)
		var tall: float = rng.randf_range(28.0, 62.0) * (0.7 + (far - clear) * 0.008)
		var one: MeshInstance3D = Plants.peak(rng, rng.randf_range(9.0, 17.0), tall, colour(theme, "peaks"))
		one.position = Vector3(sin(angle) * far, -1.0, cos(angle) * far)
		root.add_child(one)


## Trees in a thick belt round the field and grass across it. `taken` are
## circles (x, z, radius) to keep clear. Returns the belt by patches, each
## [planted node, its places].
static func grow(root: Node3D, theme: String, half: Vector2, taken: Array[Vector3], river := Vector2.ZERO, belt: int = 110, lie: Lie = null) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme) + 1
	if lie != null:
		_wood(root, theme, half, river, rng, lie)
		return Wilds.grow(root, theme, THEMES[theme].trees, float(THEMES[theme].grass) / 2600.0, lie, taken, THEMES[theme].get("edges", {}))
	var groves: Dictionary = {}
	var planted: Array[Array] = []
	for step in belt:
		var side: int = step % 4
		var along: float = rng.randf_range(-1.1, 1.1)
		var out: float = rng.randf_range(2.5, 15.0)
		var at := Vector3(along * half.x, 0, half.y + out) if side == 0 else Vector3(along * half.x, 0, -half.y - out) if side == 1 \
			else Vector3(half.x + out, 0, along * half.y) if side == 2 else Vector3(-half.x - out, 0, along * half.y)
		if not _clear(at, taken, 2.0) or Landmarks.covers(theme, Vector2(at.x, at.z), half):
			continue
		at.y = Terrain.rise(Vector2(at.x, at.z), half, river)
		var kind: String = THEMES[theme].trees[rng.randi() % THEMES[theme].trees.size()]
		if not groves.has(kind):
			groves[kind] = []
		groves[kind].append(Plants.place(at, rng.randf_range(0.85, 1.45), rng))
	for kind: String in groves:
		# By patches, so those out of view are skipped and far ones drawn plainer.
		var patches: Dictionary = {}
		for spot: Transform3D in groves[kind]:
			patches.get_or_add(Vector2i((Vector2(spot.origin.x, spot.origin.z) / PATCH).floor()), []).append(spot)
		for patch: Vector2i in patches:
			planted.append([Plants.plant(kind, patches[patch]), patches[patch]])
			root.add_child(planted[-1][0])
	_wood(root, theme, half, river, rng)
	var tufts: Array = []
	var blooms: Array = []
	for step in int(THEMES[theme].grass):
		var at := Vector3(rng.randf_range(-half.x - 8, half.x + 8), 0, rng.randf_range(-half.y - 8, half.y + 8))
		if _clear(at, taken, -0.5):
			(blooms if step % 7 == 0 else tufts).append(Plants.place(at, rng.randf_range(0.7, 1.5), rng))
	root.add_child(Plants.plant("grass", tufts, false))
	root.add_child(Plants.plant("flower", blooms, false))
	return planted


## Woods on the slopes beyond the field, in wide patches and without shadows.
static func _wood(root: Node3D, theme: String, half: Vector2, river: Vector2, rng: RandomNumberGenerator, lie: Lie = null) -> void:
	var patches: Dictionary = {}
	for step in 170:
		var way := Vector2.from_angle(rng.randf() * TAU)
		# Out to the field's edge that way, then on up the slope.
		var edge: float = minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
		var at: Vector2 = way * (edge + rng.randf_range(24.0, 75.0))
		var high: float = Terrain.rise(at, half, river) if lie == null else lie.rise(at)
		if high < 1.0 or Landmarks.covers(theme, at, half):
			continue
		var kind: String = THEMES[theme].trees[rng.randi() % THEMES[theme].trees.size()]
		patches.get_or_add([kind, Vector2i((at / WOOD_PATCH).floor())], []).append(Plants.place(Vector3(at.x, high - 0.2, at.y), rng.randf_range(1.0, 1.8), rng))
	for patch: Array in patches:
		root.add_child(Plants.plant(patch[0], patches[patch], false))


static func _clear(at: Vector3, taken: Array[Vector3], spare: float) -> bool:
	for spot in taken:
		if Vector2(at.x - spot.x, at.z - spot.y).length() < spot.z + spare:
			return false
	return true


## Petals or leaves on the air around `carrier` (the camera, or the sect).
static func petals(carrier: Node3D, theme: String, reach := Vector3(16, 6, 16), count: int = 90) -> CPUParticles3D:
	var drift := CPUParticles3D.new()
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.11, 0.07)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour(theme, "petals")
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.material = paint
	drift.mesh = leaf
	drift.amount = count
	drift.lifetime = 9.0
	drift.preprocess = 9.0
	drift.local_coords = false
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drift.emission_box_extents = reach
	drift.direction = Vector3(1, -0.4, 0.3)
	drift.spread = 25.0
	drift.initial_velocity_min = 0.5
	drift.initial_velocity_max = 1.5
	drift.gravity = Vector3(0, -0.12, 0)
	drift.particle_flag_rotate_y = true
	drift.angle_min = -180.0
	drift.angle_max = 180.0
	drift.angular_velocity_min = -120.0
	drift.angular_velocity_max = 120.0
	if theme == "lake":
		# Loose pages.
		leaf.size = Vector2(0.17, 0.12)
		drift.amount = count / 2
	if theme == "snow":
		# Thick, slow and nearly straight down.
		leaf.size = Vector2(0.075, 0.075)
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.disable_fog = true
		drift.amount = count * 7
		drift.direction = Vector3(0.25, -1.0, 0.1)
		drift.initial_velocity_min = 0.9
		drift.initial_velocity_max = 1.6
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carrier.add_child(drift)
	return drift
