extends Node3D
const Motion = preload("res://assets/characters/lian_ruoxue/motion.gd")
const P = Motion.P
const SILK = preload("res://assets/characters/lian_ruoxue/silk.gdshader")
const CLOTH = preload("res://assets/characters/lian_ruoxue/brocade.png")
const MOODS := {
	"neutral":Vector4.ZERO, "smile":Vector4(0.3,0.7,0.0,0.12),
	"amused":Vector4(0.6,1,0.35,0.25), "concerned":Vector4(0.45,-0.6,0.1,0.05),
	"determined":Vector4(-0.42,-0.18,0,0.15), "angry":Vector4(-0.78,-0.6,0.34,0.22),
	"surprised":Vector4(1,0,1,-0.15)
}
static var library: AnimationLibrary
var skeleton: Skeleton3D
var tree: AnimationTree
var channel := AnimationNodeAnimation.new()
var silk := ShaderMaterial.new()
var socket := BoneAttachment3D.new()
var action := ""
var phase := 0.0
var speed := 0.0
var hit := ""
var hit_phase := 0.0
var mood := ""
var wink := Vector2.ZERO
var focus := Vector2.ZERO
var _emotion := Vector4.ZERO
var _time := 0.0
var _last_yaw := 0.0
var _sway := Vector3.ZERO
var _velocity := Vector3.ZERO
var _fold := 0.0
var _last := {}
var _blend := 0.0
var _bones := {}
var _base := {}
var _armed := false
var _chair := 0.0
var celebration := ""
var elapsed := 0.0
var poses: Dictionary = (P as Script).get_script_constant_map()

func celebrate(clip: String) -> void:
	celebration = clip
	elapsed = 0.0

func setup(realm: int) -> void:
	skeleton = $Model/Ruoxue/Skeleton3D
	tree = $Tree
	for i in skeleton.get_bone_count():
		var key := String(skeleton.get_bone_name(i))
		_bones[key] = i
		_base[key] = skeleton.get_bone_rest(i)
	silk.shader = SILK
	silk.set_shader_parameter("cloth",CLOTH)
	silk.set_shader_parameter("realm",float(realm))
	for mesh: MeshInstance3D in skeleton.find_children("*","MeshInstance3D",false,false):
		mesh.material_override = silk
		mesh.extra_cull_margin = 1.5
		mesh.lod_bias = 0.55
	socket.name = "SwordSocket"
	skeleton.add_child(socket)
	socket.bone_name = "Sword"
	if library == null:
		library = Motion.new().build(skeleton)
	$Player.add_animation_library("",library)
	var graph := AnimationNodeBlendTree.new()
	channel.animation = "guard"
	graph.add_node("Clip",channel)
	graph.add_node("Time",AnimationNodeTimeSeek.new())
	graph.connect_node("Time",0,"Clip")
	graph.connect_node("output",0,"Time")
	tree.tree_root = graph
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true

func strike(label: String, seconds: float, contact: float, total: float, floats: bool) -> void:
	hit = label
	if label=="cast" and floats:
		hit = "lotus"
	elif label=="spin" and total>0.85:
		hit = "snow"
	if hit in ["lotus","snow"]:
		hit_phase = seconds/total
	elif seconds<contact:
		hit_phase = 0.36*seconds/maxf(0.001,contact)
	else:
		hit_phase = 0.36+0.64*(seconds-contact)/maxf(0.001,total-contact)

func sample(label: String, at: float, dt: float) -> void:
	if action!=label:
		_last.clear()
		if action!="":
			for key: String in Motion.CHANNELS.values():
				_last[key] = skeleton.get_bone_pose_rotation(_bones[key])
		_blend = 0.0
		action = label
		channel.animation = label
	phase = clampf(at,0,1)
	tree.set("parameters/Time/seek_request",phase)
	tree.advance(0)
	_blend = minf(1,_blend+dt*(24 if hit!="" else 7))
	if _blend<1:
		for key: String in _last:
			var q: Quaternion = _last[key]
			skeleton.set_bone_pose_rotation(_bones[key],q.slerp(skeleton.get_bone_pose_rotation(_bones[key]),smoothstep(0,1,_blend)))

func animate(body: Node3D, dt: float) -> void:
	_time += dt
	_armed = body.weapon=="jian" and not body._unarmed and body._seat<1.0
	for name_tag: String in ["Grip","Jian","Open","Legs"]:
		skeleton.get_node(name_tag).visible = (body._seat<1.0 if name_tag=="Legs" else (_armed != (name_tag=="Open")))
	var yaw: float = body.rotation.y+deg_to_rad(body._spin)
	var rate := clampf(angle_difference(_last_yaw,yaw)/maxf(dt,0.001),-9,9)
	_last_yaw = yaw
	var local: Vector3 = Basis(Vector3.UP,-yaw)*body._drag
	var label := "guard" if _armed else "relax"
	var at := fmod(_time/4.3,1.0)
	if hit!="":
		label = hit
		at = hit_phase
	elif body._lean.x < -60:
		label = "down"
	elif body._wanted == P.TALK:
		label = "talk"
		at = fmod(_time/2.3,1)
	elif speed>0.3 or absf(rate)>1.4:
		label = "run" if speed>4 else ("walk" if _armed else "stroll")
		if speed<0.3:
			label = "turn"
		elif absf(local.x)>absf(local.z):
			label = "left" if local.x>0 else "right"
		elif local.z>0.06:
			label = "back"
		at = fposmod(body._stride/TAU if speed>0.3 else _time*1.6,1)
	else:
		for key: String in ["HURT","STUNNED","DODGE","BOW","PARRY","KNEEL","SIT","CHAIR"]:
			if body._wanted == poses[key]:
				label = key
				break
	if celebration!="":
		elapsed += dt
		label = celebration
		at = minf(1,elapsed/2.1)
		if at>=1:
			celebration = ""
	sample(label,at,dt)
	var expression := "neutral"
	if hit!="":
		expression = "determined"
	elif label=="talk":
		expression = "amused"
	elif label in ["HURT","STUNNED","KNEEL"]:
		expression = "concerned"
	face(mood if mood!="" else expression,dt)
	secondary(local,rate,body._seat,dt)
	_chair = lerpf(_chair,1.0 if body._in_chair else 0.0,1-exp(-14*dt))
	silk.set_shader_parameter("chair",_chair)
	silk.set_shader_parameter("seated",_fold)
	silk.set_shader_parameter("flash",body._flash*0.7)
	var tint: Variant = body.surface.get_shader_parameter("tint")
	if tint!=null:
		silk.set_shader_parameter("tint",tint)
	hit = ""
	speed = 0

func offset(key: String, shift: Vector3) -> void:
	var id: int = _bones[key]
	var parent := skeleton.get_bone_parent(id)
	var base: Transform3D = _base[key]
	skeleton.set_bone_pose_position(id,base.origin+skeleton.get_bone_global_rest(parent).basis.inverse()*shift)

func turn_bone(key: String, turn: Vector3) -> void:
	var id: int = _bones[key]
	var basis := skeleton.get_bone_global_rest(id).basis.orthonormalized()
	var rest: Transform3D = _base[key]
	var local := rest.basis.orthonormalized()*basis.inverse()*Basis.from_euler(turn)*basis
	skeleton.set_bone_pose_rotation(id,local.get_rotation_quaternion())

func face(expression: String,dt: float) -> void:
	_emotion = _emotion.lerp(MOODS.get(expression,Vector4.ZERO),1-exp(-12*dt))
	var blink := maxf(0,1-absf(fmod(_time+0.23*sin(_time*1.3),3.76)-3.4)*10)
	if action in ["SIT","down"]:
		blink = 1
	var jaw := _emotion.z+(0.55*absf(sin(12*_time)) if action=="talk" else 0.0)
	offset("Jaw",Vector3(0,-jaw*0.004,0.0005*jaw))
	for i in 2:
		var p := "Right" if i==0 else "Left"
		var side := -1.0 if i==0 else 1.0
		var close := maxf(wink[i],blink)
		var gaze := focus.limit_length()+Vector2(0.28*sin(_time*1.8),0.1*cos(_time*3.2))
		var scale_y := maxf(.015,(1-close)*(1-_emotion.w))
		for feature: String in ["Eye","Lid"]:
			skeleton.set_bone_pose_scale(_bones[p+feature],Vector3(1,scale_y,1))
			var look := gaze if feature=="Eye" else Vector2.ZERO
			offset(p+feature,Vector3(look.x*.001,look.y*.001-close*.001,0.0002))
		offset(p+"Brow",Vector3(0,.004*_emotion.x,.0003))
		turn_bone(p+"Brow",Vector3(0,0,-side*_emotion.x*.23))
		offset(p+"Smile",Vector3(side*_emotion.y*.001,.003*_emotion.y-jaw*.001,.0003))

func secondary(local: Vector3, rate: float, seat: float, dt: float) -> void:
	var impulse := sin(PI*phase) if hit!="" else 0.0
	var goal := Vector3(-local.z*.86+impulse*.16,rate*-.034,local.x*.45-rate*.025)
	var h := minf(dt,0.04)
	_velocity += ((goal-_sway)*92-16*_velocity)*h
	_sway = (_sway+_velocity*h).limit_length(.6)
	_fold = lerpf(_fold,seat if seat==1 else 0.0,1-exp(-12*dt))
	turn_bone("Chest",Vector3(.017*sin(_time*1.9),0,0))
	for j in 13:
		var flutter := .022*sin(_time*2.3+j*.43)
		turn_bone("Lock"+str(j),_sway*.48+Vector3(flutter,0,flutter))
		turn_bone("Tip"+str(j),_sway*.52+Vector3(0,0,flutter*2))
	turn_bone("HairTie",_sway*1.2)
	turn_bone("Sash",_sway*.72)
	turn_bone("SashTip",_sway*.52)
	for p: String in ["Right","Left"]:
		turn_bone(p+"Drop",_sway*.82)
		turn_bone(p+"Pin",_sway*.58)
		turn_bone(p+"Sleeve",_sway*.35+Vector3(impulse*.17,0,0))
	for i in 8:
		var angle := i*PI/4
		var forward := maxf(0,cos(angle))
		var run := minf(1,speed/5)
		var lift := run*forward*(.37+.19*sin(TAU*phase)*signf(sin(angle)))
		var turn := _sway*.3+Vector3(-lift,0,0)
		turn_bone("Skirt"+str(i),turn)
		turn_bone("Hem"+str(i),turn*.45)
