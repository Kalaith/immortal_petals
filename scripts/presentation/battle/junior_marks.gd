extends RefCounted
## The juniors by name over the field, each with a mark in her mentor's colour:
## those near by, and whoever is hurt and on her way back, from further off.
const Text = preload("res://scripts/core/text.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const CompanyList = preload("res://scripts/presentation/battle/company_list.gd")

## Metres within which a junior is named, and one who is hurt.
const NAMED: float = 16.0
const HURT_NAMED: float = 45.0
const HURT := Color("ffb37a")


static func short(one: Trooper) -> String:
	return Catalog.junior(one.junior).short


static func draw(hud: Control, sim: RefCounted, font: Font) -> void:
	for one: Trooper in sim.novices:
		var hurt: bool = one.plight == "away"
		if one.pos.distance_to(sim.hero.pos) > (HURT_NAMED if hurt else NAMED):
			continue
		var at: Vector2 = hud._on_screen(one.pos)
		var words: String = Text.format("junior_away", {"name": short(one)}) if hurt else short(one)
		var big: int = 20 if hurt else 17
		var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		CompanyList.mark(hud, at + Vector2(-wide * 0.5 - 10, -10), CompanyList.tone_of(one.mentor), 4.0)
		hud._words(font, at + Vector2(-160, -4), words, big, HURT if hurt else CompanyList.tone_of(one.mentor), HORIZONTAL_ALIGNMENT_CENTER, 320)


## On the corner map: a dot in her mentor's colour, ringed while she is hurt.
static func dot(on: CanvasItem, one: Trooper, at: Vector2) -> void:
	if not one.plight.is_empty():
		on.draw_circle(at, 8.6, Color("2b2024"))
		on.draw_circle(at, 7.4, HURT)
	on.draw_circle(at, 5.2, Color("2b2024"))
	on.draw_circle(at, 3.8, CompanyList.tone_of(one.mentor))
