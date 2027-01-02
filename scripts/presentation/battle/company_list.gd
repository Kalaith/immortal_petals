extends RefCounted
## The companies of a split expedition (companies.gd) under the map: who leads
## each, where she is going and how it stands there, each with a mark in her own
## colour that is on the map as well, at its edge when she is beyond it.
const Text = preload("res://scripts/core/text.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Peril = preload("res://scripts/rules/battle/peril.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const FieldMap = preload("res://scripts/presentation/ui/field_map.gd")
const LINE: float = 52.0


static func tone_of(one: RefCounted) -> Color:
	var trim := Color(one.info.look.trim)
	return Color.from_hsv(trim.h, trim.s * 0.6, maxf(trim.v, 0.96))


static func draw(hud: Control, sim: RefCounted, font: Font, from: Vector2, wide: float) -> void:
	if sim.companies.is_empty() or not sim.outcome.is_empty():
		return
	var at: Vector2 = from + Vector2(0, 34)
	hud.draw_rect(Rect2(at - Vector2(10, 28), Vector2(wide + 20, sim.companies.size() * LINE + 62.0)), Color(0.05, 0.04, 0.08, 0.45))
	var out: bool = false
	for entry: Dictionary in sim.companies:
		var led: bool = entry.who == sim.hero
		mark(hud, at + Vector2(8, -7), tone_of(entry.who), 7.0)
		hud._words(font, at + Vector2(24, 0), Text.format("company_led" if led else "company_line", {"name": entry.who.info.short, "road": entry.road}), 20, tone_of(entry.who))
		if not led:
			var fallen: String = _fallen(sim, entry)
			var words: String = doing(sim, entry) if fallen.is_empty() else fallen
			hud._words(font, at + Vector2(24, 23), words, _fit(font, words, wide - 24.0, 18), Color("fff3df") if fallen.is_empty() else Color("ff8a72"))
			out = out or (not entry.back and Companies.target(sim, entry) >= 0)
		at.y += LINE if not led else 30.0
	hud._words(font, at, Text.format("company_change", {"name": Companies.next(sim).info.short}), 18, Color("f3d9ae"))
	hud._words(font, at + Vector2(0, 23), Text.label("company_rally" if out else "company_send"), 18, Color("f3d9ae"))


## The size at which words stay within the list, `size` at most.
static func _fit(font: Font, words: String, wide: float, size: int) -> int:
	while size > 13 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide:
		size -= 1
	return size


## Who of hers is down, and for how much longer she can be come to.
static func _fallen(sim: RefCounted, entry: Dictionary) -> String:
	for one: RefCounted in sim.novices:
		if one.plight == "down" and Peril.company(sim, one) == entry.who:
			return Text.format("company_fallen", {"name": Catalog.junior(one.junior).short, "seconds": ceili(Peril.left(sim, one))})
	return ""


## What a company the player does not lead is about, in a few words.
static func doing(sim: RefCounted, entry: Dictionary) -> String:
	var state: String = Companies.state(sim, entry)
	if state == "back":
		return Text.label("company_way_back")
	var camp: Dictionary = sim.camps[Companies.target(sim, entry)]
	if state == "fight" and int(camp.hold) <= 0:
		return Text.format("company_captain", {"place": camp.name})
	return Text.format("company_" + state, {"place": camp.name, "count": camp.hold})


static func mark(on: CanvasItem, at: Vector2, tone: Color, big: float) -> void:
	for step: Array in [[big + 2.5, FieldMap.INK], [big, tone]]:
		var out: float = step[0]
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -out), at + Vector2(out, 0), at + Vector2(0, out), at + Vector2(-out, 0)]), step[1])
