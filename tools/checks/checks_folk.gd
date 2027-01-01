extends "res://addons/hatchery/testing/check_module.gd"
## Those who live at the sect: who comes with what, that all of them can get
## where they are going, and that the place is busy.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const Folk = preload("res://scripts/presentation/sect/folk.gd")


func check_everything_built_brings_someone():
	var run: RefCounted = Run.new_game(1)
	_check("one at the start", run.attendants().size() == 1, str(run.attendants()))
	var before: int = run.attendants().size()
	for id: String in Catalog.BUILDINGS:
		run.buildings[id] = int(run.buildings[id]) + 1
		_check("someone comes with %s" % id, run.attendants().size() > before)
		before = run.attendants().size()
	for work: Dictionary in Catalog.works():
		run.works.append(work.id)
		_check("someone comes with the %s" % work.id, run.attendants().size() > before)
		before = run.attendants().size()
	_check("everyone has come", before == Catalog.attendants().size())
	for who: Dictionary in Catalog.attendants():
		_check("%s has a post" % who.id, Folk.POSTS.has(who.id))
	return verdict()


func check_a_full_sect_keeps_busy():
	var view := SectView.new(_grown())
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var folk: Folk = view.folk
	# The same day every time.
	folk._rng.seed = 5
	# Lambdas copy plain counts, so this is kept in a dictionary.
	var tally: Dictionary = {"clash": 0, "fan": 0}
	folk.heard.connect(func(cue: String, _at: Vector2, _pitch: float) -> void: tally[cue] += 1)
	for step in 20:
		folk.advance(0.01)
	_check("everyone is in", folk.people.size() == Catalog.attendants().size() + 4, str(folk.people.size()))
	_check("two are sparring already", not folk._bouts[0].is_empty())
	# Every post can be walked to, from the gate.
	for id: String in Folk.POSTS:
		for index in Folk.POSTS[id].at.size():
			var who: Dictionary = folk.people[id].duplicate()
			folk._work(id, who)
			var to: Vector2 = who.spot if who.door == Folk.NOWHERE else who.door
			_check("%s can stand at post %d" % [id, who.post], view._clear(to).distance_to(to) < 0.05, "%s pushed to %s" % [to, view._clear(to)])
			var path: Array = folk.way(Vector2(0, 21), to)
			_check("%s can reach post %d" % [id, who.post], path.size() < 2 or (path[-2] as Vector2).distance_to(to) < 40.0 and folk._straight(path[-2], to), str(path))
	var moved: Dictionary = {}
	var did: Dictionary = {}
	var astray: Array = []
	for step in 2400:
		folk.advance(1.0 / 15.0)
		if step % 15 != 0:
			continue
		for id: String in folk.people:
			var who: Dictionary = folk.people[id]
			did[who.doing] = int(did.get(who.doing, 0)) + (1 if folk._there(who) else 0)
			moved[id] = maxf(float(moved.get(id, 0.0)), (who.pos as Vector2).distance_to(who.figure.get_meta("began", who.pos)))
			if not who.figure.has_meta("began"):
				who.figure.set_meta("began", who.pos)
			if who.out == Folk.NOWHERE and view._clear(who.pos).distance_to(who.pos) > 0.2:
				astray.append([id, who.pos, who.doing])
	_check("nobody walks through walls", astray.is_empty(), str(astray.slice(0, 5)))
	for doing: String in ["work", "spar", "train", "sit", "talk", "stroll", "tea"]:
		_check("someone goes to %s" % doing, int(did.get(doing, 0)) > 0, str(did))
	for id: String in folk.people:
		_check("%s gets about" % id, id == "mei" or float(moved[id]) > 2.0, "%.1f m" % moved[id])
	_check("blades are heard", tally.clash > 30 and tally.fan > 10, str(tally))
	print("  160 s of the sect, seconds spent: %s" % did)
	view.queue_free()
	return verdict()


func check_a_talk_stops_work_and_lets_it_go():
	var view := SectView.new(_grown())
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	for step in 20:
		view.folk.advance(0.01)
	var smith: Dictionary = view.people.gu
	if smith.doing == "spar":
		view.folk._end_bout(0)
		view.folk._work("gu", smith)
		view.folk._put_there(smith)
	view.master_at = smith.out
	_check("the smith is spoken to from below", view.within_reach() == {"kind": "person", "id": "gu"}, str(view.within_reach()))
	view.face("gu")
	view.folk.advance(0.1)
	_check("he puts the hammer down", smith.doing == "talk" and not smith.figure._busy)
	_check("and stays on his floor", smith.figure.position.y > 0.3, str(smith.figure.position))
	view.dismiss("gu")
	for step in 40:
		view.folk.advance(0.05)
	_check("then goes back to his day", smith.doing != "talk", smith.doing)
	view.queue_free()
	return verdict()


func _grown() -> RefCounted:
	var run: RefCounted = Run.new_game(1)
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	for id: String in run.buildings:
		run.buildings[id] = 2 if id == "meditation" else 1
	for work: Dictionary in Catalog.works():
		run.works.append(work.id)
	run.join("hong")
	run.join("su")
	return run
