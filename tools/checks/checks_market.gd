extends "res://addons/hatchery/testing/check_module.gd"
## What Lantern Market brought: beads that come back, streets with houses for
## walls, and a land that is dark until its lamps are lit.
const Sects = preload("res://tools/checks/checks_battle.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Shots = preload("res://scripts/rules/battle/shots.gd")
const Lamps = preload("res://scripts/presentation/battle/lamps.gd")
const BattleView = preload("res://scripts/presentation/battle/battle_view.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func check_beads_come_back():
	var sim := BattleSim.new(Sects.sect_for("lantern_market", 3).battle_setup("lantern_market", "lian"))
	var jin: RefCounted = sim.commander
	sim.troops.clear()
	sim.hero.pos = jin.pos + Vector2(0, 6)
	jin.dir = Vector2(0, 1)
	var hit: Dictionary = jin.info.moves[0].hits[0]
	Shots.loose(sim, jin, hit)
	_check("one for each bead", sim.shots.size() == int(hit.count))
	sim.shots = [sim.shots[2]]
	var bead: Dictionary = sim.shots[0]
	# Out of its way as it goes by, then in it as it returns.
	sim.hero.pos = jin.pos + Vector2(5, 6)
	var furthest: float = 0.0
	for tick in 60 * 2:
		Shots.tick(sim)
		if not sim.shots.is_empty():
			furthest = maxf(furthest, bead.pos.distance_to(jin.pos))
		if bead.has("home"):
			break
	_check("it goes its whole length", furthest > float(hit.range) * 0.9, str(furthest))
	_check("and turns", bead.has("home") and sim.shots.size() == 1)
	var hurt: bool = false
	sim.hero.pos = jin.pos + Vector2(0, 6)
	for tick in 60 * 2:
		var was: float = sim.hero.hp
		Shots.tick(sim)
		hurt = hurt or sim.hero.hp < was
	_check("it strikes on the way back", hurt)
	Shots.loose(sim, jin, hit)
	sim.hero.pos = jin.pos + Vector2(30, 0)
	for tick in 60 * 3:
		Shots.tick(sim)
	_check("all are back in the hand", sim.shots.is_empty(), str(sim.shots.size()))
	sim.release()
	return verdict()


func check_streets():
	var sim := BattleSim.new(Sects.sect_for("lantern_market", 3).battle_setup("lantern_market", "lian"))
	var view := BattleView.new(sim)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var houses: int = 0
	for one: Dictionary in view.clear._blockers:
		if one.node != null and one.node.get_parent() == view and one.half.x > 2.6 and one.half.y > 2.5 and one.tall > 3.5:
			houses += 1
			for x: float in [-1.0, 0.0, 1.0]:
				for y: float in [-1.0, 1.0]:
					var corner: Vector2 = one.at + Vector2(x * one.half.x, y * one.half.y).rotated(-one.turn)
					_check("no house stands in a street", sim.ground.inside(corner) < 0.0, str(corner))
	_check("and there are houses", houses > 80, str(houses))
	_check("an arrow does not fly through them", sim.ground.kind_at(Vector2(26, 35)) == "street" and not sim.ground.sees(Vector2(0, 50), Vector2(52, 36)))
	# What is told of the dark streets, before and after their lamps are lit.
	var lamps: Lamps = view.lamps
	var pawn: Dictionary = sim.camps[0]
	_check("nobody in the dark is on the map", not lamps.seen(pawn.pos))
	_check("who is near her is", lamps.seen(sim.hero.pos + Vector2(6, -6)))
	pawn.taken = true
	_check("a place that is ours is lit", lamps.seen(pawn.pos) and lamps.seen(pawn.pos + Vector2(0, 12)))
	_check("and the next one is not", not lamps.seen(sim.camps[1].pos))
	var before: PackedFloat32Array = lamps._shown.duplicate()
	for frame in 60 * 5:
		lamps.show_state(1.0, 1.0 / 60.0)
	var brighter: int = 0
	for index in before.size():
		_check("no light goes out", lamps._shown[index] >= before[index] - 0.001)
		brighter += 1 if lamps._shown[index] > before[index] + 0.05 else 0
	_check("its light runs out over the streets", brighter > 200, str(brighter))
	view.queue_free()
	_check("the other lands are not dark", Catalog.territories().filter(func(land: Dictionary) -> bool: return Lamps.dark(land)).size() == 1)
	sim.release()
	return verdict()
