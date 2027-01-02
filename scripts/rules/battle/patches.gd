extends RefCounted
## Burning or frozen ground left where a commander's blows land once he has
## borrowed an element. Plain data in the simulation's `patches`: {pos, radius,
## element, left, age}. Another element of ours on it sets off a reaction there
## and clears it. Ink, from a hit with `ink`, holds her feet and lets her gather
## no spirit; any element of ours washes it off and pays for it. Fire from a jar or a brazier (`both`) burns either side.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")
const Reactions = preload("res://scripts/rules/battle/reactions.gd")


## The element of fire and frost that has been used against them least.
static func borrowed(sim: RefCounted) -> String:
	return "fire" if int(sim.used.get("fire", 0)) <= int(sim.used.get("frost", 0)) else "frost"


## A blow of one who has borrowed: one patch for each move, where it falls.
static func leave(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	if hit.get("ink", false):
		_blot(sim, one, hit)
		return
	if not one.turned or not one.info.second.get("borrows", false) or one.next_hit != 1 or hit.shape in ["bolt", "wave"]:
		return
	var rule: Dictionary = sim.rules.patches
	var far: float = minf(one.pos.distance_to(sim.hero.pos), float(hit.get("range", hit.get("radius", 3.0))))
	if sim.patches.size() >= int(rule.most):
		sim.patches.remove_at(0)
	var patch: Dictionary = {"pos": sim.keep_clear(one.pos + one.dir * far, 0.5), "radius": float(rule.radius), "element": one.element, "left": float(rule.seconds), "age": 0.0}
	sim.patches.append(patch)
	sim.emit("patch", {"pos": patch.pos, "element": one.element})


## Ink wherever the brush came down: along a line, or in the middle of a round.
static func _blot(sim: RefCounted, one: Fighter, hit: Dictionary) -> void:
	var rule: Dictionary = sim.rules.patches
	if hit.shape == "stroke":
		for share in Strokes.BLOTS:
			_drop(sim, Strokes.from(one, hit).lerp(Strokes.to(one, hit), share), Strokes.BLOT)
		return
	var spots: Array = [float(hit.get("ahead", 0.0))]
	if hit.shape == "line":
		spots = [float(hit.range) * 0.35, float(hit.range) * 0.85]
	for far: float in spots:
		_drop(sim, one.pos + one.dir * far, float(rule.radius))


static func _drop(sim: RefCounted, at: Vector2, radius: float) -> void:
	var rule: Dictionary = sim.rules.patches
	if sim.patches.size() >= int(rule.most):
		sim.patches.remove_at(0)
	at = sim.keep_clear(at, 0.5)
	sim.patches.append({"pos": at, "radius": radius, "element": "ink", "left": float(rule.seconds), "age": 0.0})
	sim.emit("patch", {"pos": at, "element": "ink"})


## An elemental blow of ours over the ground it covers.
static func sweep(sim: RefCounted, one: Fighter, hit: Dictionary, reach: float) -> void:
	if sim.patches.is_empty() or one.team != Fighter.OURS or not hit.get("element", false) or hit.shape == "bolt":
		return
	_answer(sim, one, func(patch: Dictionary) -> bool: return sim.covers(hit, one.pos, one.dir, patch.pos, float(patch.radius) * 0.7, reach))


## The same for something thrown, as it flies over.
static func touch(sim: RefCounted, one: Fighter, hit: Dictionary, at: Vector2) -> void:
	if sim.patches.is_empty() or one.team != Fighter.OURS or not hit.get("element", false):
		return
	_answer(sim, one, func(patch: Dictionary) -> bool: return at.distance_to(patch.pos) < float(patch.radius) * 0.7)


static func _answer(sim: RefCounted, one: Fighter, covered: Callable) -> void:
	sim.patches = sim.patches.filter(func(patch: Dictionary) -> bool:
		if patch.element == one.element or not covered.call(patch):
			return true
		if patch.element == "ink":
			sim.emit("washed", {"pos": patch.pos, "element": one.element})
			sim.add_spirit(float(sim.rules.patches.wash))
			return false
		Reactions.set_off(sim, str(patch.element), one, patch.pos)
		return false)


static func under(sim: RefCounted, at: Vector2) -> Dictionary:
	for patch: Dictionary in sim.patches:
		if float(patch.age) >= float(sim.rules.patches.wait) and at.distance_to(patch.pos) < float(patch.radius):
			return patch
	return {}


## How fast she can walk where she stands.
static func pace(sim: RefCounted) -> float:
	if sim.patches.is_empty():
		return 1.0
	return float(sim.rules.patches.slow) if under(sim, sim.hero.pos).get("element") in ["frost", "ink"] else 1.0


static func tick(sim: RefCounted) -> void:
	if sim.patches.is_empty():
		return
	for patch: Dictionary in sim.patches:
		patch.age += sim.STEP
		patch.left -= sim.STEP
	sim.patches = sim.patches.filter(func(patch: Dictionary) -> bool: return patch.left > 0.0)
	if sim.ticks % 30 == 0 and sim.duel.is_empty():
		for patch: Dictionary in sim.patches:
			if patch.has("both"):
				for other: RefCounted in sim.soldiers_near(patch.pos, float(patch.radius)):
					if other.pos.distance_to(patch.pos) < float(patch.radius):
						other.burn = 1.0
						other.burn_rate = float(sim.rules.patches.soldier) * sim.level
	# Twice a second it burns; passing over it in a dodge is neither hurt nor won.
	if sim.ticks % 30 == 0 and sim.hero.state != "dodge" and under(sim, sim.hero.pos).get("element") == "fire":
		sim.hurt_hero(sim.hero.max_hp * float(sim.rules.patches.burn) * 0.5, Vector2.ZERO, 0.0, "ground")
