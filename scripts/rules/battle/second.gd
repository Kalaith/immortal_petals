extends RefCounted
## The second half of a commander: below a share of health he changes, once,
## and fights another way from then on. `second` in officers.json holds {at,
## speed, guard, chain, pause, breath} and may hold `moves` of its own, and a
## `special`: a move made from his own place every so many seconds (`every`). One who
## `borrows` takes up an element and leaves it on the ground (patches.gd).
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")


## Starts the change if it is due. A broken guard or a throw is seen out first.
static func due(sim: RefCounted, one: Fighter) -> bool:
	if one.turned or not one.info.has("second") or (one.hp > one.max_hp * float(one.info.second.at) and not (sim.vows.has("second") and not one.shielded)) or one.state in ["stunned", "thrown"]:
		return false
	one.turned = true
	one.chain = 0
	one.chill = 0.0
	one.burn = 0.0
	one.velocity = Vector2.ZERO
	one.max_poise *= float(one.info.second.guard)
	one.poise = one.max_poise
	if one.info.second.get("borrows", false):
		one.element = Patches.borrowed(sim)
	one.enter("turning")
	_throw_back(sim, one)
	sim.emit("second", {"who": one})
	return true


## Everyone near is pushed away, unhurt, so that the change is seen and not
## fought through.
static func _throw_back(sim: RefCounted, one: Fighter) -> void:
	var rule: Dictionary = sim.rules.second
	for other: Fighter in sim.fighters:
		if other.team == one.team or not other.standing() or other.pos.distance_to(one.pos) > float(rule.radius):
			continue
		other.push = one.pos.direction_to(other.pos) * float(rule.push)
		if other.is_hero and not (other.state == "attack" and other.move_kind in sim.UNBROKEN):
			other.combo = 0
			other.enter("hurt")
	for other: Trooper in sim.troops:
		if other.team != one.team and other.state != Trooper.DEAD and other.pos.distance_to(one.pos) <= float(rule.radius):
			Crowd.wound(sim, other, 0.0, one.pos.direction_to(other.pos) * float(rule.push) * 0.6, 4.0, one)


## The move a commander picks: whichever suits the distance, and never the same
## one three times running. Other officers take any that reaches.
static func choose(sim: RefCounted, one: Fighter, far: float) -> Dictionary:
	var moves: Array = one.info.moves
	if one.turned:
		moves = one.info.second.get("moves", moves)
	var ready: Array = moves.filter(func(move: Dictionary) -> bool: return far <= float(move.reach))
	if ready.is_empty():
		return {}
	if not one.info.has("second"):
		return ready[sim.rng.randi() % ready.size()]
	if ready.size() > 1 and one.picked.size() == 2 and is_same(one.picked[0], one.picked[1]):
		ready = ready.filter(func(move: Dictionary) -> bool: return not is_same(move, one.picked[0]))
	var weights: Array = ready.map(func(move: Dictionary) -> float: return 1.0 / (1.0 + (float(move.reach) - far) * 0.35))
	var left: float = sim.rng.randf() * weights.reduce(func(sum: float, weight: float) -> float: return sum + weight, 0.0)
	var found: Dictionary = ready[ready.size() - 1]
	for index in ready.size():
		left -= weights[index]
		if left <= 0.0:
			found = ready[index]
			break
	one.picked.append(found)
	if one.picked.size() > 2:
		one.picked.remove_at(0)
	return found if not one.turned else _quicker(found, float(one.info.second.speed))


## The same move, gathered in less time.
static func _quicker(move: Dictionary, speed: float) -> Dictionary:
	var made: Dictionary = move.duplicate()
	made.windup = float(move.windup) / speed
	return made


## When the special move is due he goes back to his own place to make it. True
## while he is about it.
static func special(sim: RefCounted, one: Fighter) -> bool:
	if not one.turned or one.named or not one.info.second.has("special"):
		return false
	one.special_in -= sim.STEP
	if one.special_in > 0.0 or one.rest > 0.0:
		return false
	var apart: Vector2 = one.home - one.pos
	if apart.length() > 1.0:
		one.velocity = apart.normalized() * one.speed * 1.7
		one.dir = apart.normalized()
		return true
	var plan: Dictionary = one.info.second.special
	one.special_in = float(plan.every)
	one.velocity = Vector2.ZERO
	one.move = plan
	one.spot = sim.hero.pos
	one.enter("windup")
	sim.emit("windup", {"who": one, "move": plan})
	return true


## After each move of the second half: on at once to the next of the chain, then
## a long breath, which is when to strike.
static func settle(one: Fighter) -> void:
	if not one.turned or one.state != "free":
		return
	var plan: Dictionary = one.info.second
	one.chain += 1
	if one.chain >= int(plan.chain):
		one.chain = 0
		one.rest = float(plan.breath)
	else:
		one.rest = float(plan.pause)
