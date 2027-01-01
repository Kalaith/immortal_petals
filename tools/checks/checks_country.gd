extends "res://addons/hatchery/testing/check_module.gd"
## Crossing a wide land: the light-footed run, and being carried back once.
const Catalog = preload("res://scripts/core/catalog.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Grounds = preload("res://tools/checks/checks_ground.gd")
const Posts = preload("res://tools/checks/checks_posts.gd")
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")


func check_light_foot():
	var sim: RefCounted = Grounds.battle()
	sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.team == Fighter.OURS)
	_run(sim, 60, Vector2(0, -1))
	_check("not at once", sim.hero.lightness == 0.0)
	sim.hero.pos = Vector2(0, 80)
	_run(sim, 90, Vector2(0, -1))
	_check("after a moment alone she runs", sim.hero.lightness == 1.0 and absf(sim.hero.velocity.length() / sim.hero.speed - 1.5) < 0.02, str(sim.hero.velocity.length() / sim.hero.speed))
	sim.press("light")
	_run(sim, 2, Vector2(0, -1))
	_check("a blow ends it", sim.hero.lightness == 0.0)
	_run(sim, 150, Vector2(0, 1))
	sim.press("dodge")
	_run(sim, 2, Vector2(0, 1))
	_check("a dodge ends it", sim.hero.lightness == 0.0)
	sim.hero.pos = Vector2(0, 72)
	_run(sim, 150, Vector2(0, 1))
	_check("it comes again", sim.hero.lightness > 0.9)
	_run(sim, 30, Vector2.ZERO)
	_check("standing still ends it", sim.hero.lightness == 0.0)
	sim.release()
	# Beside a garrison, awake or not, it never begins.
	sim = Grounds.battle()
	sim.hero.hp = 99999.0
	sim.hero.max_hp = 99999.0
	sim.hero.pos = Vector2(-34, 36)
	var most: float = 0.0
	for step in 240:
		_run(sim, 1, Vector2.from_angle(step * 0.05))
		most = maxf(most, sim.hero.lightness)
	_check("never in a fight", most == 0.0, str(most))
	sim.release()
	return verdict()


func check_rises_once():
	var sim: RefCounted = Grounds.battle(Grounds.land_with_posts())
	sim.hero.pos = Vector2(-45, 34)
	_check("before a stronghold is held, one fall is the end", _fall(sim) == "lost")
	sim.release()
	sim = Grounds.battle(Grounds.land_with_posts())
	sim.camps[0].captain.enter("down")
	Posts._fell(sim, 0)
	# With the commander, far from there, and hurt.
	sim.hero.pos = Vector2(10, -66)
	sim.hero.prev = sim.hero.pos
	sim.hero.spirit = 60.0
	sim.commander.shielded = false
	sim.commander.awake = true
	sim.commander.hp = sim.commander.max_hp * 0.4
	sim.take_events()
	_check("then the first is not", _fall(sim).is_empty() and sim.hero.state == "down")
	var kinds: Array = []
	for step in 130:
		sim.tick()
		for event: Dictionary in sim.take_events():
			kinds.append(event.kind)
	var hero: Fighter = sim.hero
	_check("she rises at the stronghold", hero.state == "free" and hero.pos.distance_to(sim.camps[0].pos) < 3.0, "%s at %s" % [hero.state, hero.pos])
	_check("with half her health and no spirit", absf(hero.hp / hero.max_hp - 0.5) < 0.05 and hero.spirit < 1.0, str([hero.hp / hero.max_hp, hero.spirit]))
	_check("it is told", kinds.has("risen"))
	var chief: Fighter = sim.commander
	_check("the commander is back at his seat, as hurt as he was", chief.pos.distance_to(chief.home) < 1.0 and not chief.awake and absf(chief.hp / chief.max_hp - 0.4) < 0.03, str([chief.pos, chief.hp / chief.max_hp]))
	_check("the second fall is the end", _fall(sim) == "lost")
	sim.release()
	# A land without roads is as it was; none of the campaign's is, so one is made.
	var setup: Dictionary = Sects.sect_for("willow_ford", 3).battle_setup("willow_ford", "lian")
	setup["land"] = Catalog.territory("willow_ford").duplicate(true)
	for key: String in ["roads", "clearings", "waters", "bridges", "outposts", "gates", "bands", "finds", "sights"]:
		setup.land.erase(key)
	sim = BattleSim.new(setup)
	sim.refuge = 0
	_check("in a small land one fall is the end", _fall(sim) == "lost")
	sim.release()
	return verdict()


static func _run(sim: RefCounted, ticks: int, way: Vector2) -> void:
	for step in ticks:
		sim.steer(way)
		sim.tick()
		sim.take_events()


static func _fall(sim: RefCounted) -> String:
	sim.hurt_hero(99999.0, Vector2.UP, 1.0, "foot")
	return sim.outcome


func check_field_map():
	var FieldMap: GDScript = load("res://scripts/presentation/ui/field_map.gd")
	var land: Dictionary = Grounds.land_with_posts()
	var before: Array = FieldMap.marks(land)
	var kinds: Array = before.map(func(mark: Dictionary) -> String: return mark.kind)
	_check("the map table tells of every place and gate", [kinds.count("stronghold"), kinds.count("optional"), kinds.count("outpost"), kinds.count("seat"), kinds.count("gate")] == [2, 1, 3, 1, 1], str(kinds))
	_check("nothing held and every gate shut", before.all(func(mark: Dictionary) -> bool: return not mark.held and mark.get("shut", true)))
	var sim: RefCounted = Grounds.battle(land)
	var during: Array = FieldMap.marks(land, sim)
	_check("the battle's map tells of the same, and never of a band", during.size() == before.size(), "%d, %d" % [during.size(), before.size()])
	Posts._fell(sim, Posts._find(sim, "toll"))
	during = FieldMap.marks(land, sim)
	_check("what has fallen is held", during.filter(func(mark: Dictionary) -> bool: return mark.kind == "outpost" and mark.held).size() == 1)
	_check("and its gate open", during.any(func(mark: Dictionary) -> bool: return mark.kind == "gate" and not mark.shut))
	sim.release()
	var picture: Image = FieldMap._paint(land).get_image()
	_check("the picture is of the land's shape", picture.get_width() * int(land.half[1]) == picture.get_height() * int(land.half[0]))
	var at: Callable = func(x: int, y: int) -> Color: return picture.get_pixel((x + 70) * 3 + 1, (y + 95) * 3 + 1)
	_check("open, cliff and deep water are drawn apart", _near(at.call(5, 72), FieldMap.PAPER) and not _near(at.call(0, 30), FieldMap.PAPER) and _near(at.call(-5, 7), FieldMap.WATER), str([at.call(5, 72), at.call(0, 30), at.call(-5, 7)]))
	return verdict()


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.12


func check_finds():
	var Finds: GDScript = load("res://scripts/rules/battle/finds.gd")
	var land: Dictionary = Grounds.land_with_posts()
	_check("every blind road leads to something", Finds.problems(land).is_empty(), str(Finds.problems(land)))
	_check("three of its roads are blind", Finds.ends(land).size() == 3, str(Finds.ends(land)))
	var bare: Dictionary = Grounds.land_with_posts()
	bare.finds.remove_at(1)
	_check("a blind road with nothing at it is refused", Finds.problems(bare).size() == 1, str(Finds.problems(bare)))
	bare = Grounds.land_with_posts()
	bare.finds[0].amount = 60
	_check("so are finds worth too much", Finds.problems(bare).size() == 1, str(Finds.problems(bare)))
	var sim: RefCounted = Grounds.battle(land)
	sim.troops.clear()
	_check("nothing is seen from the start", not sim.finds.any(func(find: Dictionary) -> bool: return find.seen))
	sim.hero.pos = Vector2(-14, 66)
	_run(sim, 8, Vector2.ZERO)
	_check("seen before it is taken", sim.finds[0].seen and not sim.finds[0].taken and sim.found.is_empty())
	sim.hero.hp = 20.0
	sim.hero.spirit = 5.0
	for find: Dictionary in sim.finds:
		for turn in 2:
			sim.hero.pos = find.pos + Vector2(1.9, 0)
			_run(sim, 14, Vector2.ZERO)
	_check("each is taken", sim.finds.all(func(find: Dictionary) -> bool: return find.taken))
	_check("and only once", sim.found == {"stones": 20, "herbs": 1}, str(sim.found))
	_check("the spring fills her", sim.hero.hp > sim.hero.max_hp * 0.98 and sim.hero.spirit > 95.0, str([sim.hero.hp, sim.hero.spirit]))
	_check("the traveller brings friends", sim.troops.size() == 4, str(sim.troops.size()))
	var run: RefCounted = Sects.sect_for("willow_ford", 5)
	var stones: int = run.stones
	sim.outcome = "lost"
	var gains: Dictionary = run.finish_battle(sim.result())
	_check("a lost battle brings none of it home", run.stones == stones and not gains.has("found"))
	sim.outcome = "won"
	gains = run.finish_battle(sim.result())
	_check("a won one all of it", gains.found.stones == 20 and run.stones == stones + int(gains.stones) + 20)
	gains = run.finish_battle(sim.result())
	_check("a land already held half of it", gains.found.stones == 10, str(gains.found))
	sim.release()
	return verdict()


## Nobody walks long with nothing to see: along every road that leads to a
## place, something stands within a few seconds' run.
func check_roads_are_lived_in():
	for land: Dictionary in Catalog.territories():
		if not land.has("roads"):
			continue
		var things: Array = [Vector2(land.start[0], land.start[1])]
		for thing: Dictionary in Ground.places(land) + land.get("bands", []) + land.get("sights", []) + land.get("finds", []):
			things.append(Vector2(thing.pos[0], thing.pos[1]))
		for gate: Dictionary in land.get("gates", []):
			things.append(Vector2(gate.at[0], gate.at[1]))
		if land.has("hold"):
			things.append(Vector2(land.hold.home.gate[0], land.hold.home.gate[1]))
		var worst: float = 0.0
		var where := Vector2.ZERO
		for road: Dictionary in land.roads:
			for index in road.points.size() - 1:
				var a := Vector2(road.points[index][0], road.points[index][1])
				var b := Vector2(road.points[index + 1][0], road.points[index + 1][1])
				for step in 5:
					var at: Vector2 = a.lerp(b, step / 4.0)
					var near: float = things.map(func(thing: Vector2) -> float: return thing.distance_to(at)).min()
					if near > worst:
						worst = near
						where = at
		_check("%s: no long road with nothing on it" % land.name, worst < 30.0, "%.0f m at %s" % [worst, where])
	return verdict()
