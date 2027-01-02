extends "res://addons/hatchery/testing/check_module.gd"
## What the player must always be able to see in a battle.
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const CompanyLook = preload("res://scripts/presentation/world/company_look.gd")
const CrowdView = preload("res://scripts/presentation/battle/crowd_view.gd")
const Warnings = preload("res://scripts/presentation/battle/warnings.gd")
const Threats = preload("res://scripts/presentation/battle/threats.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")
const Reflections = preload("res://scripts/rules/battle/reflections.gd")


func check_clear_view():
	var hall := Vector2(6.0, 3.5)
	var eye := Vector3(0, 4.7, 8.0)
	var hides := func(at: Vector2, turn: float, half: Vector2, tall: float) -> bool: return ClearView.covers(Vector2.ZERO, eye, at, turn, half, tall, ClearView.WIDE)
	_check("in the way", hides.call(Vector2(0, 4.5), 0.0, hall, 8.0))
	_check("beside her", not hides.call(Vector2(6.7, 4.0), 0.0, hall, 8.0))
	_check("beyond her", not hides.call(Vector2(0, -4.1), 0.0, hall, 8.0))
	_check("a wide hall's corner", hides.call(Vector2(5.5, 5.0), 0.0, hall, 8.0))
	_check("turned on its side it is clear", not hides.call(Vector2(5.5, 5.0), PI * 0.5, hall, 8.0))
	# Turned as the 3D world turns it: the long side points to (sin, cos) of its turn.
	_check("its turn is the world's", ClearView.covers(Vector2.ZERO, eye, Vector2(3, 7), PI * 0.25, Vector2(0.2, 5.0), 8.0, 0.1) \
		and not ClearView.covers(Vector2.ZERO, eye, Vector2(3, 7), -PI * 0.25, Vector2(0.2, 5.0), 8.0, 0.1))
	_check("the eye inside", hides.call(Vector2(0, 11.0), 0.0, hall, 8.0))
	_check("seen over its top", not hides.call(Vector2(0, 7.0), 0.0, Vector2(1, 1), 1.5))
	_check("a soldier by the lens", ClearView.soldier_covers(Vector2.ZERO, Vector3(0, 0.6, 8), Vector2(0.2, 6), 2.6))
	_check("one in reach of her stays", not ClearView.soldier_covers(Vector2.ZERO, Vector3(0, 0.6, 8), Vector2(0.2, 2), 2.6))
	_check("one seen over stays", not ClearView.soldier_covers(Vector2.ZERO, eye, Vector2(0, 6), 2.6))
	return verdict()


func check_clear_view_gives_back():
	var place := Transform3D(Basis(Vector3.UP, 1.1).scaled(Vector3.ONE * 1.3), Vector3(0, 0.4, 4))
	var planted: MultiMeshInstance3D = Plants.plant("willow", [place])
	var clear := ClearView.new()
	clear.add_copies(planted.multimesh, [place], Vector2.ONE * 2.0, 4.0, false)
	for step in 40:
		clear.update(Vector2.ZERO, Vector3(0, 4.7, 8), 1.0 / 60.0)
	_check("sunk in well under a second", clear._blockers[0].now < 0.05 and ClearView.sunk_to(place, clear._blockers[0].now, false).basis.get_scale().y < 0.1)
	for step in 90:
		clear.update(Vector2.ZERO, Vector3(0, 4.7, -8), 1.0 / 60.0)
	_check("back exactly as it was", clear._blockers[0].now == 1.0 and ClearView.sunk_to(place, 1.0, false) == place)
	planted.free()
	return verdict()


## Every hit of every officer's move is marked until it lands, where it lands.
func check_warnings():
	var sim := BattleSim.new(Run.new_game(3).battle_setup("willow_ford", "lian"))
	var one: RefCounted = sim.commander
	sim.hero.pos = one.pos + Vector2(0, 40)
	for info: Dictionary in Catalog.data.entries("officers", "officers"):
		for move: Dictionary in info.moves:
			var what: String = "%s %s" % [info.id, move.pose]
			one.move = move
			one.next_hit = 0
			one.enter("windup")
			_check("%s: one mark a hit" % what, Warnings.marks(one).size() == move.hits.size())
			one.time = float(move.windup)
			var said: Array = Warnings.marks(one).map(func(mark: Dictionary) -> Vector2: return mark.pos)
			sim.begin_move(one, move, "officer")
			sim.take_events()
			while one.state == "attack":
				var next: int = one.next_hit
				if next < move.hits.size() and one.time + 0.0001 >= float(move.hits[next].at):
					_check("%s: hit %d marked full" % [what, next], Warnings.marks(one)[0].fill >= 0.99)
				one.time += sim.STEP
				sim.run_move(one, 1.0)
				if one.next_hit > next:
					var landed: Vector2 = one.pos + one.dir * float(move.hits[next].get("ahead", 0.0))
					_check("%s: hit %d lands where it was marked" % [what, next], landed.distance_to(said[next]) < absf(float(move.step)) * 0.2 + 0.05, "%s, said %s" % [landed, said[next]])
					_check("%s: its mark is gone" % what, Warnings.marks(one).all(func(mark: Dictionary) -> bool: return mark.index > next))
				one.pos += one.velocity * sim.STEP
	one.move = sim.commander.info.moves[2]
	one.enter("windup")
	one.enter("stunned")
	_check("none once stunned", Warnings.marks(one).is_empty())
	sim.release()
	return verdict()


func check_threats():
	var sim := BattleSim.new(Run.new_game(3).battle_setup("willow_ford", "lian"))
	var one: RefCounted = sim.commander
	one.move = one.info.moves[2]
	one.enter("windup")
	var ahead := func(at: Vector2) -> bool: return at.y < sim.hero.pos.y
	sim.hero.pos = one.pos + Vector2(0, 4)
	_check("in the picture: no mark", Threats.find(sim, ahead).is_empty())
	sim.hero.pos = one.pos + Vector2(0, -4)
	_check("behind her: a mark", Threats.find(sim, ahead).size() == 1)
	sim.hero.pos = one.pos + Vector2(0, -14)
	_check("out of reach: no mark", Threats.find(sim, ahead).is_empty())
	sim.hero.pos = one.pos + Vector2(0, -4)
	var bows: int = 0
	for soldier: Trooper in sim.troops:
		if bows < 6 and soldier.team == 1:
			bows += 1
			soldier.kind = Trooper.ARCHER
			soldier.state = Trooper.WINDUP
			soldier.target = sim.hero
			soldier.pos = sim.hero.pos + Vector2(bows, 8)
	var found: Array = Threats.find(sim, ahead)
	_check("four at most, the officer first", found.size() == 4 and found[0].officer and not found[1].officer)
	# The camera looks north: behind her is the foot of the screen, east the right edge.
	var size := Vector2(1920, 1080)
	_check("behind is below", Threats.edge_point(Vector2(0, 5), Vector2.ZERO, Basis.IDENTITY, size).y > 1000.0)
	_check("east is right", Threats.edge_point(Vector2(5, 0), Vector2.ZERO, Basis.IDENTITY, size).x > 1850.0)
	_check("turned west, north is right", Threats.edge_point(Vector2(0, -5), Vector2.ZERO, Basis(Vector3.UP, PI * 0.5), size).x > 1850.0)
	sim.release()
	return verdict()


## Every land is built as it is fought in, and every theme on the test land, so
## that a land with a new look cannot fail only once somebody sets out.
func check_looks():
	var Sects: GDScript = load("res://tools/checks/checks_battle.gd")
	var Grounds: GDScript = load("res://tools/checks/checks_ground.gd")
	var View: GDScript = load("res://scripts/presentation/battle/battle_view.gd")
	var Scenery: GDScript = load("res://scripts/presentation/world/scenery.gd")
	var lands: Array = Catalog.territories().duplicate()
	for theme: String in Scenery.THEMES:
		if theme not in ["sect", "summit"] and not lands.any(func(land: Dictionary) -> bool: return land.theme == theme):
			var made: Dictionary = Grounds.land_with_posts()
			made.theme = theme
			lands.append(made)
	for land: Dictionary in lands:
		_check("%s has a theme there is" % land.name, Scenery.THEMES.has(land.theme))
		var setup: Dictionary = Sects.sect_for("willow_ford", 5).battle_setup("willow_ford", "lian")
		setup["land"] = land if not land.has("mirror") else Reflections.lay(land, "lian", {"lian": setup.stats})
		var sim := BattleSim.new(setup)
		var view: Node3D = View.new(sim)
		(Engine.get_main_loop() as SceneTree).root.add_child(view)
		_check("%s (%s) is built" % [land.name, land.theme], view._camps.size() == sim.camps.size() and view.crowd != null)
		_check("its people wear its colours", view._look("cloth") == Color(land.look.cloth))
		view.free()
		sim.release()
	return verdict()


## Our soldiers in their four looks: each its own, none like any land's enemy,
## and no more to draw than before.
func check_looks_of_the_company():
	_check("a new look every three ranks", [0, 2, 3, 5, 6, 8, 9, 12].map(func(rank: int) -> int: return CompanyLook.of(rank)) == [0, 0, 1, 1, 2, 2, 3, 3])
	var groups: Array[int] = []
	var shapes: Dictionary = {}
	for look in CompanyLook.LOOKS.size():
		var crowd := CrowdView.new(Color("7d5a3c"), Color("3f3128"), look * CompanyLook.SPAN)
		groups.append(crowd.get_child_count())
		for tier in 2:
			var mesh: Mesh = crowd._many[tier * CrowdView.MODELS + CrowdView.OURS].mesh
			shapes["%d %d %s" % [tier, mesh.surface_get_array_len(0), CompanyLook.LOOKS[look].trim]] = true
			_check("one surface", mesh.get_surface_count() == 1)
		crowd.free()
		var blue := Color(CompanyLook.LOOKS[look].trim)
		_check("look %d is blue" % look, blue.b > blue.g and blue.g > blue.r)
		for land: Dictionary in Catalog.territories():
			# Nobody at the lake wears its colours.
			if land.has("mirror"):
				continue
			var theirs := Color(land.look.cloth)
			_check("look %d is not %s's" % [look, land.name], Vector3(blue.r - theirs.r, blue.g - theirs.g, blue.b - theirs.b).length() > 0.2)
	_check("as many groups to draw for each", groups.min() == groups.max() and groups[0] == CrowdView.MODELS * 3 + 2, str(groups))
	_check("each look its own, near and far", shapes.size() == CompanyLook.LOOKS.size() * 2)
	return verdict()


## Each band of steps looks its own, and what shows is one small mesh.
func check_looks_of_the_steps():
	var Cultivation: GDScript = load("res://scripts/rules/cultivation.gd")
	var Figure: GDScript = load("res://scripts/presentation/world/figure.gd")
	_check("three bands of layers", range(9).map(func(stage: int) -> int: return Cultivation.cue(0, stage)) == [0, 0, 0, 1, 1, 1, 2, 2, 2])
	for realm in [1, 2, 3]:
		_check("realm %d shows its perfection only" % realm, range(4).map(func(stage: int) -> int: return Cultivation.cue(realm, stage)) == [0, 0, 0, Cultivation.PERFECTED])
	var info: Dictionary = Catalog.disciple("lian")
	var bare: Node3D = Figure.new(info.look, info.weapon, 0)
	var nodes: int = bare.get_child_count()
	_check("nothing more at the start of a realm", bare._cue == null)
	bare.free()
	var sizes: Dictionary = {}
	for cue in [1, 2, 3]:
		var one: Node3D = Figure.new(info.look, info.weapon, 1 if cue == 3 else 0, 0, cue)
		var points: int = one._cue.mesh.surface_get_array_len(0)
		sizes[points] = true
		_check("cue %d is one small mesh" % cue, one.get_child_count() == nodes + 1 and one._cue.mesh.get_surface_count() == 1 and points < 4000, str(points))
		one.free()
	_check("each its own", sizes.size() == 3)
	return verdict()
