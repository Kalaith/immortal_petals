extends "res://assets/characters/lian_ruoxue/lian.gd"
## The Master carries his sword at his hip even when seated. Both hands are free.
const ROBE = preload("res://assets/characters/master/master.gdshader")
var _petals := MultiMesh.new()


func setup(realm: int) -> void:
	super.setup(realm)
	silk.shader = ROBE
	silk.set_shader_parameter("cloth", cloth)
	if not libraries.has(identity):
		libraries[identity] = _master_moves()
	library = libraries[identity]
	$Player.remove_animation_library("")
	$Player.add_animation_library("", library)
	_make_petals()


func _master_moves() -> AnimationLibrary:
	# Share the civilian clips except for his stance and a small open-handed
	# gesture. Keep the other arm clear of the sword.
	var motion := Motion.new()
	motion.skeleton = skeleton
	for clip in library.get_animation_list():
		if clip != &"relax" and clip != &"talk":
			motion.library.add_animation(clip,library.get_animation(clip))
	var rest := motion.change(Motion.REST, {
		"arm_r": Vector3(-4,0,-18), "arm_l": Vector3(-7,0,20)})
	var reply := motion.change(rest, {
		"arm_r": Vector3(-16,8,-16), "fore_r": Vector3(-62,12,-3),
		"hand_r": Vector3(-8,26,15), "head": Vector3(-3,4,3)})
	motion.clip("relax",[0.0,.4,.7,1.0],[rest,motion.change(rest,{"head":Vector3(-4,12,1)}),
			motion.change(rest,{"head":Vector3(3,-6,-3),"torso":Vector3(1,-5,1)}),rest])
	motion.clip("talk",[0.0,.35,.72,1.0],[rest,reply,
			motion.change(reply,{"head":Vector3(5,-3,0),"fore_r":Vector3(-47,18,-7)}),rest])
	return motion.library


func face(expression: String, dt: float) -> void:
	var feeling := expression
	if feeling == "neutral":
		feeling = "amused" if action == "CHAIR" else ("serious" if action == "jog" else "relaxed")
	match feeling:
		"relaxed": feeling = "neutral"
		"serious": feeling = "determined"
	super.face(feeling, dt)
	# One side of the mouth gives away the smile before the other does.
	var smile := .28 + .82*_emotion.y
	var lift := _emotion.x
	offset("LeftSmile", Vector3(.001*smile, .0048*smile, .0004))
	offset("RightSmile", Vector3(-.001*smile, .001*smile, .0004))
	offset("LeftBrow", Vector3(0, .008*lift, .0006))


func secondary(local: Vector3, rate: float, seat: float, dt: float) -> void:
	super.secondary(local, rate, seat, dt)
	# Long overlapping panels enclose *both* legs. Fit their front and back
	# to the stride together so the bindings follow the same curve as the silk.
	for i in 8:
		turn_bone("Skirt"+str(i), Vector3.ZERO)
		turn_bone("Hem"+str(i), Vector3.ZERO)
	var left := skeleton.get_bone_global_pose(_bones.LeftLowerLeg).origin
	var right := skeleton.get_bone_global_pose(_bones.RightLowerLeg).origin
	var ankle_l := skeleton.get_bone_global_pose(_bones.LeftFoot).origin
	var ankle_r := skeleton.get_bone_global_pose(_bones.RightFoot).origin
	var reach := maxf(0, maxf(left.z,right.z)-.034)
	var trail := maxf(0, -minf(ankle_l.z,ankle_r.z)-.035)
	silk.set_shader_parameter("stride", Vector4(reach, maxf(reach*.42, maxf(ankle_l.z,ankle_r.z)*.84),
			maxf(-minf(left.z,right.z),trail*.64), trail*.96))
	silk.set_shader_parameter("spread", Vector2(maxf(0, maxf(left.x,-right.x)-.109),
			maxf(0, maxf(ankle_l.x,-ankle_r.x)-.155)))
	silk.set_shader_parameter("flutter", _sway.z*.26 + .006*sin(_time*1.8))
	_drift()


func _make_petals() -> void:
	# One cupped petal with a notch at its tip. All seven share one draw.
	var mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0,-.014,0), Vector3(-.009,.002,.003), Vector3(-.006,.012,.002),
		Vector3(0,.010,0), Vector3(.006,.012,.002), Vector3(.009,.002,.003)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,3, 1,2,3, 0,3,5, 3,4,5])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("ffc1ca")
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, paint)
	_petals.transform_format = MultiMesh.TRANSFORM_3D
	_petals.mesh = mesh
	_petals.instance_count = 7
	var drift := MultiMeshInstance3D.new()
	drift.multimesh = _petals
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drift)


func _drift() -> void:
	for i in _petals.instance_count:
		var t := fposmod(_time*.19+i*.39,1.0)
		var angle := i*2.4 + _time*.68
		var radius := .45 + .085*sin(2.0*angle)
		var point := Vector3(cos(angle)*radius, 1.6-t*1.48, sin(angle)*radius)
		var turn := Basis.from_euler(Vector3(sin(2.3*angle),i+_time,angle*3.0))
		var size := smoothstep(0,.16,minf(t,1.0-t))
		_petals.set_instance_transform(i,Transform3D(turn.scaled(Vector3.ONE*size),point))
