extends RefCounted
## The soldiers who are more than spear or bow: shield-bearers, who must be
## opened before they can be hurt from the front, and drummers, whose beat
## drives those around them until they fall.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

## Ticks between two counts of who stands under a drum.
const BEAT: int = 15


## Gives shields to those of a garrison who stand nearest the way in, and drums
## to the ones furthest from it. Nobody is added.
static func arm(sim: RefCounted, garrison: Array[Trooper], camp: Dictionary) -> void:
	if int(camp.shields) + int(camp.drummers) == 0:
		return
	var gate: Vector2 = camp.pos + (sim.hero.pos - camp.pos).normalized() * float(camp.radius) * 1.4
	var line: Array[Trooper] = garrison.filter(func(one: Trooper) -> bool: return one.kind == Trooper.FOOT)
	line.sort_custom(func(a: Trooper, b: Trooper) -> bool: return a.pos.distance_squared_to(gate) < b.pos.distance_squared_to(gate))
	for index in mini(int(camp.shields), line.size()):
		_become(sim, line[index], Trooper.SHIELD)
	for index in mini(int(camp.drummers), line.size()):
		# Well apart, so that two drums do not fall to one blow.
		_become(sim, line[line.size() - 1 - index * line.size() / 3], Trooper.DRUMMER)


static func _become(sim: RefCounted, one: Trooper, kind: int) -> void:
	one.kind = kind
	var rule: Dictionary = sim.rules.troop[Trooper.NAMES[kind]]
	one.hp = float(rule.hp) * sim.level + float(rule.grit)


## Whether a light blow only rings on this soldier's shield.
static func wards(one: Trooper, by: Fighter, hit: Dictionary) -> bool:
	return one.kind == Trooper.SHIELD and by.move_kind == "light" and not hit.get("element", false) \
		and one.state != Trooper.TUMBLE and one.chill <= 0.0 and one.dir.dot(one.pos.direction_to(by.pos)) > 0.15


## A few times a second: who stands under a beating drum, and whether she does.
static func beat(sim: RefCounted) -> void:
	if sim.ticks % BEAT != 0:
		return
	sim.drummed = false
	if not sim.duel.is_empty():
		return
	var wide: float = float(sim.rules.drum.radius)
	for one: Trooper in sim.troops:
		if not beating(sim, one):
			continue
		for other: Trooper in sim.soldiers_near(one.pos, wide):
			if other.team == one.team and other.kind != Trooper.DRUMMER and other.pos.distance_to(one.pos) <= wide:
				other.driven = BEAT * 1.5 * sim.STEP
		sim.drummed = sim.drummed or sim.hero.pos.distance_to(one.pos) <= wide


static func beating(sim: RefCounted, one: Trooper) -> bool:
	return one.kind == Trooper.DRUMMER and one.state != Trooper.DEAD and one.state != Trooper.TUMBLE and one.camp >= 0 and sim.camps[one.camp].awake


## The drum falls silent, and those who marched to it lose their step.
static func silence(sim: RefCounted, one: Trooper) -> void:
	sim.emit("drum_silenced", {"pos": one.pos})
	for other: Trooper in sim.soldiers_near(one.pos, float(sim.rules.drum.radius)):
		if other.team != one.team or other == one or other.state == Trooper.DEAD:
			continue
		other.driven = 0.0
		other.rest = maxf(other.rest, float(sim.rules.drum.falter))
		if other.state == Trooper.WINDUP:
			other.state = Trooper.WALK


## A drummer keeps behind the lines and backs away from her.
static func drum(sim: RefCounted, one: Trooper) -> void:
	var rule: Dictionary = sim.rules.troop.drummer
	var apart: Vector2 = one.pos - sim.hero.pos
	var far: float = apart.length()
	var home: Vector2 = one.home - one.pos
	var wish := Vector2.ZERO
	if far < float(rule.reach):
		wish = apart / maxf(far, 0.01)
		# At the end of the tether the drummer can only sidle along it.
		if home.length() > float(sim.rules.drum.tether) and wish.dot(home) < 0.0:
			wish = wish.slide(home.normalized())
	elif home.length() > 1.0 and (one.home - sim.hero.pos).length() > float(rule.reach):
		wish = home.normalized()
	one.velocity = one.velocity.lerp(wish * float(rule.speed), 0.15)
	one.dir = one.dir.lerp(-apart / maxf(far, 0.01), 0.1).normalized()
