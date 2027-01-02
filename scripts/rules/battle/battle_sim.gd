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
const Vents = preload("res://scripts/rules/battle/vents.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")
const Patches = preload("res://scripts/rules/battle/patches.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Props = preload("res://scripts/rules/battle/props.gd")
const Layout = preload("res://scripts/rules/battle/layout.gd")
const Tribulation = preload("res://scripts/rules/battle/tribulation.gd")
const Wounds = preload("res://scripts/rules/battle/wounds.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Camps = preload("res://scripts/rules/battle/camps.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const LightFoot = preload("res://scripts/rules/battle/light_foot.gd")
const Footwork = preload("res://scripts/rules/battle/footwork.gd")
const Rise = preload("res://scripts/rules/battle/rise.gd")
const Finds = preload("res://scripts/rules/battle/finds.gd")
const Bloom = preload("res://scripts/rules/battle/bloom.gd")
const Aim = preload("res://scripts/rules/battle/aim.gd")
const Flask = preload("res://scripts/rules/battle/flask.gd")
const Remedies = preload("res://scripts/rules/battle/remedies.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Duelists = preload("res://scripts/rules/battle/duelists.gd")
const Edges = preload("res://scripts/rules/edges.gd")
const Training = preload("res://scripts/rules/training.gd")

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
## Vows taken for this expedition, and what the optional camp holds on a return
## (rules/returns.gd): "" the first time.
var vows: Array = []
var returns: String = ""
var cache: bool = false
## The flask they carry, or empty (flask.gd).
var flask: Dictionary = {}
## Medicine lying in the camps that fell (remedies.gd).
var remedies: Array[Dictionary] = []
var commander: Fighter
var fighters: Array[Fighter] = []
var troops: Array[Trooper] = []
var shots: Array[Dictionary] = []
## Rings running out from a great bell (waves.gd).
var waves: Array[Dictionary] = []
## Burning and frozen ground (patches.gd), and how often ours has struck with
## each element.
var patches: Array[Dictionary] = []
## Holes that breathe fire (vents.gd).
var vents: Array[Dictionary] = []
## The wind over a land of bridges (gust.gd).
var air: Dictionary = {}
## Bells that hold a village, and its people who are out of the fight (bells.gd).
var bells: Array[Dictionary] = []
var folk: Array[Trooper] = []
var friends: Array[Dictionary] = []  ## Bands from lands she has helped (friends.gd).
var used: Dictionary = {}
## What the strongholds still held do for the enemy (holdings.gd).
var held: Dictionary = {}
## Jars and braziers in the camps (props.gd).
var props: Array[Dictionary] = []
## The tribulation under way, or empty in a battle, the lightning still to fall,
## and how wide the summit is (tribulation.gd).
var trial: Dictionary = {}
var strikes: Array[Dictionary] = []
var summit: float = 0.0
## Health she has lost to each source (wounds.gd).
var wounds: Dictionary = {}
## Elements that met on one body this tick (reactions.gd).
var reacting: Array[Dictionary] = []
var camps: Array[Dictionary] = []
## Which ground is open (ground.gd), or null when all of it is.
var ground: Ground = null
## What waits at the ends of blind roads, and what she has picked up (finds.gd).
var finds: Array[Dictionary] = []
var found: Dictionary = {}
## The last stronghold taken, and whether she has been carried back to one (rise.gd).
var refuge: int = -1
var risen: bool = false
## Gates across the roads: {pos, dir, width, opens, open, bar} (posts.gd).
var gates: Array[Dictionary] = []
## The way round what is shut, one place for each camp; null without `ground`.
var ways: Ways = null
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
## Juniors held in this land, {id, camp}, and those set free -> who led then.
var juniors: Array = []
var freed: Dictionary = {}
## Juniors who came along, as juniors.gd `travelling` gives them.
## Those of ours who go by different roads (companies.gd).
var companies: Array = []
var squad: Array = []
var novices: Array = []
var way_home: RefCounted = null  ## The way back to the start, for those of them who are hurt (peril.gd).
var streak: int = 0
var streak_left: float = 0.0
var best_streak: int = 0
## The next bloom gathering, and whether one is waiting to be spent (bloom.gd).
var petals: float = 0.0
var bloom: bool = false
## Where a commander who runs has got to (jobs.gd); empty in every other battle.
var chase: Dictionary = {}
## Whoever is being brought across, and how far they have come (escort.gd).
var ward: Fighter = null
## A climb of duels, or empty (ladder.gd).
var climb: Dictionary = {}
var way: Dictionary = {}
## A road being held, or empty (hold.gd); captains beaten in duels before now, and in this battle.
var front: Dictionary = {}
## The two sides of a field cut in two, or empty (fronts.gd).
var sides: Array[Dictionary] = []
var bowed: Array = []
var beaten_fairly: Array = []
## battle.* from balance.json, read once, and our soldiers as trained (`company`).
var rules: Dictionary = {}
var locked: Fighter = null

var _steer := Vector2.ZERO
var _events: Array[Dictionary] = []
var _meet: String = ""
var _meet_stats: Dictionary = {}


func _init(setup: Dictionary) -> void:
	rules = Training.equip(Balance.dict("battle"), int(setup.get("training", 0)), setup.get("forms", []))
	rng.seed = int(setup.seed)
	# Checks bring a land of their own.
	land = setup.get("land", Catalog.territory(setup.territory))
	half = Balance.vec(land.half)
	level = float(land.level)
	_meet = setup.meet
	_meet_stats = setup.meet_stats
	vows = setup.get("vows", [])
	returns = setup.get("returns", "")
	bowed = setup.get("bowed", [])
	juniors = setup.get("juniors", [])
	squad = setup.get("squad", [])
	var start: Vector2 = Balance.vec(land.start)
	hero = add_disciple(setup.leader, setup.stats, start)
	hero.is_hero = true
	leader = hero.id
	if vows.has("wounded"):
		hero.max_hp *= float(rules.vow_health)
		hero.hp = hero.max_hp
	var place: int = 0
	for sister: Dictionary in setup.sisters:
		place += 1
		add_disciple(sister.id, sister.stats, start + Vector2(-3.0 if place % 2 else 3.0, 2.0))
	if land.has("trial"):
		summit = half.x
		Tribulation.set_out(self)
		return
	ground = Ground.of(land)
	for entry: Dictionary in land.strongholds:
		Layout.add_camp(self, entry)
	for entry: Dictionary in land.get("outposts", []):
		Layout.add_camp(self, entry, "outpost")
	Layout.add_bands(self)
	var seat: Dictionary = land.commander.duplicate()
	seat.merge({"id": "commander", "captain": seat.officer})
	Layout.add_camp(self, seat, "seat")
	Layout.place_obstacles(self, start)
	solids = obstacles.duplicate()
	for camp in camps:
		Layout.add_buildings(self, camp)
	Layout.add_sights(self)
	Finds.stand(self)
	Bells.stand(self)
	Vents.Gust.stand(self)
	_square_solids()
	if ground != null:
		Posts.shut_gates(self)
		var spots: Array[Vector2] = []
		spots.assign(camps.map(func(camp: Dictionary) -> Vector2: return camp.pos))
		ways = Ways.new(ground, spots, start, camps.find_custom(func(camp: Dictionary) -> bool: return camp.kind == "band"))
	for index in camps.size():
		Crowd.garrison(self, index)
	Bells.gather(self)
	Jobs.set_out(self)
	Holdings.set_out(self)
	Props.stand(self)
	Vents.stand(self)
	Hold.set_out(self, setup)
	Flask.set_out(self, setup)
	Camps.Friends.set_out(self, setup, start)
	Jobs.Fronts.set_out(self)
	Calls.Companies.set_out(self, int(setup.get("companies", 1)))


# --- Setting up ---------------------------------------------------------------

func add_disciple(id: String, stats: Dictionary, at: Vector2) -> Fighter:
	var info: Dictionary = Catalog.disciple(id)
	var one := Fighter.new()
	one.id = id
	one.disciple = id
	one.name = info.name
	one.team = Fighter.OURS
	one.info = Edges.sharpen(info, stats.get("edge", ""))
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
	Bloom.tick(self)
	_drive_hero()
	Openings.tick(self)
	if ways != null:
		ways.tick(hero.pos)
	Duelists.tick(self)
	for one in fighters:
		_move_fighter(one)
	Shots.tick(self)
	Waves.tick(self)
	Props.tick(self)
	Patches.tick(self)
	Vents.tick(self)
	Vents.Gust.tick(self)
	Reactions.tick(self)
	Challenge.tick(self)
	Tribulation.tick(self)
	Camps.tick(self)
	Jobs.tick(self)
	Calls.Companies.tick(self)
	Finds.tick(self)
	Crowd.tick(self)
	Bells.tick(self)
	Remedies.tick(self)
	Flask.tick(self)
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
	LightFoot.tick(self)
	match hero.state:
		"down":
			Rise.tick(self)
		"free":
			Footwork.run(self, _steer * hero.speed * Patches.pace(self) * LightFoot.pace(self))
			_answer()
		"attack":
			run_move(hero, float(hero.stats.attack_speed))
			Footwork.through_blow(self, _steer)
			if hero.state == "attack" and hero.time >= float(hero.move.chain):
				_answer()
			elif hero.wanted == "dodge" and hero.move_kind in ["light", "heavy"]:
				_answer()
		"dodge":
			Footwork.through_dodge(self, _steer)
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
			var bloomed: bool = Bloom.spend(self, wanted)
			begin_move(hero, hero.info[wanted], wanted)
			hero.bloomed = bloomed
			hero.combo = 0
			emit("cast", {"who": hero, "what": wanted, "name": hero.info[wanted].name})
		_:
			return
	hero.wanted = ""


func cast_cost(what: String) -> float:
	if what == "art" and bloom:
		return 0.0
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
	one.bloomed = false
	one.next_hit = 0
	one.swings += 1
	one.enter("attack")
	if one.is_hero:
		if _steer.length() > 0.2:
			one.dir = _steer.normalized()
		var mark: Variant = Aim.find(self)
		if mark != null:
			one.dir = one.pos.direction_to(mark)
	emit("swing", {"who": one, "move": move, "what": kind})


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
			reach = float(one.stats.art_reach) * (float(rules.bloom.reach) if one.bloomed else 1.0)
		emit("release", {"who": one, "hit": hit, "what": one.move_kind, "reach": reach, "pose": one.move.pose})
		if one.team == Fighter.OURS and one.move_kind in UNBROKEN:
			Shots.clear(self, one, hit, reach)
		if hit.shape == "bolt":
			Shots.loose(self, one, hit)
		elif hit.shape in ["wave", "stroke"]:
			Waves.ring(self, one, hit)
		else:
			Calls.Pairs.strike(self, one, hit, reach)
			Patches.sweep(self, one, hit, reach)
			Props.sweep(self, one, hit, reach)
			Bells.sweep(self, one, hit, reach)
		Patches.leave(self, one, hit)
		Vents.answer(self, one, hit)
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
	var bodies: int = int(hit.get("bodies", rules.blow_bodies.get(one.move_kind, rules.blow_bodies.light)))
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
		if Patches.under(self, hero.pos).get("element") != "ink":
			add_spirit(minf(gained, float(rules.spirit_strike_cap)))
	if duel.is_empty():
		heal(float(one.stats.lifesteal))


## Gives back a share of her health, unless she has vowed to do without.
func heal(share: float) -> void:
	if not vows.has("unhealed"):
		hero.hp = minf(hero.hp + hero.max_hp * share, hero.max_hp)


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
		var landed: bool = hurt_hero(by.power * float(hit.dmg), other.pos - middle, float(hit.push), by.id)
		if landed:
			Bells.tithe(self, by, hit)
		return landed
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
		other.poise -= float(hit.dmg) * 14.0 * float(hit.get("guard", 1.0)) / Holdings.factor(self, "guard")
		if other.poise <= 0.0:
			other.poise = other.max_poise
			other.enter("stunned")
			other.velocity = Vector2.ZERO
			emit("stunned", {"who": other})
	emit("hit", {"pos": other.pos, "amount": amount, "who": other, "by": by, "element": by.element if hit.get("element", false) else "none", "big": float(hit.dmg) >= 1.6})
	_wound_officer(other, amount)
	return true


func _wound_officer(other: Fighter, amount: float) -> void:
	other.hp -= Tribulation.most(self, other, amount)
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
		Duelists.Struck.over(self)
		if Jobs.won_by_commander(self):
			_finish("won")


## Damage to the played disciple, from a source of wounds.gd. Dodging through a
## blow rewards spirit.
func hurt_hero(amount: float, away: Vector2, shove: float, source: String) -> bool:
	if not hero.standing() or not outcome.is_empty():
		return false
	if hero.state == "dodge" and hero.time < float(rules.dodge_safe):
		if not hero.dodge_rewarded:
			hero.dodge_rewarded = true
			add_spirit(float(rules.spirit_perfect))
			Bloom.keep(self)
			emit("perfect", {"pos": hero.pos})
		return false
	if hero.state == "attack" and hero.move_kind in UNBROKEN:
		return false
	Wounds.add(self, source, amount)
	hero.hp -= amount
	hero.since_hurt = 0.0
	if shove >= 5.0:
		Bloom.scatter(self)
	emit("hurt", {"amount": amount, "pos": hero.pos, "big": shove >= 5.0})
	if hero.hp <= 0.0:
		hero.hp = 0.0
		hero.velocity = Vector2.ZERO
		hero.enter("down")
		if Rise.may(self):
			Rise.fall(self)
		else:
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
	if hit.has("gather"):
		shove = (middle - other.pos).limit_length(1.0) * float(hit.gather)
	var big: bool = float(hit.dmg) >= 1.6
	emit("hit", {"pos": other.pos, "amount": amount if other.kind != Trooper.VILLAGER else 0.0, "who": null, "by": by, "element": by.element if hit.get("element", false) else "none", "big": big})
	Crowd.wound(self, other, amount, shove, float(hit.get("lift", 0.0)), by)
	if hit.has("daze"):
		other.rest = maxf(other.rest, float(hit.daze))
	# There is nothing to be had from a villager.
	return other.kind != Trooper.VILLAGER


## Leaves the attacker's element on `other` (a fighter or a trooper).
func _afflict(other: RefCounted, by: Fighter) -> void:
	if by.team != Fighter.OURS:
		return
	used[by.element] = int(used.get(by.element, 0)) + 1
	if Reactions.meet(self, other, by):
		return
	match by.element:
		"wind":
			other.swept = float(rules.wind.seconds) * float(by.stats.element_time)
		"thunder":
			if float(by.stats.charges) > 0.0:
				other.swept = float(rules.wind.seconds)
		"frost":
			other.chill = float(rules.frost.seconds) * float(by.stats.element_time)
		"fire":
			other.burn = float(rules.fire.seconds) * float(by.stats.element_time)
			other.burn_rate = by.power * float(rules.fire.share) * float(by.stats.element_power)


func count_ko(by: RefCounted, at: Vector2) -> void:
	kos += 1
	if by == hero:
		Bloom.count(self)
	emit("ko", {"pos": at, "hero": by == hero})


# --- Bodies -------------------------------------------------------------------

func _move_fighter(one: Fighter) -> void:
	one.prev = one.pos
	if one.burn > 0.0 and one.standing():
		one.burn -= STEP
		_wound_officer(one, one.burn_rate * STEP)
	one.chill = maxf(one.chill - STEP, 0.0)
	one.swept = maxf(one.swept - STEP, 0.0)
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
	if ground != null:
		at = ground.hold(at, body)
	return at.limit_length(summit) if summit > 0.0 else at.clamp(-half, half)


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
		if not camp.taken and not camp.optional and camp.kind == "stronghold":
			left += 1
	return left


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
		"vows": vows.duplicate(), "cache": cache, "found": found.duplicate(), "juniors": freed.duplicate(), "hurt": Crowd.Peril.outcomes(self), "served": squad.map(func(one: Dictionary) -> String: return one.id), "bowed": beaten_fairly.duplicate(), "wounds": Jobs.lost_by(self) if outcome == "lost" and hero.standing() else wounds.duplicate(),
	}


## Soldiers point at each other; let them all go when the battle is over.
func release() -> void:
	for one in troops:
		one.target = null
		one.thrown_by = null
		one.mentor = null
		one.lead = null
	for one in fighters:
		one.quarry = null
		one.lead = null
	companies.clear()
	grid = {}
	troops.clear()
	novices.clear()
	folk.clear()
	shots.clear()
	reacting.clear()
	waves.clear()
	patches.clear()
	props.clear()
	strikes.clear()
	trial = {}
	duel = {}
	for camp in camps:
		camp.captain = null
	fighters.clear()
	_events.clear()
