extends RefCounted
## Who of the sect goes with a leader: as many as balance.json
## `battle.companions`. While there are no more than that, everyone goes and
## there is nothing to choose. `party` in the run remembers whoever was chosen
## last, longest ago first.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


static func most() -> int:
	return Balance.integer("battle.companions")


static func has_choice(run: RefCounted) -> bool:
	return run.roster.size() - 1 > most()


## Those who go with `leader`, in the order they joined the sect: the ones
## chosen, and where that leaves room the first who are free.
static func of(run: RefCounted, leader: String) -> Array:
	var chosen: Array = _chosen(run, leader)
	return run.roster.keys().filter(func(id: String) -> bool: return chosen.has(id))


## Takes `id` along in place of whoever was chosen longest ago.
static func choose(run: RefCounted, leader: String, id: String) -> void:
	var chosen: Array = _chosen(run, leader)
	if id == leader or not run.roster.has(id) or chosen.has(id):
		return
	if chosen.size() >= most():
		chosen.pop_front()
	run.party = chosen + [id]


static func _chosen(run: RefCounted, leader: String) -> Array:
	var others: Array = run.roster.keys().filter(func(id: String) -> bool: return id != leader)
	var chosen: Array = run.party.filter(func(id: String) -> bool: return others.has(id))
	# Whoever only fills a place is the first to give it up again.
	var filling: Array = others.filter(func(id: String) -> bool: return not chosen.has(id)).slice(0, maxi(most() - chosen.size(), 0))
	return filling + chosen


static func problems(rules: RefCounted, data: Dictionary) -> void:
	if not rules.list(data, "party"):
		return
	if data.party.size() > most():
		rules.fail("too many in the party")
	for id: Variant in data.party:
		if not Catalog.disciple_ids().has(id) or data.party.count(id) > 1:
			rules.fail("party names %s, unknown or twice" % str(id))
