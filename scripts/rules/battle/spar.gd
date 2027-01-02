extends RefCounted
## A friendly bout in the training yard, for practice: one disciple is played,
## another stands against her with her own weapon, moves, element and dao. It
## is a climb (ladder.gd) of one court with nobody watching, in the small yard
## of balance.json `spar`. It is over once the other's guard breaks, or once
## she who is played has little health left. Her spirit comes back by itself.
##
## Nothing is taken from the campaign but a look at it: `setup` reads the
## roster, brings its own seed, and the result is never taken home.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")

## What an opponent makes of a disciple's moves: a light blow, a whirl, a heavy
## one, the third heavy, the blow out of a dodge and the technique.
const MOVES: Array = [["lights", 0, "light"], ["lights", -1, "light"], ["heavies", 0, "heavy"], ["heavies", 2, "heavy"], ["dash", -1, "light"], ["art", -1, "art"]]


## Who may step into the ring: everyone of the sect who is well.
static func able(run: RefCounted) -> Array:
	return run.roster.keys()


static func setup(run: RefCounted, leader: String, foe: String, seed_value: int) -> Dictionary:
	var mine: Dictionary = run.stats(leader)
	var land: Dictionary = Balance.dict("spar.land").duplicate(true)
	land["spar"] = true
	land["commander"].merge({"officer": foe, "info": opponent(foe, run.stats(foe), mine, Balance.dict("spar")), "stats": run.stats(foe)})
	return {
		"territory": land.id, "land": land, "leader": leader, "stats": mine, "sisters": [], "allies": 0,
		"meet": foe, "meet_stats": {}, "seed": seed_value,
	}


## A disciple as an officer to be fought, by the numbers of `rule`. Her blows are
## weighed against the health of `against`, the stats of who faces her, so that
## no bout is over at the first of them; and where the rule says how many `blows`
## of an even fighter she stands at most, against her strength.
static func opponent(id: String, stats: Dictionary, against: Dictionary, rule: Dictionary) -> Dictionary:
	var info: Dictionary = Catalog.disciple(id)
	var moves: Array = []
	for plan: Array in MOVES:
		var from: Dictionary = info[plan[0]][plan[1]] if info[plan[0]] is Array else info[plan[0]]
		moves.append(_read(from, rule.moves[plan[2]], stats, float(stats.art_reach) if plan[2] == "art" else 1.0))
	return {
		"id": id, "disciple": id, "name": info.name, "weapon": info.weapon, "element": info.element, "scale": 1.06,
		"hp": minf(float(stats.hp) * float(rule.health), float(against.power) * float(rule.get("blows", INF))),
		"power": minf(float(stats.power), float(against.hp) * float(rule.power_share)),
		"speed": float(stats.speed) * float(rule.pace), "poise": float(rule.guard),
		"yields": true, "bow": {"bows": true, "wait": 0.6}, "moves": moves,
	}


## One of her moves with time to see it coming, and no heavier in all than
## `rule` allows.
static func _read(from: Dictionary, rule: Dictionary, stats: Dictionary, wider: float) -> Dictionary:
	var move: Dictionary = from.duplicate(true)
	move["windup"] = float(rule.windup)
	move["rest"] = float(rule.rest) / float(stats.attack_speed)
	var whole: float = 0.0
	var reach: float = 0.0
	for hit: Dictionary in move.hits:
		for key: String in ["range", "radius"]:
			if hit.has(key):
				hit[key] = float(hit[key]) * wider
		whole += float(hit.dmg) * int(hit.get("count", 1))
		reach = maxf(reach, float(hit.radius) + float(hit.ahead) if hit.shape == "circle" else float(hit.range))
	for hit: Dictionary in move.hits:
		hit.dmg = float(hit.dmg) * minf(float(rule.most) / whole, 1.0)
	move["reach"] = maxf(reach * 0.85 + maxf(float(move.step), 0.0) * 0.5, 2.5)
	return move


static func tick(sim: RefCounted) -> void:
	var rule: Dictionary = Balance.dict("spar")
	sim.add_spirit(float(rule.spirit) * sim.STEP)
	if sim.commander.state == "stunned":
		sim._finish("won")
	elif sim.hero.hp <= sim.hero.max_hp * float(rule.enough):
		sim._finish("lost")
