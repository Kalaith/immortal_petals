extends RefCounted
## Trading pointers in the yard: two disciples spar while the outer disciples
## watch, and every soldier of ours is the better for it. The campaign keeps
## the rank reached (`training`); the numbers are in balance.json `training`.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")

const SIDES: int = 2


static func most() -> int:
	return Balance.integer("training.most")


## Who can step into the ring. When ascension has left only one disciple, one
## of those who work here takes the other side.
static func teachers(run: RefCounted) -> Array:
	var found: Array = run.roster.keys()
	if found.size() == 1 and not Ascension.gone(run).is_empty():
		var others: Array[String] = run.attendants()
		if not others.is_empty():
			found.append("qin" if others.has("qin") else others[0])
	return found


## The price of the next rank, or {} when there is nothing more to learn.
static func cost(run: RefCounted) -> Dictionary:
	return {} if run.training >= most() else {"stones": int(Balance.list("training.stones")[run.training])}


## Why these two cannot trade pointers now: "", "done", "pair", "land" or "cost".
static func block(run: RefCounted, pair: Array) -> String:
	if run.training >= most():
		return "done"
	var able: Array = teachers(run)
	if pair.size() != SIDES or pair[0] == pair[1] or not able.has(pair[0]) or not able.has(pair[1]):
		return "pair"
	if run.training >= run.captured.size():
		return "land"
	return "" if run.can_pay(cost(run)) else "cost"


## The forms there are, each with its teacher (`by`) and its own numbers.
static func forms() -> Dictionary:
	return Balance.dict("training.forms.kinds")


## How many forms the soldiers have trained for and not yet chosen, at `rank`.
static func owed(run: RefCounted, rank: int = -1) -> int:
	return (run.training if rank < 0 else rank) / Balance.integer("training.forms.every") - run.forms.size()


## The forms these two could still teach.
static func teachable(run: RefCounted, pair: Array) -> Array[String]:
	var found: Array[String] = []
	for form: String in forms():
		if pair.has(forms()[form].by) and run.roster.has(forms()[form].by) and not run.forms.has(form):
			found.append(form)
	return found


## Teaches the soldiers a form they have trained for. It costs nothing more.
static func teach(run: RefCounted, pair: Array, form: String) -> bool:
	if owed(run) < 1 or not teachable(run, pair).has(form):
		return false
	run.forms.append(form)
	return true


## Pays for a lesson and raises the soldiers' training by one rank. Where the
## rank brings a form, they learn `form` with it if these two can teach it.
static func trade(run: RefCounted, pair: Array, form: String = "") -> bool:
	if not block(run, pair).is_empty():
		return false
	run.pay(cost(run))
	run.training += 1
	teach(run, pair, form)
	return true


## What a rank multiplies a soldier's health and blows by: {health, damage}.
static func worth(rank: int) -> Dictionary:
	return {"health": 1.0 + rank * Balance.number("training.health"), "damage": 1.0 + rank * Balance.number("training.damage")}


## The battle's rules with `company` added: what our soldiers are at this rank,
## and the numbers of each form they know.
static func equip(rules: Dictionary, rank: int, known: Array = []) -> Dictionary:
	var with_it: Dictionary = rules.duplicate()
	var times: Dictionary = worth(rank)
	var taught: Dictionary = {}
	for form: String in known:
		taught[form] = forms()[form]
	with_it["company"] = {"forms": taught, "rank": rank, "health": times.health, "damage": float(rules.ally_damage) * float(times.damage)}
	return with_it


static func problems(rules: RefCounted, data: Dictionary) -> void:
	rules.integer_between(data, "training", 0, most())
	if not rules.list(data, "forms"):
		return
	var seen: Array = []
	for form: Variant in data.forms:
		if not forms().has(form) or seen.has(form):
			rules.fail("forms names %s, unknown or twice" % str(form))
		seen.append(form)
	if seen.size() * Balance.integer("training.forms.every") > int(data.get("training", 0)):
		rules.fail("more forms than the training allows")
