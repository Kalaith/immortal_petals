extends "res://addons/hatchery/testing/check_module.gd"
## The campaign between battles: what winning brings, who joins and how, and
## that the spoils of each territory are enough for the breakthrough the last
## one asks for.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func check_campaign_can_be_finished():
	var run: RefCounted = Run.new_game(1)
	_check("the vale is shut at first", run.territory_block("mist_vale") == "land")
	var gains: Dictionary = run.finish_battle(_won("willow_ford", "lian", "hong", 90, 3))
	_check("Hong joins at once", gains.recruit == "hong" and run.roster.has("hong"))
	_check("the ford is enough for the alchemy pavilion", run.build("alchemy"))
	_check("and a pill", run.brew_pill())
	_check("and the leader can break through", run.breakthrough_block("lian").is_empty(), run.breakthrough_block("lian") + " qi %d" % run.roster.lian.qi)
	_check("only with a dao chosen", not run.breakthrough("lian") and run.breakthrough("lian", "still_lake"))
	gains = run.finish_battle(_won("mist_vale", "lian", "su", 130, 3))
	_check("Su comes home as a guest", gains.guest == "su" and not run.roster.has("su"))
	_check("she waits for a lodge", run.heal_block("su") == "lodge")
	_check("which can be built", run.build("lodge"))
	_check("then she heals and joins", run.heal("su") and run.roster.has("su"))
	_check("the gate opens to a founded leader only", run.territory_block("crimson_gate", "lian").is_empty() and run.territory_block("crimson_gate", "su") == "realm")
	run.finish_battle(_won("crimson_gate", "lian", "", 170, 3))
	_check("and the campaign ends", run.finished())
	return verdict()


func check_breakthrough_changes_her():
	var run: RefCounted = Run.new_game(1)
	var before: Dictionary = run.stats("lian")
	run.captured.append("willow_ford")
	run.roster.lian.qi = 100
	run.pills = 1
	_check("breaks through", run.breakthrough("lian", "falling_snow"))
	var after: Dictionary = run.stats("lian")
	_check("stronger", after.hp > before.hp and after.power > before.power)
	_check("her own dao", after.attack_speed > 1.0 and after.dodge_burst > 0.0)
	_check("paid for", run.pills == 0 and run.roster.lian.qi == 0)
	return verdict()


func check_defeat_costs_little():
	var run: RefCounted = Run.new_game(1)
	var result: Dictionary = _won("willow_ford", "lian", "hong", 40, 1)
	result.won = false
	var gains: Dictionary = run.finish_battle(result)
	_check("no land, loot or recruit", run.captured.is_empty() and gains.stones == 0 and not run.roster.has("hong"))
	_check("some cultivation", gains.qi > 0)
	return verdict()


func check_replay_pays_half():
	var run: RefCounted = Run.new_game(1)
	var first: Dictionary = run.finish_battle(_won("willow_ford", "lian", "hong", 50, 3))
	var again: Dictionary = run.finish_battle(_won("willow_ford", "lian", "", 50, 2))
	_check("half the stones", again.stones * 2 == first.stones and not again.first)
	_check("held once", run.captured.size() == 1)
	return verdict()


func _won(land: String, leader: String, recruit: String, kos: int, officers: int) -> Dictionary:
	return {"territory": land, "leader": leader, "won": true, "kos": kos, "officers": officers, "treasures": [], "recruit": recruit}
