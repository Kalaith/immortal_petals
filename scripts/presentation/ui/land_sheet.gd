extends Control
## The whole of a land on one sheet of paper: in a battle, while the map is
## held open, with how things stand; on the map table, as it will be found.
const CompanyList = preload("res://scripts/presentation/battle/company_list.gd")
const JuniorMarks = preload("res://scripts/presentation/battle/junior_marks.gd")
const FieldMap = preload("res://scripts/presentation/ui/field_map.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Text = preload("res://scripts/core/text.gd")

var land: Dictionary = {}
var sim: RefCounted = null
## Names beside the marks: not on a small sheet.
var named: bool = true
var _picture: Texture2D


func _init(shown: Dictionary, battle: RefCounted = null, names: bool = true) -> void:
	land = shown
	sim = battle
	named = names
	_picture = FieldMap.picture(land)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The largest sheet of this land's shape that fits in `room`.
func fit(room: Vector2) -> void:
	var half := Vector2(land.half[0], land.half[1])
	size = half * 2.0 * minf(room.x / (half.x * 2.0), room.y / (half.y * 2.0))


func _process(_delta: float) -> void:
	if sim != null and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var edge: float = 18.0 if named else 7.0
	draw_rect(Rect2(Vector2.ZERO, size).grow(edge), FieldMap.PAPER.darkened(0.06))
	draw_rect(Rect2(Vector2.ZERO, size).grow(edge * 0.5), Color(FieldMap.INK, 0.45), false, 2.0)
	draw_texture_rect(_picture, Rect2(Vector2.ZERO, size), false)
	var scale_by: float = size.x / (float(land.half[0]) * 2.0)
	var mark_size: float = 15.0 if named else 7.0
	var font: Font = Style.palette.body_font
	var written: Array[Rect2] = []
	var marks: Array[Dictionary] = FieldMap.marks(land, sim)
	for mark: Dictionary in marks:
		var at: Vector2 = size * 0.5 + mark.pos * scale_by
		FieldMap.draw_mark(self, mark, at, mark_size, scale_by)
		if named and not str(mark.name).is_empty():
			var wide: float = font.get_string_size(mark.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var from := Vector2(clampf(at.x - wide * 0.5, 0.0, size.x - wide), at.y + 38.0)
			# Above its mark where a neighbour's name is in the way.
			if written.any(func(other: Rect2) -> bool: return other.intersects(Rect2(from - Vector2(4, 20), Vector2(wide + 8, 26)))):
				from.y = at.y - 24.0
			written.append(Rect2(from - Vector2(4, 20), Vector2(wide + 8, 26)))
			draw_string_outline(font, from, mark.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, FieldMap.PAPER)
			draw_string(font, from, mark.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, FieldMap.INK)
	if named and marks.any(func(mark: Dictionary) -> bool: return mark.kind == "rumour"):
		var from := Vector2(14, size.y - 14)
		draw_string_outline(font, from, Text.label("map_rumour"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, FieldMap.PAPER)
		draw_string(font, from, Text.label("map_rumour"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, FieldMap.INK)
	if sim == null:
		draw_circle(size * 0.5 + Vector2(land.start[0], land.start[1]) * scale_by, mark_size * 0.45, FieldMap.OURS)
		return
	for one: Fighter in sim.fighters:
		if one.team == Fighter.OURS and not one.is_hero and one.standing():
			draw_circle(size * 0.5 + one.pos * scale_by, 6.0, FieldMap.INK)
			draw_circle(size * 0.5 + one.pos * scale_by, 4.5, FieldMap.OURS)
	for entry: Dictionary in sim.companies:
		if entry.who != sim.hero:
			CompanyList.mark(self, size * 0.5 + entry.who.pos * scale_by, CompanyList.tone_of(entry.who), 11.0)
	if sim.ward != null:
		draw_circle(size * 0.5 + sim.ward.pos * scale_by, 9.0, FieldMap.INK)
		draw_circle(size * 0.5 + sim.ward.pos * scale_by, 7.0, FieldMap.PAPER)
	JuniorMarks.cries(self, sim, size * 0.5, scale_by)
	FieldMap.draw_her(self, size * 0.5 + sim.hero.pos * scale_by, sim.hero.dir, 16.0)
	draw_string_outline(Style.palette.display_font, Vector2(14, 40), land.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, FieldMap.PAPER)
	draw_string(Style.palette.display_font, Vector2(14, 40), land.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, FieldMap.INK)
