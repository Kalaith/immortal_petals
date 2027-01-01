extends Node3D
## The tribulation as it is seen: a bare round summit over a sea of cloud, the
## marks where lightning is about to fall, the bolts, and the storm's heart.
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const TONE := Color("b9a8ff")
const WARN := Color("ffd24a")
const ALOFT: float = 15.0

## Strike id -> its mark on the ground.
var _marks: Dictionary = {}
var _heart := Node3D.new()
var _shells: Array[MeshInstance3D] = []
var _clock: float = 0.0
var _high: float = ALOFT
var _flash: float = 0.0
var _sun: DirectionalLight3D
var _sun_rests: float = 0.0
var _rng := RandomNumberGenerator.new()


func build(sim: RefCounted, sun: DirectionalLight3D) -> void:
	_sun = sun
	_sun_rests = sun.light_energy
	_build_summit(sim.summit)
	for step in 3:
		var shell := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.7 + step * 0.35
		ball.height = ball.radius * 2.0
		ball.radial_segments = 20
		ball.rings = 10
		shell.mesh = ball
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.disable_fog = true
		if step > 0:
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		paint.albedo_color = [Color("fff6d8"), Color(TONE, 0.45), Color(TONE, 0.22)][step]
		shell.material_override = paint
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_heart.add_child(shell)
		_shells.append(shell)
	for step in 3:
		var hoop := MeshInstance3D.new()
		var band := TorusMesh.new()
		band.inner_radius = 1.5 + step * 0.22
		band.outer_radius = band.inner_radius + 0.07
		band.rings = 40
		band.ring_segments = 6
		hoop.mesh = band
		hoop.material_override = _shells[1].material_override
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_heart.add_child(hoop)
		_shells.append(hoop)
	add_child(_heart)


func _build_summit(wide: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	add_child(_table(wide))
	var floor_ := MeshInstance3D.new()
	var slab := CylinderMesh.new()
	slab.top_radius = wide + 2.15
	slab.bottom_radius = slab.top_radius
	slab.height = 0.04
	slab.radial_segments = 48
	floor_.mesh = slab
	floor_.material_override = Scenery.ground_paint("summit", [Vector3(0, 0, wide + 0.4)], [])
	floor_.position.y = 0.0
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_)
	for inlay: Array in [[wide - 0.5, wide - 0.2], [wide * 0.52, wide * 0.54], [1.9, 2.1]]:
		var band := MeshInstance3D.new()
		band.mesh = Fx.sector(inlay[0], inlay[1], 360.0)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("5f5c78")
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		band.material_override = paint
		band.position.y = 0.03
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(band)
	for step in 8:
		var out: Vector3 = Vector3(sin(TAU * (step + 0.5) / 8.0), 0, cos(TAU * (step + 0.5) / 8.0))
		var lamp: MeshInstance3D = Buildings.lantern(1.5)
		lamp.position = out * (wide + 1.3)
		add_child(lamp)
	var rocks: Array = []
	for step in 26:
		var turn: float = TAU * step / 26.0 + rng.randf_range(-0.1, 0.1)
		var size: float = rng.randf_range(1.0, 2.6)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(sin(turn), 0, cos(turn)) * (wide + 2.9) + Vector3(0, -0.9 - rng.randf() * 0.8, 0)))
	add_child(Plants.plant("rock", rocks))
	# One plum holds on at the back of the rock, where the sect's own began.
	add_child(Plants.plant("plum", [Plants.place(Vector3(-4.5, -0.3, -wide - 3.2), 1.15, rng)]))
	var below := Node3D.new()
	below.position.y = -26.0
	add_child(below)
	Scenery.peaks(below, "summit", wide + 14.0, 20)
	for layer in 3:
		var cloud := MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.size = Vector2.ONE * 420.0
		cloud.mesh = sheet
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(Scenery.colour("summit", "mist"), 0.5)
		cloud.material_override = paint
		cloud.position.y = -7.0 - layer * 2.5
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)


## The floor of the summit, and the rock it is cut from.
static func _table(wide: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var stone := CylinderMesh.new()
	stone.top_radius = wide + 2.2
	stone.bottom_radius = wide * 1.7
	stone.height = 24.0
	stone.radial_segments = 48
	stone.rings = 3
	node.mesh = stone
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("8d8a9c")
	paint.roughness = 1.0
	node.material_override = paint
	node.position.y = -12.0
	return node


func show_state(sim: RefCounted, fx: Fx, delta: float) -> void:
	_clock += delta
	for id: int in _marks.keys():
		if not sim.strikes.any(func(strike: Dictionary) -> bool: return strike.id == id):
			_marks[id].queue_free()
			_marks.erase(id)
	for strike: Dictionary in sim.strikes:
		if strike.left > strike.full or strike.left <= 0.0:
			continue
		if not _marks.has(strike.id):
			var made: MeshInstance3D = fx.warning({"shape": "circle", "radius": strike.radius})
			made.position = Vector3(strike.pos.x, 0.06, strike.pos.y)
			made.material_override.set_shader_parameter("tone", WARN)
			_marks[strike.id] = made
		_marks[strike.id].material_override.set_shader_parameter("fill", 1.0 - float(strike.left) / float(strike.full))
	if sim.trial.is_empty():
		return
	var heart: RefCounted = sim.trial.heart
	var down: bool = sim.fighters.has(heart) and heart.standing()
	_high = lerpf(_high, 1.5 if down else ALOFT, 1.0 - exp(-(7.0 if down else 3.0) * delta))
	_heart.visible = heart.standing()
	_heart.position = Vector3(heart.pos.x, _high + sin(_clock * 2.0) * 0.12, heart.pos.y)
	for index in _shells.size():
		var shell: MeshInstance3D = _shells[index]
		if index < 3:
			shell.scale = Vector3.ONE * (1.0 + 0.07 * sin(_clock * (9.0 - index * 2.0) + index))
		else:
			shell.rotation = Vector3(_clock * (0.7 + index * 0.2), _clock * 0.9, index * 1.1)
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_sun.light_energy = _sun_rests * (1.0 + _flash * 1.6)


func bolt(fx: Fx, at: Vector2, radius: float) -> void:
	_flash = minf(_flash + 0.35, 1.0)
	var node := MeshInstance3D.new()
	node.mesh = _fork()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.albedo_color = Color("fbf6ff")
	node.material_override = paint
	node.position = Vector3(at.x, 0, at.y)
	fx._play(node, 0.26, func(share: float) -> void: paint.albedo_color.a = 1.0 - share * share)
	fx.ring(at, radius * 1.25, TONE, 0.35)
	fx.spark(at, "none", true)


## A jagged column out of the sky, as two crossed ribbons, thinner as it rises.
func _fork() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = [Vector3.ZERO]
	while points.back().y < 30.0:
		var last: Vector3 = points.back()
		points.append(Vector3(last.x * 0.7 + _rng.randf_range(-1.0, 1.0), last.y + _rng.randf_range(1.4, 3.0), last.z * 0.7 + _rng.randf_range(-1.0, 1.0)))
	for across: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for index in points.size() - 1:
			var wide: float = 0.2 if index > 0 else 0.3
			var a: Vector3 = points[index]
			var b: Vector3 = points[index + 1]
			for corner: Vector3 in [a - across * wide, a + across * wide, b - across * 0.2, b - across * 0.2, a + across * wide, b + across * 0.2]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corner)
	return tool.commit()
