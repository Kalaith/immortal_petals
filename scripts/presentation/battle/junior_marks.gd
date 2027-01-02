extends RefCounted
## The juniors by name over the field, each with a mark in her mentor's colour:
## those near by, whoever is hurt and on her way back, from further off, and one
## who is down from anywhere, with what is left of the time to come to her.
const Text = preload("res://scripts/core/text.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Peril = preload("res://scripts/rules/battle/peril.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const CompanyList = preload("res://scripts/presentation/battle/company_list.gd")

## Metres within which a junior is named, and one who is hurt.
const NAMED: float = 16.0
const HURT_NAMED: float = 45.0
## What there is to say at rest: for one who will be back, and one who will not.
const LINES: Dictionary = {"junior_rest_": 4, "junior_spent_": 3}
const SEATED: float = 1.15
const HURT := Color("ffb37a")
const DOWN := Color("ff5a46")
const HELP := Color("a8f0b4")
## Clear of the list of goals, the map, and what is said.
const CLEAR := Rect2(700, 250, 820, 470)
## Seconds one who was not reached is still seen.
const FADES: float = 2.5
## As much at the right as the list of companies and half the words of a mark take.
const LISTED: float = 560.0


static func short(one: Trooper) -> String:
	return Catalog.junior(one.junior).short


static func draw(hud: Control, sim: RefCounted, font: Font) -> void:
	for one: Trooper in sim.novices:
		if one.plight in ["down", "left"]:
			continue
		var hurt: bool = one.plight == "away"
		if one.pos.distance_to(sim.hero.pos) > (HURT_NAMED if hurt else NAMED):
			continue
		var at: Vector2 = hud._on_screen(one.pos)
		if not Rect2(Vector2.ZERO, hud.size).grow(160).has_point(at):
			continue
		var resting: bool = one.plight == "safe"
		if resting:
			# Close over her head now that she sits.
			at = hud.camera.unproject_position(Vector3(one.pos.x, SEATED, one.pos.y))
		var words: String = Text.format("junior_away" if hurt else "junior_rests", {"name": short(one)}) if hurt or resting else short(one)
		var big: int = 20 if hurt else 17
		var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		CompanyList.mark(hud, at + Vector2(-wide * 0.5 - 10, -10), CompanyList.tone_of(one.mentor), 4.0)
		hud._words(font, at + Vector2(-160, -4), words, big, HURT if hurt or resting else CompanyList.tone_of(one.mentor), HORIZONTAL_ALIGNMENT_CENTER, 320)
		if resting and one.speaking > 0.0:
			hud._words(font, at + Vector2(-300, -32), line(one), 22, Color("fff3df"), HORIZONTAL_ALIGNMENT_CENTER, 600)


	var place: int = 0
	for one: Trooper in sim.novices:
		if one.plight == "down":
			_cry(hud, sim, font, one, place)
			place += 1


## What she says now; each her own first, and then the next.
static func line(one: Trooper) -> String:
	var kind: String = "junior_rest_" if Peril.comes_back(one) else "junior_spent_"
	return Text.label(kind + str((one.said + one.slot) % int(LINES[kind]) + 1))


## Over one who is down: a ring that closes as the time runs out, and opens again
## in green as she is helped up. Out of the picture it waits at the edge of it.
static func _cry(hud: Control, sim: RefCounted, font: Font, one: Trooper, place: int) -> void:
	var spot := Vector3(one.pos.x, 2.0, one.pos.y)
	var at: Vector2 = hud.camera.unproject_position(spot)
	if hud.camera.is_position_behind(spot):
		at = Vector2(hud.size.x - at.x, CLEAR.end.y)
	# Under the banner while one is up.
	var top: float = 440.0 if hud._banner_left > 0.0 else CLEAR.position.y
	# Beside the list of companies, never over it.
	var end := Vector2(minf(CLEAR.end.x, hud.size.x - LISTED), CLEAR.end.y) if not sim.companies.is_empty() else CLEAR.end
	var held: Vector2 = at.clamp(Vector2(CLEAR.position.x, top), end)
	if held != at:
		held.y = clampf(held.y - place * 92.0, top, CLEAR.end.y)
	var share: float = Peril.left(sim, one) / float(sim.rules.peril.window)
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
	hud.draw_circle(held, 31.0, Color(0.12, 0.03, 0.05, 0.72))
	hud.draw_arc(held, 27.0, -PI * 0.5, -PI * 0.5 + TAU * share, 40, DOWN.lerp(Color.WHITE, beat * 0.35), 7.0, true)
	if one.helped > 0.0:
		hud.draw_arc(held, 18.0, -PI * 0.5, -PI * 0.5 + TAU * minf(one.helped / float(sim.rules.peril.help), 1.0), 32, HELP, 6.0, true)
	hud._words(font, held + Vector2(-30, 9), str(ceili(Peril.left(sim, one))), 24, Color("fff3df"), HORIZONTAL_ALIGNMENT_CENTER, 60)
	hud._words(font, held + Vector2(-250, -40), Text.format("junior_is_down", {"name": short(one), "far": roundi(one.pos.distance_to(sim.hero.pos))}), 25, DOWN.lerp(Color("ffe2c8"), 0.45 + beat * 0.3), HORIZONTAL_ALIGNMENT_CENTER, 500)
	hud._words(font, held + Vector2(-250, 56), _what_to_do(sim, one), 19, Color("fff3df"), HORIZONTAL_ALIGNMENT_CENTER, 500)


## To come to her; or, where another company is hers, to lead that one.
static func _what_to_do(sim: RefCounted, one: Trooper) -> String:
	var head: RefCounted = Peril.nearest(sim, one)
	if head == null or head == sim.hero:
		return Text.label("junior_stand_by")
	return Text.format("junior_with_company" if Calls.Companies.next(sim) != head else "junior_lead_hers", {"mentor": head.info.short})


## Where she is, for the banner: nothing when they are all together.
static func where(sim: RefCounted, id: String) -> String:
	for one: Trooper in sim.novices:
		var head: RefCounted = Peril.company(sim, one)
		if one.junior == id and head != null and head != sim.hero:
			return Text.format("junior_where", {"mentor": head.info.short, "road": Calls.Companies.of(sim, head).road})
	return ""


## On either map: whoever is down, held inside it.
static func cries(on: Control, sim: RefCounted, middle: Vector2, scale_by: float) -> void:
	for one: Trooper in sim.novices:
		if one.plight == "down":
			var at: Vector2 = (middle + one.pos * scale_by).clamp(Vector2.ONE * 16.0, on.size - Vector2.ONE * 16.0)
			var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
			on.draw_circle(at, 11.0 + beat * 3.0, Color("2b2024"))
			on.draw_circle(at, 9.0 + beat * 3.0, DOWN)
			on.draw_circle(at, 4.5, CompanyList.tone_of(one.mentor))


## On the corner map: a dot in her mentor's colour, ringed while she is hurt.
static func dot(on: CanvasItem, one: Trooper, at: Vector2) -> void:
	if not one.plight.is_empty():
		on.draw_circle(at, 8.6, Color("2b2024"))
		on.draw_circle(at, 7.4, HURT)
	on.draw_circle(at, 5.2, Color("2b2024"))
	on.draw_circle(at, 3.8, CompanyList.tone_of(one.mentor))
