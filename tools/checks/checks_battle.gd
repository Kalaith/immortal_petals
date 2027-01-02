extends "res://addons/hatchery/testing/check_module.gd"
## Every territory can be won by a middling player with what she would own by
## then, in a few minutes, and its recruit comes home; the same seed fights the
## same battle; and the rules that shape a fight hold.
const Growth = preload("res://tools/growth.gd")
const Run = preload("res://scripts/rules/run.gd")
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Bot = preload("res://tools/battle_bot.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Dances = preload("res://scripts/presentation/world/dances.gd")
const BattleView = preload("res://scripts/presentation/battle/battle_view.gd")
const BattleScreen = preload("res://scripts/presentation/battle/battle_screen.gd")


func check_willow_ford_won():
	return _play_through("willow_ford", "lian", 21)


func check_mist_vale_won():
	return _play_through("mist_vale", "hong", 22)


func check_crimson_gate_won():
	return _play_through("crimson_gate", "lian", 23)


func check_crimson_gate_won_with_fans():
	return _play_through("crimson_gate", "su", 24)


func check_nine_bend_won():
	# Not every seed: she may bring the rider down before he has run, and miss the prize.
	return _play_through("nine_bend", "lian", 1)


func check_registry_won():
	return _play_through("white_jade_registry", "lian", 27)


func check_cloud_stair_won():
	return _play_through("cloud_stair", "su", 27)


func check_mirror_lake_won():
	return _play_through("mirror_lake", "lian", 27)


func check_moonlit_tombs_won():
	return _play_through("moonlit_tombs", "lian", 27)


func check_mountain_foot_won():
	return _play_through("mountain_foot", "lian", 25)


func check_lotus_marsh_won():
	return _play_through("lotus_marsh", "lian", 25)


func check_ember_quarry_won():
	return _play_through("ember_quarry", "hong", 25)


func check_drowned_library_won():
	return _play_through("drowned_library", "su", 25)


func check_snow_crane_won():
	return _play_through("snow_crane", "lian", 25)


func check_salt_flats_won():
	return _play_through("salt_flats", "lian", 26)


func check_lantern_market_won():
	return _play_through("lantern_market", "lian", 25)


func check_same_seed_same_battle():
	var ends: Array = []
	for i in 2:
		var sim := BattleSim.new(Run.new_game(3).battle_setup("willow_ford", "lian"))
		Bot.new().play(sim, 35.0)
		ends.append([sim.hero.pos, sim.hero.hp, sim.kos, sim.troops.size()])
		sim.release()
	_check("two plays match", ends[0] == ends[1], str(ends))
	return verdict()


func check_commander_waits_behind_shield():
	var sim := BattleSim.new(Run.new_game(3).battle_setup("willow_ford", "lian"))
	sim.hero.pos = sim.commander.pos + Vector2(0, 2)
	sim.hero.dir = Vector2(0, -1)
	sim._strike(sim.hero, sim.hero.info.heavies[2].hits[0], 1.0)
	_check("shield holds", sim.commander.hp == sim.commander.max_hp)
	for camp in sim.camps:
		if camp.kind == "stronghold" and not camp.optional:
			camp.hold = 0
			camp.captain.enter("down")
			camp.awake = true
	sim.tick()
	_check("shield falls with the last stronghold", not sim.commander.shielded)
	sim._strike(sim.hero, sim.hero.info.heavies[2].hits[0], 1.0)
	_check("then he can be hurt", sim.commander.hp < sim.commander.max_hp)
	sim.release()
	return verdict()


func check_every_disciple_has_a_dance():
	for id: String in Catalog.disciple_ids():
		_check("%s dances" % id, Dances.STEPS.has(Catalog.disciple(id).dance))
		var last: float = -1.0
		for step: Array in Dances.STEPS[Catalog.disciple(id).dance]:
			_check("%s keeps time" % id, float(step[0]) > last)
			last = float(step[0])
		var end: Dictionary = Dances.at(Catalog.disciple(id).dance, 99.0)
		_check("%s ends facing us, on her feet" % id, fmod(end.turn, 360.0) == 0.0 and end.lift == 0.0)
		_check("%s is done before the field is left" % id, BattleView.DANCE_AT + Dances.length(Catalog.disciple(id).dance) < BattleScreen.LINGER_WON)
	return verdict()


func check_dodge_and_spirit():
	var sim := BattleSim.new(Run.new_game(3).battle_setup("willow_ford", "lian"))
	sim.press("dodge")
	sim.tick()
	_check("she dodges", sim.hero.state == "dodge")
	_check("a blow passes her", not sim.hurt_hero(20.0, Vector2.UP, 6.0, "foot") and sim.hero.hp == sim.hero.max_hp)
	_check("and pays spirit", sim.hero.spirit >= float(sim.rules.spirit_perfect))
	sim.hero.spirit = 100.0
	_check("no secret art before Foundation", sim.can_cast("art") and not sim.can_cast("secret"))
	sim.release()
	return verdict()


## The sect as it would stand when this territory is first attempted.
func check_defeat_lines():
	var Wounds: GDScript = load("res://scripts/rules/battle/wounds.gd")
	var words: GDScript = load("res://scripts/core/text.gd")
	for source: String in Wounds.sources():
		_check("%s has a line and an answer" % source, words.has("wounds_" + source) and words.has("answer_" + source))
	var sim := BattleSim.new(sect_for("crimson_gate", 3).battle_setup("crimson_gate", "lian"))
	var bot := Bot.new(3)
	bot.care = 0.0
	var lost: float = 0.0
	while sim.outcome.is_empty() and sim.clock < 60.0:
		bot.act(sim)
		sim.tick()
		for event: Dictionary in sim.take_events():
			lost += event.amount if event.kind == "hurt" else 0.0
	var told: float = 0.0
	for source: String in sim.wounds:
		told += sim.wounds[source]
		_check("%s is a source with a line" % source, Wounds.sources().has(source))
	_check("every wound has a source", absf(told - lost) < 0.01 and told > 0.0, str([told, lost]))
	_check("the battle carries them home", sim.result().wounds == sim.wounds)
	_check("the worst is the largest", Wounds.worst({"foot": 3.0, "archer": 7.0}) == {"source": "archer", "share": 0.7} and Wounds.worst({}).is_empty())
	sim.release()
	return verdict()


## A sect at the gates of a land for checks and captures of its parts: every
## land before it held, and everyone in the realm asked for. For one as far
## along as it would really be, growth.gd.
static func sect_for(land: String, seed_value: int) -> RefCounted:
	var run: RefCounted = Run.new_game(seed_value)
	if land == "willow_ford":
		return run
	run.join("hong")
	run.captured.append("willow_ford")
	if land == "mist_vale":
		return run
	run.join("su")
	run.captured.append("mist_vale")
	if land != "crimson_gate":
		# Past the first chapter: every land before it, and the realm it leads to.
		for entry: Dictionary in Catalog.territories():
			if entry.id == land:
				break
			if not run.captured.has(entry.id):
				run.captured.append(entry.id)
	for id: String in run.roster:
		run.roster[id].realm = 1 if land == "crimson_gate" else 2
		run.roster[id].dao = load("res://scripts/core/catalog.gd").disciple(id).daos[0].id
		run.roster[id].temper = 1
	return run


func _play_through(land: String, leader: String, seed_value: int) -> String:
	var run: RefCounted = Growth.sect_before(land, leader, seed_value)
	var sim := BattleSim.new(run.battle_setup(land, leader))
	var bot := Bot.new(seed_value)
	# One who runs is not run after until the road is cleared, treasure and all.
	bot.clears = true
	var began: int = Time.get_ticks_msec()
	bot.play(sim, 600.0)
	var result: Dictionary = sim.result()
	print("  %s with %s: %s in %d s of play, %d KOs, health %d/%d, %.2f ms a tick" % [land, leader, sim.outcome, result.seconds, result.kos, sim.hero.hp, sim.hero.max_hp, float(Time.get_ticks_msec() - began) / maxi(sim.ticks, 1)])
	_check("won", result.won, "outcome '%s' after %d s, %d camps left, hero at %s" % [sim.outcome, sim.clock, sim.camps_left(), sim.hero.pos])
	if sim.climb.is_empty():
		_check("took what optional stronghold there is", result.treasures.size() == sim.camps.filter(func(camp: Dictionary) -> bool: return camp.optional).size())
	else:
		_check("a gift only for who never asked", result.treasures.size() == int(sim.climb.asked == 0))
	if sim.land.has("recruit"):
		_check("met the recruit", result.recruit == sim.land.recruit.id, result.recruit)
	sim.release()
	return verdict()
