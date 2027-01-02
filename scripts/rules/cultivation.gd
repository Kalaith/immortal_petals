extends RefCounted
## The steps within a realm: nine layers of Qi Condensation, and an early, a
## middle, a late stage and perfection in each realm after it. Each realm in
## balance.json holds the qi its `marks` ask for, what one step is worth
## (`gain`) and how its steps are named (`steps`). `lands` is how many must be
## held for each, so that no amount of fighting over old ground runs ahead of
## the campaign; qi past a closed step is kept. A step is read from her qi;
## the roster keeps only the highest she has stood on in this realm (`stage`),
## so that no later change of the marks takes back what she has reached.
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")

## The cue of one who has every step of a realm after the first.
const PERFECTED: int = 3


## The qi at which she enters each step of her realm after the first, as far as
## the lands there are can lead. Empty at the top of a campaign too short for
## the realm above.
static func marks(run: RefCounted, id: String) -> Array:
	var realm: int = run.realm_of(id)
	if realm < Catalog.realms().size() - 1 and run.next_realm(id).is_empty():
		return []
	var there_are: int = Catalog.territories().size()
	var found: Array = Catalog.realms()[realm].marks
	return found.slice(0, Catalog.realms()[realm].lands.filter(func(count: int) -> bool: return count <= there_are).size())


## How many lands must be held for her next step, or 0 when nothing but qi is
## wanting, or no step is left.
static func lands_for_next(run: RefCounted, id: String) -> int:
	var stage: int = stage_of(run, id)
	if stage >= marks(run, id).size():
		return 0
	var needed: int = int(Catalog.realms()[run.realm_of(id)].lands[stage])
	return needed if needed > run.captured.size() else 0


## How many steps she has gone in her realm: 0 is where she entered it.
static func stage_of(run: RefCounted, id: String) -> int:
	if not run.roster.has(id):
		return 0
	var qi: int = int(run.roster[id].qi)
	var steps: Array = marks(run, id)
	var lands: Array = Catalog.realms()[run.realm_of(id)].lands
	var reached: int = 0
	while reached < steps.size() and qi >= int(steps[reached]) and run.captured.size() >= int(lands[reached]):
		reached += 1
	return maxi(reached, int(run.roster[id].stage))


## Writes down the step she stands on. True when it is a new one.
static func settle(run: RefCounted, id: String) -> bool:
	var stage: int = stage_of(run, id)
	var risen: bool = stage > int(run.roster[id].stage)
	run.roster[id].stage = maxi(stage, int(run.roster[id].stage))
	return risen


## Her realm's `key` ("hp" or "power") with what her steps add: each a share of
## the way to the next realm, so breaking through is always more. In the last
## realm, a share of its own.
static func strength(run: RefCounted, id: String, key: String) -> float:
	var realm: Dictionary = Catalog.realms()[run.realm_of(id)]
	var steps: float = stage_of(run, id) * float(realm.gain)
	var next: Dictionary = run.next_realm(id)
	if next.is_empty():
		return float(realm[key]) * (1.0 + steps)
	return lerpf(float(realm[key]), float(next[key]), steps)


## What is to be seen of a step: 0 nothing, 1 and 2 the middle and the last
## three layers of Qi Condensation, PERFECTED the end of a later realm.
static func cue(realm: int, stage: int) -> int:
	var plan: Dictionary = Catalog.realms()[realm]
	if plan.steps == "layers":
		return mini(stage / 3, PERFECTED - 1)
	return PERFECTED if stage >= plan.marks.size() else 0


static func stage_name(realm: int, stage: int) -> String:
	var steps: String = Catalog.realms()[realm].steps
	return Text.format("stage_layer", {"number": stage + 1}) if steps == "layers" else Text.label("stage_%d" % stage)
