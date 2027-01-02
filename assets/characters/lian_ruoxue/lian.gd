extends Node3D
const Motion = preload("res://assets/characters/lian_ruoxue/motion.gd")
const DanceSilk = preload("res://assets/characters/lian_ruoxue/dance_silk.gd")
const P = Motion.P
const Balance = preload("res://addons/hatchery/core/balance.gd")
const SILK = preload("res://assets/characters/lian_ruoxue/silk.gdshader")
const CLOTH = preload("res://assets/characters/lian_ruoxue/brocade.png")
const MOODS := {
	"neutral":Vector4.ZERO, "smile":Vector4(0.3,0.7,0.0,0.12),
	"amused":Vector4(0.6,1,0.35,0.25), "concerned":Vector4(0.45,-0.6,0.1,0.05),
	"determined":Vector4(-0.42,-0.18,0,0.15), "angry":Vector4(-0.78,-0.6,0.34,0.22),
	"surprised":Vector4(1,0,1,-0.15)
}
@export var identity := "lian"
@export var cloth: Texture2D = CLOTH
static var libraries := {}
var library: AnimationLibrary
var equipment: MeshInstance3D
var skeleton: Skeleton3D
var tree: AnimationTree
var channel := AnimationNodeAnimation.new()
var silk := ShaderMaterial.new()
var socket := BoneAttachment3D.new()
var action := ""
var phase := 0.0
var speed := 0.0
var light := false
## Seconds she has gone sideways or backwards without a break.
var _aside := 0.0
var hit := ""
var hit_phase := 0.0
var mood := ""
var wink := Vector2.ZERO
var focus := Vector2.ZERO
var _emotion := Vector4.ZERO
var _time := 0.0
var _last_yaw := 0.0
var _reaction := 0.0
var _sway := Vector3.ZERO
var _velocity := Vector3.ZERO
var _fold := 0.0
var _last := {}
var _blend := 0.0
var _bones := {}
var _base := {}
var _armed := false
var _near := true
var _meshes: Array[MeshInstance3D] = []
var _ground := 0.0
var _curl := 0.0
var _sleeve := 0.0
var _sleeve_speed := 0.0
var _last_arm := Quaternion.IDENTITY
var _chair := 0.0
var _dance_silk: DanceSilk
var celebration := ""
var elapsed := 0.0
var poses: Dictionary = (P as Script).get_script_constant_map()

func celebrate(clip: String) -> void:
	celebration = clip
	elapsed = 0.0

func _ready() -> void:
	# The scene can also stand on its own in a preview or retargeting stage.
	if skeleton == null:
		setup(0)
		skeleton.get_node("Open").visible = equipment == null
		sample("guard" if equipment else "relax",0,0)

func setup(realm: int) -> void:
	skeleton = $Model/Ruoxue/Skeleton3D
	tree = $Tree
	for i in skeleton.get_bone_count():
		var key := String(skeleton.get_bone_name(i))
		_bones[key] = i
		_base[key] = skeleton.get_bone_rest(i)
	silk.shader = SILK
	silk.set_shader_parameter("cloth",cloth)
	silk.set_shader_parameter("realm",float(realm))
	for mesh: MeshInstance3D in skeleton.find_children("*","MeshInstance3D",false,false):
		mesh.material_override = silk
		mesh.extra_cull_margin = 1.5
		mesh.lod_bias = 1.0
		_meshes.append(mesh)
	socket.name = "SwordSocket"
	skeleton.add_child(socket)
	socket.bone_name = "Sword"
	equipment = skeleton.get_node_or_null("Jian" if identity == "lian" else "Weapon")
	var style := identity if equipment else "civilian"
	if not libraries.has(style):
		libraries[style] = Motion.new().build(skeleton,style)
	library = libraries[style]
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
	if label=="thrust" and total>.55:
		hit = "lunge"
	elif identity=="lian" and label=="cast" and floats:
		hit = "lotus"
	elif identity=="lian" and label=="spin" and total>0.85:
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
			if label == "dance" or action == "dance":
				for key: String in Motion.DANCE_JOINTS.values():
					_last[key] = skeleton.get_bone_pose_rotation(_bones[key])
		_blend = 0.0
		action = label
		channel.animation = label
	phase = clampf(at,0,1)
	tree.set("parameters/Time/seek_request",phase)
	tree.advance(0)
	var rate := 3.3 if action == "dance" else (24.0 if hit != "" else 7.0)
	_blend = minf(1, _blend + dt * rate)
	if _blend<1:
		for key: String in _last:
			var q: Quaternion = _last[key]
			skeleton.set_bone_pose_rotation(_bones[key],q.slerp(skeleton.get_bone_pose_rotation(_bones[key]),smoothstep(0,1,_blend)))

func animate(body: Node3D, dt: float) -> void:
	_time += dt
	var camera := get_viewport().get_camera_3d()
	if camera:
		var distance := camera.global_position.distance_squared_to(global_position)
		var near := distance < (49.0 if _near else 36.0)
		if near!=_near:
			_near = near
			for mesh in _meshes:
				mesh.lod_bias = 1.0 if near else 0.16
	_armed = equipment != null and body.weapon != "none" and not body._unarmed and body._seat<1.0
	if equipment:
		equipment.visible = _armed
		skeleton.get_node("Grip").visible = _armed
	skeleton.get_node("Open").visible = not _armed
	skeleton.get_node("Legs").visible = body._seat<1.0
	var yaw: float = body.rotation.y+deg_to_rad(body._spin)
	var rate := clampf(angle_difference(_last_yaw,yaw)/maxf(dt,0.001),-9,9)
	_last_yaw = yaw
	var local: Vector3 = Basis(Vector3.UP,-yaw)*body._drag
	var label := "guard" if _armed else "relax"
	var at := fmod(_time/4.3,1.0)
	if hit!="":
		label = hit
		at = hit_phase
	elif body._dance>=0:
		label = "dance"
		at = body._dance
	elif body._lean.x < -60:
		label = "down"
	elif body._wanted == P.TALK:
		label = "talk"
		at = fmod(_time/2.3,1)
	elif speed>0.3 or absf(rate)>1.4:
		if Motion.Gaits.of(speed)=="run":
			label = "light" if light else ("run" if _armed else "jog")
		else:
			label = "walk" if _armed else "stroll"
		# Running through a turn drifts sideways for a moment: that is still a run.
		var aside := absf(local.x)>absf(local.z) or local.z>0.06
		_aside = _aside+dt if aside and speed>=0.3 else 0.0
		if speed<0.3:
			label = "turn"
		elif _aside>0.2:
			label = "back" if absf(local.x)<=absf(local.z) else ("left" if local.x>0 else "right")
		at = fposmod(body._stride/TAU if speed>0.3 else _time*1.6,1)
	else:
		for key: String in ["HURT","STUNNED","DODGE","BOW","PARRY","KNEEL","SIT","CHAIR"]:
			if body._wanted == poses[key]:
				label = key
				break
	if label in ["DODGE","HURT","STUNNED"]:
		_reaction = (_reaction+dt) if label==action else 0.0
		match label:
			"DODGE": at = _reaction/float(Balance.dict("battle").dodge_time)
			"HURT": at = _reaction/.34
			"STUNNED": at = fmod(_reaction,1.0)
	if celebration!="":
		elapsed += dt
		label = celebration
		at = minf(1,elapsed/2.1)
		if at>=1:
			celebration = ""
	sample(label,at,dt)
	plant_feet(body,dt)
	gesture(dt)
	var expression := "neutral"
	if hit!="":
		expression = "determined"
	elif label=="dance":
		expression = "smile"
	elif label=="talk":
		expression = "amused"
	elif label in ["HURT","STUNNED","KNEEL"]:
		expression = "concerned"
	face(mood if mood!="" else expression,dt)
	if action == "dance":
		if _dance_silk == null:
			_dance_silk = DanceSilk.new()
		_dance_silk.advance(self, body, dt)
	else:
		if _dance_silk != null:
			_dance_silk.restore(body.shawl)
			_dance_silk = null
		secondary(local,rate,body._seat,dt)
	_chair = lerpf(_chair,1.0 if body._in_chair or action=="KNEEL" else 0.0,1-exp(-14*dt))
	silk.set_shader_parameter("chair",_chair)
	silk.set_shader_parameter("seated",_fold)
	silk.set_shader_parameter("flash",body._flash*0.7)
	var tint: Variant = body.surface.get_shader_parameter("tint")
	if tint!=null:
		silk.set_shader_parameter("tint",tint)
	hit = ""
	speed = 0
	light = false

## Fit the lower sole to the field. Sample the heel and toe separately so
## the foot can roll on its ball during push-off. Preserve deliberate jumps.
func plant_feet(body: Node3D,dt: float) -> void:
	var target := 0.0
	if action in ["walk","stroll","run","jog","light","turn","left","right","back","thrust","lunge","slash_r","slash_l","overhead","spin","snow","DODGE","PARRY"]:
		var low := INF
		for p: String in ["LeftFoot","RightFoot"]:
			var i: int = _bones[p]
			var skin := skeleton.get_bone_global_pose(i)*skeleton.get_bone_global_rest(i).affine_inverse()
			var x := skeleton.get_bone_global_rest(i).origin.x
			low = minf(low,(skin*Vector3(x,0,-.038)).y)
			low = minf(low,(skin*Vector3(x,0,.13)).y)
		var air := Motion.Gaits.air("light" if action=="light" else "run",phase) if action in ["run","jog","light"] else 0.0
		target = clampf(-low+air-body._body.position.y,-.2,.12)
	_ground = lerpf(_ground,target,1-exp(-48*dt))
	position.y = _ground

func gesture(dt: float) -> void:
	var target := .17 if action in ["run","jog","light","guard","walk"] else .065
	if action=="talk":
		target += .14*sin(phase*TAU)
	if hit!="":
		target = .23*(1-sin(phase*PI))
	_curl = 0.0 if identity=="su" and _armed else lerpf(_curl,target,1-exp(-12*dt))
	# The free palm lies down in bind space. Curl towards its pads.
	var flow := 0.0
	var wave := 0.0
	if action == "dance" and identity != "su":
		var duration := Motion.Dances.length(identity)
		var time := phase * duration
		flow = smoothstep(0, .32, time) * smoothstep(0, .48, duration - time)
		wave = Motion.Dances.count(identity, time) * 1.84 - 1.85
	var finger := 0
	for digit: String in ["Index","Middle","Ring","Little"]:
		var key := "Left"+digit
		var amount := _curl*(.6 if digit=="Index" else 1.0)
		var fold := .5 + .5 * sin(wave - finger * .27)
		amount += flow * (.035 + .06 * finger + (.13 + .04 * finger) * fold)
		finger += 1
		turn_bone(key+"Proximal",Vector3(0,0,-amount))
		turn_bone(key+"Intermediate",Vector3(0,0,-amount*.78))
		turn_bone(key+"Distal",Vector3(0,0,-amount*.48))
	turn_bone("LeftThumbProximal",Vector3(0,-_curl*.4,-_curl*.45))
	var arm := skeleton.get_bone_pose_rotation(_bones.RightUpperArm)
	var h := minf(dt,.035)
	var swing := minf(.35,arm.angle_to(_last_arm)/maxf(dt,.001)*.018)
	_last_arm = arm
	_sleeve_speed += (100*(swing-_sleeve)-18*_sleeve_speed)*h
	_sleeve += _sleeve_speed*h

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
	var clock := _time
	if action == "dance":
		clock += .89 if identity == "su" else (-1.13 if identity == "hong" else 0.0)
	var blink := maxf(0,1-absf(fmod(clock+0.23*sin(clock*1.3),3.76)-3.4)*10)
	if action in ["SIT","down"]:
		blink = 1
	var jaw := _emotion.z+(0.55*absf(sin(12*_time)) if action=="talk" else 0.0)
	offset("Jaw",Vector3(0,-jaw*0.004,0.0005*jaw))
	for i in 2:
		var p := "Right" if i==0 else "Left"
		var side := -1.0 if i==0 else 1.0
		var close := maxf(wink[i],blink)
		var gaze := focus.limit_length()+Vector2(0.28*sin(clock*1.8),0.1*cos(clock*3.2))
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
		var follow := _sleeve if p=="Right" else impulse*.12
		turn_bone(p+"Sleeve",_sway*.35+Vector3(follow*.68,0,0))
		var twist := .1*sin(phase*TAU) if action in ["talk","stroll","walk","run","jog"] else 0.0
		turn_bone(p+"Twist",Vector3(twist*.75,twist*.6 if p=="Right" else -twist*.6,0))
	# Push each front panel clear of the knee underneath it, including lunges.
	var left := skeleton.get_bone_global_pose(_bones.LeftLowerLeg).origin
	var right := skeleton.get_bone_global_pose(_bones.RightLowerLeg).origin
	for i in 8:
		var angle := i*PI/4
		var forward := maxf(0,cos(angle))
		var run := minf(1,speed/5)
		var lift := run*forward*(.37+.19*sin(TAU*phase)*signf(sin(angle)))
		if seat==0 and action!="CHAIR":
			var knee := maxf(left.z,right.z) if i==0 else (left.z if i<4 else right.z)
			var clearance := clampf((knee-.105)*2.4,0,.65)*forward
			lift = maxf(lift,clearance+_sway.x*.3*forward)
		var turn := _sway*.3+Vector3(-lift,0,0)
		turn_bone("Skirt"+str(i),turn)
		turn_bone("Hem"+str(i),turn*.45)
