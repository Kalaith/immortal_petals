extends RefCounted
## The face of each junior, worked out from who she is: the same on every screen
## and after every loading, and nothing of it is saved. `faces` in balance.json
## says how far each part may go: `parts` is part -> [least, plain, most], and
## the head and its features (lian_portrait.gd, named_portrait.gd) read them by
## these names. `face` in her `look` in juniors.json sets any of them by hand.
##
## Nobody is plain all over: every part leaves the middle by a third of the way at
## least, to one side or the other, and that is what tells two of them apart.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const PARTS: Array[String] = [
	"wide", "long", "jaw", "chin", "cheek", "nose", "bridge", "eye_size", "eye_apart", "eye_slant", "eye_open",
	"brow_high", "brow_slant", "brow_thick", "mouth_wide", "mouth_full", "mouth_lift", "skin",
]
const MARKS: Array[String] = ["", "mole", "freckles"]


## Everything about her face: a number for each of PARTS, `mark` and `mark_side`.
static func of(id: String, by_hand: Dictionary = {}) -> Dictionary:
	var rule: Dictionary = Balance.dict("faces")
	var made: Dictionary = {}
	for part: String in PARTS:
		var dice := _dice(id, part)
		var span: Array = rule.parts[part]
		made[part] = lerpf(span[1], span[0] if dice.randf() < 0.5 else span[2], dice.randf_range(0.34, 1.0))
	var dice := _dice(id, "mark")
	made["mark"] = MARKS[dice.randi_range(1, 2)] if dice.randf() < float(rule.marked) else ""
	made["mark_side"] = -1.0 if dice.randf() < 0.5 else 1.0
	made.merge(by_hand, true)
	return made


## Her own dice for each part, so that one more part changes none of the others.
static func _dice(id: String, part: String) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = ("%s/%s" % [id, part]).hash()
	return dice


## How unlike two faces are: 0 the same, 1 as far apart as faces go. What is seen
## first counts for most (`weights` in balance.json; 1 when not named).
static func apart(one: Dictionary, other: Dictionary) -> float:
	var rule: Dictionary = Balance.dict("faces")
	var sum: float = 0.0
	var whole: float = 0.0
	for part: String in PARTS:
		var span: Array = rule.parts[part]
		var weight: float = float(rule.weights.get(part, 1.0))
		sum += weight * absf(float(one[part]) - float(other[part])) / (float(span[2]) - float(span[0]))
		whole += weight
	return sum / whole


static func check(rules: RefCounted, people: Array) -> void:
	var rule: Dictionary = Balance.dict("faces")
	rules.number_between(rule, "marked", 0.0, 1.0)
	rules.number_between(rule, "apart", 0.05, 0.6)
	for part: String in PARTS:
		var span: Variant = rule.get("parts", {}).get(part)
		if not span is Array or span.size() != 3 or not (span[0] < span[1] and span[1] < span[2]):
			rules.fail("faces: %s needs [least, plain, most]" % part)
			return
	var seen: Dictionary = {}
	for one: Dictionary in people:
		var by_hand: Dictionary = one.get("look", {}).get("face", {})
		for part: String in by_hand:
			if part in ["mark", "mark_side"]:
				continue
			if not PARTS.has(part) or float(by_hand[part]) < float(rule.parts[part][0]) or float(by_hand[part]) > float(rule.parts[part][2]):
				rules.fail("the face of %s: %s is unknown or goes too far" % [one.get("id", "?"), part])
				return
		if not MARKS.has(by_hand.get("mark", "")):
			rules.fail("the face of %s: unknown mark" % one.get("id", "?"))
		var face: Dictionary = of(one.get("id", ""), by_hand)
		for other: String in seen:
			if apart(face, seen[other]) < float(rule.apart):
				rules.fail("%s and %s look too much alike (%.2f): give one of them a `face`" % [one.id, other, apart(face, seen[other])])
		seen[one.get("id", "")] = face
