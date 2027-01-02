extends RefCounted
## Junior disciples: named recruits found on the road (data/juniors.json), each
## bound to one of the disciples as her mentor. The campaign's `juniors` keeps
## them, id -> {mentor, active, grade, served, hurt}. They are nobody's sisters: never
## in the roster, never led with, never called. Static functions that take the run.
##
## Those who are `active` go wherever their mentor goes, at most as many for each
## mentor as balance.json `juniors.active`; the others stay at the sect.
##
## They grow by service, not by qi: one step for each expedition won that they
## went on, `served` counting those within a grade. Grade 0 is a novice, before
## any realm; each grade after it is a realm, and the highest open to her is the
## one below her mentor's. What she has earned is kept when a new mentor or an
## old one stands lower, and counts again later. Her health and blows are shares
## of her mentor's own, so she is never more than part of what her mentor is.
##
## Whoever comes home hurt (battle/peril.gd) stays there for as many settled
## expeditions as `hurt` says. She keeps her place beside her mentor and all she
## has learned. One whom nobody reached in time may die: she is in the campaign's
## `fallen` from then on, id -> {mentor, land, grade, battle}, and never found again.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Party = preload("res://scripts/rules/party.gd")
const Faces = preload("res://scripts/rules/faces.gd")
const Text = preload("res://scripts/core/text.gd")

const STAGES: int = 3
## A sword beside her mentor, a shield before her, or a bow behind her.
const ROLES: Array = ["sword", "guard", "bow"]
## Roads on which nobody can follow her: one climbs alone, and two sides that
## cannot reach each other have no line to hold.
const WITHOUT: Array = ["ladder", "fronts"]


## Those still to be found in a land, as a battle there needs them: {id, camp,
## how}. Held there, she is free when the camp falls: `rescue`. One of theirs, she
## comes along only when its captain was beaten in a duel kept to the end: `honour`.
static func waiting(run: RefCounted, land: String) -> Array:
	return Catalog.juniors().filter(func(one: Dictionary) -> bool: return one.land == land and not run.juniors.has(one.id) and not run.fallen.has(one.id)).map(func(one: Dictionary) -> Dictionary: return {"id": one.id, "camp": one.camp, "how": one.how})


## What is said on the map of whoever waits in a camp, or "".
static func rumour(run: RefCounted, land: String, camp: String) -> String:
	for one: Dictionary in waiting(run, land):
		if one.camp == camp:
			return Text.format("junior_rumour", Catalog.junior(one.id))
	return ""


## The stronghold where she waits, or waited.
static func camp_of(id: String) -> Dictionary:
	var info: Dictionary = Catalog.junior(id)
	return Catalog.territory(info.land).strongholds.filter(func(hold: Dictionary) -> bool: return hold.id == info.camp)[0]


## Takes home those a won battle set free, `freed` being junior -> whoever did
## it. Returns the ids of those who are new.
static func welcome(run: RefCounted, land: String, freed: Dictionary, leader: String) -> Array:
	var found: Array = []
	for one: Dictionary in waiting(run, land):
		if freed.has(one.id):
			# Someone met only today, and not of the sect yet, can teach nobody.
			join(run, one.id, freed[one.id] if run.roster.has(freed[one.id]) else leader)
			found.append(one.id)
	return found


## A new junior, who travels if her mentor has room for her.
static func join(run: RefCounted, id: String, with: String) -> void:
	if run.fallen.has(id):
		return
	run.juniors[id] = {"mentor": with, "active": has_room(run, with), "grade": 0, "served": 0, "hurt": 0}


static func mentor(run: RefCounted, id: String) -> String:
	return run.juniors[id].mentor


# --- Who learns from whom, and who travels ------------------------------------

static func most() -> int:
	return Balance.integer("juniors.active")


## Those who go along with a disciple, in the order they were found.
static func squad(run: RefCounted, with: String) -> Array:
	return run.juniors.keys().filter(func(id: String) -> bool: return run.juniors[id].mentor == with and run.juniors[id].active)


static func has_room(run: RefCounted, with: String) -> bool:
	return squad(run, with).size() < most()


## Gives a junior another mentor. Where that one has no room, she stays at home.
static func assign(run: RefCounted, id: String, to: String) -> bool:
	if not run.juniors.has(id) or not run.roster.has(to) or run.juniors[id].mentor == to:
		return false
	run.juniors[id].active = run.juniors[id].active and has_room(run, to)
	run.juniors[id].mentor = to
	return true


static func send(run: RefCounted, id: String, goes: bool) -> bool:
	if not run.juniors.has(id) or run.juniors[id].active == goes or (goes and (is_hurt(run, id) or not has_room(run, run.juniors[id].mentor))):
		return false
	run.juniors[id].active = goes
	return true


## Whoever a disciple taught goes on with another when she is gone.
static func pass_on(run: RefCounted, gone: String) -> void:
	for id: String in run.juniors:
		if run.juniors[id].mentor == gone:
			assign(run, id, run.roster.keys()[0])


## Who goes along to a land with this leader, for battle_setup:
## {id, mentor, grade, role, rule, hp, power}, `rule` being what balance.json
## `juniors.roles` says of her role.
static func travelling(run: RefCounted, leader: String, land: String, vows: Array = []) -> Array:
	var found: Array = []
	var info: Dictionary = Catalog.territory(land)
	if vows.has("alone") or info.has("trial") or info.get("job", "") in WITHOUT:
		return found
	for with: String in [leader] + Party.of(run, leader):
		for id: String in squad(run, with).filter(func(one: String) -> bool: return not is_hurt(run, one)):
			found.append({"id": id, "mentor": with, "grade": grade(run, id), "role": Catalog.junior(id).role, "rule": Balance.dict("juniors.roles")[Catalog.junior(id).role]}.merged(strength(run, id)))
	return found


# --- Hurt, and well again --------------------------------------------------------

static func is_hurt(run: RefCounted, id: String) -> bool:
	return int(run.juniors[id].hurt) > 0


## Those who would go along with this leader if they were well.
static func at_home_hurt(run: RefCounted, leader: String) -> Array:
	var found: Array = []
	for with: String in [leader] + Party.of(run, leader):
		found.append_array(squad(run, with).filter(func(id: String) -> bool: return is_hurt(run, id)))
	return found


## After an expedition, won or lost: `went` were on it, and `hurt` says how each
## of them fared who was hurt. Everyone else has had that much longer to rest.
## Returns {hurt: id -> how, well: ids, lost: id -> as in `fallen`}.
static func settle(run: RefCounted, land: String, went: Array, hurt: Dictionary) -> Dictionary:
	var found: Dictionary = {"hurt": {}, "well": [], "lost": {}}
	for id: String in run.juniors.keys():
		if went.has(id):
			if hurt.get(id, "") == "lost":
				run.fallen[id] = {"mentor": mentor(run, id), "land": land, "grade": grade(run, id), "battle": run.battles}
				run.juniors.erase(id)
				found.lost[id] = run.fallen[id].duplicate()
			elif hurt.has(id):
				run.juniors[id].hurt = Balance.integer("juniors.rest")
				found.hurt[id] = hurt[id]
		elif is_hurt(run, id):
			run.juniors[id].hurt = int(run.juniors[id].hurt) - 1
			if not is_hurt(run, id):
				found.well.append(id)
	return found


# --- Growing ------------------------------------------------------------------

## The highest grade open to her: one whole realm below her mentor.
static func ceiling(run: RefCounted, id: String) -> int:
	return mini(run.realm_of(mentor(run, id)), Balance.list("juniors.next").size() - 1)


static func grade(run: RefCounted, id: String) -> int:
	return mini(int(run.juniors[id].grade), ceiling(run, id))


static func stage(run: RefCounted, id: String) -> int:
	if int(run.juniors[id].grade) > ceiling(run, id):
		return STAGES - 1
	return mini(int(run.juniors[id].served) * STAGES / needed(grade(run, id)), STAGES - 1)


## How many expeditions a grade takes.
static func needed(at: int) -> int:
	return int(Balance.list("juniors.next")[at])


## Nothing more to learn while her mentor stands where she does.
static func held_back(run: RefCounted, id: String) -> bool:
	var entry: Dictionary = run.juniors[id]
	return int(entry.grade) > ceiling(run, id) or (int(entry.grade) == ceiling(run, id) and int(entry.served) >= needed(int(entry.grade)))


static func grade_name(run: RefCounted, id: String) -> String:
	var at: int = grade(run, id)
	return "%s, %s" % [Text.label("junior_novice") if at == 0 else Catalog.realms()[at - 1].name, Text.label("stage_%d" % stage(run, id))]


## Shares of what her mentor is now: {hp, power}.
static func strength(run: RefCounted, id: String) -> Dictionary:
	var own: Dictionary = run.stats(mentor(run, id))
	var found: Dictionary = {}
	for key: String in ["hp", "power"]:
		found[key] = float(own[key]) * (float(Balance.list("juniors." + key)[grade(run, id)]) + stage(run, id) * Balance.number("juniors.step"))
	return found


## Counts a won expedition for those who were on it. Returns whoever stands on a
## new step with it: id -> whether that is a new realm. Never more than one step
## at a time, however long she was held back.
static func serve(run: RefCounted, went: Array) -> Dictionary:
	var risen: Dictionary = {}
	for id: String in went:
		if not run.juniors.has(id) or int(run.juniors[id].grade) > ceiling(run, id):
			continue
		var entry: Dictionary = run.juniors[id]
		var before: int = stage(run, id)
		entry.served = mini(int(entry.served) + 1, needed(int(entry.grade)))
		var through: bool = int(entry.served) >= needed(int(entry.grade)) and int(entry.grade) < ceiling(run, id)
		if through:
			entry.grade = int(entry.grade) + 1
			entry.served = 0
		if through or stage(run, id) != before:
			risen[id] = through
	return risen


static func check(rules: RefCounted) -> void:
	_check_plan(rules.at("balance.json juniors"))
	rules.unique_ids(Catalog.juniors())
	Faces.check(rules, Catalog.juniors())
	for one: Dictionary in Catalog.juniors():
		var at: RefCounted = rules.at("people[%s]" % one.get("id", "?"))
		for key: String in ["name", "short", "title", "rumour"]:
			at.text(one, key)
		at.integer_between(one, "age", 21, 999)
		at.one_of(one, "weapon", Catalog.WEAPONS)
		at.one_of(one, "role", ROLES)
		at.one_of(one, "how", ["rescue", "honour"])
		if one.get("how", "") == "honour":
			if not Catalog.territory(one.get("land", "")).get("strongholds", []).any(func(hold: Dictionary) -> bool: return hold.id == one.get("camp", "") and hold.has("captain")):
				at.fail("has no captain to be won from")
			for word: String in ["offers", "refuses", "agrees"]:
				if not Text.has("say_junior_%s_%s" % [one.get("id", ""), word]):
					at.fail("has nothing to say when she " + word)
		at.object(one, "look")
		if not Catalog.territory(one.get("land", "")).get("strongholds", []).any(func(hold: Dictionary) -> bool: return hold.id == one.get("camp", "") and hold.get("optional", false)):
			at.fail("waits in no optional stronghold")
		for key: String in ["%s_meet", "talk_%s_1"]:
			if Catalog.scene(key % one.get("id", "")).is_empty():
				at.fail("has nothing to say: scenes.json needs " + key % one.get("id", ""))


static func _check_plan(rules: RefCounted) -> void:
	var plan: Dictionary = Balance.dict("juniors")
	rules.integer_between(plan, "active", 1, 9)
	rules.integer_between(plan, "rest", 1, 3)
	rules.number_between(plan, "step", 0.0, 0.1)
	for role: String in ROLES:
		var at: RefCounted = rules.at("roles.%s" % role)
		var rule: Dictionary = plan.get("roles", {}).get(role, {})
		if not plan.get("roles", {}).has(role):
			at.fail("is missing")
		# Neither shields nor shoots better than her mentor could stand or strike.
		for key: String in ["harm", "blow"]:
			if rule.has(key):
				at.number_between(rule, key, 0.6, 1.0)
	rules.at("roles.guard").integer_between(plan.roles.guard, "draws", 1, 4)
	for key: String in ["next", "hp", "power"]:
		if not rules.list(plan, key, false):
			continue
		if plan[key].size() != Catalog.realms().size():
			rules.fail("%s needs one number for each grade" % key)
		for amount: Variant in plan[key]:
			if float(amount) <= 0.0 or (key != "next" and float(amount) + (STAGES - 1) * float(plan.step) > 0.6):
				rules.fail("%s is out of range" % key)


## Those who died, as a save has them.
static func _check_fallen(rules: RefCounted, data: Dictionary) -> void:
	if not rules.object(data, "fallen"):
		return
	for id: Variant in data.fallen:
		var entry: Variant = data.fallen[id]
		if Catalog.junior(id).is_empty() or not entry is Dictionary:
			rules.fail("fallen names unknown %s" % str(id))
			continue
		var at: RefCounted = rules.at("fallen[%s]" % id)
		if data.get("juniors") is Dictionary and data.juniors.has(id):
			at.fail("is among the living as well")
		if Catalog.disciple(str(entry.get("mentor", ""))).is_empty() or Catalog.territory(str(entry.get("land", ""))).is_empty():
			at.fail("has an unknown mentor or land")
		at.integer_between(entry, "grade", 0, Balance.list("juniors.next").size() - 1)
		at.integer_between(entry, "battle", 0, 100000000)


static func problems(rules: RefCounted, data: Dictionary) -> void:
	_check_fallen(rules, data)
	if not rules.object(data, "juniors"):
		return
	var along: Dictionary = {}
	for id: Variant in data.juniors:
		var entry: Variant = data.juniors[id]
		if Catalog.junior(id).is_empty() or not entry is Dictionary:
			rules.fail("juniors names unknown %s" % str(id))
		elif not data.get("roster") is Dictionary or not data.roster.has(entry.get("mentor", "")):
			rules.fail("junior %s has no mentor" % str(id))
		else:
			var at: RefCounted = rules.at("juniors[%s]" % id)
			at.integer_between(entry, "grade", 0, Balance.list("juniors.next").size() - 1)
			at.integer_between(entry, "served", 0, needed(clampi(int(entry.get("grade", 0)), 0, Balance.list("juniors.next").size() - 1)))
			at.integer_between(entry, "hurt", 0, 3)
			if not entry.get("active") is bool:
				at.fail("active must be true or false")
			elif entry.active:
				along[entry.mentor] = int(along.get(entry.mentor, 0)) + 1
				if along[entry.mentor] > most():
					at.fail("one too many for her mentor")
