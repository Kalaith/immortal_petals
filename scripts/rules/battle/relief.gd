extends RefCounted
## A company that comes back for its stronghold (`holds: "relief"`, and `relief`:
## {pos, troops, archers}). It stands up the road in sight from the start. Once
## the garrison is beaten a horn blows and it sets out, once; the stronghold is
## hers when that company is broken as well. Nobody loses anything by being
## elsewhere: then they sit down in it, and it has to be taken from them there.
##
## A camp's `relief` is {} or {pos, troops, archers, state}, its state "" before
## the horn, "coming", and "in" once they have it back. Whoever of them fell
## before the horn counts as one of the garrison.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")


static func read(hold: Dictionary) -> Dictionary:
	if not hold.has("relief"):
		return {}
	return {"pos": Balance.vec(hold.relief.pos), "troops": int(hold.relief.troops), "archers": int(hold.relief.get("archers", 0)), "state": ""}


static func stand(sim: RefCounted) -> void:
	for index in sim.camps.size():
		var plan: Dictionary = sim.camps[index].relief
		if plan.is_empty():
			continue
		for step in int(plan.troops):
			# In ranks across the road, ready to march.
			var out: float = 1.5 * sqrt(step + 0.5)
			var one: Trooper = Crowd._enlist(sim, Fighter.THEIRS, plan.pos + Vector2.from_angle(step * 2.39996) * out, step < int(plan.archers))
			one.camp = index
			one.relief = true
			one.hp = one.hp * sim.level + float(sim.rules.troop[Trooper.NAMES[one.kind]].grit)


static func standing(sim: RefCounted, index: int) -> Array:
	return sim.troops.filter(func(one: Trooper) -> bool: return one.camp == index and one.relief and one.state != Trooper.DEAD)


## Asked when a garrison is beaten: true when that was the horn, and the
## stronghold is not hers yet.
static func sets_out(sim: RefCounted, index: int) -> bool:
	var camp: Dictionary = sim.camps[index]
	if camp.relief.is_empty() or camp.relief.state != "":
		return false
	var coming: Array = standing(sim, index)
	if coming.size() < int(sim.rules.relief.least):
		return false
	Crowd.rout(sim, index, true)
	camp.relief.state = "coming"
	camp.hold = ceili(coming.size() * float(sim.rules.break_share))
	camp.full = camp.hold
	for step in coming.size():
		var one: Trooper = coming[step]
		one.home = sim.keep_clear(camp.pos + Vector2.from_angle(step * 2.39996) * float(camp.radius) * 0.8 * sqrt((step + 2.0) / (coming.size() + 2.0)), 0.4)
	sim.emit("relief", {"camp": index})
	return true


## Whether they have come into it with her gone.
static func tick(sim: RefCounted, index: int) -> void:
	var camp: Dictionary = sim.camps[index]
	if camp.relief.is_empty() or camp.relief.state != "coming" or sim.hero.pos.distance_to(camp.pos) < float(camp.radius) + float(sim.rules.relief.near):
		return
	var inside: int = standing(sim, index).filter(func(one: Trooper) -> bool: return one.pos.distance_to(camp.pos) < float(camp.radius)).size()
	if inside * 2 >= int(camp.hold):
		camp.relief.state = "in"
		sim.emit("relief_in", {"camp": index})


static func problems(land: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var ground: Ground = Ground.of(land)
	for hold: Dictionary in land.strongholds:
		if (hold.get("holds", "") == "relief") != hold.has("relief"):
			found.append("%s waits for a company that is not there, or has one it does not wait for" % hold.name)
		elif hold.has("relief") and ground != null and not ground.clear(Balance.vec(hold.relief.pos), Balance.vec(hold.pos), 2.0):
			found.append("the company that comes for %s has no straight road to it" % hold.name)
	return found
