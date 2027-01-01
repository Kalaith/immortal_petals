extends RefCounted
## One expedition, played in whole ticks without a screen: the disciple the
## player steers, her sisters, the enemy officers, the crowd, the strongholds
## and the commander behind them. The view steers it with `steer` and `press`,
## calls `tick`, reads the state and drains `take_events`. Headless checks play
## it the same way.
##
## The battlefield is flat: x runs east, y (the 3D z) runs south. Camps are
## dictionaries {id, name, pos, radius, troops, hold, archers, taken, awake,
## optional, commander, captain, treasure, clock, alive}.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Shots = preload("res://scripts/rules/battle/shots.gd")
const Openings = preload("res://scripts/rules/battle/openings.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Reactions = preload("res://scripts/rules/battle/reactions.gd")
const Ranks = preload("res://scripts/rules/battle/ranks.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Waves = preload("res://scripts/rules/battle/waves.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Props = preload("res://scripts/rules/battle/props.gd")
const Duelists = preload("res://scripts/rules/battle/duelists.gd")

const STEP: float = 1.0 / 60.0
## The attacks that gather spirit: techniques do not pay for themselves.
const PLAIN_ATTACKS: Array[String] = ["light", "heavy", "dash"]
## Nothing interrupts or hurts her in the middle of these.
const UNBROKEN: Array[String] = ["art", "secret", "finish"]
const SISTER_POWER: float = 0.35
const AIM_REACH: float = 7.0
const SQUARE: float = 4.0

var land: Dictionary = {}
var half := Vector2(50, 60)
var level: float = 1.0
var clock: float = 0.0
var ticks: int = 0
## Who is played now, and who set out (see Calls.change_places).
var hero: Fighter
var leader: String = ""
var commander: Fighter
var fighters: Array[Fighter] = []
var troops: Array[Trooper] = []
var shots: Array[Dictionary] = []
## Rings running out from a great bell (waves.gd).
var waves: Array[Dictionary] = []
## Burning and frozen ground (patches.gd), and how often ours has struck with
## each element.
var patches: Array[Dictionary] = []
var used: Dictionary = {}
## What the strongholds still held do for the enemy (holdings.gd).
var held: Dictionary = {}
## Jars and braziers in the camps (props.gd).
var props: Array[Dictionary] = []
## Elements that met on one body this tick (reactions.gd).
var reacting: Array[Dictionary] = []
var camps: Array[Dictionary] = []
## Rocks and trunks: (x, y, radius).
var obstacles: Array[Vector3] = []
## Rocks and the camps' halls and tents together: all that cannot be walked through.
var solids: Array[Vector3] = []
## The same by square of SQUARE metres, so a body looks only at what is near.
var _solid_squares: Dictionary = {}
## Waking soldiers by Crowd.CELL square, as of the last tick.
var grid: Dictionary = {}
## The duel being fought, or empty, and how many were won (challenge.gd).
var duel: Dictionary = {}
var honour: int = 0
## She stands in the ring of a beating drum (ranks.gd).
var drummed: bool = false
## Enemies on foot inside the open circle about the disciple (Crowd.CIRCLE).
var inside: int = 0
var rng := RandomNumberGenerator.new()
## "", "won" or "lost".
var outcome: String = ""
var kos: int = 0
var officers_beaten: int = 0
var treasures: Array = []
var recruit: String = ""
var streak: int = 0
var streak_left: float = 0.0
var best_streak: int = 0
## battle.* from balance.json, read once.
var rules: Dictionary = {}
var locked: Fighter = null

var _steer := Vector2.ZERO
var _events: Array[Dictionary] = []
var _meet: String = ""
var _meet_stats: Dictionary = {}


func _init(setup: Dictionary) -> void:
	rules = Balance.dict("battle")
	rng.seed = int(setup.seed)
	land = Catalog.territory(setup.territory)
	half = Balance.vec(land.half)
	level = float(land.level)
	_meet = setup.meet
	_meet_stats = setup.meet_stats
	var start: Vector2 = Balance.vec(land.start)
	hero = add_disciple(setup.leader, setup.stats, start)
	hero.is_hero = true
	leader = hero.id
	var place: int = 0
	for sister: Dictionary in setup.sisters:
		place += 1
		add_disciple(sister.id, sister.stats, start + Vector2(-3.0 if place % 2 else 3.0, 2.0))
	for entry: Dictionary in land.strongholds:
		_add_camp(entry, false)
	var seat: Dictionary = land.commander.duplicate()
	seat.merge({"id": "commander", "captain": seat.officer})
	_add_camp(seat, true)
	_place_obstacles(start)
	solids = obstacles.duplicate()
	for camp in camps:
		_add_buildings(camp)
	_square_solids()
	for index in camps.size():
		Crowd.garrison(self, index)
	Holdings.set_out(self)
	Props.stand(self)
	Crowd.muster_allies(self, int(setup.allies), start)


# --- Setting up ---------------------------------------------------------------

func add_disciple(id: String, stats: Dictionary, at: Vector2) -> Fighter:
	var info: Dictionary = Catalog.disciple(id)
	var one := Fighter.new()
	one.id = id
	one.disciple = id
	one.name = info.name
	one.team = Fighter.OURS
	one.info = info
	one.stats = stats
	one.element = info.element
	one.power = float(stats.power)
	one.speed = float(stats.speed)
	one.max_hp = float(stats.hp)
	one.hp = one.max_hp
	one.pos = at
	one.prev = at
	one.awake = true
	fighters.append(one)
	return one


func _add_camp(entry: Dictionary, seat: bool) -> void:
	var index: int = camps.size()
	var at: Vector2 = Balance.vec(entry.pos)
	camps.append({
		"id": entry.id, "name": entry.name, "pos": at, "radius": float(entry.radius), "troops": int(entry.troops),
		# How many must fall before the rest throw down their arms.
		"hold": ceili(int(entry.troops) * float(rules.break_share)), "archers": int(entry.get("archers", 0)),
		"shields": int(entry.get("shields", 0)), "drummers": int(entry.get("drummers", 0)), "taken": false, "awake": false,
		"optional": bool(entry.get("optional", false)), "commander": seat, "captain": null,
		"treasure": entry.get("treasure", ""), "holds": entry.get("holds", ""),
		# A ring garrison waits round its court, then closes on her from all sides.
		"ring": bool(entry.get("ring", false)), "sprung": false, "spurned": false, "honour": false, "full": ceili(int(entry.troops) * float(rules.break_share)),
	})
	if not entry.has("captain"):
		return
	# A disciple already won over does not stand against you a second time.
	var info: Dictionary = Catalog.officer(entry.captain)
	if info.has("disciple") and info.disciple != _meet:
		return
	var one := Fighter.new()
	one.id = info.id
	one.name = info.name
	one.disciple = info.get("disciple", "")
	one.info = info
	one.element = info.element
	one.power = float(info.power)
	one.speed = float(info.speed)
	one.max_hp = float(info.hp)
	one.hp = one.max_hp
	one.poise = float(info.poise)
	one.max_poise = one.poise
	one.radius = 0.6 * float(info.scale)
	one.pos = at
	one.prev = at
	one.home = at
	one.dir = Vector2(0, 1)
	one.camp = index
	one.is_commander = seat
	one.shielded = seat
	camps[index].captain = one
	fighters.append(one)
	if seat:
		commander = one


## The same land always has the same rocks, whatever the battle's seed.
func _place_obstacles(start: Vector2) -> void:
	var ground := RandomNumberGenerator.new()
	ground.seed = hash(land.id)
	for attempt in 90:
		if obstacles.size() >= 16:
			return
		var size: float = ground.randf_range(1.2, 2.8)
		var at := Vector2(ground.randf_range(-half.x + 4.0, half.x - 4.0), ground.randf_range(-half.y + 4.0, half.y - 4.0))
		var clear: bool = at.distance_to(start) > 12.0
		for camp in camps:
			clear = clear and at.distance_to(camp.pos) > float(camp.radius) + size + 2.0
		for other in obstacles:
			clear = clear and at.distance_to(Vector2(other.x, other.y)) > other.z + size + 5.0
		if clear:
			obstacles.append(Vector3(at.x, at.y, size))


## Circles over a camp's buildings, where battle_view's `_build_camp` stands them.
func _add_buildings(camp: Dictionary) -> void:
	var wide: float = camp.radius
	var back: Vector2 = camp.pos + Vector2(0, -wide - 3.5)
	if camp.commander:
		for step: float in [-4.2, 0.0, 4.2]:
			solids.append(Vector3(back.x + step, back.y - 3.0, 3.3))
	elif camp.optional:
		solids.append(Vector3(back.x, back.y, 2.5))
	for side: float in [-1.0, 1.0]:
		solids.append(Vector3(camp.pos.x + side * (wide + 3.0), camp.pos.y - wide * 0.35, 2.0))


# --- Steering -----------------------------------------------------------------

## Where the player pushes, as a battlefield direction of length 0..1.
func steer(towards: Vector2) -> void:
	_steer = towards.limit_length(1.0)


## "light", "heavy", "dodge", "art" or "secret". Pressed a little early, it
## waits for the current attack to open up.
func press(what: String) -> void:
	hero.wanted = what
	hero.wanted_left = float(rules.input_buffer)


## Locks on to the nearest officer in reach, or lets go of the current one.
func toggle_lock() -> void:
	if locked != null:
		locked = null
		return
	var best: float = 26.0
	for one in fighters:
		if one.team != Fighter.OURS and one.standing() and one.pos.distance_to(hero.pos) < best:
			best = one.pos.distance_to(hero.pos)
			locked = one


func take_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = _events
	_events = []
	return out


func emit(kind: String, values: Dictionary = {}) -> void:
	values["kind"] = kind
	_events.append(values)


# --- The tick -----------------------------------------------------------------

func tick() -> void:
	if not outcome.is_empty():
		return
	ticks += 1
	clock += STEP
	if streak_left > 0.0:
		streak_left -= STEP
		if streak_left <= 0.0:
			streak = 0
	_drive_hero()
	Openings.tick(self)
	Duelists.tick(self)
	for one in fighters:
		_move_fighter(one)
	Shots.tick(self)
	Waves.tick(self)
	Props.tick(self)
	Patches.tick(self)
	Reactions.tick(self)
	Challenge.tick(self)
	_hold_camps()
	Crowd.tick(self)
	if locked != null and (not locked.standing() or locked.pos.distance_to(hero.pos) > 32.0):
		locked = null


func _drive_hero() -> void:
	hero.time += STEP
	hero.since_hurt += STEP
	hero.dodge_gap -= STEP
	hero.wanted_left -= STEP
	if hero.wanted_left <= 0.0:
		hero.wanted = ""
	if hero.state != "attack":
		hero.combo_left -= STEP
		if hero.combo_left <= 0.0:
			hero.combo = 0
	if hero.since_hurt > float(rules.heal_seconds) and duel.is_empty():
		hero.hp = minf(hero.hp + hero.max_hp * float(rules.heal_rate) * STEP, hero.max_hp)
	match hero.state:
		"free":
			hero.velocity = _steer * hero.speed * Patches.pace(self)
			if _steer.length() > 0.1:
				hero.dir = _turn(hero.dir, _steer.normalized(), 14.0 * STEP)
			_answer()
		"attack":
			run_move(hero, float(hero.stats.attack_speed))
			if hero.state == "attack" and hero.time >= float(hero.move.chain):
				_answer()
			elif hero.wanted == "dodge" and hero.move_kind in ["light", "heavy"]:
				_answer()
		"dodge":
			hero.velocity = hero.dir * float(rules.dodge_speed) * (1.0 - 0.6 * hero.time / float(rules.dodge_time))
			if hero.time >= float(rules.dodge_time):
				hero.dodge_gap = float(rules.dodge_gap)
				hero.enter("free")
			elif hero.wanted in ["light", "heavy"] and Openings.answer(self):
				hero.wanted = ""
		"bow":
			if hero.time >= float(rules.duel.bow):
				hero.enter("free")
		"hurt":
			hero.velocity = Vector2.ZERO
			if hero.time >= 0.34:
				hero.enter("free")


## Acts on the waiting button press, if it can be acted on now.
func _answer() -> void:
	var wanted: String = hero.wanted
	if Openings.answer(self):
		hero.wanted = ""
		return
	match wanted:
		"dodge":
			if hero.dodge_gap > 0.0:
				return
			if _steer.length() > 0.2:
				hero.dir = _steer.normalized()
			hero.enter("dodge")
			hero.dodge_rewarded = false
			emit("dodge", {"who": hero})
			if float(hero.stats.dodge_burst) > 0.0:
				_strike(hero, {"shape": "circle", "radius": 3.2, "ahead": 0.0, "dmg": 0.6, "push": 1.0, "element": true}, 1.0)
				emit("burst", {"pos": hero.pos, "radius": 3.2, "element": hero.element})
		"light":
			begin_move(hero, hero.info.lights[hero.combo % hero.info.lights.size()], "light")
			hero.combo += 1
		"heavy":
			var depth: int = 0 if hero.combo == 0 else (1 if hero.combo < 3 else 2)
			begin_move(hero, hero.info.heavies[depth], "heavy")
			hero.combo = 0
		"art", "secret":
			if not can_cast(wanted):
				hero.wanted = ""
				emit("refused", {"what": wanted})
				return
			hero.spirit -= cast_cost(wanted)
			begin_move(hero, hero.info[wanted], wanted)
			hero.combo = 0
			emit("cast", {"who": hero, "what": wanted, "name": hero.info[wanted].name})
		_:
			return
	hero.wanted = ""


func cast_cost(what: String) -> float:
	var cost: float = float(hero.info[what].cost)
	return cost + (float(hero.stats.art_cost) if what == "art" else 0.0)


## The secret art opens at Foundation Establishment.
func can_cast(what: String) -> bool:
	return hero.spirit >= cast_cost(what) and (what != "secret" or int(hero.stats.realm) >= 1)


# --- Attacks ------------------------------------------------------------------

## Starts an attack, turned towards whoever it is most likely meant for.
func begin_move(one: Fighter, move: Dictionary, kind: String) -> void:
	one.move = move
	one.move_kind = kind
	one.next_hit = 0
	one.swings += 1
	one.enter("attack")
	if one.is_hero:
		if _steer.length() > 0.2:
			one.dir = _steer.normalized()
		var mark: Variant = _aim()
		if mark != null:
			one.dir = one.pos.direction_to(mark)
	emit("swing", {"who": one, "move": move, "what": kind})


func _aim() -> Variant:
	if locked != null and locked.pos.distance_to(hero.pos) > 0.1:
		return locked.pos
	if not duel.is_empty() and duel.captain.pos.distance_to(hero.pos) <= AIM_REACH:
		return duel.captain.pos
	var found: Variant = null
	var best: float = AIM_REACH
	for one in fighters:
		if one.team == Fighter.OURS or not one.standing():
			continue
		var score: float = _aim_score(one.pos) - 2.0
		if score < best:
			best = score
			found = one.pos
	for one in troops:
		if one.team == Fighter.OURS or one.state == Trooper.DEAD:
			continue
		var score: float = _aim_score(one.pos)
		if score < best:
			best = score
			found = one.pos
	return found


func _aim_score(at: Vector2) -> float:
	var apart: Vector2 = at - hero.pos
	var far: float = apart.length()
	if far > AIM_REACH or far < 0.05 or absf(hero.dir.angle_to(apart)) > 1.3:
		return 1000.0
	return far + absf(hero.dir.angle_to(apart)) * 2.5


## Carries an attack forward: the step into it, then each hit in its turn.
func run_move(one: Fighter, rate: float) -> void:
	# `time` already moved one tick; a faster fighter's moves more.
	one.time += STEP * (rate - 1.0)
	var hits: Array = one.move.hits
	var last: float = maxf(float(hits[hits.size() - 1].at), 0.1)
	one.velocity = one.dir * float(one.move.step) / last * rate if one.time < last else Vector2.ZERO
	while one.next_hit < hits.size() and one.time >= float(hits[one.next_hit].at):
		var hit: Dictionary = hits[one.next_hit]
		one.next_hit += 1
		var reach: float = 1.0
		if one.team == Fighter.OURS and one.move_kind in ["art", "secret"]:
			reach = float(one.stats.art_reach)
		emit("release", {"who": one, "hit": hit, "what": one.move_kind, "reach": reach, "pose": one.move.pose})
		if one.team == Fighter.OURS and one.move_kind in UNBROKEN:
			Shots.clear(self, one, hit, reach)
		if hit.shape == "bolt":
			Shots.loose(self, one, hit)
		elif hit.shape == "wave":
			Waves.ring(self, one, hit)
		else:
			_strike(one, hit, reach)
			Patches.sweep(self, one, hit, reach)
			Props.sweep(self, one, hit, reach)
		Patches.leave(self, one, hit)
	if one.time >= float(one.move.t):
		one.velocity = Vector2.ZERO
		one.combo_left = float(rules.combo_window)
		one.rest = float(one.move.get("rest", 0.3))
		one.enter("free")


## One blow landing around `one`, on everyone it covers.
func _strike(one: Fighter, hit: Dictionary, reach: float) -> void:
	var middle: Vector2 = one.pos + one.dir * float(hit.get("ahead", 0.0))
	var gained: float = 0.0
	for other in fighters:
		if other.team != one.team and other.standing() and covers(hit, one.pos, one.dir, other.pos, other.radius, reach):
			if hurt_fighter(other, one, hit, middle):
				gained += float(rules.spirit_officer)
	var struck: Array[Trooper] = []
	for other in troops:
		if other.team != one.team and other.state != Trooper.DEAD and covers(hit, one.pos, one.dir, other.pos, 0.4, reach):
			struck.append(other)
	if not struck.is_empty() and Challenge.spares(self, one):
		struck.clear()
	# A blow spends itself on the nearest few; those behind them only reel.
	var bodies: int = int(rules.blow_bodies.get(one.move_kind, rules.blow_bodies.light))
	if struck.size() > bodies:
		struck.sort_custom(func(a: Trooper, b: Trooper) -> bool: return a.pos.distance_squared_to(one.pos) < b.pos.distance_squared_to(one.pos))
	for index in struck.size():
		if not hurt_trooper(struck[index], one, hit, middle, 1.0 if index < bodies else float(rules.blow_glance)):
			continue
		gained += float(rules.spirit_troop)
	_reward(one, gained)


func _reward(one: Fighter, gained: float) -> void:
	if gained <= 0.0 or not one.is_hero:
		return
	if one.move_kind in PLAIN_ATTACKS:
		add_spirit(minf(gained, float(rules.spirit_strike_cap)))
	if duel.is_empty():
		one.hp = minf(one.hp + one.max_hp * float(one.stats.lifesteal), one.max_hp)


func add_spirit(amount: float) -> void:
	hero.spirit = minf(hero.spirit + amount * float(hero.stats.spirit_gain), float(rules.spirit_max))


## Whether a blow's shape, thrown from `from` along `dir`, covers a body.
static func covers(hit: Dictionary, from: Vector2, dir: Vector2, at: Vector2, body: float, reach: float = 1.0) -> bool:
	var apart: Vector2 = at - from
	match hit.shape:
		"arc":
			var far: float = apart.length()
			return far <= float(hit.range) * reach + body and (far < 0.9 or absf(dir.angle_to(apart)) <= deg_to_rad(float(hit.angle)) * 0.5)
		"line":
			var along: float = apart.dot(dir)
			# A lunge that carries her through also cuts what she has passed.
			return along > -0.6 - float(hit.get("back", 0.0)) and along <= float(hit.range) * reach + body and absf(apart.cross(dir)) <= float(hit.width) * 0.5 * reach + body
		"circle":
			return at.distance_to(from + dir * float(hit.ahead)) <= float(hit.radius) * reach + body
	return false


## Damage from one fighter's blow to another. False when it did not land.
func hurt_fighter(other: Fighter, by: Fighter, hit: Dictionary, middle: Vector2) -> bool:
	if other.team == Fighter.OURS and not other.is_hero or Challenge.watches(self, other):
		return false
	if other.is_hero:
		return hurt_hero(by.power * float(hit.dmg), other.pos - middle, float(hit.push))
	if other.shielded:
		emit("blocked", {"who": other})
		return false
	var amount: float = by.power * float(hit.dmg) * Calls.strength(self, by, false) * rng.randf_range(0.92, 1.08)
	if by.team == Fighter.OURS and other.afflicted():
		amount *= float(by.stats.vs_afflicted)
	if hit.get("element", false):
		_afflict(other, by)
	other.awake = true
	other.push += (other.pos - middle).normalized() * float(hit.push) * 0.35
	if other.state not in ["stunned", "thrown", "turning"] and by.is_hero:
		other.poise -= float(hit.dmg) * 14.0 / Holdings.factor(self, "guard")
		if other.poise <= 0.0:
			other.poise = other.max_poise
			other.enter("stunned")
			other.velocity = Vector2.ZERO
			emit("stunned", {"who": other})
	emit("hit", {"pos": other.pos, "amount": amount, "who": other, "by": by, "element": by.element if hit.get("element", false) else "none", "big": float(hit.dmg) >= 1.6})
	_wound_officer(other, amount)
	return true


func _wound_officer(other: Fighter, amount: float) -> void:
	other.hp -= amount
	if other.hp > 0.0 or not other.standing():
		return
	other.hp = 0.0
	other.velocity = Vector2.ZERO
	other.chill = 0.0
	other.burn = 0.0
	officers_beaten += 1
	if bool(other.info.get("yields", false)):
		other.enter("yielded")
		recruit = other.disciple
		emit("yielded", {"who": other})
	else:
		other.enter("down")
		emit("beaten", {"who": other})
	if other.is_commander:
		patches.clear()
		_finish("won")


## Damage to the played disciple. Dodging through a blow rewards spirit.
func hurt_hero(amount: float, away: Vector2, shove: float) -> bool:
	if not hero.standing() or not outcome.is_empty():
		return false
	if hero.state == "dodge" and hero.time < float(rules.dodge_safe):
		if not hero.dodge_rewarded:
			hero.dodge_rewarded = true
			add_spirit(float(rules.spirit_perfect))
			emit("perfect", {"pos": hero.pos})
		return false
	if hero.state == "attack" and hero.move_kind in UNBROKEN:
		return false
	hero.hp -= amount
	hero.since_hurt = 0.0
	emit("hurt", {"amount": amount, "pos": hero.pos, "big": shove >= 5.0})
	if hero.hp <= 0.0:
		hero.hp = 0.0
		hero.velocity = Vector2.ZERO
		hero.enter("down")
		_finish("lost")
	elif shove >= 5.0 and hero.state != "hurt":
		hero.push += away.normalized() * shove * 0.8
		hero.combo = 0
		hero.enter("hurt")
	return true


## Damage to a soldier. False when it only rang on a shield.
func hurt_trooper(other: Trooper, by: Fighter, hit: Dictionary, middle: Vector2, share: float = 1.0) -> bool:
	if Ranks.wards(other, by, hit):
		other.push_back(by.pos)
		emit("warded", {"pos": other.pos, "by": by})
		return false
	var amount: float = by.power * float(hit.dmg) * share
	if by.team == Fighter.OURS:
		amount *= Calls.strength(self, by, true)
		if other.chill > 0.0 or other.burn > 0.0:
			amount *= float(by.stats.vs_afflicted)
	var away: Vector2 = (other.pos - middle).normalized()
	if away == Vector2.ZERO:
		away = by.dir
	var shove: Vector2 = away * float(hit.push)
	if hit.get("element", false):
		if by.element == "wind" and float(hit.push) < 2.0:
			shove = (middle - other.pos) * float(rules.wind.pull)
		_afflict(other, by)
	var big: bool = float(hit.dmg) >= 1.6
	emit("hit", {"pos": other.pos, "amount": amount, "who": null, "by": by, "element": by.element if hit.get("element", false) else "none", "big": big})
	Crowd.wound(self, other, amount, shove, float(hit.get("lift", 0.0)), by)
	return true


## Leaves the attacker's element on `other` (a fighter or a trooper).
func _afflict(other: RefCounted, by: Fighter) -> void:
	if by.team != Fighter.OURS:
		return
	used[by.element] = int(used.get(by.element, 0)) + 1
	if Reactions.meet(self, other, by):
		return
	match by.element:
		"frost":
			other.chill = float(rules.frost.seconds) * float(by.stats.element_time)
		"fire":
			other.burn = float(rules.fire.seconds) * float(by.stats.element_time)
			other.burn_rate = by.power * float(rules.fire.share) * float(by.stats.element_power)


func count_ko(by: RefCounted, at: Vector2) -> void:
	kos += 1
	if by == hero:
		streak += 1
		streak_left = 3.0
		best_streak = maxi(best_streak, streak)
	emit("ko", {"pos": at, "hero": by == hero})


# --- Bodies -------------------------------------------------------------------

func _move_fighter(one: Fighter) -> void:
	one.prev = one.pos
	if one.burn > 0.0 and one.standing():
		one.burn -= STEP
		_wound_officer(one, one.burn_rate * STEP)
	one.chill = maxf(one.chill - STEP, 0.0)
	var pace: float = float(rules.frost.slow) if one.chill > 0.0 else 1.0
	one.pos += (one.velocity * pace + one.push) * STEP
	one.push = one.push.move_toward(Vector2.ZERO, 40.0 * STEP)
	one.pos = keep_clear(one.pos, one.radius)


## `at` moved out of rocks and buildings and back inside the battlefield.
func keep_clear(at: Vector2, body: float) -> Vector2:
	for rock: Vector3 in _solid_squares.get(Vector2i((at / SQUARE).floor()), []):
		var middle := Vector2(rock.x, rock.y)
		var gap: float = rock.z + body
		if absf(at.x - rock.x) < gap and at.distance_squared_to(middle) < gap * gap:
			at = middle + (at - middle).normalized() * gap if at != middle else middle + Vector2(gap, 0)
	return at.clamp(-half, half)


func _square_solids() -> void:
	for solid in solids:
		var reach: float = solid.z + 1.5
		for x in range(floori((solid.x - reach) / SQUARE), floori((solid.x + reach) / SQUARE) + 1):
			for y in range(floori((solid.y - reach) / SQUARE), floori((solid.y + reach) / SQUARE) + 1):
				_solid_squares.get_or_add(Vector2i(x, y), []).append(solid)


## Waking soldiers of both sides who may be within `reach` of a spot.
func soldiers_near(at: Vector2, reach: float) -> Array:
	var found: Array = []
	for x in range(floori((at.x - reach) / Crowd.CELL), floori((at.x + reach) / Crowd.CELL) + 1):
		for y in range(floori((at.y - reach) / Crowd.CELL), floori((at.y + reach) / Crowd.CELL) + 1):
			found.append_array(grid.get(Vector2i(x, y), []))
	return found


static func _turn(from: Vector2, to: Vector2, most: float) -> Vector2:
	return from.rotated(clampf(from.angle_to(to), -most, most)).normalized()


# --- Strongholds --------------------------------------------------------------

func camps_left() -> int:
	var left: int = 0
	for camp in camps:
		if not camp.taken and not camp.optional and not camp.commander:
			left += 1
	return left


func _hold_camps() -> void:
	for index in camps.size():
		var camp: Dictionary = camps[index]
		if camp.taken:
			continue
		if not camp.awake:
			if hero.pos.distance_to(camp.pos) < float(rules.wake_distance) + float(camp.radius):
				camp.awake = true
				emit("camp_seen", {"camp": index})
			continue
		if camp.ring and not camp.sprung and duel.is_empty() and not camp.honour and (hero.pos.distance_to(camp.pos) < float(camp.radius) * 0.5 or int(camp.hold) < int(camp.full)):
			camp.sprung = true
			for one in troops:
				if one.camp == index and one.state != Trooper.DEAD:
					one.target = hero
					# A breath to see what she has walked into.
					one.rest = rng.randf_range(2.0, 4.5)
			emit("ringed", {"camp": index})
		var captain: Fighter = camp.captain
		if not camp.commander and int(camp.hold) <= 0 and (captain == null or not captain.standing()):
			_take_camp(index)


func _take_camp(index: int) -> void:
	var camp: Dictionary = camps[index]
	camp.taken = true
	Crowd.rout(self, index)
	hero.hp = minf(hero.hp + hero.max_hp * float(rules.capture_heal), hero.max_hp)
	add_spirit(25.0)
	# More of the sect come in from the near edge of the field.
	Crowd.muster_allies(self, int(rules.capture_allies), Vector2(half.x * (1.0 if camp.pos.x > 0.0 else -1.0), camp.pos.y))
	Crowd.muster_allies(self, Holdings.lift(self, camp), camp.pos + Vector2(0, -float(camp.radius) * 0.6))
	emit("captured", {"camp": index})
	if not str(camp.treasure).is_empty():
		treasures.append(camp.treasure)
	var plan: Dictionary = land.get("recruit", {})
	if not _meet.is_empty() and plan.get("how") == "rescue" and plan.stronghold == camp.id:
		recruit = _meet
		emit("rescued", {"who": add_disciple(_meet, _meet_stats, camp.pos + Vector2(0, -float(camp.radius)))})
	if camps_left() == 0 and commander.shielded:
		commander.shielded = false
		# She gathers herself before the last duel.
		hero.hp = minf(hero.hp + hero.max_hp * float(rules.last_camp_heal), hero.max_hp)
		emit("shield_down", {"who": commander})


func _finish(how: String) -> void:
	if outcome.is_empty():
		outcome = how
		emit(how)


## What the campaign needs to know (run.gd `finish_battle`).
func result() -> Dictionary:
	return {
		"territory": land.id, "leader": leader, "won": outcome == "won", "kos": kos, "officers": officers_beaten,
		"treasures": treasures.duplicate(), "recruit": recruit if outcome == "won" else "",
		"seconds": clock, "best_streak": best_streak, "honour": honour,
	}


## Soldiers point at each other; let them all go when the battle is over.
func release() -> void:
	for one in troops:
		one.target = null
		one.thrown_by = null
	for one in fighters:
		one.quarry = null
	grid = {}
	troops.clear()
	shots.clear()
	reacting.clear()
	waves.clear()
	patches.clear()
	props.clear()
	duel = {}
	for camp in camps:
		camp.captain = null
	fighters.clear()
	_events.clear()
