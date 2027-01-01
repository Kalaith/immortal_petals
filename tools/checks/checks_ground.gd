extends "res://addons/hatchery/testing/check_module.gd"
## Open and shut ground, on a land made for it: a winding road, a fork, a
## dead end and a river.
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


## The start in the south, a U of road about a cliff with the mill at its
## bottom, and the fort in the north past a bend.
static func land() -> Dictionary:
	var made: Dictionary = Catalog.territory("willow_ford").duplicate(true)
	# Only its people and its looks are borrowed.
	for key in ["outposts", "gates", "bands", "finds", "sights", "bridges", "clearings"]:
		made.erase(key)
	made.half = [70, 95]
	made.start = [0, 80]
	made.props = []
	made.strongholds = [
		{"id": "jetty", "holds": "march", "name": "Old Jetty", "pos": [-45, 30], "radius": 11, "troops": 60, "captain": "ford_captain"},
		{"id": "mill", "holds": "guard", "name": "Broken Mill", "pos": [44, 0], "radius": 12, "troops": 90, "ring": true, "captain": "hong_hired"},
		{"id": "barge", "holds": "captives", "name": "Smugglers' Barge", "pos": [-48, -50], "radius": 9, "troops": 50, "archers": 2, "optional": true, "treasure": "willow_pendant"},
	]
	made.commander.pos = [10, -72]
	made.roads = [
		{"width": 13, "points": [[0, 80], [0, 55], [-20, 42], [-45, 30]]},
		{"width": 13, "points": [[0, 55], [26, 40], [44, 0]]},
		{"width": 13, "points": [[-45, 30], [-52, -10], [-20, -30], [10, -34], [44, 0]]},
		{"width": 13, "points": [[-20, -30], [-48, -50]]},
		{"width": 14, "points": [[10, -34], [22, -52], [10, -72]]},
	]
	made.clearings = [{"pos": [-20, -30], "radius": 11}]
	made.waters = [{"width": 9, "points": [[-70, 8], [-20, 4], [10, 10], [70, 22]]}]
	return made


## The same land with three outposts, one of them holding the gate to the fort.
static func land_with_posts() -> Dictionary:
	var made: Dictionary = land()
	made.outposts = [
		{"id": "shed", "name": "Boat Shed", "pos": [26, 42], "radius": 6, "troops": 28, "gives": "healing"},
		{"id": "grove", "name": "Grove Post", "pos": [-52, -10], "radius": 6, "troops": 30, "archers": 2, "gives": "allies"},
		{"id": "toll", "name": "Toll Post", "pos": [-20, -30], "radius": 7, "troops": 32, "gives": "gate"},
	]
	made.bands = [
		{"pos": [-22, 41], "troops": 10}, {"pos": [41, 14], "troops": 14, "archers": 2}, {"pos": [-34, -40], "troops": 12}, {"pos": [34, -16], "troops": 10},
	]
	made.roads.append({"width": 12, "points": [[0, 62], [-30, 70]]})
	made.roads.append({"width": 12, "points": [[26, 40], [56, 52]]})
	made.roads.append({"width": 12, "points": [[10, -34], [-10, -56]]})
	made.finds = [
		{"kind": "stones", "pos": [-31, 70.5], "amount": 20}, {"kind": "spring", "pos": [56, 52]},
		{"kind": "traveller", "pos": [-11, -57], "friends": 4}, {"kind": "herbs", "pos": [-49, 2], "amount": 1},
	]
	made.sights = [{"kind": "cart", "pos": [4, 58], "turn": 0.4}, {"kind": "shrine", "pos": [-53, 8], "turn": 1.5}]
	made.gates = [{"at": [19, -47], "opens": "toll"}]
	return made


## Puts the land in Willow Ford's place, for the tours. Only ever in a tool.
static func stand_in(shut: String = "cliff", theme: String = "willow") -> void:
	var made: Dictionary = land_with_posts()
	made.shut = shut
	made.theme = theme
	var old: Dictionary = Catalog.territory("willow_ford")
	old.clear()
	old.merge(made)


static func battle(made: Dictionary = land()) -> RefCounted:
	var setup: Dictionary = Sects.sect_for("willow_ford", 5).battle_setup("willow_ford", "lian")
	setup["land"] = made
	return BattleSim.new(setup)


func check_ground():
	var began: int = Time.get_ticks_usec()
	var ground: RefCounted = Ground.of(land())
	print("  laid in %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	_check("the old lands have none", Catalog.territories().all(func(one: Dictionary) -> bool: return one.has("roads") or Ground.of(one) == null))
	_check("every place is reached", Posts.problems(land()).is_empty(), str(Posts.problems(land())))
	var cut: Dictionary = land()
	cut.roads.remove_at(3)
	_check("a place no road reaches is refused", Posts.problems(cut) == ["no road reaches Smugglers' Barge"], str(Posts.problems(cut)))
	_check("water, cliff and road are told apart", [ground.kind_at(Vector2(0, 8)), ground.kind_at(Vector2(0, 30)), ground.kind_at(Vector2(0, 70))] == ["water", "cliff", ""])
	# Bodies shoved hard from all over the open ground, every way.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var open: Array = ground.flood(Vector2(0, 80)).keys()
	var out: int = 0
	var stuck: int = 0
	for index in 700:
		var at: Vector2 = Vector2(open[rng.randi() % open.size()])
		var way := Vector2.from_angle(rng.randf() * TAU)
		for step in 40:
			at = ground.hold(at + way * 0.45, 0.6)
			out += 1 if ground.inside(at) < 0.3 else 0
		stuck += 1 if not open.has(Vector2i(ground.nearest(at))) else 0
	_check("nobody is pushed out", out == 0, str(out))
	_check("nor across to somewhere cut off", stuck == 0, str(stuck))
	# Walking at a wall on the slant slides along it.
	var along: Vector2 = Vector2(0, 76)
	for step in 60:
		along = ground.hold(along + Vector2(0.12, -0.12), 0.6)
	_check("a body slides along the edge", along.y < 72.0, str(along))
	return verdict()


func check_ground_in_battle():
	var sim: RefCounted = battle()
	var least: float = 9.0
	for one: Trooper in sim.troops:
		least = minf(least, sim.ground.inside(one.pos))
	_check("every soldier stands on open ground", least > 0.2, str(least))
	for rock: Vector3 in sim.obstacles:
		_check("no rock in a road", sim.ground.inside(Vector2(rock.x, rock.y)) > rock.z + 5.0)
	# Blown about, every one of them lands in the open.
	for camp: Dictionary in sim.camps:
		camp.awake = true
	sim.hero.hp = 99999.0
	sim.hero.max_hp = 99999.0
	for step in 240:
		if step % 40 == 0:
			for index in sim.troops.size():
				Crowd.wound(sim, sim.troops[index], 0.1, Vector2.from_angle(index * 1.7 + step) * 16.0, 6.0, sim.hero)
		if step % 25 == 0:
			sim.steer(Vector2.from_angle(step))
			sim.press("dodge")
		sim.tick()
		sim.take_events()
		for one: Trooper in sim.troops:
			least = minf(least, sim.ground.inside(one.pos))
		for one: RefCounted in sim.fighters:
			least = minf(least, sim.ground.inside(one.pos))
	_check("thrown and dodging, nobody leaves it", least > 0.1, str(least))
	# An arrow is stopped by a cliff and flies over water.
	for row: Array in [[Vector2(0, 62), Vector2(1, 0), true], [Vector2(-18, 4.5), Vector2(1, 0.2).normalized(), false]]:
		sim.shots.clear()
		sim.troops.clear()
		var shot: Dictionary = {"pos": row[0], "prev": row[0], "dir": row[1], "speed": 20.0, "left": 30.0, "width": 0.5, "hit": {}, "owner": null, "archer": null, "team": 0, "arrow": true, "struck": [], "damage": 1.0}
		sim.shots.append(shot)
		for step in 50 if row[2] else 40:
			sim.tick()
		_check("an arrow %s" % ("is stopped by the cliff" if row[2] else "flies on over water"), sim.shots.is_empty() == row[2])
	var friends: Vector2 = BattleSim.Layout.way_in(sim, sim.camps[1])
	_check("friends come in on the road", sim.ground.inside(friends) >= 1.0 and friends.distance_to(sim.camps[1].pos) < 30.0)
	sim.release()
	return verdict()


## From every side and both ends of the camera's reach, no slope comes between
## the eye and her, wherever on a road she stands.
func check_slopes_never_hide_her():
	var Lie: GDScript = load("res://scripts/presentation/world/lie.gd")
	for shut: String in ["cliff", "thicket"]:
		var made: Dictionary = land()
		made.shut = shut
		var ground: RefCounted = Ground.of(made)
		var lie: RefCounted = Lie.new(made, ground)
		var open: Array = ground.flood(Vector2(0, 80)).keys()
		var hidden: int = 0
		var steep: int = 0
		for index in range(0, open.size(), 23):
			var at := Vector2(open[index])
			if lie.rise(at) > 0.01:
				steep += 1
			for turn in 12:
				var way := Vector2.from_angle(TAU * turn / 12.0)
				# As battle_view `_aim_camera` has it: alone, and in the thick of it.
				for row: Array in [[8.2, 0.36], [14.2, 0.66]]:
					for share: float in [0.35, 0.6, 0.8, 1.0]:
						var high: float = lerpf(1.1, 1.85 + row[0] * sin(row[1]), share)
						if lie.rise(at + way * row[0] * cos(row[1]) * share) > high - 0.25:
							hidden += 1
		_check("no %s hides her" % shut, hidden == 0, str(hidden))
		_check("where anyone walks by a %s is flat" % shut, steep == 0, str(steep))
	return verdict()
