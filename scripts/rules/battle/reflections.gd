extends RefCounted
## Mirror Lake (a land with `mirror`): a climb (ladder.gd) whose courts are held
## by reflections. In the last one she meets herself; in those before it each
## sister the sect has, in the order they joined, one to a court. Courts that
## would be left over are not there. They fight as in the yard (spar.gd), with
## the numbers of balance.json `mirror`.
##
## Made once, as she sets out, from everyone's stats as they were then.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Spar = preload("res://scripts/rules/battle/spar.gd")


## `land` as `leader` will find it. `stats` holds run.gd `stats` by disciple, for
## everyone of the sect.
static func lay(land: Dictionary, leader: String, stats: Dictionary) -> Dictionary:
	var made: Dictionary = land.duplicate(true)
	var sisters: Array = stats.keys().filter(func(id: String) -> bool: return id != leader)
	made.strongholds = made.strongholds.slice(0, sisters.size())
	for index in made.strongholds.size():
		made.strongholds[index].merge(_held_by(sisters[index], stats, leader, "sister"))
	made.commander.merge(_held_by(leader, stats, leader, "own"))
	made.commander["officer"] = leader
	return made


static func _held_by(id: String, stats: Dictionary, leader: String, kind: String) -> Dictionary:
	var rule: Dictionary = Balance.dict("mirror." + kind)
	var info: Dictionary = Spar.opponent(id, stats[id], stats[leader], rule)
	info.name = Balance.dict("mirror").name % Catalog.disciple(id).short
	info["water"] = true
	if rule.has("second"):
		info["second"] = rule.second
	return {"captain": id, "info": info, "stats": stats[id]}
