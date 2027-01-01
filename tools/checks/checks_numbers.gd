extends "res://addons/hatchery/testing/check_module.gd"
## Damage numbers stay readable over a crowd, and the setting turns them off
## in the middle of a fight.
const DamageNumbers = preload("res://scripts/presentation/battle/damage_numbers.gd")


func check_numbers_leave_the_fight_in_view():
	var numbers := DamageNumbers.new(ThemeDB.fallback_font, func(at: Vector2) -> Vector2: return at)
	numbers.strike_soldier(Vector2(100, 100), 12.4)
	numbers.strike_soldier(Vector2(110, 104), 9.0)
	_check("neighbours share one number", numbers.crowd.items.size() == 1 and numbers.crowd.items[0].text == "12")
	for index in 60:
		numbers.strike_soldier(Vector2(200 + index * 100, 100), 9.0)
	_check("a sweep stops at the limit", numbers.crowd.items.size() == DamageNumbers.CROWD_LIMIT, str(numbers.crowd.items.size()))
	for blow in 3:
		numbers.strike_officer(Vector2.ZERO, 40.0, false, Vector2.RIGHT)
	var spots: Array = numbers.officers.items.map(func(item: Dictionary) -> Vector2: return item.at)
	_check("a chain on an officer fans out", spots.size() == 3 and spots[0] != spots[1] and spots[1] != spots[2] and spots[0] != spots[2], str(spots))
	numbers.step(1.0)
	_check("they are gone within a second", numbers.crowd.is_empty() and numbers.officers.is_empty())
	return verdict()


func check_the_setting_works_mid_fight():
	var main: Control = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.new_game()
	main.start_battle("willow_ford", "lian")
	var battle: Control = main.screens.current
	var blow: Dictionary = {"kind": "hit", "pos": battle.sim.hero.pos, "amount": 20.0, "who": null, "by": battle.sim.hero, "element": "none", "big": false}
	battle._react(blow)
	_check("on to begin with, over soldiers too", battle.hud.numbers.crowd.items.size() == 1)
	main.settings.store.set_value("damage_numbers", false)
	main.settings.apply("damage_numbers")
	_check("turning it off clears them", battle.hud.numbers.crowd.is_empty())
	battle._react(blow)
	_check("and no more appear", battle.hud.numbers.crowd.is_empty())
	main.queue_free()
	return verdict()
