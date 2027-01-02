extends RefCounted
## The trio share a floor pattern but trace different paths with their hands.
## Each mark is [beat, ribcage, right reach, left reach]. A reach describes
## elevation from hanging, angle out from straight ahead, and elbow bend.
## Yulan's shorter sabre dance uses joint angles, turn and lift directly.
const Steps = preload("res://scripts/presentation/world/dance_steps.gd")
const BEAT := .45
const STEPS: Dictionary = {
	# Falling snow. Her empty palm rises first, the sword sweeps underneath,
	# then she unfurls both sleeves as she comes round on the right foot.
	"lian": [
		[0, Vector3(3,-8,0), Vector3(43,81,58), Vector3(55,3,85)],
		[1, Vector3(11,-25,12), Vector3(61,102,39), Vector3(86,-44,108)],
		[2, Vector3(-9,26,-12), Vector3(74,39,59), Vector3(161,53,35)],
		[3, Vector3(-11,23,-11), Vector3(148,48,51), Vector3(102,120,14)],
		[4, Vector3(15,-43,14), Vector3(125,86,23), Vector3(53,-14,102)],
		[5, Vector3(3,-18,8), Vector3(60,98,22), Vector3(91,29,76)],
		[6, Vector3(-10,11,-7), Vector3(70,31,76), Vector3(167,42,37)],
		[7, Vector3(-4,29,-15), Vector3(132,72,23), Vector3(96,111,8)],
		[8, Vector3(21,7,-12), Vector3(61,113,14), Vector3(38,67,36)],
		[9, Vector3(16,-37,7), Vector3(32,11,72), Vector3(83,-48,110)],
		[10, Vector3(-6,-25,12), Vector3(79,-10,65), Vector3(136,66,45)],
		[11, Vector3(-12,23,-9), Vector3(116,91,12), Vector3(75,112,13)],
		[12, Vector3(-4,9,-4), Vector3(148,52,34), Vector3(92,49,70)],
	],
	# Embers. A long low cut, a high arc of the glaive and a spring out
	# of the turn. The free hand gathers inward as the blade sweeps out.
	"hong": [
		[0, Vector3(0,0,0), Vector3(55,39,60), Vector3(20,53,29)],
		[1, Vector3(-5,-33,8), Vector3(132,57,32), Vector3(54,-35,111)],
		[2, Vector3(12,36,-15), Vector3(74,90,27), Vector3(104,72,47)],
		[3, Vector3(17,26,-8), Vector3(39,29,60), Vector3(140,97,15)],
		[4, Vector3(6,-38,16), Vector3(88,6,67), Vector3(68,28,91)],
		[5, Vector3(-13,-26,5), Vector3(143,86,25), Vector3(39,-17,94)],
		[6, Vector3(-6,19,-9), Vector3(112,89,14), Vector3(104,87,37)],
		[7, Vector3(7,24,-4), Vector3(56,80,34), Vector3(119,91,19)],
		[8, Vector3(23,-23,15), Vector3(42,14,57), Vector3(38,44,68)],
		[9, Vector3(-14,-34,1), Vector3(137,58,39), Vector3(103,-21,110)],
		[10, Vector3(-10,16,-14), Vector3(151,40,12), Vector3(82,113,13)],
		[11, Vector3(17,20,6), Vector3(64,95,24), Vector3(38,51,68)],
		[12, Vector3(-9,-17,8), Vector3(121,44,55), Vector3(51,-12,98)],
	],
	# Heron. A fan opens on either side of the face in succession, then
	# the turn reverses the line and the two wings sink into a curtsey.
	"su": [
		[0, Vector3(1,3,0), Vector3(76,-15,98), Vector3(21,64,43)],
		[1, Vector3(-8,21,-9), Vector3(93,9,104), Vector3(125,90,19)],
		[2, Vector3(4,-18,12), Vector3(44,101,27), Vector3(126,56,63)],
		[3, Vector3(-9,-33,7), Vector3(131,75,16), Vector3(64,-23,107)],
		[4, Vector3(2,31,-10), Vector3(154,21,43), Vector3(62,106,24)],
		[5, Vector3(9,12,8), Vector3(70,108,19), Vector3(118,63,37)],
		[6, Vector3(-12,-24,14), Vector3(73,22,87), Vector3(161,29,22)],
		[7, Vector3(-6,-16,3), Vector3(139,83,13), Vector3(113,104,16)],
		[8, Vector3(18,21,-10), Vector3(78,109,25), Vector3(39,54,49)],
		[9, Vector3(27,6,3), Vector3(35,20,53), Vector3(69,-19,86)],
		[10, Vector3(-4,-28,12), Vector3(124,39,51), Vector3(93,87,20)],
		[11, Vector3(-8,18,-8), Vector3(102,110,10), Vector3(146,35,33)],
		[12, Vector3(1,12,-7), Vector3(77,32,65), Vector3(111,62,29)],
	],
	# Thunder a long way off: she barely moves, then once, and it is over.
	"yulan": [
		[0.0, {
			"arm_r": Vector3(-28, 0, -20), "fore_r": Vector3(-110, 0, 0), "hand_r": Vector3(0, 0, 0),
			"arm_l": Vector3(0, 0, 26), "fore_l": Vector3(-78, -54, 0), "hand_l": Vector3(-8, 0, 0)}, 0.0, 0.0],
		[1.5, {"torso": Vector3(4, 16, 0), "head": Vector3(6, 8, 0), "leg_l": Vector3(-16, 0, 6), "shin_l": Vector3(20, 0, 0),
			"arm_r": Vector3(-36, -20, -20), "fore_r": Vector3(-64, 0, 0), "hand_r": Vector3(20, 0, 0),
			"arm_l": Vector3(-42, 10, 24), "fore_l": Vector3(-88, -38, 0), "hand_l": Vector3(-14, 0, 0)}, 0.0, 0.0],
		[3.0, {"torso": Vector3(4, -18, 0), "head": Vector3(4, -8, 0), "leg_r": Vector3(-16, 0, -6), "shin_r": Vector3(20, 0, 0),
			"arm_r": Vector3(-74, -54, -12), "fore_r": Vector3(-49, 0, 0), "hand_r": Vector3(72, 0, 0),
			"arm_l": Vector3(-8, 5, 36), "fore_l": Vector3(-96, -58, 0), "hand_l": Vector3(-12, 0, 0)}, 0.0, 0.0],
		[5.0, {"torso": Vector3(8, 0, 0), "leg_l": Vector3(-30, 0, 0), "shin_l": Vector3(54, 0, 0),
			"arm_r": Vector3(-38, -45, -12), "fore_r": Vector3(-64, 5, 0), "hand_r": Vector3(80, 0, 0),
			"arm_l": Vector3(-102, 42, 12), "fore_l": Vector3(-77, -8, 0), "hand_l": Vector3(-14, 0, 0)}, 360.0, 0.0],
		[6.0, {"torso": Vector3(-14, 0, 0), "head": Vector3(-8, 0, 0), "leg_r": Vector3(-40, 0, 0), "shin_r": Vector3(70, 0, 0),
			"arm_r": Vector3(-120, -26, -8), "fore_r": Vector3(-60, 0, 0), "hand_r": Vector3(60, 0, 0),
			"arm_l": Vector3(-72, 38, 15), "fore_l": Vector3(-92, -20, 0), "hand_l": Vector3(-16, 0, 0)}, 360.0, 0.2],
		[6.4, {"torso": Vector3(30, 0, 0), "head": Vector3(8, 0, 0), "leg_r": Vector3(-34, 0, 0), "shin_r": Vector3(36, 0, 0), "leg_l": Vector3(24, 0, 0),
			"arm_r": Vector3(-28, 8, -8), "fore_r": Vector3(-46, 8, 0), "hand_r": Vector3(78, 0, 0),
			"arm_l": Vector3(-6, 18, 27), "fore_l": Vector3(-91, -30, 0), "hand_l": Vector3(10, 0, 0)}, 360.0, 0.0],
		[8.5, {"torso": Vector3(-4, 10, 0), "head": Vector3(-6, -10, 0), "leg_l": Vector3(-10, 0, 8),
			"arm_r": Vector3(-108, -38, -14), "fore_r": Vector3(-61, 0, 0), "hand_r": Vector3(80, 0, 0),
			"arm_l": Vector3(-6, 0, 26), "fore_l": Vector3(-80, -48, 0), "hand_l": Vector3(-12, 0, 0)}, 360.0, 0.0],
	],
}


## Seconds from the first step to the last pose.
static func length(who: String) -> float:
	if who == "shan":
		return 4.8
	return float(STEPS[who].back()[0]) * (.5 if who == "yulan" else BEAT)


## A little give in the count. Keep the same endpoints so the trio come
## home together, with the fans a fraction behind and the glaive ahead.
static func count(who: String, seconds: float) -> float:
	var t := clampf(seconds / BEAT, 0.0, 12.0)
	var lead := .29 if who == "hong" else (-.32 if who == "su" else 0.0)
	return t + sin(t * PI/12) * (lead + .102 * sin(t * 1.47 + lead * 6))


static func _trio(who: String, t: float) -> Dictionary:
	var marks: Array = STEPS[who]
	var chest := Steps.path(marks, t, 1)
	var lead := Steps.path(marks, t + .39, 1)
	var spin := Steps.arc(t, 3.67, 7.92) * (-1.0 if who == "su" else 1.0)
	var hips := Vector3(lead.x * .24, lead.y * .58 + 11 * spin, -lead.z * .48)
	var spine := chest - hips * .68
	spine.y -= spin * 17
	var head := Vector3(-chest.x * .48, -chest.y * .55, -chest.z * .61)
	head.y += (lead.y - chest.y) * .58 + spin * 29 * cos((t - 4) * 1.8)
	var pose := {"hips": hips, "torso": spine, "head": head}
	_reach(marks, t, pose, -1.0, false, who == "hong")
	_reach(marks, t - (.19 if who == "su" else .11), pose, 1.0, who != "su", false)
	return Steps.at(who, t, hips, pose)


## Sweep the line from shoulder to palm on a sphere. Bend the elbow about
## this line so that gathering a sleeve never cuts across the intended arc.
static func _reach(marks: Array, t: float, pose: Dictionary, side: float, free: bool, heavy: bool) -> void:
	var key := "_l" if side > 0 else "_r"
	var column := 3 if side > 0 else 2
	var collar := Steps.path(marks, t + .23, column)
	var arm := Steps.path(marks, t, column)
	var elbow := Steps.path(marks, t - .16, column)
	var wrist := Steps.path(marks, t - (.43 if heavy else .34), column)
	var spread := smoothstep(5, 102, collar.y)
	var lift := smoothstep(24, 146, collar.x)
	pose["shoulder" + key] = Vector3(0, side * (spread * 13 - 9), side * (lift * 14 - 3))
	var bend := elbow.z
	var flare := 11.0 + 22.0 * smoothstep(24, 110, bend)
	var aim := Basis(Vector3.UP, deg_to_rad(side * arm.y)) * Basis(Vector3.RIGHT, deg_to_rad(-arm.x))
	var curl := Basis(Vector3.UP, deg_to_rad(-side * flare))
	var upper := aim * curl * Basis(Vector3.RIGHT, deg_to_rad(bend * .5))
	pose["arm" + key] = upper.get_euler() * 180/PI
	pose["fore" + key] = Vector3(-bend, 0, side * (elbow.y - arm.y) * .31)
	# Momentum flexes the wrist and rolls the palm after a change in direction.
	var trail := arm - wrist
	var roll := 14 * sin(deg_to_rad(wrist.x * 1.6 - wrist.y))
	var flex := clampf(trail.x * .69 + bend * .22 - 3, -20, 27)
	if free:
		flex = 22 * sin(deg_to_rad(wrist.y * 1.7 - wrist.x)) + trail.x * .22
	pose["hand" + key] = Vector3(flex, side * (roll + trail.y * .44),
		side * clampf(-trail.y * .52 + 7 * cos(deg_to_rad(wrist.x * 2)), -22, 22))


## Carry the direction of travel across each beat. The two neighbours give
## the tangent in degrees per beat, even when the steps are unevenly spaced.
static func _curve(steps: Array, beat: float, bones: Array) -> Dictionary:
	var i := 0
	while i < steps.size() - 2 and beat > steps[i + 1][0]:
		i += 1
	var a: Array = steps[i]
	var b: Array = steps[i + 1]
	var prev: Array = steps[maxi(0, i - 1)]
	var after: Array = steps[mini(steps.size() - 1, i + 2)]
	var span: float = b[0] - a[0]
	var t: float = (beat - a[0]) / span
	var start: float = 0.0 if i == 0 else span / (3.0 * (b[0] - prev[0]))
	var end: float = 0.0 if i + 2 == steps.size() else span / (3.0 * (after[0] - a[0]))
	var pose := {}
	for bone: String in bones:
		var p: Vector3 = a[1].get(bone, Vector3.ZERO)
		var q: Vector3 = b[1].get(bone, Vector3.ZERO)
		var lead: Vector3 = q - prev[1].get(bone, Vector3.ZERO)
		var follow: Vector3 = after[1].get(bone, Vector3.ZERO) - p
		pose[bone] = p.bezier_interpolate(p + lead * start, q - follow * end, q, t)
	return pose


## The shoulder leads. Let the elbow fold into the downsweep and the palm
## keep turning after the sleeve changes direction. Fade the delay at rest.
static func _sabre_arms(steps: Array, beat: float, pose: Dictionary) -> void:
	var remaining: float = steps.back()[0] - beat
	var delay := smoothstep(0.0, 0.6, minf(beat, remaining))
	var trailing := .16 * delay
	for side: String in ["r", "l"]:
		var arm := "arm_" + side
		var fore := "fore_" + side
		var hand := "hand_" + side
		var outward := 1.0 if side == "l" else -1.0
		var reach := beat - (0.07 * delay if side == "l" else 0.0)
		var shoulder: Vector3 = _curve(steps, reach, [arm])[arm]
		var elbow := _curve(steps, reach - trailing, [arm, fore])
		var wrist := _curve(steps, reach - trailing * 1.8, [arm, hand])
		var sweep: Vector3 = elbow[arm] - shoulder
		var roll: Vector3 = wrist[arm] - elbow[arm]
		var bend: Vector3 = elbow[fore]
		var palm: Vector3 = wrist[hand]
		var strength := 1.0 if side == "l" else .4
		shoulder.z += outward * minf(sweep.length() * 0.15, 7.0) * strength
		bend.x = clampf(bend.x + clampf(sweep.x * 0.32, -16, 10), -119, -38)
		bend.z += clampf(sweep.z * 0.55, -16, 16)
		palm.y += outward * clampf(roll.x * 0.85, -32, 32) * strength
		palm.z += clampf(roll.z - outward * roll.x * 0.5, -24, 24) * strength
		pose[arm] = shoulder
		pose[fore] = bend
		pose[hand] = palm


## Keep spinning through intermediate keys, braking only at a stop or reversal.
static func _spin_rate(steps: Array, i: int) -> float:
	if i == 0 or i == steps.size() - 1:
		return 0.0
	var a: Array = steps[i - 1]
	var b: Array = steps[i]
	var c: Array = steps[i + 1]
	var incoming: float = (b[2] - a[2]) / (b[0] - a[0])
	var outgoing: float = (c[2] - b[2]) / (c[0] - b[0])
	if incoming * outgoing <= 0:
		return 0.0
	return 2.0 * incoming * outgoing / (incoming + outgoing)


## Where she is `time` seconds in: {pose, turn, lift}.
static func at(who: String, time: float) -> Dictionary:
	if who == "shan":
		var t := clampf(time / length(who), 0, 1)
		var beat := sin(TAU*t*2)
		return {"pose":{"torso":Vector3(10*beat,35*beat,0),"leg_l":Vector3(-20*maxf(beat,0),0,9),"leg_r":Vector3(20*minf(beat,0),0,-9)}, "turn":360*smoothstep(.32,.72,t),"lift":.05*absf(beat)}
	var steps: Array = STEPS[who]
	if who != "yulan":
		return _trio(who, count(who, time))
	var beat := clampf(time / .5, 0.0, float(steps.back()[0]))
	var next := 1
	while next < steps.size() - 1 and beat > steps[next][0]:
		next += 1
	var from: Array = steps[next - 1]
	var to: Array = steps[next]
	var share := smoothstep(from[0], to[0], beat)
	var pose := _curve(steps, beat, ["torso", "head"])
	_sabre_arms(steps, beat, pose)
	for bone: String in ["hips", "leg_r", "leg_l", "shin_r", "shin_l"]:
		var start: Vector3 = from[1].get(bone, Vector3.ZERO)
		pose[bone] = start.lerp(to[1].get(bone, Vector3.ZERO), share)
	var span: float = to[0] - from[0]
	var turn := bezier_interpolate(from[2], from[2] + _spin_rate(steps, next - 1) * span / 3,
		to[2] - _spin_rate(steps, next) * span / 3, to[2], (beat - from[0]) / span)
	return {"pose": pose, "turn": turn, "lift": lerpf(from[3], to[3], share)}
