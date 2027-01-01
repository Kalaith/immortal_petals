extends RefCounted
## Animation times are fractions of an action. The adapter maps contact to the
## simulation clock and gait to distance, including the accelerated frost dao.
const P = preload("res://scripts/presentation/world/poses.gd")
const Dances = preload("res://scripts/presentation/world/dances.gd")
const CHANNELS := {
	"torso":"Spine", "head":"Head", "arm_r":"RightUpperArm", "arm_l":"LeftUpperArm",
	"fore_r":"RightLowerArm", "fore_l":"LeftLowerArm", "hand_l":"LeftHand", "hand_r":"RightHand",
	"leg_l":"LeftUpperLeg","leg_r":"RightUpperLeg","shin_l":"LeftLowerLeg","shin_r":"RightLowerLeg",
	"foot_l":"LeftFoot","foot_r":"RightFoot"
}
const JIAN := {"arm_r":Vector3(26,0,-24),"fore_r":Vector3(-8,0,0),"hand_r":Vector3(28,0,-8),
	"arm_l":Vector3(-23,-18,21),"fore_l":Vector3(-65,-24,0),"torso":Vector3(2,-9,0)}
const REST := {"arm_r":Vector3(-4,0,-28),"arm_l":Vector3(-7,0,28),
	"fore_l":Vector3(-14,0,0),"fore_r":Vector3(-17,0,0)}

var library := AnimationLibrary.new()
var skeleton: Skeleton3D

var guard: Dictionary = JIAN
var polearm := false

func build(s: Skeleton3D, style: String = "lian") -> AnimationLibrary:
	if style=="hong":
		guard = P.idle("glaive")
		polearm = true
	elif style=="su":
		guard = P.idle("fans")
	elif style=="civilian":
		guard = REST
	skeleton = s
	clip("RESET",[0.0],[REST])
	clip("guard",[0.0,0.5,1.0],[guard,change(guard,{"head":Vector3(-2,8,0),"arm_l":Vector3(-26,-20,21)}),guard])
	clip("relax",[0.0,0.4,0.7,1.0],[REST,change(REST,{"head":Vector3(-4,14,1)}),
		change(REST,{"head":Vector3(3,-6,-3),"torso":Vector3(1,-6,1)}),REST])
	clip("talk",[0.0,0.35,0.72,1.0],[REST,P.TALK,change(P.TALK,{"head":Vector3(9,8,0),"fore_l":Vector3(-50,0,10)}),REST])
	if style!="civilian":
		dance(style)
	clip("breakthrough",[0.0,0.44,0.8,1.0],[REST,P.WINDUP.cast,P.STRIKE.cast,REST])
	for label: String in ["walk","run","back","left","right","turn","stroll"]:
		gait(label)
	for label: String in ["slash_r","slash_l","thrust","spin","rise","overhead","cast","fans"]:
		var ready: Dictionary = P.WINDUP[label].duplicate()
		var hit: Dictionary = P.STRIKE[label].duplicate()
		if label == "thrust":
			hit.arm_r = Vector3(-105,-35,0)
		elif label.begins_with("slash"):
			hit.arm_r = Vector3(-88,-36 if label=="slash_r" else 34,0)
		elif label == "overhead":
			hit.arm_r = Vector3(-118,5,0)
		var follow: Dictionary = P.STRIKE[label].duplicate()
		for pose: Dictionary in [ready,hit,follow]:
			pose.hand_r = Vector3.ZERO
		clip(label,[0.0,0.19,0.36,0.53,0.73,1.0],[guard,ready,hit,follow,follow,guard])
		clip("ready_"+label,[0.0],[ready])
		if label=="thrust":
			var coil := change(ready,{"torso":Vector3(12,-55,0),"leg_l":Vector3(-40,0,0),"shin_l":Vector3(50,0,0)})
			var reach := change(hit,{"torso":Vector3(23,34,0),"arm_r":Vector3(-114,-31,0),"leg_r":Vector3(-51,0,0)})
			clip("lunge",[0.0,0.21,0.36,0.58,0.76,1.0],[guard,coil,reach,reach,hit,guard])
	clip("lotus",[0.0,0.16,0.29,0.39,0.474,0.61,0.737,1.0],
		[guard,P.WINDUP.cast,P.STRIKE.cast,P.WINDUP.cast,P.STRIKE.cast,
		change(P.WINDUP.cast,{"head":Vector3(22,0,0)}),P.STRIKE.cast,guard])
	clip("snow",[0.0,0.11,0.167,0.389,0.667,0.84,1.0],[guard,P.WINDUP.spin,
		P.STRIKE.spin,change(P.STRIKE.spin,{"arm_r":Vector3(-112,-58,0)}),P.STRIKE.spin,P.WINDUP.cast,guard])
	for key: String in ["HURT","STUNNED","DODGE","BOW","PARRY","KNEEL","SIT","CHAIR"]:
		var pose: Dictionary = (P as Script).get_script_constant_map()[key]
		match key:
			"DODGE":
				var dip := change(pose,{"torso":Vector3(50,0,-12),"head":Vector3(-30,14,0)})
				clip(key,[0.0,.18,.58,.85,1.0],[guard,dip,pose,change(pose,{"torso":Vector3(24,0,0)}),guard])
			"HURT":
				clip(key,[0.0,.22,.59,1.0],[guard,pose,change(pose,{"head":Vector3(12,-10,0)}),guard])
			"STUNNED":
				pose = change(pose,{"arm_r":Vector3(-42,0,-39),"fore_r":Vector3(-12,0,0),"hand_r":Vector3(0,0,-9)})
				clip(key,[0.0,.5,1.0],[pose,change(pose,{"torso":Vector3(29,-6,6),"head":Vector3(17,0,-8)}),pose])
			"KNEEL":
				pose = change(pose,{"arm_r":Vector3(-46,-15,-38),"fore_r":Vector3(-47,0,0),"hand_r":Vector3(-9,0,0)})
				clip(key,[0.0],[pose])
			_:
				clip(key,[0.0],[pose])
	clip("down",[0.0],[{"arm_r":Vector3(-20,0,-50),"arm_l":Vector3(-30,0,60),"leg_l":Vector3(-20,0,0),"shin_l":Vector3(35,0,0)}])
	return library

func change(base: Dictionary, values: Dictionary) -> Dictionary:
	var result := base.duplicate()
	result.merge(values,true)
	return result

## Her turns and hops are the figure's; the clip holds only the limbs.
func dance(style: String) -> void:
	var times: Array[float] = []
	var poses: Array[Dictionary] = []
	var duration := Dances.length(style)
	var samples := ceili(duration * 60.0)
	var raw: Array[Dictionary] = []
	for i in samples + 1:
		var t := float(i) / samples
		times.append(t)
		raw.append(Dances.at(style,duration*t).pose)
	for i in samples + 1:
		var pose := raw[i].duplicate()
		var time := i / 60.0
		var flow := smoothstep(0, .32, time) * smoothstep(0, .48, duration - time)
		var wave := dance_wave(style, time)
		var chest := sweep(raw, "torso", i + 5)
		chest.y += 8 * sin(wave + .9)
		chest.z += 4 * cos(wave + .9)
		pose.torso = (pose.torso as Vector3).lerp(chest, flow)
		for side: String in ["l", "r"]:
			var sign_side := 1.0 if side == "l" else -1.0
			var arc := wave + (0.0 if side == "l" else 2.45)
			var weight := 1.0 if side == "l" and style != "su" else .62
			var arm := "arm_" + side
			var fore := "fore_" + side
			var hand := "hand_" + side
			var lead := sweep(raw, arm, i + 7)
			var upper := sweep(raw, arm, i + (3 if side == "r" else -2))
			var lower := sweep(raw, fore, i - 4)
			var palm := sweep(raw, hand, i - 6)
			# Lift the collarbone ahead of a reach. Round it forward as the
			# elbow folds, then open the chest as the arm comes back down.
			var lift := smoothstep(12, 110, -lead.x)
			var forward := 10 * cos(arc + .65) - 6 * lift
			pose["shoulder_" + side] = Vector3(0, -sign_side * forward,
				sign_side * (11 * lift + 5 * sin(arc + .65) - 3)) * flow
			upper.y += sign_side * (forward * .55 + 12 * sin(arc))
			upper.z += sign_side * 9 * cos(arc)
			lower.x = clampf(lower.x - 10 * sin(arc - .6), -118, -39)
			lower.y += sign_side * 12 * cos(arc - .6)
			# Roll through the forearm before unfurling the palm.
			lower.z += sign_side * 13 * sin(arc - .85) * weight
			palm.y = sign_side * (22 * cos(arc - 1.35) * weight) + palm.y * .42
			palm.z = clampf(palm.z * .55 + sign_side * 24 * sin(arc - 1.35) * weight, -30, 30)
			if side == "l" and style != "su":
				palm.x = 23 * cos(arc - 1.85)
			pose[arm] = (pose[arm] as Vector3).lerp(upper, flow)
			pose[fore] = (pose[fore] as Vector3).lerp(lower, flow)
			pose[hand] = (pose[hand] as Vector3).lerp(palm, flow)
		poses.append(pose)
	clip("dance",times,poses)

static func dance_wave(style: String, time: float) -> float:
	var pace := 1.14 if style == "hong" else (.96 if style == "su" else .83)
	return TAU * time * pace + .38 * sin(time * 3.2)

## Round the corners of the authored gestures while baking the clip.
func sweep(raw: Array[Dictionary], bone: String, frame: int) -> Vector3:
	var value := Vector3.ZERO
	var total := 0.0
	for j in range(-16, 17, 2):
		var weight := exp(-j * j / 88.0)
		value += (raw[clampi(frame + j, 0, raw.size() - 1)][bone] as Vector3) * weight
		total += weight
	return value / total

func gait(label: String) -> void:
	var times: Array[float] = []
	var poses: Array[Dictionary] = []
	var run := label == "run"
	for i in 17:
		var t := i/16.0
		var swing := sin(t*TAU)
		var pose := REST.duplicate() if label=="stroll" else guard.duplicate()
		pose.torso = Vector3(13 if run else 4,swing*7,cos(t*TAU)*2)
		pose.arm_l = Vector3((33 if run else 22)*swing-8,0,27)
		var follow := sin(t * TAU - 0.72)
		var wrist := sin(t * TAU - 1.22)
		pose.fore_l = Vector3((-48 if run else -22) + follow * (15 if run else 9), 0, 0)
		pose.hand_l = Vector3(wrist * 9, follow * 8, -wrist * 5)
		if label=="stroll":
			pose.arm_r = Vector3(-22*swing-7,0,-27)
			pose.fore_r = Vector3(-22 - follow * 9, 0, 0)
			pose.hand_r = Vector3(-wrist * 9, follow * 8, -wrist * 5)
		elif polearm:
			pose.arm_r = Vector3(-14+5*swing,-20,-24)
		elif run:
			pose.arm_r = Vector3(43+7*swing,0,-25)
		for side: String in ["l","r"]:
			var sign_side := 1.0 if side=="r" else -1.0
			var step := sign_side*swing*(40 if run else 22)
			var bend := maxf(0,cos(t*TAU)*sign_side)*(75 if run else 36)
			var lateral := label in ["left","right","turn"]
			var roll := step*0.68*(-1 if label=="left" else 1) if lateral else 0.0
			var pitch := step*(1 if label=="back" else -1) if not lateral else 0.0
			pose["leg_"+side] = Vector3(pitch-bend*0.54,0,roll)
			pose["shin_"+side] = Vector3(bend,0,0)
			pose["foot_"+side] = Vector3(-pitch-bend*0.2,0,-roll)
		times.append(t)
		poses.append(pose)
	clip(label,times,poses)

func clip(label: String, times: Array, poses: Array) -> void:
	var anim := Animation.new()
	anim.length = 1.0
	var channels := CHANNELS.duplicate()
	if label == "dance":
		channels.shoulder_l = "LeftShoulder"
		channels.shoulder_r = "RightShoulder"
	for key: String in channels:
		var joint: String = channels[key]
		var id := skeleton.find_bone(joint)
		var basis := skeleton.get_bone_global_rest(id).basis.orthonormalized()
		var rest := skeleton.get_bone_rest(id).basis.orthonormalized()
		var track := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track,NodePath("Model/Ruoxue/Skeleton3D:"+joint))
		var align := Basis(Vector3.BACK,0.862 if key.ends_with("_r") else -0.862)
		for i in times.size():
			var angle: Vector3 = poses[i].get(key,Vector3.ZERO)
			if key.begins_with("hand"):
				# The original weapon pivots have a much wider range than a wrist.
				if label == "dance" and angle.x > 0 and (key == "hand_r" or guard == P.idle("fans")):
					angle.x *= 0.32
				angle.x = clampf(angle.x,-26,28)
			var turn := Basis.from_euler(angle*PI/180.0)
			if key.begins_with("arm"):
				turn *= align
			elif key.begins_with("fore") or key.begins_with("hand"):
				turn = align.inverse()*turn*align
			var local := rest*basis.inverse()*turn*basis
			anim.rotation_track_insert_key(track,times[i],local.get_rotation_quaternion())
	library.add_animation(label,anim)
