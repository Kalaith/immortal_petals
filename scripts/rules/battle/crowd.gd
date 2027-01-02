extends RefCounted
## The soldiers of both sides: mustering, walking, jostling, striking, being
## thrown about and leaving. Only a few may strike the disciple at once; the
## rest circle, so a crowd is a place to fight and not a wall of damage.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Ranks = preload("res://scripts/rules/battle/ranks.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Props = preload("res://scripts/rules/battle/props.gd")
const Novices = preload("res://scripts/rules/battle/novices.gd")
const Peril = preload("res://scripts/rules/battle/peril.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")

const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Escort = preload("res://scripts/rules/battle/escort.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const LightFoot = preload("res://scripts/rules/battle/light_foot.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

const CELL: float = 1.7
const BODY: float = 1.15
## The room a soldier leaves about a fighter, besides the fighter's own.
const ELBOW: float = 0.45
## The open circle the crowd leaves about the disciple: only those whose turn
## it is step inside CIRCLE, the rest stand round it with their spears levelled.
const CIRCLE: float = 3.5
const STAND_OFF: float = 4.3
const THINK_TICKS: int = 24
## Metres a second from which one of ours is running and not stepping about.
const RUN: float = 2.4
## Metres of road after which a ring that has closed lets her go.
const GIVE_UP: float = 45.0
const DOWNFALL: float = 24.0
## Seconds one who was knocked off his feet lies there, then takes to get up.
const DOWN: float = 0.3
const UP: float = 0.4


# --- Coming and going ---------------------------------------------------------

## Stands a camp's whole garrison in its place before the battle begins. Nobody
## joins it later: every soldier the player meets was there to be seen.
static func garrison(sim: RefCounted, camp_index: int) -> void:
	var camp: Dictionary = sim.camps[camp_index]
	var count: int = camp.troops
	var every: int = maxi(int(count / float(maxi(int(camp.archers), 1))), 1)
	var standing: Array[Trooper] = []
	for i in count:
		var archer: bool = int(camp.archers) > 0 and i % every == every - 1
		# Spread like the seeds of a sunflower, leaving the captain some room.
		var out: float = float(camp.radius) * 1.08 * sqrt((i + 4.0) / (count + 4.0))
		if camp.ring:
			# Drawn up round an open court, waiting for her to step into it.
			out = float(camp.radius) * sqrt(lerpf(0.4, 1.45, (i + 0.5) / count))
		var at: Vector2 = camp.pos + Vector2.from_angle(i * 2.39996 + sim.rng.randf_range(-0.12, 0.12)) * out
		var one: Trooper = _enlist(sim, Fighter.THEIRS, at, archer)
		one.camp = camp_index
		# The same again in every land, so that one blow is not enough in the first.
		one.hp = one.hp * sim.level + float(sim.rules.troop[Trooper.NAMES[one.kind]].grit)
		standing.append(one)
	Ranks.arm(sim, standing, camp)


## Returns those there was room for.
static func muster_allies(sim: RefCounted, count: int, at: Vector2) -> Array[Trooper]:
	var joined: Array[Trooper] = []
	var room: int = int(sim.rules.ally_limit) - _count(sim, Fighter.OURS)
	# Where the ground is shut they come closer together, to stay on the road.
	var wide: float = 7.0 if sim.ground == null else 3.5
	for i in mini(count, room):
		var one: Trooper = _enlist(sim, Fighter.OURS, at + Vector2(sim.rng.randf_range(-wide, wide), sim.rng.randf_range(0, wide)), false)
		one.hp *= float(sim.rules.company.health)
		one.lead = Companies.nearest(sim, one.pos)
		if _short_of(sim, "rising_wind", func(other: Trooper) -> bool: return other.kind == Trooper.ARCHER):
			one.kind = Trooper.ARCHER
		elif _short_of(sim, "still_water", func(other: Trooper) -> bool: return other.bearer):
			one.bearer = true
		joined.append(one)
	return joined


## Whether whoever has just joined should carry what `form` teaches, to keep its
## share of our soldiers; `has_it` tells who carries it already.
static func _short_of(sim: RefCounted, form: String, has_it: Callable) -> bool:
	var rule: Dictionary = sim.rules.company.forms.get(form, {})
	if rule.is_empty():
		return false
	var ours: int = 0
	var carry: int = 0
	for one: Trooper in sim.troops:
		if one.team == Fighter.OURS and one.drilled() and one.state != Trooper.DEAD:
			ours += 1
			carry += int(has_it.call(one))
	return carry < floori(ours * float(rule.share))


static func _enlist(sim: RefCounted, team: int, at: Vector2, archer: bool) -> Trooper:
	var one := Trooper.new()
	one.team = team
	one.kind = Trooper.ARCHER if archer else Trooper.FOOT
	one.hp = float(sim.rules.troop["archer" if archer else "foot"].hp)
	one.pos = sim.keep_clear(at, 0.4)
	one.prev = one.pos
	one.home = one.pos
	one.dir = Vector2(0, 1) if team == Fighter.THEIRS else Vector2(0, -1)
	one.slot = sim.rng.randi() % THINK_TICKS
	one.rest = sim.rng.randf() * 1.5
	# Told from where it stands, not drawn, so that the seed's battle stays as it was.
	one.make = absi(hash(Vector2i(one.pos * 100.0))) % 64
	sim.troops.append(one)
	return one


static func _count(sim: RefCounted, team: int) -> int:
	var found: int = 0
	for one: Trooper in sim.troops:
		if one.team == team and one.state != Trooper.DEAD:
			found += 1
	return found


## The garrison of a lost camp throws down its arms; `but_relief` spares the
## company that is still on its way there.
static func rout(sim: RefCounted, camp_index: int, but_relief: bool = false) -> void:
	for one: Trooper in sim.troops:
		if one.camp == camp_index and one.state != Trooper.DEAD and one.kind != Trooper.VILLAGER and not (but_relief and one.relief):
			_fall(one, (one.pos - sim.hero.pos).normalized() * 4.0, 3.0)


static func wound(sim: RefCounted, one: Trooper, amount: float, shove: Vector2, lift: float, by: RefCounted) -> void:
	# Monks who watch a climb are nobody's enemy.
	if not sim.climb.is_empty():
		return
	if one.bearer and one.state != Trooper.TUMBLE and one.dir.dot(shove.normalized()) < -0.15:
		# What comes from in front meets the shield first.
		amount = float(sim.rules.company.forms.still_water.harm) * amount if one.mentor == null else minf(amount, one.full * Novices.AT_ONCE) * float(one.rule.harm)
	elif one.mentor != null:
		amount = minf(amount, one.full * Novices.AT_ONCE)
	if not one.plight.is_empty():
		if Peril.beyond_harm(one):
			return
		amount *= float(sim.rules.peril.harm)
	one.hp = maxf(one.hp - amount, 1.0) if one.helper else one.hp - amount
	one.flash = 0.16
	if one.hp <= 0.0 and not one.junior.is_empty():
		Peril.fall(sim, one)
		return
	if one.hp <= 0.0:
		_fall(one, shove if shove.length() > 5.0 else shove.normalized() * 5.0, maxf(lift, 4.0))
		if one.kind == Trooper.VILLAGER:
			sim.emit("villager_down", {"pos": one.pos})
		elif one.team == Fighter.THEIRS:
			var camp: Dictionary = sim.camps[one.camp]
			if not one.through:
				camp.hold = maxi(int(camp.hold) - 1, 0)
			sim.count_ko(by, one.pos)
			if one.kind == Trooper.DRUMMER:
				Ranks.silence(sim, one)
		return
	if shove.length() >= 3.0 or lift > 0.0:
		one.state = Trooper.TUMBLE
		one.time = 0.0
		one.velocity = shove
		one.rise = lift
		one.thrown_by = by
		one.grounded_for = 0.0
		if lift > 0.0:
			_knock(one, shove)
	elif one.state != Trooper.TUMBLE:
		one.state = Trooper.WALK
		one.velocity = shove
		one.rest = maxf(one.rest, 0.45)


static func _fall(one: Trooper, shove: Vector2, lift: float) -> void:
	if one.kind != Trooper.VILLAGER:
		# No two are thrown quite the same way, or as far.
		shove = shove.rotated(((one.make * 7) % 16 / 15.0 - 0.5) * 1.1) * (0.7 + (one.make * 5) % 11 * 0.09)
		lift *= 0.85 + (one.make * 3) % 13 * 0.055
	one.grounded_for = 0.0
	one.state = Trooper.DEAD
	one.time = 0.0
	one.velocity = shove
	one.rise = lift
	one.target = null
	one.thrown_by = null
	_knock(one, shove)


## Sends a body over, away from the blow, at the pace that lays it flat as it
## lands. Struck again in the air it goes on from where it is.
static func _knock(one: Trooper, shove: Vector2) -> void:
	if one.lean < 0.3:
		one.fall_dir = shove.normalized() if not shove.is_zero_approx() else -one.dir
		if one.fall_dir.is_zero_approx():
			one.fall_dir = Vector2.DOWN
	var air: float = (one.rise + sqrt(one.rise * one.rise + 2.0 * DOWNFALL * one.height)) / DOWNFALL
	one.lean_to = PI * 0.5
	if one.lean > one.lean_to + 0.01 or (one.state == Trooper.DEAD and air > 0.42 and one.make % 3 == 0 and one.kind != Trooper.VILLAGER):
		# Head over heels, once round.
		one.lean_to += TAU
	one.spin = (one.lean_to - one.lean) / maxf(air, 0.1)


static func _turn(one: Trooper, step: float) -> void:
	one.lean_was = one.lean
	if one.height <= 0.0 and one.state == Trooper.TUMBLE and one.grounded_for > DOWN:
		if one.lean > PI:
			one.lean -= TAU
			one.lean_was = one.lean
		one.lean_to = 0.0
		one.spin = PI * 0.5 / UP
	one.lean = move_toward(one.lean, one.lean_to, (one.spin if one.height > 0.0 or one.lean_to == 0.0 else maxf(one.spin, 14.0)) * step)


static func _finished_fall(one: Trooper) -> bool:
	# Villagers move to the bell's care on their original schedule.
	return one.time > 1.3 if one.kind == Trooper.VILLAGER else one.grounded_for >= 2.0


# --- The tick -----------------------------------------------------------------

static func tick(sim: RefCounted) -> void:
	var step: float = sim.STEP
	var grid: Dictionary = {}
	sim.grid = grid
	# The living by side, for choosing whom to fight.
	var sides: Array = [[], []]
	# How many are striking at the hero now: [on foot, with bows].
	var busy: Array[int] = [0, 0]
	var inside: int = 0
	var dozing: Array = sim.camps.map(func(camp: Dictionary) -> bool: return not camp.awake)
	# Everyone there is anything to work out for: most of a great garrison only
	# stands in its camp, and looking each of them over costs as much as a fight.
	var up: Array[Trooper] = []
	for one: Trooper in sim.troops:
		if one.camp >= 0 and dozing[one.camp] and not one.marching:
			if one.state == Trooper.WALK and one.flash <= 0.0 and one.swept <= 0.0 and one.burn <= 0.0 and one.chill <= 0.0:
				one.prev = one.pos
				one.time += step
			else:
				up.append(one)
			continue
		up.append(one)
		if one.state == Trooper.DEAD:
			continue
		# Nobody of ours lifts a hand against a villager, nor theirs at who has given up the fight.
		if one.kind != Trooper.VILLAGER and one.plight.is_empty():
			sides[one.team].append(one)
		var cell := Vector2i(floori(one.pos.x / CELL), floori(one.pos.y / CELL))
		if grid.has(cell):
			grid[cell].append(one)
		else:
			grid[cell] = [one]
		if one.state == Trooper.WINDUP and one.target == sim.hero:
			busy[int(one.kind == Trooper.ARCHER)] += 1
		if one.team == Fighter.THEIRS and one.kind != Trooper.ARCHER and one.pos.distance_squared_to(sim.hero.pos) < CIRCLE * CIRCLE:
			inside += 1
	sim.inside = inside
	Ranks.beat(sim)
	if not sim.novices.is_empty():
		Peril.tick(sim)
	var bodies: Dictionary = _bodies(sim)
	var gone: bool = false
	for one: Trooper in up:
		one.prev = one.pos
		one.time += step
		one.flash = maxf(one.flash - step, 0.0)
		one.swept = maxf(one.swept - step, 0.0)
		if one.state == Trooper.DEAD:
			if one.grounded_for == 0.0:
				_tumble(sim, one, step)
			_turn(one, step)
			if one.height == 0.0 and one.rise == 0.0 and one.velocity.is_zero_approx():
				one.grounded_for += step
			gone = gone or _finished_fall(one)
			continue
		if one.burn > 0.0:
			one.burn -= step
			one.hp -= one.burn_rate * step
			if one.hp <= 0.0:
				wound(sim, one, 0.0, Vector2(0.1, 0), 2.0, sim.hero)
				continue
		if one.state == Trooper.TUMBLE:
			_tumble(sim, one, step)
			if one.height == 0.0 and one.rise == 0.0:
				one.grounded_for += step
			_turn(one, step)
			if one.height <= 0.0 and one.time > 0.55 and one.lean == 0.0:
				one.state = Trooper.WALK
				one.lean_was = 0.0
				one.rest = maxf(one.rest, 0.5)
			continue
		if one.chill > 0.0:
			one.chill -= step
			continue
		if _asleep(sim, one):
			continue
		if one.mentor != null and Peril.leaves(sim, one):
			if one.plight == "away":
				_jostle(sim, one, grid, bodies, step)
			continue
		if not sim.climb.is_empty():
			Ladder.attend(sim, one)
			_jostle(sim, one, grid, bodies, step)
			continue
		if not sim.duel.is_empty() and not Fronts.away(sim, one.pos) and not Companies.far(sim, one.pos):
			Challenge.watch(sim, one)
			_jostle(sim, one, grid, bodies, step)
			continue
		if one.kind == Trooper.DRUMMER and not (one.marching and not sim.front.is_empty()):
			Ranks.drum(sim, one)
			_jostle(sim, one, grid, bodies, step)
			continue
		if (sim.ticks + one.slot) % THINK_TICKS == 0 or (one.target != null and not _alive(one.target)):
			one.target = _choose(sim, one, sides[1 - one.team])
			if sim.ground != null:
				_look_round(sim, one)
		if _act(sim, one, step, busy[int(one.kind == Trooper.ARCHER)]):
			busy[int(one.kind == Trooper.ARCHER)] += 1
		# One who stands at ease in place needs no elbow room worked out.
		if one.target != null or one.team == Fighter.OURS or one.velocity.length_squared() > 0.04:
			_jostle(sim, one, grid, bodies, step)
	if gone:
		var still: Array = sim.troops.filter(func(one: Trooper) -> bool: return one.kind == Trooper.VILLAGER and one.state == Trooper.DEAD and _finished_fall(one))
		sim.troops = sim.troops.filter(func(one: Trooper) -> bool: return one.state != Trooper.DEAD or not _finished_fall(one))
		for one: Trooper in still:
			Bells.lay(sim, one)


## A camp too far off to matter stands still until the disciple comes near.
static func _asleep(sim: RefCounted, one: Trooper) -> bool:
	return one.camp >= 0 and not one.marching and not sim.camps[one.camp].awake


static func _alive(target: RefCounted) -> bool:
	return target.standing() if target is Fighter else target.state != Trooper.DEAD and target.plight.is_empty()


static func _tumble(sim: RefCounted, one: Trooper, step: float) -> void:
	one.rise -= DOWNFALL * step
	one.height += one.rise * step
	if one.height <= 0.0:
		one.height = 0.0
		one.rise = maxf(-one.rise * 0.25, 0.0) if one.rise < -3.0 else 0.0
		one.velocity = one.velocity.move_toward(Vector2.ZERO, 26.0 * step)
	var wanted: Vector2 = one.pos + one.velocity * step
	one.pos = sim.keep_clear(wanted, 0.4)
	if Props.stopped(sim, one, wanted, one.pos):
		wound(sim, one, 9999.0, Vector2(0.1, 0), 2.0, one.thrown_by)


static func _choose(sim: RefCounted, one: Trooper, foes: Array) -> RefCounted:
	if one.mentor != null:
		return Novices.choose(sim, one, foes)
	if one.marching and not sim.front.is_empty():
		return Hold.choose(sim, one, foes)
	if one.camp >= 0 and sim.camps[one.camp].ring:
		if not sim.camps[one.camp].sprung:
			return null
		if sim.hero.standing() and (sim.ground == null or Ways.walk_to_her(sim, one.pos) < GIVE_UP):
			return sim.hero
	var found: RefCounted = null
	var best: float = 16.0
	if one.team == Fighter.THEIRS:
		if Escort.draws(sim, one):
			return sim.ward
		best = (24.0 if one.kind == Trooper.ARCHER else 18.0) * Holdings.factor(sim, "alarm")
		var far: float = one.pos.distance_to(sim.hero.pos)
		if sim.ground != null and far < best and not _faces(sim, one, sim.hero.pos):
			# Behind a cliff she is as far off as the road is long.
			far = Ways.walk_to_her(sim, one.pos)
		if sim.hero.standing() and far < best:
			# The disciple is the one worth fighting.
			found = sim.hero
			best = far * 0.45
		for entry: Dictionary in sim.companies:
			# Nor is another who leads a company to be passed by.
			var near: float = one.pos.distance_to(entry.who.pos)
			if entry.who != sim.hero and near < minf(best, Companies.SIGHT) and _faces(sim, one, entry.who.pos):
				found = entry.who
				best = near * 0.45
	best *= best
	var seeks: float = float(sim.rules.company.forms.following_thunder.seek) if _follows(sim, one) else 1.0
	for other: Trooper in foes:
		if other.state != Trooper.DEAD:
			var far: float = one.pos.distance_squared_to(other.pos)
			if seeks < 1.0 and far < 256.0 and _marked(other):
				# Those a technique has marked are sought as if they stood nearer.
				far *= seeks * seeks
			if far < best:
				best = far
				found = other
	if found is Trooper and sim.ground != null and not _faces(sim, one, found.pos):
		return null
	return found if sim.novices.is_empty() or one.team == Fighter.OURS or not found is Fighter else Novices.draws(sim, one, found)


## Whether someone could strike at a spot, or shoot at it, with nothing between.
static func _faces(sim: RefCounted, one: Trooper, at: Vector2) -> bool:
	return sim.ground.sees(one.pos, at) if one.kind == Trooper.ARCHER else sim.ground.clear(one.pos, at, 0.0)


## Settles whether someone must go round what is shut, and by which corner.
static func _look_round(sim: RefCounted, one: Trooper) -> void:
	one.going_round = false
	if one.mentor != null:
		Novices.look_round(sim, one)
		return
	if not sim.front.is_empty() and (one.marching or (one.team == Fighter.OURS and sim.front.posted)):
		return
	if one.target == null and (one.marching or one.team == Fighter.OURS) and Fronts.away(sim, one.pos):
		var post: Vector2 = Fronts.post(sim, one.pos)
		one.corner = Fronts.back(sim, one.pos, post)
		one.going_round = one.corner != post
		return
	var hero: Vector2 = sim.hero.pos
	if one.target is Trooper or (one.target is Fighter and one.target != sim.hero and not sim.companies.is_empty()) or (sim.ward != null and (one.target == sim.ward or one.marching)):
		return
	# An archer across the water shoots from where they are, if it is near enough.
	if one.kind == Trooper.ARCHER and one.target != null and one.pos.distance_to(hero) < float(sim.rules.troop.archer.reach) and _faces(sim, one, hero):
		return
	if one.lead != null and one.target == null:
		one.corner = Companies.way(sim, one.pos, one.lead)
		one.going_round = one.corner != one.lead.pos
	elif one.target != null or one.team == Fighter.OURS or one.marching:
		one.corner = Ways.round_to_her(sim, one.pos, hero)
		one.going_round = one.corner != hero
	elif one.camp >= 0:
		one.corner = Ways.round_to_camp(sim, one.camp, one.pos, one.home)
		one.going_round = one.corner != one.home


## How many may strike at her at once: a few more while a drum drives them.
static func attackers(sim: RefCounted) -> int:
	return int(sim.rules.attackers) + (int(sim.rules.drum.attackers) if sim.drummed else 0)


## Walks, circles or strikes. True when it has just begun a blow at the hero.
static func _act(sim: RefCounted, one: Trooper, step: float, busy: int) -> bool:
	var kind: Dictionary = sim.rules.troop[Trooper.NAMES[one.kind]]
	one.rest -= step * (Holdings.factor(sim, "drive") if one.team == Fighter.THEIRS else 1.0)
	if one.driven > 0.0:
		one.driven -= step
		one.rest -= step * float(sim.rules.drum.haste)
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
				one.rest = float(kind.rest) * sim.rng.randf_range(0.7, 1.4) * float(one.rule.get("rest", 1.0))
			return false
	if one.going_round:
		var way: Vector2 = one.pos.direction_to(one.corner)
		one.dir = way if one.dir.dot(way) < -0.95 else one.dir.lerp(way, 0.16).normalized()
		one.velocity = one.velocity.lerp(way * float(kind.speed) * (1.0 if one.lead == null else Novices.haste(one, 9.0, float(kind.speed))), 0.15)
		if one.pos.distance_squared_to(one.corner) < 1.5:
			_look_round(sim, one)
		return false
	var range_to: float = float(kind.reach) * (Holdings.factor(sim, "sight") if one.kind == Trooper.ARCHER and one.team == Fighter.THEIRS else 1.0)
	var spot: Vector2 = one.pos
	var hold_at: float = 0.0
	if one.target != null:
		spot = one.target.pos
		hold_at = range_to * (0.75 if one.kind == Trooper.ARCHER else 0.8)
	elif one.mentor != null:
		spot = Novices.spot(sim, one)
		hold_at = 0.8
	elif one.team == Fighter.OURS and not sim.front.is_empty() and sim.front.posted:
		spot = one.home
		hold_at = 1.0
	elif one.team == Fighter.OURS:
		spot = (one.lead.pos if one.lead != null else sim.hero.pos if not Fronts.away(sim, one.pos) else Fronts.post(sim, one.pos)) + Vector2(sin(one.slot * 2.4), cos(one.slot * 1.7)) * (4.0 + one.slot * 0.25)
		hold_at = 1.5
	elif one.marching and not sim.front.is_empty():
		spot = Hold.step(sim, one)
	elif one.marching and Fronts.away(sim, one.pos):
		spot = Fronts.post(sim, one.pos)
	elif one.marching:
		spot = sim.hero.pos if sim.ward == null else sim.ward.pos
	else:
		spot = one.home
		hold_at = 1.0
	var apart: Vector2 = spot - one.pos
	var far: float = apart.length()
	var ahead: Vector2 = apart / maxf(far, 0.001)
	if one.target == null and far <= hold_at:
		ahead = Vector2(0, 1) if one.team == Fighter.THEIRS else sim.hero.dir
	if far > 0.3:
		one.dir = ahead if one.dir.dot(ahead) < -0.95 else one.dir.lerp(ahead, 0.16).normalized()
	var wish := Vector2.ZERO
	if one.target != null and far <= range_to:
		var may: bool = one.target != sim.hero or busy < (int(sim.rules.shooters) if one.kind == Trooper.ARCHER else attackers(sim))
		if one.rest <= 0.0 and may:
			one.state = Trooper.WINDUP
			one.time = 0.0
			if _follows(sim, one):
				one.follows = one.target.get_instance_id() if _marked(one.target) else 0
			return one.target == sim.hero
		if far < hold_at:
			wish = -ahead * 0.5
		if one.kind != Trooper.ARCHER:
			wish += ahead.orthogonal() * (0.35 if one.slot % 2 else -0.35)
	elif far > hold_at:
		wish = ahead
		if one.target == sim.hero and one.kind != Trooper.ARCHER and sim.inside >= attackers(sim) and far < STAND_OFF + 0.3:
			# No room yet: keep to the edge of the circle and sidle round it.
			wish = ahead * clampf(far - STAND_OFF, -0.8, 0.3) + ahead.orthogonal() * (0.16 if one.slot % 2 else -0.16)
			one.velocity = one.velocity.lerp(wish * float(kind.speed), 0.15)
			return false
		# Waiting their turn, they ring the hero instead of stacking up on her.
		if one.target == sim.hero and far < 4.5 and one.rest > 0.4 and one.kind != Trooper.ARCHER:
			wish = ahead.orthogonal() * (0.5 if one.slot % 2 else -0.5)
	# A closing ring comes at a run, and friends keep up with a light foot.
	var haste: float = 1.5 if far > 5.0 and one.camp >= 0 and sim.camps[one.camp].sprung else 1.0
	if one.team == Fighter.OURS and one.target == null:
		haste = LightFoot.pace(sim) if one.lead == null else Novices.haste(one, far, float(kind.speed))
	elif one.marching and one.target == null and not sim.front.is_empty():
		haste = float(sim.rules.hold.pace) / float(kind.speed)
	one.velocity = one.velocity.lerp(wish * float(kind.speed) * haste, 0.15)
	return false


static func _land(sim: RefCounted, one: Trooper, kind: Dictionary) -> void:
	if one.target == null:
		return
	if one.kind == Trooper.ARCHER:
		# Loosed in a hurry from a crowd: the further off, the likelier a miss.
		var stray: float = deg_to_rad(float(sim.rules.arrow_stray))
		var aim: Vector2 = one.pos.direction_to(one.target.pos).rotated(sim.rng.randf_range(-stray, stray))
		var ours: bool = one.team == Fighter.OURS
		var range_to: float = float(kind.reach) * (1.0 if ours else Holdings.factor(sim, "sight"))
		var damage: float = float(kind.damage) * sqrt(sim.level)
		if ours:
			damage = one.blow if one.mentor != null else float(sim.rules.company.damage) * float(sim.rules.company.forms.rising_wind.times)
		sim.shots.append({
			"pos": one.pos + aim * 0.7, "prev": one.pos, "dir": aim, "speed": float(sim.rules.arrow_speed), "left": range_to + 5.0,
			"width": 0.5, "hit": {}, "owner": null, "archer": one, "team": one.team, "arrow": true, "struck": [], "damage": damage,
		})
		sim.emit("arrow", {"pos": one.pos})
		return
	if one.pos.distance_to(one.target.pos) > float(kind.reach) + 0.5:
		return
	if one.target is Fighter:
		if one.target.is_hero:
			sim.hurt_hero(float(kind.damage) * sqrt(sim.level), one.dir, 1.0, Trooper.NAMES[one.kind])
		elif one.target == sim.ward:
			Escort.hurt(sim, float(kind.damage) * sqrt(sim.level))
	else:
		var amount: float = float(kind.damage) * 0.6
		if one.team == Fighter.OURS:
			# Those who came down from the halls to help were never drilled.
			amount = one.blow if one.mentor != null else float(sim.rules.ally_damage if one.helper else sim.rules.company.damage)
		var shove: Vector2 = one.dir
		if _charges(sim, one):
			var rule: Dictionary = sim.rules.company.forms.ember_charge
			amount *= float(rule.times)
			shove *= float(rule.push)
			sim.emit("charge", {"pos": one.target.pos})
		one.run_up = 0.0
		one.struck_last = one.target.get_instance_id()
		wound(sim, one.target, follow(sim, one, one.target, amount), shove, 0.0, one)


## The first blow at a new enemy after a run, for those taught Ember Charge.
static func _charges(sim: RefCounted, one: Trooper) -> bool:
	if one.team != Fighter.OURS or not one.drilled() or not sim.rules.company.forms.has("ember_charge"):
		return false
	return one.run_up >= float(sim.rules.company.forms.ember_charge.run) and one.struck_last != one.target.get_instance_id()


## What a blow or an arrow of ours takes off `other`: more from those taught
## Following Thunder if a technique had marked them when it was begun, or has
## since. The mark stays as it is.
static func follow(sim: RefCounted, one: Trooper, other: Trooper, amount: float) -> float:
	if not _follows(sim, one) or not (_marked(other) or one.follows == other.get_instance_id()):
		return amount
	sim.emit("followed", {"pos": other.pos})
	return amount * float(sim.rules.company.forms.following_thunder.times)


static func _follows(sim: RefCounted, one: Trooper) -> bool:
	return one.team == Fighter.OURS and one.drilled() and sim.rules.company.forms.has("following_thunder")


static func _marked(other: RefCounted) -> bool:
	return other.chill > 0.0 or other.burn > 0.0 or other.swept > 0.0


## The fighters a soldier in each cell of the grid could be touching.
static func _bodies(sim: RefCounted) -> Dictionary:
	var found: Dictionary = {}
	for one: Fighter in sim.fighters:
		var room: float = ELBOW + one.radius
		for x in range(floori((one.pos.x - room) / CELL), floori((one.pos.x + room) / CELL) + 1):
			for y in range(floori((one.pos.y - room) / CELL), floori((one.pos.y + room) / CELL) + 1):
				found.get_or_add(Vector2i(x, y), []).append(one)
	return found


## Shoulders neighbours and fighters apart, then takes the step.
static func _jostle(sim: RefCounted, one: Trooper, grid: Dictionary, bodies: Dictionary, step: float) -> void:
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
	for other: Fighter in bodies.get(cell, []):
		var apart: Vector2 = one.pos - other.pos
		var room: float = ELBOW + other.radius
		if absf(apart.x) < room and apart.length() < room and apart != Vector2.ZERO:
			out += apart.normalized() * (room - apart.length()) * 2.0
	one.pos = sim.keep_clear(one.pos + one.velocity * step + out.limit_length(0.8) * 6.0 * step, 0.4)
	var pace: float = one.velocity.length()
	one.stride += pace * step
	# Faster than they circle: a run.
	if one.team == Fighter.OURS and pace > RUN:
		one.run_up += pace * step
