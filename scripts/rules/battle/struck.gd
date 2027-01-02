extends RefCounted
## A sister struck from the register (`strikes` in a commander's `second`: {at,
## seconds, near, off, alone}). Once, below a share of his health, he writes one
## of hers out: she kneels in ink at a marked spot `off` metres away and does
## nothing until the leader comes within `near` of her, or the ink dries after
## `seconds`. Nobody is hurt or lost by it, and he can be beaten meanwhile. From
## then on he leaves the brush and fights with what he has in his hands.
##
## With nobody to take, he makes the move `alone` instead. All of it lives on the
## commander (`named`, `struck`, `struck_left`), and so ends with the battle.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

const WAYS: int = 16


## Starts it if it is due. True when he has.
static func due(sim: RefCounted, one: Fighter) -> bool:
	if one.named or not one.turned or not one.info.second.has("strikes"):
		return false
	var plan: Dictionary = one.info.second.strikes
	if one.hp > one.max_hp * float(plan.at):
		return false
	one.named = true
	one.velocity = Vector2.ZERO
	var her: Fighter = _whom(sim, one)
	if her == null:
		one.move = plan.alone
		one.spot = sim.hero.pos
		one.enter("windup")
		sim.emit("windup", {"who": one, "move": one.move})
		return true
	her.enter("struck")
	her.velocity = Vector2.ZERO
	her.push = Vector2.ZERO
	her.call_left = 0.0
	her.quarry = null
	her.pos = _place(sim, one, float(plan.off))
	her.prev = her.pos
	one.struck = her
	one.struck_left = float(plan.seconds)
	# The same wide gesture as his change: it can be seen, and struck into.
	one.enter("turning")
	sim.emit("struck", {"who": her, "by": one})
	return true


static func tick(sim: RefCounted) -> void:
	var one: Fighter = sim.commander
	if one == null or one.struck == null:
		return
	one.struck_left -= sim.STEP
	var reached: bool = sim.hero.standing() and sim.hero.pos.distance_to(one.struck.pos) <= float(one.info.second.strikes.near)
	if reached or one.struck_left <= 0.0 or not sim.hero.standing():
		release(sim, reached)


## He has fallen: what he wrote goes with him.
static func over(sim: RefCounted) -> void:
	sim.patches.clear()
	release(sim, false)


## She is herself again, where she knelt. One who was fetched can be called at once.
static func release(sim: RefCounted, reached: bool) -> void:
	var one: Fighter = sim.commander
	if one == null or one.struck == null:
		return
	var her: Fighter = one.struck
	one.struck = null
	one.struck_left = 0.0
	her.enter("free")
	her.rest = 0.0
	if reached:
		her.call_rest = 0.0
	sim.emit("restored", {"who": her, "by": one, "reached": reached})


## Whoever stands nearest to him.
static func _whom(sim: RefCounted, one: Fighter) -> Fighter:
	var found: Fighter = null
	for her in Calls.sisters(sim):
		if found == null or her.pos.distance_to(one.pos) < found.pos.distance_to(one.pos):
			found = her
	return found


## As far from him as the ground allows, with a straight way there for the leader.
static func _place(sim: RefCounted, one: Fighter, off: float) -> Vector2:
	var found: Vector2 = one.home
	var best: float = -1.0
	for step in WAYS:
		var at: Vector2 = sim.keep_clear(sim.hero.pos + Vector2.from_angle(TAU * step / WAYS) * off, 0.8)
		if at.distance_to(sim.hero.pos) < off * 0.7 or not Ways.passable(sim, sim.hero.pos, at):
			continue
		if at.distance_to(one.pos) > best:
			best = at.distance_to(one.pos)
			found = at
	return found
