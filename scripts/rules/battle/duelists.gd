extends RefCounted
## How the named fighters the player does not steer behave: enemy officers
## close in, show what they are about to do, strike and rest; sisters stay near
## the leader and fight whatever comes closest.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Struck = preload("res://scripts/rules/battle/struck.gd")
const Second = preload("res://scripts/rules/battle/second.gd")
const Tribulation = preload("res://scripts/rules/battle/tribulation.gd")
const LightFoot = preload("res://scripts/rules/battle/light_foot.gd")
const Peril = preload("res://scripts/rules/battle/peril.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

const SIGHT: float = 17.0
const LEASH: float = 30.0
## A sister left further behind than this runs to catch up.
const LEFT_BEHIND: float = 28.0


static func tick(sim: RefCounted) -> void:
	Struck.tick(sim)
	for one: Fighter in sim.fighters:
		if one.is_hero or not one.standing():
			continue
		one.time += sim.STEP
		if not sim.climb.is_empty() and sim.duel.is_empty():
			Ladder.wait(sim, one)
			continue
		if Challenge.watches(sim, one) and not Fronts.away(sim, one.pos):
			one.call_rest = maxf(one.call_rest - sim.STEP, 0.0)
			Challenge.stand_aside(sim, one)
			continue
		if one.info.has("heart"):
			continue
		if one.team == Fighter.OURS:
			_sister(sim, one)
		else:
			_officer(sim, one)


static func _officer(sim: RefCounted, one: Fighter) -> void:
	var hero: Fighter = Companies.foe(sim, one)
	if Jobs.runs(sim, one):
		return
	var far: float = Companies.walk(sim, one.pos, hero)
	if not one.awake:
		if far < SIGHT:
			one.awake = true
			sim.emit("challenge", {"who": one})
		return
	one.poise = minf(one.poise + float(sim.rules.poise_recover) * sim.STEP, one.max_poise)
	if Second.due(sim, one):
		return
	match one.state:
		"turning":
			one.velocity = Vector2.ZERO
			if one.time >= float(sim.rules.second.seconds):
				one.rest = 0.3
				one.enter("free")
		"bow":
			if one.time >= float(sim.rules.duel.bow):
				one.enter("free")
		"stunned":
			one.velocity = Vector2.ZERO
			if one.time >= float(sim.rules.stun_seconds):
				one.enter("free")
		"thrown":
			one.velocity = Vector2.ZERO
			if one.time >= float(sim.rules.thrown_seconds):
				one.rest = 0.8
				one.enter("free")
		"windup":
			# It commits to a direction for the last part, so it can be read.
			one.velocity = Vector2.ZERO
			if one.time < float(one.move.windup) * 0.65 and far > 0.2:
				one.dir = sim._turn(one.dir, one.pos.direction_to(hero.pos), 5.0 * sim.STEP)
			if one.time >= float(one.move.windup):
				sim.begin_move(one, one.move, "officer")
		"attack":
			sim.run_move(one, 1.0)
			Second.settle(one)
		_:
			_stalk(sim, one, far)


static func _stalk(sim: RefCounted, one: Fighter, far: float) -> void:
	var hero: Fighter = Companies.foe(sim, one)
	# A captain who has been bowed to gives her no time to breathe.
	one.rest -= sim.STEP * (1.0 if sim.duel.is_empty() else float(sim.rules.duel.haste))
	var astray: float = hero.pos.distance_to(one.home) if one.camp < 0 else Ways.walk_to_camp(sim, one.camp, hero.pos)
	if astray > LEASH and far > 12.0:
		var back: Vector2 = (one.home if one.camp < 0 else Ways.round_to_camp(sim, one.camp, one.pos, one.home)) - one.pos
		one.velocity = back.normalized() * one.speed if back.length() > 1.0 else Vector2.ZERO
		if back.length() > 1.0:
			one.dir = back.normalized()
		else:
			one.hp = minf(one.hp + one.max_hp * 0.02 * sim.STEP, one.max_hp)
		return
	var towards: Vector2 = one.pos.direction_to(Ways.round_to_her(sim, one.pos, hero.pos) if hero == sim.hero else hero.pos)
	one.dir = sim._turn(one.dir, towards, 6.0 * sim.STEP)
	if hero == sim.hero and (Struck.due(sim, one) or Second.special(sim, one)):
		return
	if one.rest > 0.0:
		# Circles at arm's length while it gathers itself.
		var gap: float = 4.5
		var drift: Vector2 = towards.orthogonal() * (1.0 if one.swings % 2 else -1.0) * 0.45
		one.velocity = (drift + towards * clampf((far - gap) * 0.5, -0.6, 1.0)) * one.speed
		return
	var move: Dictionary = Second.choose(sim, one, far)
	if move.is_empty():
		one.velocity = towards * one.speed
		return
	one.move = move
	one.enter("windup")
	sim.emit("windup", {"who": one, "move": one.move})


static func _sister(sim: RefCounted, one: Fighter) -> void:
	if one.state == "attack":
		one.call_rest = maxf(one.call_rest - sim.STEP, 0.0)
		sim.run_move(one, 1.0)
		return
	if Calls.answer(sim, one):
		return
	if not sim.trial.is_empty():
		Tribulation.stand(sim, one)
		return
	one.rest -= sim.STEP
	if Peril.goes_to(sim, one):
		return
	var mark: Variant = null
	var best: float = 11.0
	for other: Fighter in sim.fighters:
		if other.team != Fighter.OURS and other.standing() and other.awake and not other.shielded and other.pos.distance_to(one.pos) < best and Ways.straight(sim, one.pos, other.pos):
			best = other.pos.distance_to(one.pos)
			mark = other.pos
	# She looks the crowd over a few times a second and keeps to one meanwhile.
	if sim.ticks % 12 == 0 or (one.quarry != null and one.quarry.state == Trooper.DEAD):
		one.quarry = null
		var near: float = 11.0
		for other: Trooper in sim.troops:
			if other.team != Fighter.OURS and other.state != Trooper.DEAD and other.kind != Trooper.VILLAGER and other.pos.distance_to(one.pos) < near and Ways.straight(sim, one.pos, other.pos):
				near = other.pos.distance_to(one.pos)
				one.quarry = other
	if one.quarry != null and one.quarry.pos.distance_to(one.pos) < best:
		best = one.quarry.pos.distance_to(one.pos)
		mark = one.quarry.pos
	if Fronts.away(sim, one.pos):
		# She keeps to the post of her own side, and fights who comes to it.
		var post: Vector2 = Fronts.post(sim, one.pos)
		if mark == null or one.pos.distance_to(post) > 13.0:
			var home: Vector2 = Fronts.back(sim, one.pos, post) - one.pos
			one.velocity = home.limit_length(1.0) * one.speed if home.length() > 1.2 else Vector2.ZERO
			if home.length() > 1.2:
				one.dir = sim._turn(one.dir, home.normalized(), 8.0 * sim.STEP)
			return
	if not Companies.of(sim, one).is_empty():
		if Companies.march(sim, one, mark != null):
			return
	var ahead: Fighter = sim.hero if one.lead == null else one.lead
	var leader: Vector2 = ahead.pos
	if Companies.of(sim, one).is_empty() and not Fronts.away(sim, one.pos) and (mark == null or Companies.walk(sim, one.pos, ahead) > 16.0):
		var side: Vector2 = Vector2(3.5, 2.5) if sim.fighters.find(one) % 2 else Vector2(-3.5, 2.5)
		var spot: Vector2 = leader + side
		if not Ways.straight(sim, leader, spot):
			spot = leader
		var haste: float = 1.1 * LightFoot.pace(sim) if sim.ground == null or Companies.walk(sim, one.pos, ahead) < LEFT_BEHIND else 2.0
		var apart: Vector2 = (Ways.round_to_her(sim, one.pos, spot) if ahead == sim.hero else spot if Ways.passable(sim, one.pos, spot) else Companies.way(sim, one.pos, ahead)) - one.pos
		_keep_up(sim, one, ahead, apart, one.speed * haste)
		return
	one.dir = sim._turn(one.dir, one.pos.direction_to(mark), 9.0 * sim.STEP)
	var reach: float = 7.0 if one.info.weapon == "fans" else 2.6
	if best > reach:
		one.velocity = one.dir * one.speed
		return
	one.velocity = Vector2.ZERO
	if one.rest > 0.0:
		return
	one.combo += 1
	var chain: Array = one.info.lights
	if one.combo % 9 == 0:
		sim.begin_move(one, one.info.heavies[2], "heavy")
	else:
		sim.begin_move(one, chain[one.combo % chain.size()], "light")


## Runs beside the leader, `apart` being the way to her own place. Near it she
## takes up the leader's pace, rather than sprinting there and stopping by turns.
static func _keep_up(sim: RefCounted, one: Fighter, hero: Fighter, apart: Vector2, most: float) -> void:
	var along: Vector2 = hero.velocity if hero.state == "free" and hero.velocity.length() > 1.0 else Vector2.ZERO
	var wish := Vector2.ZERO
	if along != Vector2.ZERO and apart.length() < 6.0:
		wish = (along + apart * 2.0).limit_length(most)
	elif apart.length() > 1.2:
		wish = apart.normalized() * most
	one.velocity = one.velocity.move_toward(wish, 60.0 * sim.STEP)
	if wish.length() > 0.5:
		one.dir = sim._turn(one.dir, wish.normalized(), 8.0 * sim.STEP)
