extends RefCounted
## A streak that blooms: enough defeated in a row, mostly by more than plain
## light blows, and her next technique is free and wider. A heavy blow scatters
## it, a dodge through one keeps the streak alive. There is never more than one.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")


static func count(sim: RefCounted) -> void:
	sim.streak += 1
	sim.streak_left = float(sim.rules.bloom.gap)
	sim.best_streak = maxi(sim.best_streak, sim.streak)
	if sim.bloom:
		return
	sim.petals += float(sim.rules.bloom.light) if sim.hero.move_kind == "light" else 1.0
	if sim.petals >= float(sim.rules.bloom.count):
		sim.petals = 0.0
		sim.bloom = true
		sim.emit("bloom", {})


static func tick(sim: RefCounted) -> void:
	if sim.streak_left <= 0.0:
		return
	sim.streak_left -= sim.STEP
	if sim.streak_left <= 0.0:
		sim.streak = 0
		sim.petals = 0.0


static func keep(sim: RefCounted) -> void:
	if sim.streak > 0:
		sim.streak_left = float(sim.rules.bloom.gap)


static func scatter(sim: RefCounted) -> void:
	if sim.bloom:
		sim.emit("bloom_lost", {})
	sim.bloom = false
	sim.petals = 0.0
	sim.streak = 0
	sim.streak_left = 0.0


## Called as she casts: true when this one is paid for by the bloom.
static func spend(sim: RefCounted, what: String) -> bool:
	if what != "art" or not sim.bloom:
		return false
	sim.bloom = false
	return true


## How much of the next bloom has gathered, 0 to 1.
static func share(sim: RefCounted) -> float:
	return 1.0 if sim.bloom else float(sim.petals) / float(sim.rules.bloom.count)
