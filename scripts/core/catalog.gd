extends RefCounted
## The game's content from data/: disciples, officers, territories and
## treasures, read once and looked up by id. `problems` checks every shape the
## rules rely on, so broken data shuts play on the title instead of failing in
## the middle of a battle.
const DataFiles = preload("res://addons/hatchery/core/data_files.gd")
const DataRules = preload("res://addons/hatchery/core/data_rules.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Text = preload("res://scripts/core/text.gd")
const Finds = preload("res://scripts/rules/battle/finds.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")

const ELEMENTS: Array = ["none", "frost", "fire", "wind", "thunder", "earth"]
const POSES: Array = ["slash_r", "slash_l", "thrust", "spin", "rise", "overhead", "cast", "fans"]
const WEAPONS: Array = ["jian", "glaive", "fans", "greatsabre", "axe", "hammer", "staff", "brush", "sabre", "bell", "abacus", "bow"]
const JOINS: Array = ["founder", "yield", "heal"]
const BUILDINGS: Array[String] = ["meditation", "alchemy", "forge", "lodge"]

static var data := DataFiles.new({
	"disciples": "res://data/disciples.json",
	"officers": "res://data/officers.json",
	"territories": "res://data/territories.json",
	"balance": "res://data/balance.json",
	"scenes": "res://data/scenes.json",
	"teahouse": "res://data/teahouse.json",
	"attendants": "res://data/attendants.json",
	"annals": "res://data/annals.json",
	"juniors": "res://data/juniors.json",
})


static func disciple(id: String) -> Dictionary:
	return data.find("disciples", "disciples", id)


## What two disciples cast together, by the pair's name (bonds.gd), or {}.
static func pair(id: String) -> Dictionary:
	for entry: Dictionary in data.entries("disciples", "pairs"):
		if entry.id == id:
			return entry
	return {}


static func disciple_ids() -> Array:
	return data.ids("disciples", "disciples")


## Someone who works at the tea house: {id, name, age, look}.
static func host(id: String) -> Dictionary:
	return data.find("teahouse", "people", id)


static func hosts() -> Array:
	return data.ids("teahouse", "people")


## Everyone who comes to the sect with a hall or a work on its grounds:
## {id, name, title, age, with, level, weapon, look}.
static func attendants() -> Array:
	return data.entries("attendants", "people")


static func attendant(id: String) -> Dictionary:
	return data.find("attendants", "people", id)


## Named recruits who learn from a disciple (rules/juniors.gd).
static func juniors() -> Array:
	return data.entries("juniors", "people")


static func junior(id: String) -> Dictionary:
	return data.find("juniors", "people", id)


## Anyone who can speak in a scene but the master, or {}.
static func person(id: String) -> Dictionary:
	for found: Dictionary in [disciple(id), attendant(id), junior(id), host(id)]:
		if not found.is_empty():
			return found
	return {}


static func name_of(id: String) -> String:
	return person(id).get("name", id)


static func officers() -> Array:
	return data.entries("officers", "officers")


## Someone brought across alive (escort.gd): {id, name, hp, speed, weapon, look}.
static func ward(id: String) -> Dictionary:
	return data.find("officers", "wards", id)


static func officer(id: String) -> Dictionary:
	return data.find("officers", "officers", id)


static func territory(id: String) -> Dictionary:
	return data.find("territories", "territories" if trial().get("id", "") != id else "trials", id)


## What is set out to but never held: the tribulation (`trials`), or {}.
static func trial() -> Dictionary:
	var found: Array = data.entries("territories", "trials")
	return {} if found.is_empty() else found[0]


static func territories() -> Array:
	return data.entries("territories", "territories")


static func treasure(id: String) -> Dictionary:
	return data.find("territories", "treasures", id)


static func treasure_ids() -> Array:
	return data.ids("territories", "treasures")


static func dao(disciple_id: String, dao_id: String) -> Dictionary:
	for entry: Dictionary in disciple(disciple_id).get("daos", []):
		if entry.id == dao_id:
			return entry
	return {}


static func realms() -> Array:
	return Balance.list("realms")


## The highest realm that the lands there are can lead to. One that asks for
## more lands than the campaign has is not spoken of.
static func highest_realm() -> int:
	var found: int = 0
	for index in realms().size():
		if int(realms()[index].captured) <= territories().size():
			found = index
	return found


## What can be added to the grounds for its looks alone, in the order shown.
static func works() -> Array:
	return Balance.list("works")


static func work(id: String) -> Dictionary:
	for entry: Dictionary in works():
		if entry.id == id:
			return entry
	return {}


## The lines of a conversation, each [speaker id, words]; [] when there is none.
static func scene(id: String) -> Array:
	return data.find("scenes", "scenes", id).get("lines", [])


## An officer's look: a disciple met as an enemy wears her own.
static func look_of(officer_data: Dictionary) -> Dictionary:
	if officer_data.has("disciple"):
		return disciple(officer_data.disciple).look.merged(officer_data.get("look", {}), true)
	return officer_data.look


static func problems() -> Array[String]:
	data.load_all()
	var errors: Array[String] = data.errors.duplicate()
	if not errors.is_empty():
		return errors
	for vow: String in Balance.dict("vows"):
		if not Text.has("vow_" + vow) or not Text.has("vow_%s_note" % vow):
			errors.append("balance.json vows: no words for " + vow)
	_check_disciples(errors)
	_check_pairs(errors)
	_check_officers(errors)
	_check_territories(errors)
	_check_scenes(errors)
	_check_annals(errors)
	_check_works(errors)
	_check_realms(errors)
	_check_training(errors)
	_check_spar(errors)
	_check_temper(errors)
	_check_teahouse(errors)
	_check_attendants(errors)
	load("res://scripts/rules/juniors.gd").check(DataRules.new(errors, "juniors.json"))
	return errors


static func _check_scenes(errors: Array[String]) -> void:
	for id: String in disciple_ids():
		for key in ["ascend_%s", "stay_%s", "talk_%s_stayed"]:
			if scene(key % id).is_empty():
				errors.append("scenes.json: no " + key % id)
		if not disciple(id).get("gift") is Dictionary or not disciple(id).gift.get("effects") is Dictionary:
			errors.append("disciples.json: %s leaves no gift" % id)
		for key: String in ["short", "dance"]:
			if str(disciple(id).get(key, "")).is_empty():
				errors.append("disciples.json: %s has no %s" % [id, key])
		if not disciple(id).get("voice") is Dictionary or not disciple(id).voice.has_all(["of", "pitch"]):
			errors.append("disciples.json: %s has no voice" % id)
		if disciple(id).get("join") == "heal" and scene(id + "_guest").is_empty():
			errors.append("scenes.json: no %s_guest" % id)
		# What is said of her wherever everyone has a line of their own.
		for key: String in ["wounds_%s", "answer_%s", "say_moonlit_tombs_calls_%s", "say_mirror_lake_bow_%s", "say_mirror_lake_bow_self_%s", "say_mirror_lake_second_%s", "say_mirror_lake_yielded_%s", "say_mirror_lake_yielded_self_%s"]:
			if not Text.has(key % id):
				errors.append("text_battle.json: no " + key % id)
	var rules := DataRules.new(errors, "scenes.json")
	rules.unique_ids(data.entries("scenes", "scenes"))
	for entry: Dictionary in data.entries("scenes", "scenes"):
		var at: RefCounted = rules.at("scenes[%s]" % entry.get("id", "?"))
		if not at.list(entry, "lines", false):
			continue
		for line: Variant in entry.lines:
			if not line is Array or line.size() != 2 or (line[0] != "master" and person(line[0]).is_empty()):
				at.fail("each line is [someone known or master, words]")


## A page for every land, and words for whatever came of the climb.
static func _check_annals(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "annals.json")
	var told: Array = data.entries("annals", "entries").map(func(entry: Dictionary) -> String: return entry.get("land", ""))
	for land: Dictionary in territories():
		if told.count(land.id) != 1:
			rules.fail("%s needs one page" % land.id)
	for entry: Dictionary in data.entries("annals", "entries"):
		var at: RefCounted = rules.at("entries[%s]" % entry.get("land", "?"))
		at.text(entry, "text")
		if territory(entry.get("land", "")).is_empty():
			at.fail("unknown land")
		for who: String in entry.get("with", {}):
			if territory(entry.land).get("recruit", {}).get("id", "") != who:
				at.fail("%s was not met there" % who)
	var heaven: Dictionary = data.file("annals").get("heaven", {})
	for key: String in ["title", "open", "stayed", "gone"]:
		rules.at("heaven").text(heaven, key)


static func _check_attendants(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "attendants.json")
	rules.unique_ids(attendants())
	for entry: Dictionary in attendants():
		var at: RefCounted = rules.at("people[%s]" % entry.get("id", "?"))
		for key in ["name", "title"]:
			at.text(entry, key)
		at.integer_between(entry, "age", 21, 999)
		at.one_of(entry, "weapon", WEAPONS)
		at.one_of(entry, "with", BUILDINGS + works().map(func(work: Dictionary) -> String: return work.id))
		at.object(entry, "look")
		if scene("talk_%s_0" % entry.get("id", "")).is_empty():
			at.fail("has nothing to say: scenes.json needs talk_%s_0" % entry.get("id", ""))


static func _check_teahouse(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "teahouse.json")
	rules.unique_ids(data.entries("teahouse", "people"))
	for entry: Dictionary in data.entries("teahouse", "people"):
		var at: RefCounted = rules.at("people[%s]" % entry.get("id", "?"))
		at.text(entry, "name")
		at.integer_between(entry, "age", 21, 999)
		at.object(entry, "look")
	var dice := DataRules.new(errors, "balance.json dice")
	for stake: Variant in Balance.list("dice.stakes"):
		if int(stake) < 1:
			dice.fail("stakes must be at least one stone")
	for call: String in ["small", "big", "triple"]:
		dice.integer_between(Balance.data().dice.pays, call, 1, 35)


static func _check_works(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "balance.json works")
	rules.unique_ids(works())
	for entry: Dictionary in works():
		var at: RefCounted = rules.at("works[%s]" % entry.get("id", "?"))
		at.integer_between(entry, "captured", 0, territories().size())
		if at.object(entry, "cost"):
			at.integer_between(entry.cost, "stones", 1, 100000)


static func _check_realms(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "balance.json realms")
	for index in realms().size():
		var realm: Dictionary = realms()[index]
		var at: RefCounted = rules.at("realms[%s]" % realm.get("id", "?"))
		at.one_of(realm, "steps", ["layers", "stages"])
		at.number_between(realm, "gain", 0.0, 1.0)
		if not at.list(realm, "marks", false):
			continue
		var last: int = 0
		for mark: Variant in realm.marks:
			if int(mark) <= last:
				at.fail("marks must rise")
			last = int(mark)
		if index < realms().size() - 1:
			if last > int(realms()[index + 1].qi):
				at.fail("the last mark lies beyond the next realm's price")
			if realm.marks.size() * float(realm.gain) >= 1.0:
				at.fail("its steps are worth more than breaking through")
		if at.list(realm, "lands", false) and realm.lands.size() != realm.marks.size():
			at.fail("lands must hold a number for every mark")
		for stage in realm.marks.size() + 1 if realm.get("steps") == "stages" else 0:
			if not Text.has("stage_%d" % stage):
				at.fail("step %d has no name" % stage)


static func _check_temper(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "balance.json temper")
	var plan: Dictionary = Balance.dict("temper")
	rules.integer_between(plan, "max", 1, 100)
	rules.integer_between(plan, "grade", 1, 100)
	for key in ["power", "captured", "iron", "stones"]:
		if rules.list(plan, key, false) and plan[key].size() != int(plan.max):
			rules.fail("%s must hold a number for every tempering" % key)
	for grade in ceili(float(plan.max) / int(plan.grade)):
		if not Text.has("forge_grade_%d" % grade):
			rules.fail("grade %d has no name" % grade)


static func _check_training(errors: Array[String]) -> void:
	DataRules.new(errors, "balance.json battle").integer_between(Balance.dict("battle"), "companions", 1, 9)
	var peril := DataRules.new(errors, "balance.json battle.peril")
	# The most one blow takes is 0.18: higher than that, and she has always time to turn back.
	peril.number_between(Balance.dict("battle.peril"), "at", 0.19, 0.6)
	peril.number_between(Balance.dict("battle.peril"), "harm", 0.1, 1.0)
	peril.number_between(Balance.dict("battle.peril"), "pace", 0.6, 1.5)
	peril.number_between(Balance.dict("battle.peril"), "window", 12.0, 40.0)
	peril.number_between(Balance.dict("battle.peril"), "reach", 2.0, 5.0)
	peril.number_between(Balance.dict("battle.peril"), "help", 0.2, 3.0)
	peril.number_between(Balance.dict("battle.peril"), "goes", 4.0, 25.0)
	peril.number_between(Balance.dict("battle.peril"), "recover", 0.002, 0.1)
	# Well clear of where she turned back.
	peril.number_between(Balance.dict("battle.peril"), "again", float(Balance.dict("battle.peril").at) + 0.1, 1.0)
	# Never certain, and never nothing.
	peril.number_between(Balance.dict("battle.peril"), "fatal", 0.05, 0.6)
	var mends := DataRules.new(errors, "balance.json battle.remedies")
	for key in ["heals", "rate", "up_to"]:
		mends.number_between(Balance.dict("battle.remedies"), key, 0.001, 1.0)
	mends.number_between(Balance.dict("battle.remedies"), "rest", 1.0, 60.0)
	for key in ["stronghold", "last", "medicine"]:
		mends.integer_between(Balance.dict("battle.remedies"), key, 0, 6)
	DataRules.new(errors, "balance.json battle.companies").number_between(Balance.dict("battle.companies"), "power", 0.5, 2.5)
	for key in ["each", "first", "then"]:
		DataRules.new(errors, "balance.json battle.friends").integer_between(Balance.dict("battle.friends"), key, 1, 8)
	var rules := DataRules.new(errors, "balance.json training")
	var plan: Dictionary = Balance.dict("training")
	rules.integer_between(plan, "most", 1, 100)
	for key in ["damage", "health"]:
		rules.number_between(plan, key, 0.0, 1.0)
	if rules.list(plan, "stones", false):
		if plan.stones.size() != int(plan.most):
			rules.fail("stones must hold a price for every rank")
		for price: Variant in plan.stones:
			if int(price) < 1:
				rules.fail("every rank must cost something")
	if rules.object(plan, "forms") and rules.object(plan.forms, "kinds"):
		rules.integer_between(plan.forms, "every", 1, int(plan.most))
		for form: String in plan.forms.kinds:
			if disciple(str(plan.forms.kinds[form].get("by", ""))).is_empty():
				rules.fail("form %s has no teacher" % form)
			for key in ["name", "note"]:
				if not Text.has("form_%s_%s" % [form, key]):
					rules.fail("form %s has no %s" % [form, key])


## The bout for practice in the yard (spar.gd).
static func _check_spar(errors: Array[String]) -> void:
	for kind in ["spar", "mirror.sister", "mirror.own"]:
		_check_opponent(DataRules.new(errors, "balance.json").at(kind), Balance.dict(kind))
	DataRules.new(errors, "balance.json").at("spar").text(Balance.dict("spar.land"), "name")
	if Balance.dict("mirror").name.count("%s") != 1:
		errors.append("balance.json: mirror.name has one place for a name")


## How one of ours fights against one of ours.
static func _check_opponent(rules: RefCounted, plan: Dictionary) -> void:
	if plan.has("second"):
		_check_second(rules.at("second"), plan.second)
	for key in ["guard", "health", "pace"]:
		rules.number_between(plan, key, 0.1, 100000.0)
	rules.number_between(plan, "power_share", 0.01, 0.9)
	if plan.has("enough"):
		rules.number_between(plan, "enough", 0.01, 0.9)
		rules.number_between(plan, "spirit", 0.0, 100.0)
	for kind in ["light", "heavy", "art"]:
		if rules.object(plan.moves, kind):
			for key in ["windup", "rest", "most"]:
				rules.number_between(plan.moves[kind], key, 0.1, 10.0)


static func _check_disciples(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "disciples.json")
	rules.unique_ids(data.entries("disciples", "disciples"))
	for entry: Dictionary in data.entries("disciples", "disciples"):
		var at: RefCounted = rules.at("disciples[%s]" % entry.get("id", "?"))
		for key in ["name", "title", "style", "story"]:
			at.text(entry, key)
		at.integer_between(entry, "age", 21, 999)
		at.one_of(entry, "element", ELEMENTS)
		at.one_of(entry, "weapon", WEAPONS)
		at.one_of(entry, "join", JOINS)
		for key in ["hp", "power", "speed"]:
			at.number_between(entry, key, 1.0, 10000.0)
		at.object(entry, "look")
		if not at.list(entry, "lights", false) or not at.list(entry, "heavies", false):
			continue
		if entry.heavies.size() != 3:
			at.fail("heavies must hold three attacks (after 0, 1-2 and 3+ light attacks)")
		for move: Dictionary in entry.lights + entry.heavies:
			_check_move(at, move)
		for key in ["dash", "finish"]:
			if at.object(entry, key):
				_check_move(at, entry[key])
		at.number_between(entry.get("finish", {}), "blow", 1.0, 100.0)
		for key in ["art", "secret"]:
			if at.object(entry, key):
				at.text(entry[key], "name")
				at.number_between(entry[key], "cost", 1.0, 100.0)
				_check_move(at, entry[key])
		if at.list(entry, "daos", false):
			at.at("daos").unique_ids(entry.daos)
		load("res://scripts/rules/edges.gd").check(at, entry)


static func _check_pairs(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "disciples.json")
	rules.at("pairs").unique_ids(data.entries("disciples", "pairs"))
	for entry: Dictionary in data.entries("disciples", "pairs"):
		var at: RefCounted = rules.at("pairs[%s]" % entry.get("id", "?"))
		var two: Array = Array(str(entry.id).split("+"))
		if two.size() != 2 or two[0] >= two[1] or not two.all(func(id: String) -> bool: return disciple_ids().has(id)):
			at.fail("id must be two disciples in the order of the alphabet, as in hong+lian")
			continue
		at.text(entry, "name")
		_check_move(at, entry)
		for hit: Dictionary in entry.hits:
			at.one_of(hit, "of", two)
		if not two.all(func(id: String) -> bool: return entry.hits.any(func(hit: Dictionary) -> bool: return hit.get("of") == id)):
			at.fail("both must have a hit of their own")


static func _check_officers(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "officers.json")
	rules.unique_ids(data.entries("officers", "officers"))
	rules.at("wards").unique_ids(data.entries("officers", "wards"))
	for entry: Dictionary in data.entries("officers", "wards"):
		rules.at("wards").text(entry, "name")
		rules.at("wards").number_between(entry, "hp", 1, 10000)
		rules.at("wards").number_between(entry, "speed", 1, 20)
		rules.at("wards").object(entry, "look")
	for entry: Dictionary in data.entries("officers", "officers"):
		var at: RefCounted = rules.at("officers[%s]" % entry.get("id", "?"))
		at.text(entry, "name")
		for key in ["hp", "power", "speed", "poise", "scale"]:
			at.number_between(entry, key, 0.1, 100000.0)
		at.one_of(entry, "weapon", WEAPONS)
		if entry.has("second") and at.object(entry, "second"):
			_check_second(at.at("second"), entry.second)
		if entry.has("bow") and at.object(entry, "bow"):
			at.at("bow").boolean(entry.bow, "bows")
			at.at("bow").number_between(entry.bow, "wait", 0.0, 5.0)
		if entry.has("disciple"):
			if disciple(entry.disciple).is_empty():
				at.fail("unknown disciple " + str(entry.disciple))
		else:
			at.object(entry, "look")
		_check_officer_moves(at, entry)


static func _check_second(at: RefCounted, plan: Dictionary) -> void:
	at.number_between(plan, "at", 0.05, 0.95)
	for key in ["speed", "guard"]:
		at.number_between(plan, key, 0.1, 5.0)
	at.integer_between(plan, "chain", 1, 6)
	for key in ["pause", "breath"]:
		at.number_between(plan, key, 0.0, 10.0)
	at.text(plan, "tint")
	at.optional(plan, "borrows", "boolean")
	if plan.has("special"):
		at.number_between(plan.special, "every", 1.0, 60.0)
		_check_officer_moves(at, {"moves": [plan.special]})
	if plan.has("strikes") and at.object(plan, "strikes"):
		var strikes: RefCounted = at.at("strikes")
		strikes.number_between(plan.strikes, "at", 0.05, float(plan.at))
		strikes.number_between(plan.strikes, "seconds", 1.0, 60.0)
		strikes.number_between(plan.strikes, "near", 0.5, 10.0)
		strikes.number_between(plan.strikes, "off", float(plan.strikes.near) + 1.0, 30.0)
		_check_officer_moves(strikes, {"moves": [plan.strikes.alone]})
	if plan.has("moves"):
		_check_officer_moves(at, plan)


static func _check_officer_moves(at: RefCounted, entry: Dictionary) -> void:
	if at.list(entry, "moves", false):
		for move: Dictionary in entry.moves:
			for key in ["windup", "rest", "reach"]:
				at.number_between(move, key, 0.0, 100.0)
			_check_move(at, move)


static func _check_move(at: RefCounted, move: Dictionary) -> void:
	at.one_of(move, "pose", POSES)
	at.number_between(move, "t", 0.1, 10.0)
	at.number(move, "step")
	if not at.list(move, "hits", false):
		return
	for hit: Dictionary in move.hits:
		at.number_between(hit, "at", 0.0, float(move.t))
		at.number_between(hit, "dmg", 0.0, 100.0)
		at.optional(hit, "ink", "boolean")
		at.optional(hit, "vents", "boolean")
		at.optional(hit, "gust", "boolean")
		if hit.has("tithe"):
			at.number_between(hit, "tithe", 0.01, 1.0)
		if hit.has("bodies"):
			at.integer_between(hit, "bodies", 1, 64)
		at.number(hit, "push")
		match hit.get("shape"):
			"arc":
				at.number_between(hit, "range", 0.5, 40.0)
				at.number_between(hit, "angle", 10.0, 360.0)
			"line":
				at.number_between(hit, "range", 0.5, 40.0)
				at.number_between(hit, "width", 0.2, 20.0)
			"circle":
				at.number_between(hit, "radius", 0.5, 40.0)
				at.number(hit, "ahead")
			"stroke":
				at.vec2(hit, "from")
				at.vec2(hit, "to")
				at.number_between(hit, "width", 0.5, 6.0)
			"wave":
				at.integer_between(hit, "gaps", 1, 6)
				at.number_between(hit, "gap", 15.0, 120.0)
				at.number_between(hit, "speed", 1.0, 40.0)
				at.number_between(hit, "range", 1.0, 60.0)
			"bolt":
				at.integer_between(hit, "count", 1, 30)
				at.number(hit, "spread")
				at.number_between(hit, "speed", 1.0, 100.0)
				at.number_between(hit, "range", 1.0, 60.0)
				at.number_between(hit, "width", 0.2, 10.0)
				at.optional(hit, "returns", "boolean")
			_:
				at.fail("unknown hit shape %s" % str(hit.get("shape")))


## A camp must be able to break without one shield having been opened.
static func _check_ranks(at: RefCounted, hold: Dictionary) -> void:
	for key in ["archers", "shields", "drummers"]:
		if hold.has(key):
			at.integer_between(hold, key, 0, int(hold.troops))
	if int(hold.get("shields", 0)) > int(hold.troops) * (1.0 - Balance.number("battle.break_share")):
		at.fail("too many shields for the camp to break")


static func _check_trial(rules: RefCounted) -> void:
	var at: RefCounted = rules.at("trials")
	for key in ["name", "rival", "blurb", "theme"]:
		at.text(trial(), key)
	var plan: Dictionary = trial().trial
	for step: String in plan.order:
		if step not in ["storm", "heart"] and (officer(step).is_empty() or not plan.shades.has(step)):
			at.fail("order names unknown " + step)
	if plan.order.is_empty() or plan.order.back() != "heart":
		at.fail("the heart must come last")


## Outposts, each worth taking for one thing, and the gates they open.
static func _check_posts(at: RefCounted, entry: Dictionary, names: Array) -> void:
	var posts: Array = entry.get("outposts", [])
	var all: Array = names + at.at("outposts").unique_ids(posts)
	all += entry.get("fronts", {}).get("sides", []).map(func(side: Dictionary) -> String: return side.id)
	var opened: Array = entry.get("gates", []).map(func(gate: Dictionary) -> String: return gate.opens)
	for gate: Dictionary in entry.get("gates", []):
		at.at("gates").vec2(gate, "at")
		if not all.has(gate.opens):
			at.fail("a gate is opened by unknown " + str(gate.opens))
	for post: Dictionary in posts:
		at.text(post, "name")
		at.vec2(post, "pos")
		at.integer_between(post, "troops", 10, 60)
		at.number_between(post, "radius", 4.0, 10.0)
		at.one_of(post, "gives", Posts.GIVES)
		if (post.get("gives") == "gate") != opened.has(post.get("id")):
			at.fail("%s gives a gate, or has one, but not both" % post.get("id"))


## Bands on the roads and what stands beside them.
static func _check_roadside(at: RefCounted, entry: Dictionary) -> void:
	for band: Dictionary in entry.get("bands", []):
		at.at("bands").vec2(band, "pos")
		at.at("bands").integer_between(band, "troops", 6, 24)
		if band.has("rides"):
			at.at("bands").number_between(band, "rides", 0.0, 1000.0)
		_check_ranks(at, band)
	for sight: Dictionary in entry.get("sights", []):
		at.at("sights").vec2(sight, "pos")
		at.at("sights").one_of(sight, "kind", ["cart", "shrine", "stall", "shelf", "casting", "bell", "herbs"])
	for find: Dictionary in entry.get("finds", []):
		at.at("finds").vec2(find, "pos")
		at.at("finds").one_of(find, "kind", Finds.KINDS)
		if find.get("kind") in ["stones", "herbs"]:
			at.at("finds").integer_between(find, "amount", 1, 200)
		if find.has("says") and not Text.has(find.says):
			at.fail("no words for " + str(find.says))
		elif find.has("says") and Array(Text.label(find.says).split("\n")).any(func(line: String) -> bool: return line.split("|").size() != 2):
			at.fail("nobody is named as saying " + str(find.says))
	for problem: String in Finds.problems(entry):
		at.fail(problem)


static func _check_territories(errors: Array[String]) -> void:
	var rules := DataRules.new(errors, "territories.json")
	_check_trial(rules)
	var ids: Array = rules.unique_ids(territories())
	var chapters: Array = rules.at("chapters").unique_ids(data.entries("territories", "chapters"))
	for chapter: Dictionary in data.entries("territories", "chapters"):
		for key in ["name", "title", "ending"]:
			rules.at("chapters").text(chapter, key)
		rules.at("chapters").integer_between(chapter, "lands", 1, 8)
	rules.at("treasures").unique_ids(data.entries("territories", "treasures"))
	for entry: Dictionary in territories():
		var at: RefCounted = rules.at("territories[%s]" % entry.get("id", "?"))
		for key in ["name", "rival", "blurb", "yields", "theme"]:
			at.text(entry, key)
		for key in ["map", "half", "start"]:
			at.vec2(entry, key)
		at.number_between(entry, "level", 0.1, 20.0)
		at.one_of(entry, "chapter", chapters)
		var look: Dictionary = entry.get("look", {})
		for key in ["cloth", "trim", "roof"]:
			if not Color.html_is_valid(str(look.get(key, ""))):
				at.fail("its look has no colour for its " + key)
		at.at("look").integer_between(look, "storeys", 1, 3)
		for chapter: Dictionary in data.entries("territories", "chapters"):
			if chapter.id == entry.get("chapter") and scene(chapter.ending).is_empty():
				at.fail("no scene for the end of " + str(chapter.name))
		for need: String in entry.needs.captured:
			if not ids.has(need):
				at.fail("needs unknown territory " + need)
		for prop: Dictionary in entry.get("props", []):
			at.at("props").one_of(prop, "kind", ["jar", "brazier"])
			at.at("props").vec2(prop, "pos")
		at.optional(entry, "river", "vec2")
		for road: Dictionary in entry.get("roads", []):
			at.at("roads").number_between(road, "width", 12.0, 60.0)
		for line: Dictionary in entry.get("roads", []) + entry.get("waters", []) + entry.get("walls", []):
			if at.list(line, "points") and line.points.size() < 2:
				at.fail("a road, water or wall needs two points")
		for clearing: Dictionary in entry.get("clearings", []):
			at.at("clearings").vec2(clearing, "pos")
			at.at("clearings").number_between(clearing, "radius", 4.0, 80.0)
		for bridge: Dictionary in entry.get("bridges", []):
			for key in ["at", "along"]:
				at.at("bridges").vec2(bridge, key)
			for key in ["length", "width"]:
				at.at("bridges").number_between(bridge, key, 4.0, 40.0)
		at.optional(entry, "dark", "boolean")
		for vent: Dictionary in entry.get("vents", []):
			at.at("vents").vec2(vent, "pos")
			if vent.get("of") != "commander" and not entry.strongholds.any(func(hold: Dictionary) -> bool: return hold.id == vent.get("of")):
				at.fail("a vent is fed by unknown " + str(vent.get("of")))
		if entry.has("shut"):
			at.one_of(entry, "shut", ["cliff", "thicket", "street", "lake", "cloud"])
		at.one_of({"job": Jobs.of(entry)}, "job", Jobs.ALL)
		if Jobs.of(entry) == "escort" and ward(entry.escort.who).is_empty():
			at.fail("unknown " + str(entry.escort.who) + " to bring across")
		for problem: String in Posts.problems(entry) + Jobs.problems(entry) + load("res://scripts/rules/battle/companies.gd").problems(entry) + Gust.problems(entry):
			at.fail(problem)
		var names: Array = at.at("strongholds").unique_ids(entry.strongholds)
		for hold: Dictionary in entry.strongholds:
			at.integer_between(hold, "troops", 0 if entry.has("mirror") else 1, 220)
			if hold.has("villagers"):
				at.integer_between(hold, "villagers", 1, 80)
			at.optional(hold, "ring", "boolean")
			if hold.has("relief"):
				at.at("relief").vec2(hold.relief, "pos")
				at.at("relief").integer_between(hold.relief, "troops", 10, 80)
				_check_ranks(at.at("relief"), hold.relief)
			_check_ranks(at, hold)
			if Jobs.of(entry) != "ladder" and not hold.has("comes"):
				at.one_of(hold, "holds", Holdings.EFFECTS)
			if hold.has("holds") and not Text.has("holds_%s_%s" % [entry.get("id", "?"), hold.get("id", "?")]):
				at.fail("no words for what %s holds" % hold.get("id", "?"))
			if hold.has("captain") and not officer(hold.captain).has("bow"):
				at.fail("%s has no answer to a bow" % hold.captain)
			if hold.has("captain") and officer(hold.captain).is_empty():
				at.fail("unknown captain " + str(hold.captain))
			if hold.has("treasure") and treasure(hold.treasure).is_empty():
				at.fail("unknown treasure " + str(hold.treasure))
		_check_posts(at, entry, names)
		_check_roadside(at, entry)
		_check_ranks(at, entry.commander)
		if not entry.has("mirror") and officer(entry.commander.officer).is_empty():
			at.fail("unknown commander " + str(entry.commander.officer))
		if entry.commander.has("again") and officer(entry.commander.again).is_empty():
			at.fail("unknown commander " + str(entry.commander.again))
		if entry.has("gift") and treasure(entry.gift).is_empty():
			at.fail("unknown treasure " + str(entry.gift))
		if entry.has("recruit"):
			at.at("recruit").one_of(entry.recruit, "how", ["yield", "rescue"])
			if disciple(entry.recruit.id).is_empty() or not (names + ["commander"]).has(entry.recruit.stronghold):
				at.fail("recruit names an unknown disciple or stronghold")
