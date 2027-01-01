extends RefCounted
## The dance each disciple breaks into when a battle is won, once through and
## then her last pose held. A step is [beat, pose, turn, lift]: the pose she has
## reached by that beat (poses.gd explains the angles), how far round she has
## turned in degrees, and how high she is off the ground in metres. A weapon
## points straight up when the X turns of arm, forearm and hand add up to -90.

const BEAT: float = 0.5
const STEPS: Dictionary = {
	# Falling snow: long arms, a slow turn on one foot, the sword held to the sky.
	"lian": [
		[0.0, {"arm_r": Vector3(10, 0, -24), "fore_r": Vector3(-20, 0, 0), "hand_r": Vector3(28, 0, 0), "arm_l": Vector3(-20, 0, 24), "fore_l": Vector3(-30, 0, 0)}, 0.0, 0.0],
		# Let the empty palm draw a circle out from the heart before it rises.
		[0.48, {"torso": Vector3(4, 10, -5), "head": Vector3(2, 12, 5),
			"arm_r": Vector3(4, -14, -52), "fore_r": Vector3(-38, 0, 0),
			"arm_l": Vector3(-52, -8, 39), "fore_l": Vector3(-66, -30, 0),
			"hand_l": Vector3(-14, 15, 16)}, 0.0, 0.0],
		[1.0, {"torso": Vector3(0, 14, -9), "head": Vector3(-6, 10, 8), "arm_r": Vector3(-60, 0, -62), "fore_r": Vector3(-20, 0, 0), "arm_l": Vector3(-150, 0, 22), "fore_l": Vector3(-25, 0, 0), "leg_l": Vector3(-14, 0, 8), "shin_l": Vector3(22, 0, 0)}, 0.0, 0.0],
		[1.52, {"torso": Vector3(-6, -2, 1), "head": Vector3(-12, -6, 0),
			"arm_r": Vector3(-94, -32, -26), "fore_r": Vector3(-40, 0, 0),
			"arm_l": Vector3(-116, 26, 44), "fore_l": Vector3(-38, 12, 0),
			"hand_l": Vector3(18, -18, -8)}, 0.0, 0.0],
		[2.0, {"torso": Vector3(0, -14, 9), "head": Vector3(-6, -10, -8), "arm_r": Vector3(-150, 0, -22), "fore_r": Vector3(-15, 0, 0), "arm_l": Vector3(-60, 0, 66), "fore_l": Vector3(-20, 0, 0), "leg_r": Vector3(-14, 0, -8), "shin_r": Vector3(22, 0, 0)}, 0.0, 0.0],
		[3.0, {"torso": Vector3(4, 0, 0), "arm_r": Vector3(-70, 30, 0), "fore_r": Vector3(-50, 20, 0), "arm_l": Vector3(-70, -30, 0), "fore_l": Vector3(-60, -20, 0)}, 0.0, 0.0],
		[4.5, {"torso": Vector3(-5, 0, 0), "head": Vector3(-8, 0, 0), "arm_r": Vector3(-78, -66, 0), "arm_l": Vector3(-78, 66, 0), "leg_l": Vector3(-38, 0, 0), "shin_l": Vector3(66, 0, 0)}, 300.0, 0.06],
		[6.0, {"torso": Vector3(-5, 0, 0), "head": Vector3(-8, 0, 0), "arm_r": Vector3(-100, -60, 0), "arm_l": Vector3(-100, 60, 0), "leg_l": Vector3(-30, 0, 0), "shin_l": Vector3(55, 0, 0)}, 720.0, 0.0],
		[7.0, {"torso": Vector3(16, -16, 0), "head": Vector3(6, 0, 0), "arm_r": Vector3(-30, 0, -40), "fore_r": Vector3(-20, 0, 0), "arm_l": Vector3(-50, -20, 0), "fore_l": Vector3(-70, -20, 0), "leg_r": Vector3(14, 0, 0)}, 720.0, 0.0],
		[8.5, {"torso": Vector3(-6, 10, 5), "head": Vector3(-8, -8, 4), "arm_r": Vector3(-165, 0, -12), "fore_r": Vector3(-5, 0, 0), "hand_r": Vector3(28, 0, 0), "arm_l": Vector3(-40, 0, 62), "fore_l": Vector3(-18, 0, 0), "leg_l": Vector3(-16, 0, 6), "shin_l": Vector3(24, 0, 0)}, 720.0, 0.0],
	],
	# Embers: stamps and a swagger, a whirl of the glaive, and a leap with it thrust high.
	"hong": [
		[0.0, {"arm_r": Vector3(-22, -20, -14), "fore_r": Vector3(-62, 0, 0), "hand_r": Vector3(-6, 0, 0), "arm_l": Vector3(8, 0, 30), "fore_l": Vector3(-70, -50, 0)}, 0.0, 0.0],
		[0.5, {"hips": Vector3(0, 0, 6), "torso": Vector3(0, 8, -12), "arm_r": Vector3(-60, -20, -24), "fore_r": Vector3(-50, 0, 0), "hand_r": Vector3(20, 0, 0), "arm_l": Vector3(8, 0, 46), "fore_l": Vector3(-80, -60, 0), "leg_l": Vector3(-62, 0, 0), "shin_l": Vector3(80, 0, 0)}, 0.0, 0.05],
		[1.0, {"hips": Vector3(0, 0, -5), "torso": Vector3(6, -8, 8), "arm_r": Vector3(-30, -20, -20), "fore_r": Vector3(-62, 0, 0), "hand_r": Vector3(2, 0, 0), "arm_l": Vector3(8, 0, 46), "fore_l": Vector3(-80, -60, 0)}, 0.0, 0.0],
		[1.5, {"hips": Vector3(0, 0, -6), "torso": Vector3(0, -8, 12), "arm_r": Vector3(-60, -20, -24), "fore_r": Vector3(-50, 0, 0), "hand_r": Vector3(20, 0, 0), "arm_l": Vector3(-130, 0, 40), "fore_l": Vector3(-20, 0, 0), "leg_r": Vector3(-62, 0, 0), "shin_r": Vector3(80, 0, 0)}, 0.0, 0.05],
		[2.0, {"hips": Vector3(0, 0, 5), "torso": Vector3(6, 8, -8), "arm_r": Vector3(-30, -20, -20), "fore_r": Vector3(-62, 0, 0), "hand_r": Vector3(2, 0, 0), "arm_l": Vector3(-150, 0, 30), "fore_l": Vector3(-10, 0, 0)}, 0.0, 0.0],
		[3.0, {"torso": Vector3(4, -30, 0), "arm_r": Vector3(-80, -60, 0), "fore_r": Vector3(-10, 0, 0), "hand_r": Vector3(70, 0, 0), "arm_l": Vector3(-60, 50, 0)}, -40.0, 0.0],
		[5.0, {"torso": Vector3(-4, 20, 0), "arm_r": Vector3(-95, -60, 0), "hand_r": Vector3(75, 0, 0), "arm_l": Vector3(-82, 62, 0), "leg_l": Vector3(-30, 0, 0), "shin_l": Vector3(55, 0, 0)}, 720.0, 0.0],
		[5.7, {"torso": Vector3(20, 0, 0), "arm_r": Vector3(-20, 0, -24), "fore_r": Vector3(-50, 0, 0), "hand_r": Vector3(-10, 0, 0), "arm_l": Vector3(30, 0, 30), "fore_l": Vector3(-30, 0, 0)}, 720.0, 0.0],
		[6.4, {"torso": Vector3(-12, 0, 0), "head": Vector3(-10, 0, 0), "arm_r": Vector3(-165, 0, -10), "hand_r": Vector3(75, 0, 0), "arm_l": Vector3(-150, 0, 34), "leg_l": Vector3(-50, 0, 0), "shin_l": Vector3(90, 0, 0), "leg_r": Vector3(12, 0, 0), "shin_r": Vector3(40, 0, 0)}, 720.0, 0.55],
		[7.1, {"torso": Vector3(14, 0, 0), "arm_r": Vector3(-120, 0, -16), "fore_r": Vector3(-20, 0, 0), "hand_r": Vector3(50, 0, 0), "arm_l": Vector3(-20, 0, 50), "fore_l": Vector3(-60, -40, 0)}, 720.0, 0.0],
		[8.0, {"hips": Vector3(0, 0, 5), "torso": Vector3(-6, 10, -8), "head": Vector3(-6, -8, 0), "arm_r": Vector3(-165, 0, -16), "hand_r": Vector3(75, 0, 0), "arm_l": Vector3(12, 0, 46), "fore_l": Vector3(-80, -60, 0), "leg_l": Vector3(-10, 0, 10)}, 720.0, 0.0],
	],
	# A heron: fans before her face, wings that beat, a turn and a low curtsey.
	"su": [
		[0.0, {"arm_r": Vector3(-30, 0, -14), "fore_r": Vector3(-95, 35, 0), "hand_r": Vector3(30, 0, 0), "arm_l": Vector3(-30, 0, 14), "fore_l": Vector3(-95, -35, 0), "hand_l": Vector3(30, 0, 0)}, 0.0, 0.0],
		[1.0, {"hips": Vector3(0, 0, 5), "torso": Vector3(0, 12, -11), "head": Vector3(0, 6, 10), "arm_r": Vector3(-62, 20, 0), "fore_r": Vector3(-78, 20, 0), "hand_r": Vector3(40, 0, 0), "arm_l": Vector3(-70, 0, 74), "hand_l": Vector3(50, 0, 0)}, 0.0, 0.0],
		[2.0, {"hips": Vector3(0, 0, -5), "torso": Vector3(0, -12, 11), "head": Vector3(0, -6, -10), "arm_r": Vector3(-70, 0, -74), "hand_r": Vector3(50, 0, 0), "arm_l": Vector3(-62, -20, 0), "fore_l": Vector3(-78, -20, 0), "hand_l": Vector3(40, 0, 0)}, 0.0, 0.0],
		[3.0, {"torso": Vector3(-6, 0, 0), "head": Vector3(-10, 0, 0), "arm_r": Vector3(-155, 0, -32), "hand_r": Vector3(70, 0, 0), "arm_l": Vector3(-155, 0, 32), "hand_l": Vector3(70, 0, 0), "leg_r": Vector3(-46, 0, 0), "shin_r": Vector3(74, 0, 0)}, 0.0, 0.1],
		[3.6, {"torso": Vector3(8, 0, 0), "arm_r": Vector3(-30, 0, -60), "fore_r": Vector3(-15, 0, 0), "hand_r": Vector3(40, 0, 0), "arm_l": Vector3(-30, 0, 60), "fore_l": Vector3(-15, 0, 0), "hand_l": Vector3(40, 0, 0)}, 0.0, 0.0],
		[4.4, {"torso": Vector3(-6, 0, 0), "head": Vector3(-10, 0, 0), "arm_r": Vector3(-155, 0, -32), "hand_r": Vector3(70, 0, 0), "arm_l": Vector3(-155, 0, 32), "hand_l": Vector3(70, 0, 0), "leg_l": Vector3(-46, 0, 0), "shin_l": Vector3(74, 0, 0)}, 90.0, 0.1],
		[6.2, {"torso": Vector3(0, 0, 0), "arm_r": Vector3(-80, -64, 0), "hand_r": Vector3(80, 0, 0), "arm_l": Vector3(-80, 64, 0), "hand_l": Vector3(80, 0, 0), "leg_l": Vector3(-24, 0, 0), "shin_l": Vector3(46, 0, 0)}, 720.0, 0.0],
		[7.2, {"torso": Vector3(26, 0, 0), "head": Vector3(4, 0, 0), "arm_r": Vector3(10, 0, -56), "hand_r": Vector3(60, 0, 0), "arm_l": Vector3(10, 0, 56), "hand_l": Vector3(60, 0, 0), "leg_r": Vector3(16, 0, 0)}, 720.0, 0.0],
		[8.5, {"hips": Vector3(0, 0, 4), "torso": Vector3(-3, 12, -8), "head": Vector3(0, -6, 10), "arm_r": Vector3(-28, 10, -10), "fore_r": Vector3(-72, 30, 0), "hand_r": Vector3(25, 0, 0), "arm_l": Vector3(-145, 0, 36), "hand_l": Vector3(65, 0, 0), "leg_l": Vector3(-12, 0, 6), "shin_l": Vector3(18, 0, 0)}, 720.0, 0.0],
	],
	# Thunder a long way off: she barely moves, then once, and it is over.
	"yulan": [
		[0.0, {"arm_r": Vector3(-28, 0, -20), "fore_r": Vector3(-112, 0, 0), "arm_l": Vector3(6, 0, 16), "fore_l": Vector3(-24, 0, 0)}, 0.0, 0.0],
		[1.5, {"torso": Vector3(4, 16, 0), "head": Vector3(6, 8, 0), "arm_r": Vector3(-50, -20, -20), "fore_r": Vector3(-60, 0, 0), "hand_r": Vector3(20, 0, 0), "arm_l": Vector3(-60, -10, 24), "fore_l": Vector3(-30, 0, 0), "leg_l": Vector3(-16, 0, 6), "shin_l": Vector3(20, 0, 0)}, 0.0, 0.0],
		[3.0, {"torso": Vector3(4, -18, 0), "head": Vector3(4, -8, 0), "arm_r": Vector3(-76, -62, 0), "fore_r": Vector3(-8, 0, 0), "hand_r": Vector3(84, 0, 0), "arm_l": Vector3(-76, 56, 0), "fore_l": Vector3(-10, 0, 0), "leg_r": Vector3(-16, 0, -6), "shin_r": Vector3(20, 0, 0)}, 0.0, 0.0],
		[5.0, {"torso": Vector3(8, 0, 0), "arm_r": Vector3(-84, -60, 0), "hand_r": Vector3(86, 0, 0), "arm_l": Vector3(-84, 60, 0), "leg_l": Vector3(-30, 0, 0), "shin_l": Vector3(54, 0, 0)}, 360.0, 0.0],
		[6.0, {"torso": Vector3(-14, 0, 0), "head": Vector3(-8, 0, 0), "arm_r": Vector3(-178, 0, -8), "fore_r": Vector3(-20, 0, 0), "hand_r": Vector3(60, 0, 0), "arm_l": Vector3(-172, 0, 10), "fore_l": Vector3(-24, 0, 0), "leg_r": Vector3(-40, 0, 0), "shin_r": Vector3(70, 0, 0)}, 360.0, 0.2],
		[6.4, {"torso": Vector3(30, 0, 0), "head": Vector3(8, 0, 0), "arm_r": Vector3(-58, 8, 0), "hand_r": Vector3(78, 0, 0), "arm_l": Vector3(-58, -8, 0), "leg_r": Vector3(-34, 0, 0), "shin_r": Vector3(36, 0, 0), "leg_l": Vector3(24, 0, 0)}, 360.0, 0.0],
		[8.5, {"torso": Vector3(-4, 10, 0), "head": Vector3(-6, -10, 0), "arm_r": Vector3(-165, 0, -14), "fore_r": Vector3(-5, 0, 0), "hand_r": Vector3(80, 0, 0), "arm_l": Vector3(6, 0, 20), "fore_l": Vector3(-70, -40, 0), "leg_l": Vector3(-10, 0, 8)}, 360.0, 0.0],
	],
}


## Seconds from the first step to the last pose.
static func length(who: String) -> float:
	return float(STEPS[who].back()[0]) * BEAT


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
static func _arms(who: String, steps: Array, beat: float, pose: Dictionary) -> void:
	var remaining: float = steps.back()[0] - beat
	var delay := smoothstep(0.0, 0.6, minf(beat, remaining))
	var trailing := (0.10 if who == "hong" else 0.16) * delay
	for side: String in ["r", "l"]:
		var arm := "arm_" + side
		var fore := "fore_" + side
		var hand := "hand_" + side
		var outward := 1.0 if side == "l" else -1.0
		var free := side == "l" and who != "su"
		var reach := beat - (0.07 * delay if side == "l" else 0.0)
		var shoulder: Vector3 = _curve(steps, reach, [arm])[arm]
		var elbow := _curve(steps, reach - trailing, [arm, fore])
		var wrist := _curve(steps, reach - trailing * 1.8, [arm, hand])
		var sweep: Vector3 = elbow[arm] - shoulder
		var roll: Vector3 = wrist[arm] - elbow[arm]
		var bend: Vector3 = elbow[fore]
		var palm: Vector3 = wrist[hand]
		var strength := 1.0 if free else (0.76 if who == "su" else 0.4)
		shoulder.z += outward * minf(sweep.length() * 0.31, 14.0) * strength
		bend.x = clampf(bend.x + clampf(sweep.x * 0.6, -30, 18), -118, -8 * delay)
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
	var steps: Array = STEPS[who]
	var beat := clampf(time / BEAT, 0.0, float(steps.back()[0]))
	var next := 1
	while next < steps.size() - 1 and beat > steps[next][0]:
		next += 1
	var from: Array = steps[next - 1]
	var to: Array = steps[next]
	var share := smoothstep(from[0], to[0], beat)
	var pose := _curve(steps, beat, ["torso", "head"])
	_arms(who, steps, beat, pose)
	for bone: String in ["hips", "leg_r", "leg_l", "shin_r", "shin_l"]:
		var start: Vector3 = from[1].get(bone, Vector3.ZERO)
		pose[bone] = start.lerp(to[1].get(bone, Vector3.ZERO), share)
	var span: float = to[0] - from[0]
	var turn := bezier_interpolate(from[2], from[2] + _spin_rate(steps, next - 1) * span / 3,
		to[2] - _spin_rate(steps, next) * span / 3, to[2], (beat - from[0]) / span)
	return {"pose": pose, "turn": turn, "lift": lerpf(from[3], to[3], share)}
