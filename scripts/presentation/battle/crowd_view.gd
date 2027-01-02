extends Node3D
## The soldiers of both sides: each kind of enemy and the sect's own,
## each as a near model, a plainer one further off and the same without a shadow
## beyond that. The shader walks them and swings their weapons from each copy's
## numbers.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const TroopMesh = preload("res://scripts/presentation/battle/troop_mesh.gd")
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Detail = preload("res://scripts/presentation/world/detail.gd")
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
## Metres to a soldier's waist, and how high it lies when he is flat.
const WAIST: float = 0.95
const LYING: float = 0.17
## Over the dark of the enemy's arrows: pale blue. Hers sent back are gold.
const OUR_ARROW := Color(2.6, 4.6, 7.4)

## Models to a tier: the five kinds of enemy, in the order of Trooper's kinds,
## then the sect's own with a spear, with a shield as well, and with a bow.
const MODELS: int = 8
const OURS: int = 5
const BEARER: int = 6
const BOWMAN: int = 7
## As many bands as the shader has colours for.
const BANDS: int = 16

var _many: Array[MultiMesh] = []
var _paints: Array[ShaderMaterial] = []
var _shots: MultiMesh
var _blades: MultiMesh


## `cloth` and `trim` are the enemy's colours, `rank` our soldiers' training.
func _init(cloth: Color, trim: Color, rank: int = 0) -> void:
	var taught: int = CompanyLook.of(rank)
	var worn: Dictionary = CompanyLook.LOOKS[taught]
	for tier in 3:
		for group in MODELS:
			var ally: bool = group >= OURS
			var kind: int = _motion(group)
			# The two distant tiers share geometry. Only the nearer casts a shadow.
			var mesh: Mesh = _many[MODELS + group].mesh if tier == 2 else TroopMesh.build(kind, ally, tier > 0, taught)
			if ally:
				_add(mesh, Color(worn.cloth), Color(worn.trim), tier < 2)
			elif kind == Trooper.VILLAGER:
				_add(mesh, Color("d6d2cb"), Color("a9a6ad"), tier < 2)
			else:
				_add(mesh, cloth.lightened(0.12) if kind == Trooper.ARCHER else cloth, trim, tier < 2)
	_shots = _shot_mesh(_arrow(), Color("3a2b22"))
	_blades = _shot_mesh(preload("res://scripts/presentation/battle/spell_shapes.gd").thrown(), Color("ffffff"), true)


## The coat is a soldier's trim: it takes the cloth the banner is made of.
## Our soldiers' models learn the colours of the lands that send bands. Which
## band one came with is told by fours in the last of its copy's numbers.
func befriend(friends: Array[Dictionary]) -> void:
	var cloths := PackedColorArray()
	var trims := PackedColorArray()
	for place in BANDS:
		cloths.append(Color(friends[place].trim) if place < friends.size() else Color.WHITE)
		trims.append(Color(friends[place].cloth) if place < friends.size() else Color.WHITE)
	for index in _paints.size():
		if index % MODELS >= OURS:
			_paints[index].set_shader_parameter("band_cloth", cloths)
			_paints[index].set_shader_parameter("band_trim", trims)


func _add(mesh: Mesh, cloth: Color, trim: Color, shadow: bool) -> void:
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
	paint.set_shader_parameter("rank", _motion(_many.size() % MODELS))
	node.material_override = paint
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_many.append(many)
	_paints.append(paint)


## The kind a group is: ours carry their arms and move as the enemy's do.
static func _motion(group: int) -> int:
	return {OURS: Trooper.FOOT, BEARER: Trooper.SHIELD, BOWMAN: Trooper.ARCHER}.get(group, group)


func _shot_mesh(mesh: Mesh, colour: Color, clear: bool = false) -> MultiMesh:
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
	if clear:
		var fan := ShaderMaterial.new()
		fan.shader = preload("res://scripts/presentation/shaders/fan.gdshader")
		fan.set_shader_parameter("thrown_fan", preload("res://assets/textures/spells/thrown_fan.png"))
		node.material_override = fan
	else:
		node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


## A body knocked `fall` of the way over. It rolls as it goes, so that it comes
## down on its back or its face and not on its weapon, and no two lie in line.
static func _thrown(one: Trooper, facing: Vector2, fall: float, limp: float) -> Basis:
	var along := Vector3(one.fall_dir.y, 0, -one.fall_dir.x)
	var yaw: float = atan2(facing.x, facing.y)
	var aside: float = 0.0
	if one.kind != Trooper.VILLAGER:
		var lies: float = atan2(-one.fall_dir.x, -one.fall_dir.y) + ((one.make * 11) % 9 - 4) * 0.09
		if on_face(one, facing):
			lies += PI
		yaw = lerp_angle(yaw, lies, limp)
		aside = ((one.make * 5) % 13 - 6) * 0.14 * limp
	return Basis(Vector3.UP, aside) * Basis(along.normalized(), fall) * Basis(Vector3.UP, yaw)


## Whether it ends up face down: struck from behind, or turned over in the air.
## Never with a shield beneath it, and never on a drum.
static func on_face(one: Trooper, facing: Vector2) -> bool:
	if one.kind == Trooper.DRUMMER:
		return true
	if one.bearer or one.kind == Trooper.SHIELD:
		return false
	return (facing.dot(one.fall_dir) > 0.3) != (one.make % 4 == 1)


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
	var plain: float = Detail.reach(PLAIN, Detail.SOLDIERS)
	var unshaded: float = Detail.reach(FAR, Detail.SOLDIERS)
	for place in resting + sim.folk.size():
		# Villagers out of the fight lie where they fell, or sit.
		var still: bool = place >= resting
		var one: Trooper = sim.folk[place - resting] if still else sim.troops[place]
		if not one.junior.is_empty():
			# Drawn as herself (junior_view.gd).
			continue
		var group: int = Trooper.VILLAGER if one.helper else (BEARER if one.bearer else BOWMAN if one.kind == Trooper.ARCHER else OURS) if one.team == 0 else one.kind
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
		var fallen: bool = one.state == Trooper.DEAD
		if not fallen and won <= 0.0 and not (one.state == Trooper.WINDUP and one.target == sim.hero) and ClearView.soldier_covers(hero, camera.position, at, IN_REACH):
			continue
		var far: float = out.length_squared()
		if far > unshaded * unshaded:
			group += MODELS * 2
		elif far > plain * plain:
			group += MODELS
		if counts[group] >= MOST:
			continue
		var turn := Basis(Vector3.UP, atan2(facing.x, facing.y))
		var high: float = one.height
		var size: float = 0.95 + (one.slot % 5) * 0.03
		var limp: float = 0.0
		if fallen or one.state == Trooper.TUMBLE:
			var fall: float = lerpf(one.lean_was, one.lean, blend)
			if still:
				# Half up already as the sound comes to them.
				fall = PI * 0.5 * (smoothstep(0.0, 0.5, one.rest) if one.driven > 0.0 else 1.0)
			limp = clampf(fall / (PI * 0.5), 0.0, 1.0)
			turn = _thrown(one, facing, fall, limp)
			# Turned about the waist, which comes down to the ground with the rest.
			high += size * WAIST * absf(cos(fall)) + LYING * absf(sin(fall))
		turn = turn.scaled(Vector3.ONE * size)
		var foot := Vector3(at.x, high, at.y)
		if limp > 0.0:
			foot -= turn.y * WAIST
		elif fallen or one.state == Trooper.TUMBLE:
			foot.y -= size * WAIST
		_many[group].set_instance_transform(counts[group], Transform3D(turn, foot))
		var swing: float = 0.0
		if one.state == Trooper.WINDUP:
			swing = 0.05 + minf(one.time / float(sim.rules.troop[Trooper.NAMES[one.kind]].windup), 1.0) * 0.64
		elif one.state == Trooper.STRIKE:
			swing = 0.7 + minf(one.time / 0.35, 1.0) * 0.3
		elif not fallen and one.kind == Trooper.DRUMMER and one.target == null and sim.camps[one.camp].awake:
			swing = 0.05 + fmod(sim.clock * 1.82, 1.0) * 0.9
		var stride: float = one.stride * 2.6 if not fallen and one.velocity.length() > 0.3 else 0.0
		if still:
			stride = 0.0
			swing = 2.0 if one.state != Trooper.DEAD and one.time > one.rest else 0.0
		elif won > 0.0:
			stride = won * 11.0 if stepping else 0.0
			swing = 0.0
		if limp > 0.0:
			# The shader lays the limbs out by its make, and flings them while it flies.
			stride = one.make + minf(one.height * 0.5 + absf(one.rise) * 0.07, 0.95)
			# Limp well before he is down.
			swing = -minf(limp * 2.5, 1.0)
		var heat: float = one.flash * 5.0 + (0.25 if one.burn > 0.0 else 0.0)
		_many[group].set_instance_custom_data(counts[group], Color(stride, swing, heat, (1.0 if one.chill > 0.0 else (-1.0 if one.driven > 0.0 else 0.0)) + 4.0 * (one.band + 1)))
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
				_shots.set_instance_color(arrows, Color(6.0, 4.6, 2.2) if shot.owner != null else OUR_ARROW if shot.team == 0 else Color.WHITE)
				arrows += 1
		elif blades < 90:
			var size: float = float(shot.width) * 0.62
			_blades.set_instance_transform(blades, Transform3D(turn.scaled(Vector3.ONE * size), Vector3(at.x, 1.05, at.y) - turn.z * size * 0.7))
			_blades.set_instance_color(blades, tones[shot.owner.element] if shot.team == 0 else Color("ffd24a") if shot.hit.get("returns", false) else Color("e8b4ff"))
			blades += 1
	_shots.visible_instance_count = arrows
	_blades.visible_instance_count = blades
