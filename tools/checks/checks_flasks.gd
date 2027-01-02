extends "res://addons/hatchery/testing/check_module.gd"
## Flasks: brewed, packed, spent as they set out, and what each does.
const Run = preload("res://scripts/rules/run.gd")
const Flasks = preload("res://scripts/rules/flasks.gd")
const Spar = preload("res://scripts/rules/battle/spar.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SaveGame = preload("res://scripts/core/save_game.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Growth = preload("res://tools/growth.gd")


func _sim(flask: String, vows: Array = [], leader: String = "lian") -> RefCounted:
	var run: RefCounted = Growth.sect_before("crimson_gate", leader, 4)
	run.captured.append("crimson_gate")
	var setup: Dictionary = run.battle_setup("crimson_gate", leader, vows)
	setup["flask"] = flask
	return BattleSim.new(setup)


func check_flask_mending():
	var run: RefCounted = Run.new_game(4)
	run.herbs = 9
	_check("no brewing in a ruin", not Flasks.brew(run, "mending") and run.herbs == 9)
	run.buildings.alchemy = 1
	_check("none to pack", Flasks.carried(run, "willow_ford", []).is_empty())
	Flasks.pack(run, "mending")
	_check("nor can it be", run.flask.is_empty())
	_check("two are brewed for their price", Flasks.brew(run, "mending") and Flasks.brew(run, "mending") and run.herbs == 1 and Flasks.have(run, "mending") == 2)
	_check("not a third without herbs", not Flasks.brew(run, "mending") and run.herbs == 1)
	_check("nothing goes along unless it is packed", Flasks.take(run, "willow_ford", "lian", []).is_empty() and Flasks.have(run, "mending") == 2)
	Flasks.pack(run, "mending")
	_check("a land she can't enter takes none", Flasks.take(run, "crimson_gate", "lian", []).is_empty() and Flasks.have(run, "mending") == 2)
	_check("one goes along", Flasks.take(run, "willow_ford", "lian", []) == "mending" and Flasks.have(run, "mending") == 1)
	var loaded: RefCounted = Run.from_snapshot(run.snapshot())
	_check("and is gone after loading too", Flasks.have(loaded, "mending") == 1 and loaded.flask == "mending")
	Flasks.take(run, "willow_ford", "lian", [])
	_check("with the last, nothing is packed", run.flask.is_empty() and run.flasks.is_empty() and Flasks.take(run, "willow_ford", "lian", []).is_empty())
	# In the battle.
	var sim: RefCounted = _sim("mending")
	var hero: RefCounted = sim.hero
	var mended: int = 0
	for blow in 3:
		hero.hp = hero.max_hp * 0.2
		sim.tick()
		for event: Dictionary in sim.take_events():
			mended += int(event.kind == "mended")
		if blow == 0:
			_check("badly hurt, she is mended", hero.hp > hero.max_hp * 0.55, str(hero.hp / hero.max_hp))
	_check("once", mended == 1 and hero.hp < hero.max_hp * 0.3, str(mended))
	sim.release()
	sim = _sim("mending")
	sim.hero.hp = sim.hero.max_hp * 0.5
	sim.tick()
	_check("not before she needs it", not sim.flask.used)
	sim.release()
	return verdict()


func check_flasks():
	var none: RefCounted = _sim("")
	var spirit: RefCounted = _sim("spirit")
	var element: RefCounted = _sim("element")
	_check("the spirit flask gives spirit and nothing else", spirit.hero.spirit == none.hero.spirit + 60.0 and spirit.hero.stats == none.hero.stats and spirit.hero.max_hp == none.hero.max_hp)
	_check("the cinnabar flask lengthens her element and nothing else", is_equal_approx(element.hero.stats.element_time, none.hero.stats.element_time * 1.6) and element.hero.spirit == none.hero.spirit and element.hero.power == none.hero.power)
	for sim: RefCounted in [spirit, element]:
		for index in range(1, sim.fighters.size()):
			if sim.fighters[index].team == 0:
				_check("her sisters are as they were", sim.fighters[index].stats == none.fighters[index].stats and sim.fighters[index].spirit == none.fighters[index].spirit)
	_check("without one, there is nothing to tell", none.flask.is_empty())
	for sim: RefCounted in [none, spirit, element]:
		sim.release()
	var run: RefCounted = Run.new_game(4)
	run.flasks = {"mending": 1, "spirit": 1, "element": 1}
	Flasks.pack(run, "mending")
	Flasks.pack(run, "spirit")
	_check("one at a time", run.flask == "spirit")
	_check("unhealed stops only what mends", Flasks.block(run, "willow_ford", ["unhealed"], "mending") == "unhealed" and Flasks.block(run, "willow_ford", ["unhealed"], "spirit").is_empty())
	_check("nothing mends on a climb", Flasks.block(run, "snow_crane", [], "mending") == "ladder" and Flasks.block(run, "snow_crane", [], "element").is_empty())
	for id: String in Flasks.ids():
		_check("none on Heaven's Step", Flasks.block(run, Catalog.trial().id, [], id) == "trial")
	run.join("hong")
	_check("none in a bout", not Spar.setup(run, "lian", "hong", 1).has("flask") and Flasks.have(run, "spirit") == 1)
	_check("a victory gives none back", Flasks.take(run, "willow_ford", "lian", []) == "spirit" and not run.flasks.has("spirit"))
	# The first two lands still pay for Su's bed and the first pill, with a flask for each.
	var herbs: int = Balance.integer("start.herbs") - Balance.integer("heal_herbs")
	for land: String in ["willow_ford", "mist_vale"]:
		herbs += int(Catalog.territory(land).rewards.herbs) - int(Flasks.cost("mending").herbs)
	_check("herbs are left for the first breakthrough", herbs >= Balance.integer("pill_herbs"), str(herbs))
	# A save from before.
	var old: Dictionary = run.snapshot()
	old.erase("flasks")
	old.erase("flask")
	old[SaveGame.KEY] = 10
	var now: Dictionary = SaveGame._migrate(old)
	_check("an older save has none", SaveGame.valid(now) and now.flasks.is_empty() and now.flask == "")
	now.flask = "mending"
	_check("a flask that isn't there is refused", not SaveGame.valid(now))
	now.flask = ""
	now.flasks = {"wine": 1}
	_check("and one nobody brews", not SaveGame.valid(now))
	return verdict()
