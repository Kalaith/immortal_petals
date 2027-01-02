extends "res://addons/hatchery/testing/check_module.gd"
## A face of her own for every junior (rules/faces.gd), and for nobody else.
const Faces = preload("res://scripts/rules/faces.gd")
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const DataRules = preload("res://addons/hatchery/core/data_rules.gd")
const Head = preload("res://scripts/presentation/world/lian_portrait.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const JuniorView = preload("res://scripts/presentation/battle/junior_view.gd")
const Panel_ = preload("res://scripts/presentation/sect/panel.gd")
const Peril_ = preload("res://tools/checks/checks_peril.gd")


func check_junior_faces():
	var rule: Dictionary = Balance.dict("faces")
	var people: Array = Catalog.juniors()
	for who: Dictionary in people:
		var face: Dictionary = JuniorView.look_of(who.id, "lian").face
		_check("%s: the same face every time" % who.id, face == JuniorView.look_of(who.id, "hong").face)
		_check("%s: within bounds" % who.id, Faces.PARTS.all(func(part: String) -> bool: return face[part] >= rule.parts[part][0] and face[part] <= rule.parts[part][2]))
		for other: Dictionary in people:
			if other != who:
				_check("%s is not %s" % [who.id, other.id], Faces.apart(face, JuniorView.look_of(other.id, "lian").face) >= float(rule.apart))
	_check("whatever is set by hand stays", is_equal_approx(Faces.of("anyone", {"jaw": 0.05}).jaw, 0.05))
	_check("and changes nothing else", Faces.of("anyone", {"jaw": 0.05}).skin == Faces.of("anyone").skin)
	_check("the data itself is untouched", people.all(func(who: Dictionary) -> bool: return not who.look.get("face", {}).has("wide")))
	# 24 still to come: how many pairs would need a hand.
	var close: int = 0
	for one in 24:
		for other in one:
			close += int(Faces.apart(Faces.of("made_up_%d" % one), Faces.of("made_up_%d" % other)) < float(rule.apart))
	_check("hardly two of 24 are alike", close <= 6, "%d of 276 pairs" % close)
	var errors: Array[String] = []
	var twin: Dictionary = people[0].duplicate(true)
	twin.id = "twin"
	twin.look["face"] = JuniorView.look_of(people[0].id, "lian").face
	Faces.check(DataRules.new(errors, "x"), [people[0], twin])
	_check("two with one face are refused", errors.size() == 1, str(errors))
	errors.clear()
	twin.look["face"] = {"jaw": 3.0}
	Faces.check(DataRules.new(errors, "x"), [twin])
	_check("and a face that goes too far", errors.size() == 1, str(errors))
	return verdict()


func check_the_dead_keep_their_faces():
	var run: RefCounted = Peril_.Run.new_game(21)
	run.Juniors.join(run, "xiaoyu", "lian")
	var alive: Dictionary = Panel_.look_of(run, "xiaoyu")
	run.finish_battle(Peril_.fared(run, {"xiaoyu": "lost"}))
	_check("she has died", run.fallen.has("xiaoyu") and not run.juniors.has("xiaoyu"))
	_check("and looks in the annals as she did", Panel_.look_of(run, "xiaoyu") == alive)
	return verdict()


func check_faces_fit():
	var rule: Dictionary = Balance.dict("faces")
	var plain: Array = Head._head_surface().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for part: String in Faces.PARTS:
		for end in [0, 2]:
			var face: Dictionary = {}
			for other: String in Faces.PARTS:
				face[other] = rule.parts[other][end if other == part else 1]
			var bent: Array = Head._head_surface(face).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			# Where the hair and the ears are fitted, sideways, nothing moves.
			_check("%s: the hair fits" % part, range(plain.size()).all(func(at: int) -> bool: return plain[at].y < 0.112 or absf(plain[at].x - bent[at].x) < 0.0006))
			_check("%s: what lies on the face stays on it" % part, range(1, 10).all(func(step: int) -> bool: return absf(Head._face_at(Vector2(0.03, 0.05 + step * 0.01), 0.002, face).z - Head._face_at(Vector2(0.03, 0.05 + step * 0.01), 0.0, face).z - 0.002) < 0.0001))
	for who: Dictionary in Catalog.attendants():
		_check("%s keeps the old one" % who.id, not who.look.has("face"))
	for id: String in Catalog.disciple_ids():
		_check("%s has her own" % id, not Catalog.disciple(id).look.has("face"))
	return verdict()
