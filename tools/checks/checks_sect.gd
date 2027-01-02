extends "res://addons/hatchery/testing/check_module.gd"
## The campaign between battles: what winning brings, who joins and how, and
## that the spoils of each territory are enough for the breakthrough the last
## one asks for.
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Cultivation = preload("res://scripts/rules/cultivation.gd")
const SectView = preload("res://scripts/presentation/sect/sect_view.gd")
const Works = preload("res://scripts/presentation/world/sect_works.gd")


func check_campaign_can_be_finished():
	var run: RefCounted = Run.new_game(1)
	_check("the vale is shut at first", run.territory_block("mist_vale") == "land")
	# A modest win: about a fifth of the garrison by her own side's hands.
	var gains: Dictionary = run.finish_battle(_won("willow_ford", "lian", "hong", 115, 3))
	_check("Hong joins at once", gains.recruit == "hong" and run.roster.has("hong"))
	_check("the ford is enough for the alchemy pavilion", run.build("alchemy"))
	_check("and a pill", run.brew_pill())
	_check("but not yet a breakthrough", run.breakthrough_block("lian") == "land")
	gains = run.finish_battle(_won("mist_vale", "lian", "su", 130, 3))
	_check("the vale lets the leader break through", run.breakthrough_block("lian").is_empty(), run.breakthrough_block("lian") + " qi %d" % run.roster.lian.qi)
	_check("only with a dao chosen", not run.breakthrough("lian") and run.breakthrough("lian", "still_lake"))
	_check("Su comes home as a guest", gains.guest == "su" and not run.roster.has("su"))
	_check("she waits for a lodge", run.heal_block("su") == "lodge")
	_check("which can be built", run.build("lodge"))
	_check("then she heals and joins", run.heal("su") and run.roster.has("su"))
	_check("the gate opens to a founded leader only", run.territory_block("crimson_gate", "lian").is_empty() and run.territory_block("crimson_gate", "su") == "realm")
	run.finish_battle(_won("crimson_gate", "lian", "", 170, 3))
	_check("and the first chapter ends", load("res://scripts/rules/chapters.gd").done(run, "one"))
	return verdict()


func check_breakthrough_changes_her():
	var run: RefCounted = Run.new_game(1)
	var before: Dictionary = run.stats("lian")
	run.captured.append_array(["willow_ford", "mist_vale"])
	run.roster.lian.qi = 360
	run.pills = 1
	_check("breaks through", run.breakthrough("lian", "falling_snow"))
	var after: Dictionary = run.stats("lian")
	_check("stronger", after.hp > before.hp and after.power > before.power)
	_check("her own dao", after.attack_speed > 1.0 and after.dodge_burst > 0.0)
	_check("paid for", run.pills == 0 and run.roster.lian.qi == 0)
	return verdict()


func check_works_only_change_the_looks():
	var run: RefCounted = Run.new_game(1)
	run.stones = 1000
	_check("none before the first land", run.work_block("garden") == "land" and not run.add_work("garden"))
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	var before: Dictionary = run.stats("lian")
	var total: int = 0
	for work: Dictionary in Catalog.works():
		total += int(work.cost.stones)
		_check("%s is done once" % work.id, run.add_work(work.id) and not run.add_work(work.id))
	_check("paid for", run.stones == 1000 - total)
	_check("nobody is stronger for it", run.stats("lian") == before)
	run.works.clear()
	run.stones = 1
	_check("never on credit", run.work_block("garden") == "cost")
	return verdict()


func check_defeat_costs_little():
	var run: RefCounted = Run.new_game(1)
	var result: Dictionary = _won("willow_ford", "lian", "hong", 40, 1)
	result.won = false
	var gains: Dictionary = run.finish_battle(result)
	_check("no land, loot or recruit", run.captured.is_empty() and gains.stones == 0 and not run.roster.has("hong"))
	_check("some cultivation", gains.qi > 0)
	return verdict()


func check_replay_pays_half():
	var run: RefCounted = Run.new_game(1)
	var first: Dictionary = run.finish_battle(_won("willow_ford", "lian", "hong", 50, 3))
	var again: Dictionary = run.finish_battle(_won("willow_ford", "lian", "", 50, 2))
	_check("half the stones", again.stones * 2 == first.stones and not again.first)
	_check("held once", run.captured.size() == 1)
	return verdict()


func _won(land: String, leader: String, recruit: String, kos: int, officers: int) -> Dictionary:
	return {"territory": land, "leader": leader, "won": true, "kos": kos, "officers": officers, "treasures": [], "recruit": recruit}


func check_nothing_built_stands_in_the_way():
	var run: RefCounted = Run.new_game(1)
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	for id: String in run.buildings:
		run.buildings[id] = 2 if id == "meditation" else 1
	for work: Dictionary in Catalog.works():
		run.works.append(work.id)
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	for id: String in SectView.PLACES:
		var at: Vector2 = SectView.PLACES[id][2]
		_check("room to use " + id, view._clear(at).distance_to(at) < 0.01, str(view._clear(at)))
	for kind: String in SectView.SPOTS:
		for at: Vector2 in SectView.SPOTS[kind]:
			_check("room to %s at %s" % [kind, at], view._clear(at).distance_to(at) < 0.01, str(view._clear(at)))
	view.queue_free()
	return verdict()


func check_the_pond_can_be_crossed():
	var run: RefCounted = Run.new_game(1)
	run.works.append("pond")
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var islet: Vector2 = SectView.WORKS.pond.plot + Works.ISLET
	view.master_at = islet.move_toward(Vector2(0, 1), 11.0)
	var top: float = 0.0
	for step in 180:
		view.advance(1.0 / 60.0, view.master_at.direction_to(islet))
		top = maxf(top, view._floor)
	_check("the bridge leads from the court to the pavilion", view.master_at.distance_to(islet) < 1.0, str(view.master_at - islet))
	_check("over its arch", top > 0.9, str(top))
	_check("a chair is offered", view.within_reach().get("id") == "seat", str(view.within_reach()))
	view.sit_down(0)
	view.advance(0.1, Vector2(0, 1))
	_check("still seated while the key is held", view.seat == 0)
	view.advance(0.1, Vector2.ZERO)
	view.advance(0.1, Vector2(0, 1))
	_check("walking stands up", view.seat == -1)
	# However it is walked at, nobody ends in the water.
	var wet: int = 0
	for turn in 24:
		view.master_at = islet + Works.BRIDGE_WAY * (1.0 if turn % 2 else 3.5)
		for step in 90:
			view.advance(1.0 / 60.0, Vector2.from_angle(TAU * turn / 24.0))
			var spot: Vector2 = view.master_at - SectView.WORKS.pond.plot
			if not Works.on_deck(spot) and (spot / Works.POND).length() < 1.0:
				wet += 1
	_check("the railings hold", wet == 0, str(wet))
	view.queue_free()
	return verdict()


func check_the_dice_are_fair_to_the_house():
	var run: RefCounted = Run.new_game(3)
	run.stones = 4
	_check("no stake on credit", run.roll_dice("big", 5).is_empty() and run.stones == 4)
	_check("no unknown call", run.roll_dice("seven", 1).is_empty() and run.stones == 4)
	_check("ten is small", Run.dice_fall([1, 3, 6]) == "small")
	_check("eleven is big", Run.dice_fall([1, 4, 6]) == "big")
	_check("three of a kind is neither", Run.dice_fall([2, 2, 2]) == "triple" and Run.dice_fall([6, 6, 6]) == "triple")
	run.stones = 1000000
	var books: bool = true
	var back: Dictionary = {}
	for call: String in Run.DICE_CALLS:
		var paid: int = 0
		for step in 20000:
			var before: int = run.stones
			var rolled: Dictionary = run.roll_dice(call, 1)
			books = books and run.stones == before - 1 + int(rolled.paid) and rolled.won == (rolled.fell == call)
			paid += int(rolled.paid)
		back[call] = paid / 20000.0
	_check("every stone is accounted for", books)
	_check("small and big return about 97 in 100", absf(back.small - 0.972) < 0.03 and absf(back.big - 0.972) < 0.03, str(back))
	_check("a triple pays less than it risks", back.triple < 1.0, str(back))
	var saved: Dictionary = run.snapshot()
	_check("loading again rolls the same", Run.from_snapshot(saved).roll_dice("big", 5) == run.roll_dice("big", 5))
	return verdict()


func check_the_tea_house_can_be_visited():
	var run: RefCounted = Run.new_game(1)
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	view.master_at = Vector2(0, 18)
	for stop: Vector2 in [Vector2(0, 32.5), view.tea_spot(Vector2(0, 1.5)), view.tea_spot(Vector2(0, -0.8))]:
		for step in 200:
			if view.master_at.distance_to(stop) > 0.15:
				view.advance(1.0 / 60.0, view.master_at.direction_to(stop))
		_check("the way is open to %s" % stop, view.master_at.distance_to(stop) < 0.4, str(view.master_at))
	_check("up onto its floor", view._floor > 0.2)
	_check("the attendant can be spoken to", view.within_reach() == {"kind": "person", "id": "mei"}, str(view.within_reach()))
	view.master_at = SectView.PLACES.dice[2]
	_check("the dice are at hand", view.within_reach().get("id") == "dice", str(view.within_reach()))
	for index in view._seats.size():
		view.sit_down(index)
		view.stand_up()
		_check("room to rise from chair %d" % index, view._clear(view.master_at).distance_to(view.master_at) < 0.01, str(view.master_at))
	# Nobody passes the sect's wall but by the gate.
	for x: float in [-20.0, -6.0, 6.0, 20.0]:
		view.master_at = Vector2(x, 21.0)
		for step in 120:
			view.advance(1.0 / 60.0, Vector2(0, 1))
		_check("the wall holds at %d" % x, view.master_at.y < 23.0, str(view.master_at))
	view.queue_free()
	return verdict()


## Early, middle and late: what each is worth, that breaking through is always
## more whatever qi is left, and that only the realm opens a land.
func check_stages():
	var run: RefCounted = Run.new_game(1)
	var realms: Array = Catalog.realms()
	var mine: Dictionary = run.roster.lian
	var body: float = float(Catalog.disciple("lian").hp)
	_check("she begins at the first layer", run.stage_of("lian") == 0 and run.stats("lian").power == float(Catalog.disciple("lian").power) and Cultivation.stage_name(0, 0) == "Layer 1")
	_check("nine layers, and four stages after them", realms.map(func(realm: Dictionary) -> int: return realm.marks.size() + 1) == [9, 4, 4, 4])
	_check("each with its name", Cultivation.stage_name(0, 8) == "Layer 9" and range(4).map(func(stage: int) -> String: return Cultivation.stage_name(2, stage)) == ["Early", "Middle", "Late", "Perfection"])
	# Every land there will ever be, so that only qi is wanting.
	run.captured = range(15).map(func(index: int) -> String: return Catalog.territories()[index % Catalog.territories().size()].id)
	for realm in realms.size():
		mine.merge({"realm": realm, "qi": 0, "stage": 0}, true)
		var last: Dictionary = run.stats("lian")
		for step in realms[realm].marks.size():
			mine.qi = int(realms[realm].marks[step]) - 1
			_check("not a qi too soon", run.stage_of("lian") == step and is_equal_approx(run.stats("lian").power, last.power))
			mine.qi += 1
			var now: Dictionary = run.stats("lian")
			_check("step %d of realm %d" % [step + 1, realm], run.stage_of("lian") == step + 1 and now.power > last.power and now.hp > last.hp)
			last = now
		mine.qi = 90000
		_check("and no more", run.stage_of("lian") == realms[realm].marks.size() and run.stats("lian").power == last.power)
		if realm == realms.size() - 1:
			_check("four in a hundred for each at the top", is_equal_approx(last.hp, body * float(realms[realm].hp) * 1.12))
			break
		var way: float = [0.4, 0.6, 0.6][realm]
		_check("part of the way by the last step", is_equal_approx(last.hp, body * lerpf(float(realms[realm].hp), float(realms[realm + 1].hp), way)))
		mine.merge({"realm": realm + 1, "qi": 0, "stage": 0}, true)
		var through: Dictionary = run.stats("lian")
		_check("breaking through with nothing left is still more", through.hp > last.hp and through.power > last.power)
	# What she has reached she keeps, whatever her qi; a breakthrough begins anew.
	mine.merge({"realm": 1, "qi": 0, "stage": 2}, true)
	_check("a step once reached is hers", run.stage_of("lian") == 2)
	run.captured = Catalog.territories().map(func(land: Dictionary) -> String: return land.id)
	mine.merge({"realm": 0, "qi": int(realms[1].qi), "stage": 8}, true)
	run.pills = 5
	_check("the next realm is entered at its beginning", run.breakthrough("lian", "still_lake") and run.stage_of("lian") == 0 and mine.stage == 0)
	run.captured.clear()
	# A campaign too short for the realm above says nothing of it.
	var lands: Array = Catalog.territories().duplicate()
	Catalog.territories().resize(3)
	mine.merge({"realm": Catalog.highest_realm(), "qi": 90000, "stage": 0}, true)
	_check("no step leads to a realm out of reach", mine.realm == 1 and Cultivation.marks(run, "lian").is_empty() and run.stage_of("lian") == 0)
	Catalog.territories().assign(lands)
	# Only the realm is asked for.
	mine.realm = 0
	run.captured.assign(["willow_ford", "mist_vale"])
	_check("a last layer opens no gate", run.stage_of("lian") == 8 and run.territory_block("crimson_gate", "lian") == "realm")
	run.captured.assign(Catalog.territories().map(func(land: Dictionary) -> String: return land.id))
	mine.merge({"realm": 3, "qi": 0}, true)
	_check("heaven asks for the realm alone", run.territory_block(Catalog.trial().id, "lian").is_empty(), run.territory_block(Catalog.trial().id, "lian"))
	# Told once, as it happens.
	run = Run.new_game(1)
	var gains: Dictionary = run.finish_battle(_won("willow_ford", "lian", "hong", 115, 3))
	_check("the first land brings a step", gains.get("stages", {}) == {"lian": run.stage_of("lian")} and run.stage_of("lian") > 0, str(gains.get("stages")))
	gains = run.finish_battle({"territory": "willow_ford", "leader": "lian", "won": false, "kos": 1, "officers": 0, "treasures": [], "recruit": ""})
	_check("and is not told again", not gains.get("stages", {}).has("lian"))
	return verdict()


## Walking round any hall, from any side and height of the camera, the master is
## never behind it: it sinks, its walls stay walls, and it comes back whole.
func check_sect_hall_clearance():
	var run: RefCounted = Run.new_game(3)
	for id: String in run.buildings:
		run.buildings[id] = 2 if id == "meditation" else 1
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	for id: String in ["lodge", "alchemy", "forge", "meditation"]:
		var middle: Vector2 = SectView.PLACES[id][0]
		var hidden: int = 0
		var sunk: int = 0
		for step in 12:
			view.master_at = view._clear(middle + Vector2.from_angle(TAU * step / 12.0) * 6.2)
			for turn in 6:
				view.yaw = TAU * turn / 6.0
				view.pitch = [-0.15, -0.55][(step + turn) % 2]
				view._eye = Vector3.INF
				view._focus = Vector3(view.master_at.x, 1.5, view.master_at.y)
				for tick in 50:
					view._look(1.0 / 60.0)
				for one: Dictionary in view.sight._things[id]:
					var behind: bool = view.sight.hides(one, Vector3(view.master_at.x, 0.0, view.master_at.y), view._eye, 0.2)
					sunk += 1 if one.now < 0.5 else 0
					hidden += 1 if behind and one.node.scale.y > 0.3 else 0
		_check("%s never hides the master" % id, hidden == 0, str(hidden))
		_check("%s was in the way at times, and not always" % id, sunk > 3 and sunk < 60, str(sunk))
		view.master_at = SectView.PLACES[id][2]
		_check("%s is still solid" % id, view._clear(middle + Vector2(0.5, 0)).distance_to(middle) > 2.0)
		# From outside, looking at its front: as it is used.
		var out: Vector2 = middle.direction_to(view.master_at)
		view.yaw = atan2(out.x, out.y)
		view.pitch = -0.3
		view._eye = Vector3.INF
		for tick in 90:
			view._look(1.0 / 60.0)
		_check("%s stands whole to one who comes to use it" % id, view.sight.standing(id) == 1.0 and view._halls[id].scale == Vector3.ONE, str(view.sight.standing(id)))
	# A fixed look at something shows it as it was built.
	view.master_at = view._clear(SectView.PLACES.lodge[0] + Vector2(6.0, 0))
	view.yaw = -PI * 0.5
	for tick in 60:
		view._look(1.0 / 60.0)
	_check("the lodge has sunk, all but its floor", view.sight.standing("lodge") < 0.5 and not view._halls.lodge.visible and view._floors.lodge.visible, str(view.sight.standing("lodge")))
	view.gaze = {"from": Vector3(5, 4, 11), "at": Vector3(18, 2, 11)}
	for tick in 60:
		view._look(1.0 / 60.0)
	_check("and is whole for a fixed look", view.sight.standing("lodge") == 1.0 and view._halls.lodge.visible and not view._floors.lodge.visible)
	view.queue_free()
	return verdict()


## On full grounds nothing hides the master from any side, by every place there
## is to use; a work finished meanwhile leaves nothing of the old grounds behind.
func check_sect_view_rebuild():
	var run: RefCounted = Run.new_game(3)
	for land: Dictionary in Catalog.territories():
		run.captured.append(land.id)
	for id: String in run.buildings:
		run.buildings[id] = 1
	for work: Dictionary in Catalog.works():
		if work.id != "pond":
			run.works.append(work.id)
	var view := SectView.new(run)
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	_check("no pavilion yet", not view.sight._things.has("pavilion"))
	_look_round(view, "before")
	var blocks: int = view._blocks.size()
	run.works.append("pond")
	view.finish_work("pond")
	view.gaze = {}
	_check("the pond's pavilion is known", view.sight._things.pavilion.size() == 1)
	_check("nothing of the old grounds is held", view.sight._things.land.all(func(one: Dictionary) -> bool: return one.node == null or (is_instance_valid(one.node) and not one.node.is_queued_for_deletion() and view._land.is_ancestor_of(one.node))))
	_check("and what was solid still is", view._blocks.size() > blocks - 12 and view._clear(Vector2(3.75, 23.6)).distance_to(Vector2(3.75, 24)) > 0.8)
	_look_round(view, "after")
	view.master_at = SectView.WORKS.pond.plot + Works.ISLET
	for tick in 60:
		view._look(1.0 / 60.0)
	_check("the pavilion stands round one who is in it", view.sight.standing("pavilion") == 1.0)
	view.queue_free()
	return verdict()


func _look_round(view: SectView, when: String) -> void:
	var spots: Array = SectView.PLACES.keys().filter(func(id: String) -> bool: return id != "dice").map(func(id: String) -> Vector2: return SectView.PLACES[id][2])
	spots.append_array([Vector2(0, 21.5), Vector2(0, -4.0), Vector2(-5, 7), Vector2(15, -13), Vector2(-14, -18)])
	var hidden: Array = []
	var sunk: int = 0
	for spot: Vector2 in spots:
		view.master_at = view._clear(spot)
		for turn in 6:
			view.yaw = TAU * turn / 6.0
			view.pitch = [-0.15, -0.5][turn % 2]
			view._eye = Vector3.INF
			view._focus = Vector3(view.master_at.x, 1.5, view.master_at.y)
			for tick in 45:
				view._look(1.0 / 60.0)
			for key: String in view.sight._things:
				for one: Dictionary in view.sight._things[key]:
					sunk += 1 if one.now < 0.5 else 0
					if one.now > 0.3 and view.sight.hides(one, Vector3(view.master_at.x, 0.0, view.master_at.y), view._eye, 0.2):
						hidden.append("%s at %s, turn %d" % [key, spot, turn])
	_check("%s: never hidden" % when, hidden.is_empty(), str(hidden.slice(0, 4)))
	_check("%s: things do sink" % when, sunk > 10, str(sunk))
