extends RefCounted
## The floor pattern for the three rigged disciples. Work in the plane of
## the stage until the last step, when the whole balance turns about one toe.
## These landmarks are the hip, knees and ankles of the shared rig in metres.
const HIP := Vector3(.088, -.025, 0)
const THIGH := Vector3(.016, -.405, .032)
const CALF := Vector3(.016, -.405, -.032)
const BALL := Vector3(0, -.085, .15)
const WAIST := Vector3(0, .92, 0)

## Balance in X, height relative to standing, travel in Z. The pelvis leads
## into the next step while the lifted foot is still describing its arc.
const WEIGHT := [
	Vector3.ZERO, Vector3(-.145, -.037, .028), Vector3(.202, -.072, .096),
	Vector3(.154, -.037, .051), Vector3(-.235, -.099, .072),
	Vector3(-.243, .035, .159), Vector3(-.244, .061, .165),
	Vector3(-.184, .028, .14), Vector3(.046, -.092, .153),
	Vector3(.203, -.073, .194), Vector3(.086, .005, .098),
	Vector3(-.11, -.058, .025), Vector3(-.045, -.022, .066),
]


## Uniform cubic B-spline. A mark pulls the path towards it without asking
## the dancer to hit an angle exactly or lose speed as she passes through.
static func path(marks: Array, beat: float, column: int = -1) -> Vector3:
	var i := floori(beat)
	var t := beat - i
	var u := 1.0 - t
	var weights := Vector4(u*u*u, 4.0 - 6.0*t*t + 3.0*t*t*t,
		4.0 - 6.0*u*u + 3.0*u*u*u, t*t*t) / 6.0
	var point := Vector3.ZERO
	for j in 4:
		var index := clampi(i + j - 1, 0, marks.size() - 1)
		var mark: Vector3 = marks[index] if column < 0 else marks[index][column]
		point += mark * weights[j]
	return point


## A planted ball stays in one place while its heel rises and falls.
static func arc(t: float, start: float, end: float) -> float:
	var u := clampf((t - start) / (end - start), 0, 1)
	return 16.0 * u * u * (1.0 - u) * (1.0 - u)


static func at(who: String, t: float, hips: Vector3, pose: Dictionary) -> Dictionary:
	var mirror := -1.0 if who == "su" else 1.0
	var turn := mirror * 360.0 * smoothstep(3.96, 7.51, t)
	var pivot := Vector3(-.24, 0, .17)
	var balance := path(WEIGHT, t)
	balance *= smoothstep(0, .58, t)
	var step_out := arc(t, .42, 1.96)
	var change := arc(t, 2.11, 3.78)
	var glide := smoothstep(3.62, 5.3, t) - smoothstep(6.6, 8.18, t)
	var close := arc(t, 8.64, 10.46)
	var trace := arc(t, 10.52, 11.96)
	var right := Vector3(-.12, 0, .15).lerp(pivot, smoothstep(2.11, 3.78, t))
	right += Vector3(.085, .062, -.13) * change
	right = right.lerp(Vector3(-.14, 0, .14), smoothstep(8.64, 10.46, t))
	right += Vector3(.082, .11, -.124) * close
	var left := Vector3(.12, 0, .15).lerp(Vector3(.315, 0, .27), smoothstep(.42, 1.96, t))
	left += Vector3(-.055, .073, .128) * step_out
	left = left.lerp(Vector3(.29, 0, .365), smoothstep(5.9, 8.18, t))
	left = left.lerp(pivot + Vector3(.163, .183, -.083), glide)
	left += Vector3(.024, .076, -.115) * arc(t, 4.04, 7.47)
	left = left.lerp(Vector3(.165, 0, .247), smoothstep(10.52, 11.96, t))
	left += Vector3(.041, .036, -.066) * trace
	var rise := arc(t, 3.54, 7.98)
	var right_pitch := 23*change + 27*rise + 34*close
	var left_pitch := 21*step_out + 46*glide + 17*trace
	var jump := 0.0
	if who == "hong":
		# Take the push through the ball of the left foot. Both shoes leave
		# the ground, then her knees give as she takes the landing.
		jump = .28 * arc(t, 8.71, 10.18)
		balance.y += .066 * arc(t, 8.05, 9.76) - .066 * arc(t, 9.94, 11.23)
		left_pitch += 29 * arc(t, 8.45, 10.28)
		right.z -= .11 * close
	elif who == "su":
		balance.y -= .083 * arc(t, 7.42, 9.83)
		left.y += .105 * glide
	else:
		left.z -= .12 * glide
	var open := smoothstep(0, 1.6, t)
	var right_foot := Basis.from_euler(Vector3(right_pitch, -mirror * (9*open + 9*change), 0) * PI/180)
	var left_foot := Basis.from_euler(Vector3(left_pitch, mirror * (16*open + 13*glide), 0) * PI/180)
	right.x *= mirror
	left.x *= mirror
	pivot.x *= mirror
	balance.x *= mirror
	var hip_turn := Basis.from_euler(hips * PI/180)
	var rear := right - right_foot * BALL
	var front := left - left_foot * BALL
	var a := hip_turn * Vector3(-mirror * HIP.x, HIP.y, 0) + WAIST
	var b := hip_turn * Vector3(mirror * HIP.x, HIP.y, 0) + WAIST
	# Lower the pelvis before a long reach straightens either knee. A soft
	# minimum avoids a crease in the path at the transfer of support.
	for leg: Vector3 in [a - rear, b - front]:
		var reach := balance + leg
		var limit := sqrt(maxf(0, .808*.808 - reach.x*reach.x - reach.z*reach.z))
		var excess := reach.y - limit
		balance.y -= .5 * (excess + sqrt(excess*excess + .00012))
	_leg(pose, -mirror, hip_turn, rear - balance - a, right_foot)
	_leg(pose, mirror, hip_turn, front - balance - b, left_foot)
	var travel := pivot + (balance - pivot).rotated(Vector3.UP, deg_to_rad(turn))
	travel.y += jump
	return {"pose": pose, "turn": turn, "lift": jump, "travel": travel}


## Equal-length segments put the knee on the perpendicular bisector of
## the hip-to-ankle line. Let the knee open in the direction of the toes.
static func _leg(pose: Dictionary, side: float, hips: Basis, leg: Vector3, foot: Basis) -> void:
	var key := "_l" if side > 0 else "_r"
	var twist := Basis(Vector3.UP, foot.get_euler().y * .72)
	var forward := twist.z.slide(leg.normalized()).normalized()
	var knee := leg * .5 + forward * sqrt(maxf(0, THIGH.length_squared() - leg.length_squared() * .25))
	var reflect := Vector3(side, 1, 1)
	var thigh := Basis(Quaternion((twist * (THIGH * reflect)).normalized(), knee.normalized())) * twist
	var calf := Basis(Quaternion((twist * (CALF * reflect)).normalized(), (leg - knee).normalized())) * twist
	pose["leg" + key] = (hips.inverse() * thigh).get_euler() * 180/PI
	pose["shin" + key] = (thigh.inverse() * calf).get_euler() * 180/PI
	pose["foot" + key] = (calf.inverse() * foot).get_euler() * 180/PI
