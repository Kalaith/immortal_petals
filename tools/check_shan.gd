extends SceneTree
## Focused recruitment, persistence and grip checks. No campaign tour or disk save.
const Catalog = preload("res://scripts/core/catalog.gd")
const Growth = preload("res://tools/growth.gd")
const Battle = preload("res://scripts/rules/battle/battle_sim.gd")
const Run = preload("res://scripts/rules/run.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Bonds = preload("res://scripts/rules/bonds.gd")

func _init() -> void:
	call_deferred("_check")

func _check() -> void:
	var errors := Catalog.problems()
	assert(errors.is_empty(),str(errors))
	var run := Growth.sect_before("nine_bend","lian",3)
	assert(not run.knows("shan"))
	var sim := Battle.new(run.battle_setup("nine_bend","lian"))
	var foe: RefCounted = sim.fighters.filter(func(f: RefCounted) -> bool: return f.id=="shan_hired").front()
	assert(sim.camps[foe.camp].id=="corral")
	assert(sim.recruit.is_empty())
	foe.hp = 1
	sim.hurt_fighter(foe,sim.hero,sim.hero.info.lights[0].hits[0],foe.pos)
	assert(sim.recruit=="shan" and sim.result().recruit.is_empty())
	sim._finish("won")
	var gains: Dictionary = run.finish_battle(sim.result())
	assert(gains.recruit=="shan")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))
	assert(Run.problems(saved).is_empty(),str(Run.problems(saved)))
	run = Run.from_snapshot(saved)
	var replay := Battle.new(run.battle_setup("nine_bend","shan"))
	assert(replay.hero.element=="earth" and replay.hero.info.weapon=="axe")
	assert(replay.fighters.all(func(f: RefCounted) -> bool: return f.id!="shan_hired"))
	for other: String in ["hong","su","yulan","lian"]:
		var pair := Bonds.key(other,"shan")
		assert(Bonds.written(pair)>0 and not Catalog.pair(pair).is_empty())
	var info := Catalog.disciple("shan")
	var model := Figure.new(info.look,info.weapon)
	root.add_child(model)
	var worst := 0.0
	var moves: Array = info.lights+info.heavies+[info.dash,info.finish,info.art,info.secret]+foe.info.moves
	for move: Dictionary in moves:
		for frame in ceili(move.t*60):
			model.strike(move.pose,frame/60.0,move.hits[0].at,move.t)
			model.advance(1.0/60)
			for side: String in ["r","l"]:
				var palm: Vector3 = model.bones["hand_"+side].to_global(Vector3(0,-.05,0))
				var grip: Vector3 = model.weapons[0].to_global(Vector3(0,-.05,0 if side=="r" else .292))
				worst = maxf(worst,palm.distance_to(grip))
	model.free()
	print("Tie Shan recruitment, reload, replay, pair availability and ",moves.size()," moves. Worst grip error in metres: ",worst)
	quit(0 if worst<.001 else 1)
