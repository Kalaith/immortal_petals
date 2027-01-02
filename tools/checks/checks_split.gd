extends "res://addons/hatchery/testing/check_module.gd"
## Every land that can be split, by two companies and by three: each of them takes
## every camp of her road, comes back, and the day can be won. The player stands
## still until somebody is done (split_roads.gd). Up to 30 s each: run by name.
const Roads = preload("res://tools/split_roads.gd")
## Longest that anybody may stand in one place on the road, in seconds.
const STILL: float = 15.0
## Seconds for all the roads, the first of them begun only when another is done. Two
## companies at Ember Quarry take longest: with nobody on the west road its gate stays
## shut, and the other goes round by it.
const LONGEST: float = 270.0


func _split(land: String, count: int) -> void:
	var told: Dictionary = Roads.play(land, count, 21, 300.0, 50000, count == 3)
	_check("%d companies" % count, told.companies == count and told.heads.size() == count, str(told.heads))
	for road: Array in told.roads:
		for camp: String in road:
			_check("%s is taken once" % camp, told.taken.filter(func(one: Dictionary) -> bool: return one.camp == camp).size() == 1)
	_check("each of them took something", told.heads.all(func(who: String) -> bool: return told.taken.any(func(one: Dictionary) -> bool: return one.by == who)), str(told.taken))
	_check("they are done in good time, and together again", told.done > 0.0 and told.done < LONGEST and told.together > 0.0, str([told.done, told.together]))
	_check("nobody is stuck on the way", told.still < STILL, "%.1f s, %s" % [told.still, told.where])
	_check("nor in what is shut", not told.shut)
	if count == 3:
		_check("and the day is won", told.outcome == "won", "%s at %.0f s" % [told.outcome, told.clock])


func check_split_crimson_two():
	_split("crimson_gate", 2)
	return verdict()


func check_split_crimson_three():
	_split("crimson_gate", 3)
	return verdict()


func check_split_market_two():
	_split("lantern_market", 2)
	return verdict()


func check_split_market_three():
	_split("lantern_market", 3)
	return verdict()


func check_split_library_two():
	_split("drowned_library", 2)
	return verdict()


func check_split_library_three():
	_split("drowned_library", 3)
	return verdict()


func check_split_quarry_two():
	_split("ember_quarry", 2)
	return verdict()


func check_split_quarry_three():
	_split("ember_quarry", 3)
	return verdict()


func check_split_stair_two():
	_split("cloud_stair", 2)
	return verdict()


func check_split_stair_three():
	_split("cloud_stair", 3)
	return verdict()


func check_split_registry_two():
	_split("white_jade_registry", 2)
	return verdict()


func check_split_registry_three():
	_split("white_jade_registry", 3)
	return verdict()
