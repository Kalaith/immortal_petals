extends RefCounted
## Guide the haft in chest space, then solve both elbows against the same rigid grip.
const REST := Vector3(.015,.169,.274)
const GUARD := Vector3(.89,.45,.08)
var target := REST
var direction := GUARD
var centre := REST
var shaft := GUARD.normalized()
var roll := 0.0
var twist := 0.0

func reset() -> void:
	target = REST
	direction = GUARD
	roll = 0

func swing(pose: String, wind: float, cut: float, recovery: float = 0) -> void:
	var start := Vector3(.13,.46,.225)
	var end := Vector3(.012,.20,.305)
	var raised := Vector3(.54,.83,.14)
	var low := Vector3(.22,-.36,.92)
	if pose in ["slash_l","slash_r","spin"]:
		var s := -1.0 if pose == "slash_r" else 1.0
		start = Vector3(-.082*s,.225,.27)
		end = Vector3(.073*s,.207,.296)
		raised = Vector3(-.72*s,.29,.66)
		low = Vector3(.84*s,-.16,.52)
		roll = 1.35 * wind * (1-recovery)
	elif pose == "rise":
		start = Vector3(.09,.145,.29)
		end = Vector3(.04,.385,.313)
		raised = Vector3(.43,-.78,.46)
		low = Vector3(.24,.86,.55)
	var t := smoothstep(0,1,cut)
	target = REST.lerp(start.lerp(end,t),wind*(1-recovery))
	direction = GUARD.slerp(raised.slerp(low,t),wind*(1-recovery))

func solve(bones: Dictionary, weapon: Node3D, delta: float, clock: float, dance: float) -> void:
	if dance >= 0:
		target.y += .28*pow(sin(PI*dance),2)
		direction = GUARD.rotated(Vector3.RIGHT,-.8*sin(TAU*dance))
	var ease := 1-exp(-37*delta)
	centre = centre.lerp(target+Vector3.UP*.009*sin(clock*2.2),ease)
	shaft = shaft.slerp(direction.normalized(),ease).normalized()
	twist = lerpf(twist,roll,ease)
	var x := Vector3.UP.cross(shaft).normalized().rotated(shaft,twist)
	var grip := Basis(x,shaft.cross(x),shaft)
	# Each palm rolls independently about the handle. Keep the forward wrist
	# within reach during a cross-body cut, moving the whole axe with it.
	var midpoint := centre
	for pass_index in 4:
		for side: String in ["r","l"]:
			var shoulder: Vector3 = bones["arm_"+side].position
			var hand_at := midpoint+shaft*(-.146 if side=="r" else .146)
			var toward := (shoulder-hand_at).slide(shaft).normalized()
			var reach := hand_at+toward*.05-shoulder
			midpoint += reach.limit_length(.498)-reach
	for side: String in ["r","l"]:
		var s := -1.0 if side=="r" else 1.0
		var arm: Node3D = bones["arm_"+side]
		var fore: Node3D = bones["fore_"+side]
		var hand: Node3D = bones["hand_"+side]
		var palm := midpoint+shaft*s*.146
		var y := (arm.position-palm).slide(shaft).normalized()
		var hand_frame := Basis(y.cross(shaft),y,shaft)
		var wrist := palm+y*.05
		var span := wrist-arm.position
		var axis := span.normalized()
		var pole := Vector3(s,-.85,-.48).slide(axis).normalized()
		var elbow := span*.5+pole*sqrt(maxf(0,.0625-span.length_squared()*.25))
		arm.basis = Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
		var lower := Basis(Quaternion(Vector3.DOWN,(span-elbow).normalized()))
		fore.basis = arm.basis.inverse()*lower
		hand.basis = lower.inverse()*hand_frame
		if side=="r":
			weapon.basis = hand_frame.inverse()*grip
			weapon.position = (weapon.basis.y-Vector3.UP)*.05
