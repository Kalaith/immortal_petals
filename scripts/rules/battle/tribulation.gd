extends RefCounted
## Heaven's answer, on a small round summit with no camps and no soldiers.
## `order` in the trial's entry (territories.json) is played one step after
## another: "storm", "heart", or the id of an officer whose shade rises.
##
## The simulation's `trial` is empty in a battle; here it is {plan, step, kind,
## left, heart, shade, hearts, next, bolts, sent}. Lightning still to fall is in `strikes`:
## {id, pos, radius, left, full}, marked on the ground from `full` seconds before.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Layout = preload("res://scripts/rules/battle/layout.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

const HEART: String = "heart"
const STORM: String = "storm"
## What remains to a sister who has given her one answer.
const SPENT: float = 9999.0


static func set_out(sim: RefCounted) -> void:
	var plan: Dictionary = sim.land.trial
	var heart := Layout.officer({
		"id": HEART, "name": plan.heart.name, "element": "none", "weapon": "", "scale": 1.5, "poise": 100000.0,
		"power": 0.0, "speed": 0.0, "hp": plan.heart.hp, "moves": [], "heart": true,
	}, Vector2.ZERO)
	heart.is_commander = true
	heart.awake = true
	sim.commander = heart
	sim.trial = {"plan": plan, "step": -1, "kind": "", "left": float(plan.pause), "heart": heart, "shade": null, "hearts": plan.order.count(HEART), "next": 0.0, "bolts": 0, "sent": 0}


static func tick(sim: RefCounted) -> void:
	if sim.trial.is_empty():
		return
	_fall(sim)
	var trial: Dictionary = sim.trial
	trial.left -= sim.STEP
	match str(trial.kind):
		"":
			if trial.left <= 0.0:
				_begin(sim)
		STORM:
			_gather(sim, 1.0)
			if trial.left <= 0.0:
				_rest(sim)
		HEART:
			var heart: Fighter = trial.heart
			heart.push = Vector2.ZERO
			var last: bool = trial.hearts == 0
			if last:
				# It can rise no more, and storms on where it lies.
				_gather(sim, float(trial.plan.heart.calm))
			if not last and (trial.left <= 0.0 or heart.hp <= _floor(sim) + 0.5):
				sim.fighters.erase(heart)
				if sim.locked == heart:
					sim.locked = null
				sim.emit("heart_up", {"pos": heart.pos})
				_rest(sim)
		_:
			if not trial.shade.standing() and trial.left <= 0.0:
				sim.fighters.erase(trial.shade)
				trial.shade = null
				sim.heal(float(trial.plan.heal))
				_rest(sim)
			elif trial.shade != null and trial.shade.standing():
				# The fading has a moment to be seen once it has fallen.
				trial.left = 1.2


static func _rest(sim: RefCounted) -> void:
	sim.trial.kind = ""
	sim.trial.left = float(sim.trial.plan.pause)


static func _begin(sim: RefCounted) -> void:
	var trial: Dictionary = sim.trial
	trial.step += 1
	trial.kind = trial.plan.order[trial.step]
	match str(trial.kind):
		STORM:
			trial.left = float(trial.plan.storm.seconds)
			trial.next = 0.0
			sim.emit("storm", {})
		HEART:
			trial.left = float(trial.plan.heart.seconds)
			trial.hearts -= 1
			var heart: Fighter = trial.heart
			# Near enough to reach, never on top of her.
			heart.pos = (-sim.hero.pos).limit_length(6.0) if sim.hero.pos.length() > 2.5 else Vector2(0, -6)
			heart.prev = heart.pos
			heart.home = heart.pos
			sim.fighters.append(heart)
			sim.emit("heart_down", {"who": heart})
		_:
			var rule: Dictionary = trial.plan.shades[trial.kind]
			var info: Dictionary = Catalog.officer(trial.kind).duplicate()
			info.merge({"name": rule.name, "hp": float(info.hp) * float(rule.hp), "power": float(info.power) * float(rule.power), "shade": true}, true)
			var away: Vector2 = -sim.hero.pos.normalized() if sim.hero.pos.length() > 1.0 else Vector2(0, -1)
			var one: Fighter = Layout.officer(info, away * 7.0)
			one.home = Vector2.ZERO
			one.awake = true
			one.rest = 1.4
			one.dir = one.pos.direction_to(sim.hero.pos)
			trial.shade = one
			sim.fighters.append(one)
			sim.emit("shade", {"who": one})


## Each time the heart comes down it can lose only its share, so that the
## whole storm is stood through.
static func _floor(sim: RefCounted) -> float:
	return sim.trial.heart.max_hp * float(sim.trial.hearts) / float(sim.trial.plan.order.count(HEART))


static func most(sim: RefCounted, other: Fighter, amount: float) -> float:
	if sim.trial.is_empty() or other != sim.trial.heart:
		return amount
	return minf(amount, maxf(other.hp - _floor(sim), 0.0))


# --- Lightning ----------------------------------------------------------------

## Sends down what is due: one bolt after another where she stands, and every
## few seconds a pattern over the summit. `pace` below 1 is a calmer storm.
static func _gather(sim: RefCounted, pace: float) -> void:
	var rule: Dictionary = sim.trial.plan.storm
	sim.trial.next -= sim.STEP * pace
	if sim.trial.next > 0.0:
		return
	sim.trial.next = float(rule.every)
	sim.trial.bolts += 1
	var bolts: int = sim.trial.bolts
	# Nothing more is sent that would land long after the storm has passed.
	if pace == 1.0 and sim.trial.left < float(rule.warn):
		return
	call_down(sim, sim.hero.pos + Vector2.from_angle(sim.rng.randf() * TAU) * sim.rng.randf_range(0.0, 1.0), 0.0)
	if pace == 1.0 and bolts % int(rule.pattern) == 0:
		if sim.rng.randf() < 0.5:
			rings(sim, sim.rng.randf() < 0.5)
		else:
			sweep(sim, Vector2.from_angle(sim.rng.randf() * TAU))


static func call_down(sim: RefCounted, at: Vector2, wait: float) -> void:
	var rule: Dictionary = sim.trial.plan.storm
	sim.trial.sent += 1
	sim.strikes.append({"id": sim.trial.sent, "pos": at.limit_length(sim.summit), "radius": float(rule.radius), "left": float(rule.warn) + wait, "full": float(rule.warn)})


## Ring after ring, outwards or inwards, each with a way through.
static func rings(sim: RefCounted, outwards: bool) -> void:
	var rule: Dictionary = sim.trial.plan.storm
	var wide: float = float(rule.radius) * 2.0
	var count: int = int(sim.summit / wide)
	for ring in count:
		var far: float = (ring + 0.5) * wide
		var spots: int = maxi(int(TAU * far / (wide * 1.05)), 2)
		var gap: int = sim.rng.randi() % spots
		for spot in spots:
			if (spot - gap + spots) % spots >= maxi(spots / 4, 1):
				call_down(sim, Vector2.from_angle(TAU * spot / spots) * far, (ring if outwards else count - 1 - ring) * float(rule.follow))


## A wall of lightning crossing the summit, each row with a way through.
static func sweep(sim: RefCounted, way: Vector2) -> void:
	var rule: Dictionary = sim.trial.plan.storm
	var wide: float = float(rule.radius) * 2.0
	var count: int = int(sim.summit * 2.0 / wide)
	for row in count:
		var along: float = -sim.summit + (row + 0.5) * wide
		var half: float = sqrt(maxf(sim.summit * sim.summit - along * along, 0.0))
		var spots: int = maxi(int(half * 2.0 / wide), 1)
		var gap: int = sim.rng.randi() % spots
		for spot in spots:
			if absi(spot - gap) > spots / 6:
				call_down(sim, way * along + way.orthogonal() * ((spot + 0.5) * wide - spots * wide * 0.5), row * float(rule.follow))


static func _fall(sim: RefCounted) -> void:
	if sim.strikes.is_empty():
		return
	for strike: Dictionary in sim.strikes:
		strike.left -= sim.STEP
		if strike.left > 0.0:
			continue
		sim.emit("bolt", {"pos": strike.pos, "radius": strike.radius})
		var hero: Fighter = sim.hero
		if hero.pos.distance_to(strike.pos) > float(strike.radius) + hero.radius * 0.5:
			continue
		var fresh: bool = not hero.dodge_rewarded
		var rule: Dictionary = sim.trial.plan.storm
		if not sim.hurt_hero(hero.max_hp * float(rule.hurt), hero.pos - strike.pos, 6.0, "lightning") and hero.state == "dodge" and fresh and hero.dodge_rewarded:
			# Lightning passed through is spirit, more than any blow is.
			sim.add_spirit(float(rule.spirit))
	sim.strikes = sim.strikes.filter(func(strike: Dictionary) -> bool: return strike.left > 0.0)


## Where she could be struck, counting only what is marked: how deep inside the
## worst circle a spot is, 0 or less when it is clear.
static func danger(sim: RefCounted, at: Vector2) -> float:
	var worst: float = 0.0
	for strike: Dictionary in sim.strikes:
		if strike.left <= strike.full:
			worst = maxf(worst, float(strike.radius) + 0.4 - at.distance_to(strike.pos))
	return worst


# --- Her sisters --------------------------------------------------------------

## They may not help but once; they stand at the edge and watch.
static func stand(sim: RefCounted, one: Fighter) -> void:
	var place: int = sim.fighters.find(one)
	var spot: Vector2 = Vector2.from_angle(PI * 0.5 + (0.5 if place % 2 else -0.5)) * (sim.summit - 0.3)
	var apart: Vector2 = spot - one.pos
	one.velocity = apart.limit_length(1.0) * one.speed if apart.length() > 0.5 else Vector2.ZERO
	one.dir = sim._turn(one.dir, (apart if apart.length() > 0.5 else sim.hero.pos - one.pos).normalized(), 8.0 * sim.STEP)
