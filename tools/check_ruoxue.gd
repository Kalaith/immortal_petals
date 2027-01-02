extends SceneTree
## Headless rig regressions and per-instance timings. Use -- --classic-lian for the baseline.
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("exercise")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func exercise() -> void:
	var info := Catalog.disciple("lian")
	var classic := "--classic-lian" in OS.get_cmdline_user_args()
	var before := OS.get_static_memory_usage()
	var began := Time.get_ticks_usec()
	var body := Figure.new(info.look,"jian",2)
	root.add_child(body)
	body.hold_walk(0,1.0/60)
	body.advance(1.0/60)
	print("Classic ",classic," first figure ",(Time.get_ticks_usec()-began)/1000.0,
		" ms, static delta ",(OS.get_static_memory_usage()-before)/1048576.0," MiB")
	began = Time.get_ticks_usec()
	for i in 1200:
		body.hold_walk(7.4,1.0/60)
		body.advance(1.0/60)
	print("Run with Figure.advance ",(Time.get_ticks_usec()-began)/1200000.0," ms per step")
	check((body.actor==null)==classic,"model selection")
	if body.actor!=null:
		test_rig(body,info)
	body.free()
	for id: String in ["hong","su"]:
		var fighter := Catalog.disciple(id)
		var other := Figure.new(fighter.look,fighter.weapon,2)
		root.add_child(other)
		check(other.actor!=null and other.actor.identity==id,id+" rig missing")
		test_rig(other,fighter)
		other.free()
	var view := preload("res://scripts/presentation/sect/sect_view.gd")
	for look: Dictionary in [Catalog.host("mei").look,view.MASTER_LOOK]:
		var host := Figure.new(look)
		root.add_child(host)
		host.hold_walk(2,.016)
		host.advance(.016)
		check(host.actor.action=="stroll" and host.weapons.is_empty(),look.model+" walk")
		host.hold_chair()
		host.advance(.016)
		check(host.actor.action=="CHAIR" and host.actor.skeleton.get_node("Open").visible,look.model+" chair")
		if look.model == "master":
			test_master(host)
		host.free()
	print("Cast failures ",failures)
	quit(1 if failures else 0)

func test_master(body: Node3D) -> void:
	var actor: Node3D = body.actor
	var sk: Skeleton3D = actor.skeleton
	check(sk.get_bone_count()==119 and actor.equipment==null,"Master rig or sheathed sword")
	var brow := sk.find_bone("LeftBrow")
	for i in 40:
		body.hold(Figure.Poses.TALK)
		body.advance(.016)
	check(actor.action=="talk" and sk.get_node("Open").visible,"Master reply")
	var amused := sk.get_bone_pose_position(brow).y
	for i in 40:
		body.hold_walk(7.0,.016,true)
		body.advance(.016)
	check(actor.action=="jog","Master jog")
	var serious := sk.get_bone_pose_position(brow).y
	for i in 40:
		body.hold_walk(0,.016,true)
		body.advance(.016)
	var relaxed := sk.get_bone_pose_position(brow).y
	check(actor.action=="relax" and amused>relaxed and relaxed>serious,"Master expressions")

func test_rig(body: Node3D,info: Dictionary) -> void:
	var actor: Node3D = body.actor
	var sk: Skeleton3D = actor.skeleton
	check(sk.get_bone_count()==119 and sk.find_bone("RightWrist")==-1,"control leakage")
	check(body.halo!=null and body.weapons.size()==1,"realm equipment")
	var mapping: BoneMap = load("res://assets/characters/lian_ruoxue/humanoid.tres")
	var mapped := {}
	for index in mapping.profile.bone_size:
		var key := mapping.profile.get_bone_name(index)
		var joint := sk.find_bone(mapping.get_skeleton_bone_name(key))
		check(joint>=0 and not mapped.has(joint),"humanoid mapping "+String(key))
		mapped[joint] = key
		var parent := mapping.profile.get_bone_parent(index)
		if parent!=&"":
			var cursor := sk.get_bone_parent(joint)
			while cursor>=0 and not mapped.has(cursor):
				cursor = sk.get_bone_parent(cursor)
			check(mapped.get(cursor)==parent,"humanoid hierarchy "+String(key))
	print("Humanoid bones ",mapped.size())
	var sword := sk.find_bone("Sword")
	var hand := sk.find_bone("RightHand")
	var bind := sk.get_bone_rest(sword)
	check(sk.get_bone_parent(sword)==hand,"sword parent")
	body.hold_walk(0,.016,true)
	body.advance(.016)
	check(not actor.equipment.visible and sk.get_node("Open").visible,"open hand")
	for move: Dictionary in info.lights+info.heavies+[info.art,info.secret]:
		for i in 61:
			body.strike(move.pose,move.t*i/60,move.hits[0].at,move.t,move==info.secret)
			body.advance(move.t/60)
			var actual := sk.get_bone_global_pose(hand).affine_inverse()*sk.get_bone_global_pose(sword)
			check(actual.is_equal_approx(bind),"sword drift "+move.pose)
			check(sk.get_node("Grip").visible and actor.equipment.visible,"unarmed attack")
		body.strike(move.pose,move.hits[0].at,move.hits[0].at,move.t,move==info.secret)
		body.advance(1.0/60)
		if move!=info.secret and move!=info.art:
			check(is_equal_approx(actor.phase,.36),"contact timing")
	body.flash()
	body.tint(Color.RED)
	body.hold_sit()
	body.advance(.016)
	check(actor.action=="SIT" and not sk.get_node("Legs").visible,"meditation")
	check(actor.silk.get_shader_parameter("flash")>0 and actor.silk.get_shader_parameter("tint")==Color.RED,"damage")
	actor.wink = Vector2(1,0)
	body.hold_walk(0,.016)
	body.advance(.016)
	check(sk.get_bone_pose_scale(sk.find_bone("RightEye")).y<.05,"blink")
	for i in 90:
		body.hold_walk(0,.016)
		body.advance(.016)
	check(actor._sway.length()<.001,"secondary motion must settle")
	var palm := sk.find_bone("LeftHand")
	var elbow := sk.find_bone("LeftLowerArm")
	var palm_roll := 0.0
	var previous := Quaternion.IDENTITY
	for i in 300:
		body.hold_dance(info.id,i*.016)
		body.advance(.016)
		check(actor.action=="dance" and actor.equipment.visible,"victory dance")
		var rotation := sk.get_bone_pose_rotation(palm)
		if i > 12:
			palm_roll += previous.angle_to(rotation)
		previous = rotation
		var grip := sk.get_bone_global_pose(hand).affine_inverse()*sk.get_bone_global_pose(sword)
		check(grip.is_equal_approx(bind),"dance weapon drift")
	check(palm_roll > deg_to_rad(60.0),info.id+" fixed dance wrist")
	for pace: float in [2.0, 7.0]:
		body.hold_walk(pace,.2)
		body.advance(.2)
		var initial := sk.get_bone_pose_rotation(elbow)
		var travel := 0.0
		for i in 70:
			body.hold_walk(pace,.016)
			body.advance(.016)
			travel = maxf(travel, initial.angle_to(sk.get_bone_pose_rotation(elbow)))
		check(travel > deg_to_rad(6.0),info.id+" fixed elbow during gait")
	actor.celebrate("breakthrough")
	body.advance(.016)
	check(actor.action=="breakthrough","celebration")
	print("Clips ",actor.library.get_animation_list().size())
