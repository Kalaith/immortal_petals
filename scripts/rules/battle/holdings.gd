extends RefCounted
## What each stronghold does for the enemy, everywhere on the field, until it
## falls (`holds` in territories.json):
##   march    some of its own garrison set out to meet her from the start
##   sight    archers shoot from further off
##   alarm    soldiers see her coming from further off
##   guard    officers' guards are harder to break
##   drive    soldiers strike again sooner
##   bell     villagers who fall get up again (bells.gd)
##   relief   a company up the road comes back for it once (relief.gd)
##   captives those held there join the sect when it falls
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Relief = preload("res://scripts/rules/battle/relief.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

const EFFECTS: Array[String] = ["march", "sight", "alarm", "guard", "drive", "captives", "bell", "relief"]


## Whether the enemy still has the use of `effect`.
static func has(sim: RefCounted, effect: String) -> bool:
	return sim.held.has(effect)


## By how much an effect changes what it touches: 1 once it is lifted.
static func factor(sim: RefCounted, effect: String) -> float:
	return float(sim.rules.holds[effect]) if sim.held.has(effect) else 1.0


## The text key for what a stronghold holds, or "" when there is nothing to say.
static func words(land: String, hold: Dictionary, returns: String) -> String:
	if not returns.is_empty() and hold.get("optional", false):
		return "returns_" + (returns if returns in ["cache", "prisoners"] else "rival")
	return "" if str(hold.get("holds", "")).is_empty() else "holds_%s_%s" % [land, hold.id]


static func count(sim: RefCounted) -> void:
	sim.held = {}
	for camp: Dictionary in sim.camps:
		if not camp.taken and not str(camp.holds).is_empty():
			sim.held[camp.holds] = true


## Before the battle: those who are to march are told off from the garrison.
static func set_out(sim: RefCounted) -> void:
	count(sim)
	Relief.stand(sim)
	for index in sim.camps.size():
		if sim.camps[index].holds != "march":
			continue
		var left: int = int(sim.rules.holds.march)
		for one: Trooper in sim.troops:
			if left > 0 and one.camp == index and one.kind == Trooper.FOOT:
				one.marching = true
				left -= 1


## Returns how many captives a camp that has just fallen sets free.
static func lift(sim: RefCounted, camp: Dictionary) -> int:
	count(sim)
	if str(camp.holds).is_empty():
		return 0
	sim.emit("lifted", {"what": camp.holds})
	return int(sim.rules.holds.captives) if camp.holds == "captives" else 0
