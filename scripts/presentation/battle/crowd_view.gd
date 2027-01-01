extends Node3D
## The soldiers of both sides: each kind of enemy and the sect's own,
## each as a near model, a plainer one further off and the same without a shadow
## beyond that. The shader walks them and swings their weapons from each copy's
## numbers.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const SOLDIER: Shader = preload("res://scripts/presentation/shaders/soldier.gdshader")
const MOST: int = 640
## Metres from the eye at which the plainer model takes over, and at which its
## shadow goes too.
const PLAIN: float = 17.0
const FAR: float = 30.0
## Metres outside the picture within which a soldier is still drawn, for the
## shadow or spear that reaches into it.
const SPARE: float = 4.0
## Nobody this near her is ever left out, so all who can reach her are seen.
const IN_REACH: float = 2.6

## The open round the soldiers leave about the dancers once the battle is won,
## wider than the camera stands off, and the seconds they take to clear it.
const ROUND: float = 7.5
const CLEARING: float = 0.9

## Models to a tier: the five kinds of enemy, in the order of Trooper's kinds,
## then the sect's own.
const MODELS: int = 6
const CLOTH := Color(1, 0, 0)
const TRIM := Color(0, 1, 0)

var _many: Array[MultiMesh] = []
var _shots: MultiMesh
var _blades: MultiMesh


## `cloth` and `trim` are the enemy's colours.
func _init(cloth: Color, trim: Color) -> void:
	for tier in 3:
		var plain: bool = tier > 0
		var shadow: bool = tier < 2
		for kind in MODELS - 1:
			if kind == Trooper.VILLAGER:
				_add(_soldier(kind, false, plain), Color("d6d2cb"), Color("a9a6ad"), shadow)
				continue
			_add(_soldier(kind, false, plain), cloth.lightened(0.12) if kind == Trooper.ARCHER else cloth, trim, shadow)
		_add(_soldier(Trooper.FOOT, true, plain), Color("dbe7f3"), Color("5f8fc9"), shadow)
	_shots = _shot_mesh(_arrow(), Color("3a2b22"))
	_blades = _shot_mesh(preload("res://scripts/presentation/battle/fx.gd").sector(0.55, 1.0, 130.0), Color("ffffff"))


func _add(mesh: ArrayMesh, cloth: Color, trim: Color, shadow: bool) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	# Without colours of their own, copies are drawn black.
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = MOST
	for index in MOST:
		many.set_instance_color(index, Color.WHITE)
	many.visible_instance_count = 0
	# Copies roam the whole field: never cull the lot by where it started.
	many.custom_aabb = AABB(Vector3(-140, -2, -140), Vector3(280, 20, 280))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var paint := ShaderMaterial.new()
	paint.shader = SOLDIER
	paint.set_shader_parameter("cloth", cloth)
	paint.set_shader_parameter("trim", trim)
	node.material_override = paint
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_many.append(many)


func _shot_mesh(mesh: Mesh, colour: Color) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = 90
	many.visible_instance_count = 0
	many.custom_aabb = AABB(Vector3(-140, -2, -140), Vector3(280, 20, 280))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = colour
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


static func _limb(part: int, joint: float) -> Vector2:
	return Vector2(part / 8.0, joint / 2.0)


static func _soldier(kind: int, ours: bool, far: bool) -> ArrayMesh:
	var archer: bool = kind == Trooper.ARCHER
	var parts := PartMesh.new()
	parts.fine = 0.3 if far else 0.62
	var folk: bool = kind == Trooper.VILLAGER
	var skin := Color("dcd6d6") if folk else Color("e8c4a4")
	var dark := Color("8d8890") if folk else Color("3a3230")
	parts.mark = _limb(0, 0)
	parts.tube([Vector3(0, 0.78, 0), Vector3(0, 1.1, 0), Vector3(0, 1.38, 0)], [Vector2(0.17, 0.13), Vector2(0.19, 0.14), Vector2(0.13, 0.1)], CLOTH)
	parts.tube([Vector3(0, 0.95, 0), Vector3(0, 0.75, 0), Vector3(0, 0.5, 0)], [Vector2(0.18, 0.14), Vector2(0.22, 0.18), Vector2(0.27, 0.23)], CLOTH)
	parts.tube([Vector3(0, 0.9, 0), Vector3(0, 1.0, 0)], [Vector2(0.195, 0.155), Vector2(0.195, 0.155)], TRIM)
	if not archer and not folk:
		parts.block(Vector3(0, 1.18, 0.11), Vector3(0.27, 0.27, 0.07), TRIM)
	parts.ball(Vector3(0, 1.53, 0), Vector3(0.115, 0.13, 0.115), skin)
	for side: float in [-1.0, 1.0] if not far else []:
		parts.ball(Vector3(side * 0.042, 1.54, 0.105), Vector3(0.014, 0.018, 0.01), dark)
	if ours or folk:
		parts.ball(Vector3(0, 1.59, -0.02), Vector3(0.125, 0.11, 0.125), dark)
		parts.ball(Vector3(0, 1.71, -0.04), Vector3(0.05, 0.05, 0.05), dark)
		parts.rod(Vector3(0, 1.66, -0.03), Vector3(0, 1.68, -0.03), 0.055, TRIM)
	else:
		var hat := CylinderMesh.new()
		hat.bottom_radius = 0.27 if archer else 0.17
		hat.top_radius = 0.02
		hat.height = 0.16 if archer else 0.2
		hat.radial_segments = 6 if far else 10
		hat.rings = 0
		parts.add(hat, Transform3D(Basis.IDENTITY, Vector3(0, 1.68, 0)), TRIM if not archer else Color("b99b62"))
	if kind == Trooper.SHIELD:
		# A door of a shield, held square before the body.
		parts.block(Vector3(0.1, 0.84, 0.36), Vector3(0.74, 1.36, 0.06), TRIM)
		parts.block(Vector3(0.1, 0.84, 0.385), Vector3(0.62, 1.24, 0.05), CLOTH)
		parts.ball(Vector3(0.1, 0.92, 0.42), Vector3(0.13, 0.13, 0.06), Color("d8dfe6"))
		for high: float in [0.42, 1.3]:
			parts.block(Vector3(0.1, high, 0.41), Vector3(0.62, 0.07, 0.03), Color("d8dfe6"))
	elif kind == Trooper.DRUMMER:
		# A tall drum on a frame at the back, over the head.
		for side: float in [-0.34, 0.34]:
			parts.rod(Vector3(side, 0.7, -0.3), Vector3(side, 2.75, -0.3), 0.035, dark)
		parts.rod(Vector3(-0.42, 2.75, -0.3), Vector3(0.42, 2.75, -0.3), 0.045, TRIM)
		for layer: Array in [[0.5, 0.56, Color("8f2a22")], [0.42, 0.62, Color("e2cd9f")]]:
			var barrel := CylinderMesh.new()
			barrel.top_radius = layer[0]
			barrel.bottom_radius = layer[0]
			barrel.height = layer[1]
			barrel.radial_segments = 8 if far else 14
			barrel.rings = 0
			parts.add(barrel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.22, -0.3)), layer[2])
	for side in 2:
		var x: float = 0.085 if side == 0 else -0.085
		parts.mark = _limb(1 + side, 0.8)
		parts.rod(Vector3(x, 0.82, 0), Vector3(x, 0.08, 0), 0.07, dark, 0.0, 0.055)
		parts.ball(Vector3(x, 0.06, 0.04), Vector3(0.06, 0.055, 0.12), dark)
	for side in 2:
		# The weapon arm is the right one, at -X.
		var x: float = -0.22 if side == 0 else 0.22
		parts.mark = _limb(3 + side, 1.32)
		parts.rod(Vector3(x, 1.34, 0), Vector3(x, 0.92, 0), 0.06, CLOTH, 0.0, 0.05)
		parts.ball(Vector3(x, 0.88, 0), Vector3.ONE * 0.05, skin)
		if kind == Trooper.DRUMMER:
			parts.rod(Vector3(x, 0.9, 0), Vector3(x, 0.55, 0.12), 0.025, Color("e9d3a0"))
			parts.ball(Vector3(x, 0.53, 0.13), Vector3.ONE * 0.06, TRIM)
		elif side == 0 and not archer and not folk:
			parts.rod(Vector3(x, 0.88, -0.6), Vector3(x, 0.88, 1.15), 0.02, Color("7a5a3a"))
			parts.rod(Vector3(x, 0.88, 1.13), Vector3(x, 0.88, 1.45), 0.05, Color("d8dfe6"), 0.0, 0.002)
		elif side == 1 and archer:
			for step in 6:
				var a: float = lerpf(-1.1, 1.1, step / 6.0)
				var b: float = lerpf(-1.1, 1.1, (step + 1) / 6.0)
				parts.rod(Vector3(x, 0.88 - cos(a) * 0.5 + 0.35, sin(a) * 0.6 + 0.05), Vector3(x, 0.88 - cos(b) * 0.5 + 0.35, sin(b) * 0.6 + 0.05), 0.02, Color("7a4a2a"))
	return parts.commit(false)


static func _arrow() -> Mesh:
	var parts := PartMesh.new()
	parts.rod(Vector3(0, 0, -0.5), Vector3(0, 0, 0.4), 0.025, Color.WHITE)
	parts.rod(Vector3(0, 0, 0.4), Vector3(0, 0, 0.6), 0.06, Color.WHITE, 0.0, 0.0)
	parts.block(Vector3(0, 0, -0.45), Vector3(0.14, 0.01, 0.18), Color.WHITE)
	return parts.commit(false)


## Draws every soldier and shot, `blend` of the way from the last tick. `won` is
## the seconds since victory: they step back from the leader and look on.
func show_state(sim: RefCounted, blend: float, tones: Dictionary, camera: Camera3D, won: float = 0.0) -> void:
	var cleared: float = smoothstep(0.0, CLEARING, won)
	var counts: Array[int] = []
	counts.resize(MODELS * 3)
	# Left and right edges of the picture, facing outwards.
	var sides: Array[Plane] = camera.get_frustum()
	var left: Plane = sides[2]
	var right: Plane = sides[4]
	var hero: Vector2 = sim.hero.prev.lerp(sim.hero.pos, blend)
	var eye := Vector2(camera.position.x, camera.position.z)
	var ahead := -Vector2(camera.basis.z.x, camera.basis.z.z).normalized()
	var resting: int = sim.troops.size()
	for place in resting + sim.folk.size():
		# Villagers out of the fight lie where they fell, or sit.
		var still: bool = place >= resting
		var one: Trooper = sim.folk[place - resting] if still else sim.troops[place]
		var group: int = Trooper.VILLAGER if one.helper else MODELS - 1 if one.team == 0 else one.kind
		var at: Vector2 = one.prev.lerp(one.pos, blend)
		var facing: Vector2 = one.dir
		var stepping: bool = false
		if still and one.state != Trooper.DEAD:
			facing = facing.rotated(sin(sim.clock * 0.7 + one.slot) * 0.9)
		if won > 0.0 and one.state != Trooper.DEAD and not still:
			var apart: Vector2 = at - sim.hero.pos
			var off: float = apart.length()
			if off > 0.05 and off < ROUND + 2.0:
				# Those nearest end at the edge of the round, the rest a little behind.
				var back: float = ROUND + off * 2.0 / (ROUND + 2.0)
				at = sim.hero.pos + apart / off * lerpf(off, maxf(off, back), cleared)
				facing = one.dir.slerp(-apart / off, cleared) if absf(one.dir.dot(apart / off)) < 0.99 else -apart / off
				stepping = cleared < 1.0
		var out: Vector2 = at - eye
		# Nobody is drawn who stands well behind the camera.
		if out.dot(ahead) < -4.0:
			continue
		var body := Vector3(at.x, 1.0, at.y)
		if left.distance_to(body) > SPARE or right.distance_to(body) > SPARE:
			continue
		# Nor one whose back would fill the picture, unless he is about to strike her.
		if won <= 0.0 and not (one.state == Trooper.WINDUP and one.target == sim.hero) and ClearView.soldier_covers(hero, camera.position, at, IN_REACH):
			continue
		var far: float = out.length_squared()
		if far > FAR * FAR:
			group += MODELS * 2
		elif far > PLAIN * PLAIN:
			group += MODELS
		if counts[group] >= MOST:
			continue
		var turn := Basis(Vector3.UP, atan2(facing.x, facing.y))
		var size: float = 1.0
		var high: float = one.height
		if one.state == Trooper.DEAD or (one.state == Trooper.TUMBLE and one.height > 0.05):
			var fall: float = minf(one.time * 4.5, PI * 0.5)
			var along := Vector3(one.velocity.y, 0, -one.velocity.x)
			if still:
				# Half up already as the sound comes to them.
				fall = PI * 0.5 * (smoothstep(0.0, 0.5, one.rest) if one.driven > 0.0 else 1.0)
				along = Vector3(facing.y, 0, -facing.x)
			if along.length() > 0.1:
				turn = Basis(along.normalized(), fall) * turn
			high += 0.15
			if one.state == Trooper.DEAD:
				size = 1.0 if one.kind == Trooper.VILLAGER else 1.0 - smoothstep(0.8, 1.3, one.time)
		turn = turn.scaled(Vector3.ONE * maxf(size, 0.01) * (0.95 + (one.slot % 5) * 0.03))
		_many[group].set_instance_transform(counts[group], Transform3D(turn, Vector3(at.x, high, at.y)))
		var swing: float = 0.0
		if one.state == Trooper.WINDUP:
			swing = 0.05 + minf(one.time / (1.1 if one.kind == Trooper.ARCHER else 0.65), 1.0) * 0.64
		elif one.state == Trooper.STRIKE:
			swing = 0.7 + minf(one.time / 0.35, 1.0) * 0.3
		elif one.kind == Trooper.DRUMMER and one.target == null and sim.camps[one.camp].awake:
			swing = 0.05 + fmod(sim.clock * 1.82, 1.0) * 0.9
		var stride: float = one.stride * 2.6 if one.velocity.length() > 0.3 else 0.0
		if still:
			stride = 0.0
			swing = 2.0 if one.state != Trooper.DEAD and one.time > one.rest else 0.0
		elif won > 0.0:
			stride = won * 11.0 if stepping else 0.0
			swing = 0.0
		var heat: float = one.flash * 5.0 + (0.25 if one.burn > 0.0 else 0.0)
		_many[group].set_instance_custom_data(counts[group], Color(stride, swing, heat, 1.0 if one.chill > 0.0 else (-1.0 if one.driven > 0.0 else 0.0)))
		counts[group] += 1
	for group in counts.size():
		_many[group].visible_instance_count = counts[group]
	var arrows: int = 0
	var blades: int = 0
	for shot: Dictionary in sim.shots:
		var at: Vector2 = (shot.prev as Vector2).lerp(shot.pos, blend)
		var turn := Basis(Vector3.UP, atan2(shot.dir.x, shot.dir.y))
		if shot.arrow:
			if arrows < 90:
				_shots.set_instance_transform(arrows, Transform3D(turn, Vector3(at.x, 1.15, at.y)))
				_shots.set_instance_color(arrows, Color.WHITE if shot.owner == null else Color(6.0, 4.6, 2.2))
				arrows += 1
		elif blades < 90:
			var size: float = float(shot.width) * 0.62
			_blades.set_instance_transform(blades, Transform3D(turn.scaled(Vector3.ONE * size), Vector3(at.x, 1.05, at.y) - turn.z * size * 0.7))
			_blades.set_instance_color(blades, tones[shot.owner.element] if shot.team == 0 else Color("ffd24a") if shot.hit.get("returns", false) else Color("e8b4ff"))
			blades += 1
	_shots.visible_instance_count = arrows
	_blades.visible_instance_count = blades
