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


## Pays for a lesson and raises the soldiers' training by one rank.
static func trade(run: RefCounted, pair: Array) -> bool:
	if not block(run, pair).is_empty():
		return false
	run.pay(cost(run))
	run.training += 1
	return true


## What a rank multiplies a soldier's health and blows by: {health, damage}.
static func worth(rank: int) -> Dictionary:
	return {"health": 1.0 + rank * Balance.number("training.health"), "damage": 1.0 + rank * Balance.number("training.damage")}


## The battle's rules with `company` added: what our soldiers are at this rank.
static func equip(rules: Dictionary, rank: int) -> Dictionary:
	var with_it: Dictionary = rules.duplicate()
	var times: Dictionary = worth(rank)
	with_it["company"] = {"rank": rank, "health": times.health, "damage": float(rules.ally_damage) * float(times.damage)}
	return with_it


static func problems(rules: RefCounted, data: Dictionary) -> void:
	rules.integer_between(data, "training", 0, most())
