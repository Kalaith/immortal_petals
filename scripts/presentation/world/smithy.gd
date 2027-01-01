extends Node3D
## The sword forge: an open hall round an arched brick hearth whose fire
## breathes with the bellows, an anvil that throws sparks when it is struck,
## and the tools, blades and stores of a smith at work. Faces +Z.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")
const FLAME: Shader = preload("res://scripts/presentation/shaders/flame.gdshader")
const WATER: Shader = preload("res://scripts/presentation/shaders/pond.gdshader")

const WOOD := Buildings.WOOD
const DARK := Buildings.DARK_WOOD
const STONE := Buildings.STONE
const GOLD := Buildings.GOLD
const TIMBER := Color("8a6242")
const BRICK := Color("85584a")
const SOOT := Color("2c2322")
const IRON := Color("4b5260")
const STEEL := Color("b9c4d2")
## The top of the floor.
const FLOOR: float = 0.44
const ANVIL := Vector3(0, FLOOR, 0.9)
## Seconds the bellows take to go in and out.
const BREATH: float = 2.6
const FIRELIGHT: float = 1.35

var _flames: Array[ShaderMaterial] = []
var _light := OmniLight3D.new()
var _piston: MeshInstance3D
var _sparks: CPUParticles3D
var _clock: float = 0.0


func _init(tiles: Color) -> void:
	name = "Smithy"
	var hall := PartMesh.new()
	_frame(hall, tiles)
	_hearth(hall)
	add_child(Buildings.node(hall))
	var gear := PartMesh.new()
	_anvil(gear)
	_bellows(gear)
	_wall_of_tools(gear)
	_trough(gear)
	_grindstone(gear, Vector3(-2.3, FLOOR, 1.55))
	_stores(gear)
	_bench(gear, Vector3(2.25, FLOOR, -1.5))
	add_child(Buildings.node(gear))
	_light_fire()
	_piston = _rod_of_bellows()
	add_child(_piston)
	_sparks = _embers(22, 0.55)
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.emitting = false
	_sparks.position = ANVIL + Vector3(0, 0.92, 0)
	_sparks.spread = 75.0
	_sparks.initial_velocity_min = 1.6
	_sparks.initial_velocity_max = 3.6
	_sparks.gravity = Vector3(0, -7.0, 0)
	add_child(_sparks)
	add_child(Works.plume(Vector3(0, 8.0, -2.3), Color("d8d3d6"), 0.4, 1.0))


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, BREATH * 60.0)
	# Pulled out slowly, pushed home fast: the push feeds the fire.
	var share: float = fmod(_clock, BREATH) / BREATH
	var out: float = smoothstep(0.0, 0.62, share) * (1.0 - smoothstep(0.66, 0.9, share))
	var breath: float = smoothstep(0.64, 0.8, share) * (1.0 - smoothstep(0.84, 1.0, share))
	_piston.position.x = -out * 0.34
	for paint in _flames:
		paint.set_shader_parameter("draught", breath)
	_light.light_energy = FIRELIGHT * (1.0 + 0.35 * breath + 0.06 * sin(_clock * 11.0) + 0.05 * sin(_clock * 17.3))


## The hammer fell on the anvil.
func strike() -> void:
	_sparks.restart()


# --- The hall -----------------------------------------------------------------

func _frame(parts: PartMesh, tiles: Color) -> void:
	parts.grain = PartMesh.MASONRY
	parts.block(Vector3(0, 0.22, 0), Vector3(8.6, 0.44, 7.2), STONE.darkened(0.1))
	parts.block(Vector3(0, 0.11, 3.9), Vector3(3.6, 0.22, 0.7), STONE)
	# Flags blackened by what falls from the fire.
	parts.block(Vector3(0, FLOOR, -0.45), Vector3(3.2, 0.03, 1.3), STONE.darkened(0.5))
	parts.block(Vector3(0, 1.9, -2.5), Vector3(5.9, 2.9, 0.5), STONE.darkened(0.16))
	for x: float in [-3.3, 3.3]:
		for z: float in [-2.6, 2.6]:
			parts.block(Vector3(x, 1.02, z), Vector3(0.72, 1.2, 0.72), STONE.darkened(0.18))
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 3.38, -2.5), Vector3(6.0, 0.12, 0.62), STONE.darkened(0.3))
	for x: float in [-3.3, 3.3]:
		for z: float in [-2.6, 2.6]:
			parts.block(Vector3(x, 0.53, z), Vector3(0.86, 0.18, 0.86), STONE.darkened(0.28))
			_taper(parts, Vector3(x, 1.62, z), Vector2(0.84, 0.84), Vector3(x, 1.8, z), Vector2(0.54, 0.54), STONE)
			parts.rod(Vector3(x, 1.75, z), Vector3(x, 3.6, z), 0.2, WOOD)
			for high: float in [1.9, 3.2]:
				parts.rod(Vector3(x, high, z), Vector3(x, high + 0.1, z), 0.225, IRON)
			parts.rod(Vector3(x, 2.7, z), Vector3(x * 0.72, 3.5, z), 0.1, DARK)
	for z: float in [-2.6, 2.6]:
		Halls._beam(parts, Vector3(-3.7, 3.55, z), Vector3(3.7, 3.55, z), 0.32, DARK)
	for x: float in [-3.3, -1.5, 1.5, 3.3]:
		var out: float = 3.0 if absf(x) > 3.0 else 2.5
		Halls._beam(parts, Vector3(x, 3.57, -out), Vector3(x, 3.57, out), 0.26, DARK)
	for side: float in [-1.0, 1.0]:
		Halls._studs(parts, Vector3(side * 2.1, 3.55, 2.76), 2.1, 3)
		_cage_lamp(parts, Vector3(side * 2.72, 3.4, 2.95))
	_sign(parts, Vector3(0, 3.0, 2.84))
	Buildings.roof(parts, Vector3(0, 3.7, 0), 9.4, 7.8, 2.1, tiles)
	Halls._ridge_beasts(parts, Vector3(0, 5.8, 0), 3.2, tiles)


## A black board in a gold frame: two hammers crossed over an anvil.
func _sign(parts: PartMesh, at: Vector3) -> void:
	parts.block(at, Vector3(1.9, 0.78, 0.1), GOLD.darkened(0.1))
	parts.block(at + Vector3(0, 0, 0.03), Vector3(1.74, 0.62, 0.1), Color("2a1d22"))
	var front: Vector3 = at + Vector3(0, 0, 0.1)
	for side: float in [-1.0, 1.0]:
		parts.rod(at + Vector3(side * 0.75, 0.36, 0), at + Vector3(side * 0.75, 0.6, 0), 0.02, IRON)
		var along := Vector3(side * 0.7, 0.72, 0).normalized()
		parts.rod(front - along * 0.25, front + along * 0.2, 0.022, GOLD)
		parts.block(front + along * 0.2, Vector3(0.24, 0.11, 0.05), GOLD, 0.05, Vector3(0, 0, -side * 0.77))
		parts.block(front + Vector3(side * 0.62, 0, 0), Vector3(0.15, 0.15, 0.04), GOLD, 0.0, Vector3(0, 0, PI * 0.25))


## An iron cage about a flame, on a chain.
func _cage_lamp(parts: PartMesh, at: Vector3) -> void:
	parts.rod(at, at - Vector3(0, 0.3, 0), 0.02, IRON)
	_taper(parts, at - Vector3(0, 0.42, 0), Vector2(0.42, 0.42), at - Vector3(0, 0.28, 0), Vector2(0.08, 0.08), IRON)
	parts.block(at - Vector3(0, 0.62, 0), Vector3(0.24, 0.36, 0.24), Color("ffb45e"), 0.9)
	parts.block(at - Vector3(0, 0.84, 0), Vector3(0.36, 0.07, 0.36), IRON)
	for x: float in [-0.14, 0.14]:
		for z: float in [-0.14, 0.14]:
			parts.block(at + Vector3(x, -0.62, z), Vector3(0.035, 0.42, 0.035), IRON)
	parts.rod(at - Vector3(0, 0.86, 0), at - Vector3(0, 1.0, 0), 0.05, GOLD, 0.0, 0.01)


# --- The hearth ---------------------------------------------------------------

## A brick furnace, hollow behind an arch, drawing up through a tapered hood
## to the chimney.
func _hearth(parts: PartMesh) -> void:
	parts.grain = PartMesh.BRICK
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 1.0, 1.44, -1.75), Vector3(0.7, 2.0, 1.5), BRICK)
	parts.block(Vector3(0, 0.69, -1.75), Vector3(1.3, 0.5, 1.5), BRICK)
	parts.block(Vector3(0, 2.2, -1.75), Vector3(1.3, 0.48, 1.5), BRICK)
	_taper(parts, Vector3(0, 2.52, -1.78), Vector2(2.7, 1.5), Vector3(0, 3.35, -2.25), Vector2(1.3, 1.1), BRICK)
	parts.block(Vector3(0, 5.3, -2.3), Vector3(1.15, 4.2, 1.0), BRICK)
	parts.grain = PartMesh.PLAIN
	parts.block(Vector3(0, 1.45, -2.2), Vector3(1.3, 1.1, 0.1), SOOT)
	# The arch's stones, paler by turns.
	var stones: int = 9
	for step in stones:
		var angle: float = PI * (step + 0.5) / stones
		var out := Vector3(cos(angle), sin(angle), 0)
		parts.block(Vector3(0, 1.32, -1.08) + out * 0.8, Vector3(0.3, 0.262, 0.32), STONE.darkened(0.12 if step % 2 else 0.26), 0.0, Vector3(0, 0, angle))
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(side * 0.8, 1.15, -1.08), Vector3(0.3, 0.36, 0.32), STONE.darkened(0.2))
	parts.block(Vector3(0, 7.45, -2.3), Vector3(1.4, 0.18, 1.25), STONE.darkened(0.3))
	parts.block(Vector3(0, 7.62, -2.3), Vector3(1.6, 0.16, 1.45), STONE.darkened(0.16))
	parts.block(Vector3(0, 7.71, -2.3), Vector3(0.9, 0.04, 0.8), SOOT)
	parts.grain = PartMesh.METAL
	parts.block(Vector3(0, 0.96, -1.0), Vector3(1.9, 0.09, 0.42), IRON)
	parts.block(Vector3(0, 2.48, -1.75), Vector3(2.82, 0.1, 1.62), IRON)
	for high: float in [3.5, 6.6]:
		parts.block(Vector3(0, high, -2.3), Vector3(1.22, 0.08, 1.07), IRON)
	parts.grain = PartMesh.PLAIN
	for side: float in [-1.0, 1.0]:
		for step in 3:
			parts.ball(Vector3(side * (0.4 + step * 0.42), 2.48, -0.93), Vector3.ONE * 0.035, STEEL)
	# Coals, black on top and lit beneath.
	parts.fine = 0.6
	for step in 34:
		var at := Vector3(sin(step * 2.4) * 0.56, 0.98 + 0.07 * sin(step * 1.3), -1.68 + cos(step * 1.7) * 0.42)
		var lit: bool = step % 3 != 0
		parts.ball(at, Vector3(0.13, 0.1, 0.12), Color("e0481c").lerp(Color("ff9a3a"), 0.5 + 0.5 * sin(step * 5.1)) if lit else Color("3a2a28"), 0.45 if lit else 0.0, Vector3(step, step * 2.0, 0))
	parts.fine = 1.0


func _light_fire() -> void:
	for step in 3:
		var sheet := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.24 - step * 0.16, 1.0 - step * 0.12)
		sheet.mesh = quad
		var paint := ShaderMaterial.new()
		paint.shader = FLAME
		paint.set_shader_parameter("seed", step * 1.7)
		# The nearest sheet is drawn last.
		paint.render_priority = step
		sheet.material_override = paint
		sheet.position = Vector3((step - 1) * 0.1, 1.5 - step * 0.06, -2.0 + step * 0.28)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(paint)
		add_child(sheet)
	_light.light_color = Color("ff9648")
	_light.omni_range = 6.0
	_light.omni_attenuation = 1.2
	_light.light_energy = FIRELIGHT
	_light.position = Vector3(0, 1.55, -0.35)
	add_child(_light)
	var rising: CPUParticles3D = _embers(16, 1.7)
	rising.position = Vector3(0, 1.3, -1.1)
	rising.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rising.emission_box_extents = Vector3(0.45, 0.2, 0.1)
	rising.direction = Vector3(0, 0.8, 0.6)
	rising.spread = 24.0
	rising.initial_velocity_min = 0.35
	rising.initial_velocity_max = 0.9
	rising.gravity = Vector3(0, 0.35, 0)
	rising.preprocess = 1.7
	add_child(rising)


static func _embers(count: int, life: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var grain := BoxMesh.new()
	grain.size = Vector3(0.016, 0.05, 0.016)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	grain.material = paint
	made.mesh = grain
	made.amount = count
	made.lifetime = life
	made.direction = Vector3.UP
	# Each is a streak along its own flight.
	made.particle_flag_align_y = true
	var cool := Gradient.new()
	cool.set_color(0, Color("ffc04a"))
	cool.set_color(1, Color("e0431a"))
	made.color_ramp = cool
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	made.scale_amount_curve = shrink
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


# --- What the smith works with ------------------------------------------------

func _anvil(parts: PartMesh) -> void:
	parts.grain = PartMesh.BARK
	parts.add(_drum(0.37, 0.41, 0.46, 14), Transform3D(Basis.IDENTITY, ANVIL + Vector3(0, 0.23, 0)), TIMBER.darkened(0.3))
	parts.grain = PartMesh.METAL
	for high: float in [0.1, 0.36]:
		parts.add(_drum(0.41, 0.42, 0.05, 14), Transform3D(Basis.IDENTITY, ANVIL + Vector3(0, high, 0)), IRON)
	# Foot, waist, face, horn and heel.
	_taper(parts, ANVIL + Vector3(0, 0.46, 0), Vector2(0.66, 0.4), ANVIL + Vector3(0, 0.56, 0), Vector2(0.4, 0.24), IRON)
	_taper(parts, ANVIL + Vector3(0, 0.56, 0), Vector2(0.36, 0.2), ANVIL + Vector3(0, 0.68, 0), Vector2(0.72, 0.32), IRON)
	parts.block(ANVIL + Vector3(0, 0.75, 0), Vector3(0.84, 0.14, 0.34), IRON.lightened(0.08))
	parts.rod(ANVIL + Vector3(-0.4, 0.74, 0), ANVIL + Vector3(-0.84, 0.79, 0), 0.12, IRON.lightened(0.08), 0.0, 0.015)
	parts.block(ANVIL + Vector3(0, 0.825, 0), Vector3(0.82, 0.02, 0.32), Color("77828f"))
	parts.grain = PartMesh.PLAIN
	# A blade on the face, white where it is being worked and dark at the tang.
	var tones: Array[Color] = [Color("c2401f"), Color("ff7a2c"), Color("ffc25a"), Color("ffeeb0"), Color("ffc25a"), Color("ff7a2c")]
	for step in tones.size():
		parts.block(ANVIL + Vector3(-0.44 + step * 0.15, 0.85, 0.02), Vector3(0.152, 0.03, 0.075), tones[step], 0.9)
	parts.rod(ANVIL + Vector3(-0.51, 0.85, 0.02), ANVIL + Vector3(-0.66, 0.85, 0.02), 0.03, Color("7a2a1c"), 0.4, 0.004)


## A box bellows beside the hearth, its pipe let into the brick.
func _bellows(parts: PartMesh) -> void:
	var at := Vector3(-2.15, 0.96, -1.5)
	parts.grain = PartMesh.PLANKS
	parts.block(at, Vector3(1.1, 0.72, 0.66), TIMBER)
	parts.grain = PartMesh.PLAIN
	for x: float in [-0.5, 0.5]:
		parts.block(at + Vector3(x, 0, 0), Vector3(0.1, 0.8, 0.74), DARK)
		for z: float in [-0.25, 0.25]:
			parts.block(at + Vector3(x, -0.45, z), Vector3(0.14, 0.14, 0.14), DARK)
	parts.grain = PartMesh.METAL
	parts.rod(at + Vector3(0.5, -0.18, 0), at + Vector3(0.95, -0.18, 0), 0.11, IRON)
	parts.grain = PartMesh.PLAIN


## The part of the bellows that moves.
func _rod_of_bellows() -> MeshInstance3D:
	var parts := PartMesh.new()
	var at := Vector3(-2.7, 0.98, -1.5)
	parts.rod(at + Vector3(0.45, 0, 0), at - Vector3(0.14, 0, 0), 0.035, TIMBER)
	parts.rod(at + Vector3(-0.14, -0.2, 0), at + Vector3(-0.14, 0.2, 0), 0.045, WOOD)
	return Buildings.node(parts)


## Boards on the back wall: hammers and tongs on one side, blades on the other.
func _wall_of_tools(parts: PartMesh) -> void:
	for side: float in [-1.0, 1.0]:
		parts.grain = PartMesh.PLANKS
		parts.block(Vector3(side * 2.1, 2.3, -2.22), Vector3(1.4, 1.5, 0.06), TIMBER.darkened(0.15))
		parts.grain = PartMesh.PLAIN
		for high: float in [1.58, 3.02]:
			parts.block(Vector3(side * 2.1, high, -2.19), Vector3(1.5, 0.1, 0.12), DARK)
	for step in 4:
		_sword(parts, Vector3(1.7 + step * 0.3, 2.82, -2.1), 0.92 + 0.08 * (step % 2), [GOLD, Color("9db7c9"), Color("b8503c"), GOLD][step])
	for step in 2:
		var at := Vector3(-1.6 - step * 0.34, 2.85, -2.12)
		parts.rod(at, at - Vector3(0, 0.75, 0), 0.025, TIMBER.lightened(0.15))
		parts.grain = PartMesh.METAL
		parts.block(at, Vector3(0.28 - step * 0.06, 0.13, 0.13), IRON.lightened(0.1))
		parts.grain = PartMesh.PLAIN
	for step in 2:
		var at := Vector3(-2.3 - step * 0.3, 2.75, -2.12)
		for side: float in [-1.0, 1.0]:
			parts.rod(at + Vector3(side * 0.03, 0.12, 0), at + Vector3(side * 0.07, -0.08, 0), 0.02, IRON.lightened(0.15))
			parts.rod(at + Vector3(side * 0.07, -0.08, 0), at + Vector3(0, -0.2, 0), 0.02, IRON.lightened(0.15))
			parts.rod(at + Vector3(0, -0.2, 0), at + Vector3(side * 0.08, -0.85, 0), 0.018, IRON.lightened(0.15))


## A finished sword hung by its guard, point down.
func _sword(parts: PartMesh, at: Vector3, long: float, trim: Color) -> void:
	parts.rod(at + Vector3(0, 0.02, 0), at + Vector3(0, 0.2, 0), 0.022, SOOT)
	parts.ball(at + Vector3(0, 0.22, 0), Vector3.ONE * 0.035, trim)
	parts.block(at, Vector3(0.2, 0.045, 0.07), trim)
	parts.grain = PartMesh.METAL
	var flat := Basis.from_scale(Vector3(1, 1, 0.3))
	parts.add(_drum(0.055, 0.042, long - 0.14, 4), Transform3D(flat, at - Vector3(0, (long - 0.14) * 0.5, 0)), STEEL, 0.06)
	parts.add(_drum(0.042, 0.002, 0.14, 4), Transform3D(flat, at - Vector3(0, long - 0.07, 0)), STEEL, 0.06)
	parts.grain = PartMesh.PLAIN


## A plank trough with iron hoops, full of water for the quench.
func _trough(parts: PartMesh) -> void:
	var at := Vector3(2.5, FLOOR, 0.6)
	parts.grain = PartMesh.PLANKS
	for side: float in [-1.0, 1.0]:
		parts.block(at + Vector3(side * 0.41, 0.34, 0), Vector3(0.08, 0.6, 1.9), TIMBER.darkened(0.12))
		parts.block(at + Vector3(0, 0.34, side * 0.91), Vector3(0.76, 0.6, 0.08), TIMBER.darkened(0.12))
	parts.block(at + Vector3(0, 0.1, 0), Vector3(0.76, 0.1, 1.76), DARK)
	parts.grain = PartMesh.METAL
	for z: float in [-0.6, 0.6]:
		for side: float in [-1.0, 1.0]:
			parts.block(at + Vector3(side * 0.46, 0.34, z), Vector3(0.03, 0.62, 0.1), IRON)
	parts.grain = PartMesh.PLAIN
	# A blade left to cool, its hilt against the rim.
	parts.rod(at + Vector3(-0.1, 0.35, 0.2), at + Vector3(0.14, 0.78, 0.84), 0.025, STEEL)
	parts.rod(at + Vector3(0.14, 0.78, 0.84), at + Vector3(0.2, 0.89, 1.0), 0.035, SOOT)
	var water := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(2, 2)
	water.mesh = sheet
	var paint := ShaderMaterial.new()
	paint.shader = WATER
	water.material_override = paint
	water.scale = Vector3(0.37, 1, 0.87)
	water.position = at + Vector3(0, 0.52, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	add_child(Works.plume(at + Vector3(0, 0.6, 0.3), Color("eef2f4"), 0.1, 0.3))


func _grindstone(parts: PartMesh, at: Vector3) -> void:
	for x: float in [-0.2, 0.2]:
		for side: float in [-1.0, 1.0]:
			parts.rod(at + Vector3(x, 0, side * 0.42), at + Vector3(x, 0.66, side * 0.03), 0.04, DARK)
		parts.block(at + Vector3(x, 0.16, 0), Vector3(0.05, 0.07, 0.66), DARK)
	var across := Basis(Vector3.BACK, PI * 0.5)
	parts.add(_drum(0.4, 0.4, 0.16, 22), Transform3D(across, at + Vector3(0, 0.64, 0)), STONE.lightened(0.05))
	parts.add(_drum(0.12, 0.12, 0.2, 12), Transform3D(across, at + Vector3(0, 0.64, 0)), DARK)
	parts.rod(at + Vector3(-0.3, 0.64, 0), at + Vector3(0.34, 0.64, 0), 0.03, IRON)
	parts.rod(at + Vector3(0.34, 0.64, 0), at + Vector3(0.34, 0.46, 0.1), 0.025, IRON)
	parts.rod(at + Vector3(0.32, 0.46, 0.1), at + Vector3(0.5, 0.46, 0.1), 0.03, TIMBER)


## Ingots in a pyramid and a basket of charcoal.
func _stores(parts: PartMesh) -> void:
	parts.grain = PartMesh.METAL
	for row in 3:
		for step in 3 - row:
			var at := Vector3(-2.9 + row * 0.15 + step * 0.3, FLOOR + row * 0.14, 0.55)
			_taper(parts, at, Vector2(0.28, 0.66), at + Vector3(0, 0.135, 0), Vector2(0.2, 0.56), Color("7c8796").darkened(0.08 * ((row + step) % 2)))
	parts.grain = PartMesh.PLAIN
	var basket := Vector3(-2.5, FLOOR, -0.45)
	parts.add(_drum(0.42, 0.32, 0.44, 16), Transform3D(Basis.IDENTITY, basket + Vector3(0, 0.22, 0)), Color("a88352"))
	for high: float in [0.14, 0.3, 0.44]:
		parts.ring(basket + Vector3(0, high, 0), 0.33 + high * 0.21, 0.025, Color("c9a468"))
	parts.fine = 0.5
	for step in 15:
		var out: float = 0.3 * sqrt(float(step) / 15.0)
		parts.ball(basket + Vector3(sin(step * 2.4) * out, 0.56 - out * 0.35, cos(step * 2.4) * out), Vector3(0.12, 0.09, 0.1), SOOT.lightened(0.06 * (step % 3)), 0.0, Vector3(step, step, 0))
	parts.fine = 1.0


## A bench under the blades, with what is half made laid out on it.
func _bench(parts: PartMesh, at: Vector3) -> void:
	parts.grain = PartMesh.PLANKS
	parts.block(at + Vector3(0, 0.74, 0), Vector3(1.3, 0.09, 0.7), TIMBER)
	parts.block(at + Vector3(0, 0.22, 0), Vector3(1.1, 0.06, 0.56), TIMBER.darkened(0.2))
	parts.grain = PartMesh.PLAIN
	for x: float in [-0.56, 0.56]:
		for z: float in [-0.27, 0.27]:
			parts.block(at + Vector3(x, 0.36, z), Vector3(0.1, 0.7, 0.1), DARK)
	for step in 2:
		parts.block(at + Vector3(-0.05, 0.81, -0.12 + step * 0.16), Vector3(0.85, 0.025, 0.07), STEEL.darkened(0.1 + step * 0.15), 0.0, Vector3(0, 0.1 - step * 0.16, 0))
	parts.rod(at + Vector3(0.46, 0.78, -0.12), at + Vector3(0.46, 0.98, -0.12), 0.09, Color("5b7f96"), 0.0, 0.06)
	parts.rod(at + Vector3(-0.3, 0.25, 0), at + Vector3(-0.3, 0.5, 0), 0.14, Color("7c4a3a"), 0.0, 0.17)
	parts.rod(at + Vector3(0.1, 0.25, 0.05), at + Vector3(0.1, 0.44, 0.05), 0.12, Color("6b6a58"), 0.0, 0.15)


# --- Shapes -------------------------------------------------------------------

static func _drum(top: float, bottom: float, tall: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = tall
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


## A block whose top is another size than its foot, and may stand off centre.
static func _taper(parts: PartMesh, foot: Vector3, wide: Vector2, head: Vector3, narrow: Vector2, colour: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = []
	for end in 2:
		var size: Vector2 = (wide if end == 0 else narrow) * 0.5
		for turn: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			corners.append((foot if end == 0 else head) + Vector3(turn.x * size.x, 0, turn.y * size.y))
	var faces: Array = [[4, 5, 6, 7], [3, 2, 1, 0]]
	for side in 4:
		var next: int = (side + 1) % 4
		faces.append([side, next, next + 4, side + 4])
	for face: Array in faces:
		var normal: Vector3 = (corners[face[1]] - corners[face[0]]).cross(corners[face[2]] - corners[face[0]]).normalized()
		for index: int in [0, 2, 1, 0, 3, 2]:
			tool.set_normal(normal)
			tool.add_vertex(corners[face[index]])
	parts.add(tool.commit(), Transform3D.IDENTITY, colour)
