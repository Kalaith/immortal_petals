extends RefCounted
## The soldiers of both sides: mustering, walking, jostling, striking, being
## thrown about and leaving. Only a few may strike the disciple at once; the
## rest circle, so a crowd is a place to fight and not a wall of damage.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

const CELL: float = 1.7
const BODY: float = 1.05
const THINK_TICKS: int = 24


# --- Coming and going ---------------------------------------------------------

static func garrison(sim: RefCounted, camp_index: int, count: int) -> void:
	var camp: Dictionary = sim.camps[camp_index]
	for i in count:
		if _count(sim, Fighter.THEIRS) >= int(sim.rules.enemy_limit):
			return
		var archer: bool = int(camp.archers) > 0 and i % maxi(int(int(camp.cap) / float(camp.archers)), 1) == 0
		var at: Vector2 = camp.pos + Vector2.from_angle(sim.rng.randf() * TAU) * float(camp.radius) * sqrt(sim.rng.randf_range(0.08, 1.0))
		# Reinforcements step in from the far side, never on top of the player.
		if at.distance_to(sim.hero.pos) < 6.0:
			at = camp.pos + sim.hero.pos.direction_to(camp.pos) * float(camp.radius)
		var one: Trooper = _enlist(sim, Fighter.THEIRS, at, archer)
		one.camp = camp_index
		one.hp *= sim.level
		camp.alive += 1


static func muster_allies(sim: RefCounted, count: int, at: Vector2) -> void:
	for i in count:
		if _count(sim, Fighter.OURS) >= int(sim.rules.ally_limit):
			return
		_enlist(sim, Fighter.OURS, at + Vector2(sim.rng.randf_range(-5, 5), sim.rng.randf_range(0, 5)), false)


static func _enlist(sim: RefCounted, team: int, at: Vector2, archer: bool) -> Trooper:
	var one := Trooper.new()
	one.team = team
	one.archer = archer
	one.hp = float(sim.rules.troop["archer" if archer else "foot"].hp)
	one.pos = sim.keep_clear(at, 0.4)
	one.prev = one.pos
	one.dir = Vector2(0, 1) if team == Fighter.THEIRS else Vector2(0, -1)
	one.slot = sim.rng.randi() % THINK_TICKS
	one.rest = sim.rng.randf() * 1.5
	sim.troops.append(one)
	return one


static func _count(sim: RefCounted, team: int) -> int:
	var found: int = 0
	for one: Trooper in sim.troops:
		if one.team == team and one.state != Trooper.DEAD:
			found += 1
	return found


## The garrison of a lost camp throws down its arms.
static func rout(sim: RefCounted, camp_index: int) -> void:
	for one: Trooper in sim.troops:
		if one.camp == camp_index and one.state != Trooper.DEAD:
			_fall(one, (one.pos - sim.hero.pos).normalized() * 4.0, 3.0)


static func wound(sim: RefCounted, one: Trooper, amount: float, shove: Vector2, lift: float, by: RefCounted) -> void:
	one.hp -= amount
	one.flash = 0.16
	if one.hp <= 0.0:
		_fall(one, shove if shove.length() > 5.0 else shove.normalized() * 5.0, maxf(lift, 4.0))
		if one.team == Fighter.THEIRS:
			var camp: Dictionary = sim.camps[one.camp]
			camp.alive -= 1
			camp.hold = maxi(int(camp.hold) - 1, 0)
			sim.count_ko(by, one.pos)
		return
	if shove.length() >= 3.0 or lift > 0.0:
		one.state = Trooper.TUMBLE
		one.time = 0.0
		one.velocity = shove
		one.rise = lift
	elif one.state != Trooper.TUMBLE:
		one.state = Trooper.WALK
		one.velocity = shove
		one.rest = maxf(one.rest, 0.45)


static func _fall(one: Trooper, shove: Vector2, lift: float) -> void:
	one.state = Trooper.DEAD
	one.time = 0.0
	one.velocity = shove
	one.rise = lift
	one.target = null


# --- The tick -----------------------------------------------------------------

static func tick(sim: RefCounted) -> void:
	var step: float = sim.STEP
	var grid: Dictionary = {}
	# How many are striking at the hero now: [on foot, with bows].
	var busy: Array[int] = [0, 0]
	for one: Trooper in sim.troops:
		if one.state == Trooper.DEAD:
			continue
		var cell := Vector2i(floori(one.pos.x / CELL), floori(one.pos.y / CELL))
		if grid.has(cell):
			grid[cell].append(one)
		else:
			grid[cell] = [one]
		if one.state == Trooper.WINDUP and one.target == sim.hero:
			busy[int(one.archer)] += 1
	var gone: bool = false
	for one: Trooper in sim.troops:
		one.prev = one.pos
		one.time += step
		one.flash = maxf(one.flash - step, 0.0)
		if one.state == Trooper.DEAD:
			_tumble(sim, one, step)
			gone = gone or one.time > 1.3
			continue
		if one.burn > 0.0:
			one.burn -= step
			one.hp -= one.burn_rate * step
			if one.hp <= 0.0:
				wound(sim, one, 0.0, Vector2(0.1, 0), 2.0, sim.hero)
				continue
		if one.state == Trooper.TUMBLE:
			_tumble(sim, one, step)
			if one.height <= 0.0 and one.time > 0.55:
				one.state = Trooper.WALK
				one.rest = maxf(one.rest, 0.5)
			continue
		if one.chill > 0.0:
			one.chill -= step
			continue
		if (sim.ticks + one.slot) % THINK_TICKS == 0 or (one.target != null and not _alive(one.target)):
			one.target = _choose(sim, one)
		if _act(sim, one, step, busy[int(one.archer)]):
			busy[int(one.archer)] += 1
		_jostle(sim, one, grid, step)
	if gone:
		sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.state != Trooper.DEAD or one.time <= 1.3)


static func _alive(target: RefCounted) -> bool:
	return target.standing() if target is Fighter else target.state != Trooper.DEAD


static func _tumble(sim: RefCounted, one: Trooper, step: float) -> void:
	one.rise -= 24.0 * step
	one.height += one.rise * step
	if one.height <= 0.0:
		one.height = 0.0
		one.rise = maxf(-one.rise * 0.25, 0.0) if one.rise < -3.0 else 0.0
		one.velocity = one.velocity.move_toward(Vector2.ZERO, 26.0 * step)
	one.pos = sim.keep_clear(one.pos + one.velocity * step, 0.4)


static func _choose(sim: RefCounted, one: Trooper) -> RefCounted:
	var found: RefCounted = null
	var best: float = 16.0
	if one.team == Fighter.THEIRS:
		best = 24.0 if one.archer else 18.0
		var far: float = one.pos.distance_to(sim.hero.pos)
		if sim.hero.standing() and far < best:
			# The disciple is the one worth fighting.
			found = sim.hero
			best = far * 0.45
	for other: Trooper in sim.troops:
		if other.team != one.team and other.state != Trooper.DEAD:
			var far: float = one.pos.distance_to(other.pos)
			if far < best:
				best = far
				found = other
	return found


## Walks, circles or strikes. True when it has just begun a blow at the hero.
static func _act(sim: RefCounted, one: Trooper, step: float, busy: int) -> bool:
	var kind: Dictionary = sim.rules.troop["archer" if one.archer else "foot"]
	one.rest -= step
	match one.state:
		Trooper.WINDUP:
			one.velocity = Vector2.ZERO
			if one.time >= float(kind.windup):
				_land(sim, one, kind)
				one.state = Trooper.STRIKE
				one.time = 0.0
			return false
		Trooper.STRIKE:
			one.velocity = Vector2.ZERO
			if one.time >= 0.35:
				one.state = Trooper.WALK
				one.rest = float(kind.rest) * sim.rng.randf_range(0.7, 1.4)
			return false
	var spot: Vector2 = one.pos
	var hold_at: float = 0.0
	if one.target != null:
		spot = one.target.pos
		hold_at = float(kind.reach) * (0.75 if one.archer else 0.8)
	elif one.team == Fighter.OURS:
		spot = sim.hero.pos + Vector2(sin(one.slot * 2.4), cos(one.slot * 1.7)) * 5.0
		hold_at = 1.5
	else:
		spot = sim.camps[one.camp].pos + Vector2(sin(one.slot * 2.4), cos(one.slot * 1.7)) * float(sim.camps[one.camp].radius) * 0.7
		hold_at = 1.5
	var apart: Vector2 = spot - one.pos
	var far: float = apart.length()
	var ahead: Vector2 = apart / maxf(far, 0.001)
	if far > 0.3:
		one.dir = ahead if one.dir.dot(ahead) < -0.95 else one.dir.lerp(ahead, 0.16).normalized()
	var wish := Vector2.ZERO
	if one.target != null and far <= float(kind.reach):
		var may: bool = one.target != sim.hero or busy < int(sim.rules.shooters if one.archer else sim.rules.attackers)
		if one.rest <= 0.0 and may:
			one.state = Trooper.WINDUP
			one.time = 0.0
			return one.target == sim.hero
		if far < hold_at:
			wish = -ahead * 0.5
		if not one.archer:
			wish += ahead.orthogonal() * (0.35 if one.slot % 2 else -0.35)
	elif far > hold_at:
		wish = ahead
		# Waiting their turn, they ring the hero instead of stacking up on her.
		if one.target == sim.hero and far < 4.5 and one.rest > 0.4 and not one.archer:
			wish = ahead.orthogonal() * (0.5 if one.slot % 2 else -0.5)
	one.velocity = one.velocity.lerp(wish * float(kind.speed), 0.15)
	return false


static func _land(sim: RefCounted, one: Trooper, kind: Dictionary) -> void:
	if one.target == null:
		return
	if one.archer:
		var aim: Vector2 = one.pos.direction_to(one.target.pos)
		sim.shots.append({
			"pos": one.pos + aim * 0.7, "prev": one.pos, "dir": aim, "speed": float(sim.rules.arrow_speed), "left": 20.0,
			"width": 0.5, "hit": {}, "owner": null, "team": one.team, "arrow": true, "struck": [], "damage": float(kind.damage) * sqrt(sim.level),
		})
		sim.emit("arrow", {"pos": one.pos})
		return
	if one.pos.distance_to(one.target.pos) > float(kind.reach) + 0.5:
		return
	if one.target is Fighter:
		if one.target.is_hero:
			sim.hurt_hero(float(kind.damage) * sqrt(sim.level), one.dir, 1.0)
		elif one.target.team == Fighter.THEIRS:
			pass
	else:
		var amount: float = float(sim.rules.ally_damage) if one.team == Fighter.OURS else float(kind.damage) * 0.6
		wound(sim, one.target, amount, one.dir, 0.0, one)


## Shoulders neighbours and fighters apart, then takes the step.
static func _jostle(sim: RefCounted, one: Trooper, grid: Dictionary, step: float) -> void:
	var out := Vector2.ZERO
	var cell := Vector2i(floori(one.pos.x / CELL), floori(one.pos.y / CELL))
	for x in range(cell.x - 1, cell.x + 2):
		for y in range(cell.y - 1, cell.y + 2):
			var near: Variant = grid.get(Vector2i(x, y))
			if near == null:
				continue
			for other: Trooper in near:
				if other == one:
					continue
				var apart: Vector2 = one.pos - other.pos
				var gap: float = apart.length()
				if gap < BODY:
					out += (apart / gap if gap > 0.01 else Vector2.from_angle(one.slot)) * (BODY - gap)
	for other: Fighter in sim.fighters:
		var apart: Vector2 = one.pos - other.pos
		var room: float = 0.45 + other.radius
		if absf(apart.x) < room and apart.length() < room and apart != Vector2.ZERO:
			out += apart.normalized() * (room - apart.length()) * 2.0
	one.pos = sim.keep_clear(one.pos + one.velocity * step + out.limit_length(0.8) * 6.0 * step, 0.4)
	one.stride += one.velocity.length() * step
