extends Control
## The map in the corner of a battle: fifty metres about her, everyone in them,
## and at its edge the way to the next goal.
const JuniorMarks = preload("res://scripts/presentation/battle/junior_marks.gd")
const CompanyList = preload("res://scripts/presentation/battle/company_list.gd")
const FieldMap = preload("res://scripts/presentation/ui/field_map.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")

const WIDE: float = 290.0
## Metres from her to the edge of it.
const ROUND: float = 50.0
const OURS := Color("2460b8")
const THEIRS := Color("c02a26")
const VILLAGER := Color("f4efe6")
## Half the side of a soldier's dot.
const DOT: float = 1.8

var sim: RefCounted
var camera: Camera3D
## Whether someone at a spot may be told of: not in streets still dark.
var seen := func(_at: Vector2) -> bool: return true
## Where she is to go next, as the instruments last found it (hud.gd).
var errand: Dictionary = {}
var _picture: Texture2D = null


func _init(battle: RefCounted, view_camera: Camera3D) -> void:
	sim = battle
	camera = view_camera
	size = Vector2.ONE * WIDE
	if sim.trial.is_empty():
		_picture = FieldMap.picture(sim.land)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	# A small field, the summit, is shown whole.
	var around: float = minf(ROUND, maxf(sim.half.x, sim.half.y) + 2.0)
	var scale_by: float = WIDE * 0.5 / around
	var eye: Vector2 = sim.hero.pos if around == ROUND else Vector2.ZERO
	var middle: Vector2 = size * 0.5 - eye * scale_by
	draw_rect(Rect2(Vector2.ZERO, size), FieldMap.beyond(sim.ground))
	if _picture != null:
		draw_texture_rect(_picture, Rect2(middle - sim.half * scale_by, sim.half * 2.0 * scale_by), false)
	else:
		draw_circle(middle, sim.summit * scale_by, FieldMap.PAPER)
		draw_arc(middle, sim.summit * scale_by, 0, TAU, 48, FieldMap.INK, 2.0)
	if not sim.front.is_empty():
		draw_line(middle + sim.front.a * scale_by, middle + sim.front.b * scale_by, Color("e09a1e"), 4.0)
		if sim.front.left >= 0.0:
			var road := PackedVector2Array()
			for point: Array in Hold.points(sim, Hold.next(sim)):
				road.append(middle + Vector2(point[0], point[1]) * scale_by)
			draw_polyline(road, Color(THEIRS, 0.75), 4.0, true)
	for strike: Dictionary in sim.strikes:
		if strike.left <= strike.full:
			draw_circle(middle + strike.pos * scale_by, float(strike.radius) * scale_by, Color(0.85, 0.5, 0.1, 0.55))
	for camp: Dictionary in sim.camps:
		if camp.kind != "band":
			var tone: Color = OURS if camp.taken else FieldMap.EITHER if camp.optional or camp.kind == "outpost" else THEIRS
			draw_circle(middle + camp.pos * scale_by, float(camp.radius) * scale_by, Color(tone, 0.2))
			draw_arc(middle + camp.pos * scale_by, float(camp.radius) * scale_by, 0, TAU, 28, tone, 2.0)
	for mark: Dictionary in FieldMap.marks(sim.land, sim):
		if mark.kind in ["gate", "find", "rumour", "remedy"]:
			FieldMap.draw_mark(self, mark, middle + mark.pos * scale_by, 9.0, scale_by)
	# A dot for each soldier, all in one call: a square is a line as thick as long.
	var dots := PackedVector2Array()
	var tones := PackedColorArray()
	var marked: Array[Trooper] = []
	for one: Trooper in sim.troops:
		if one.state == Trooper.DEAD or absf(one.pos.x - eye.x) > around or absf(one.pos.y - eye.y) > around or (one.team != 0 and not seen.call(one.pos)):
			continue
		if one.kind == Trooper.DRUMMER or one.mentor != null:
			marked.append(one)
		if one.mentor == null:
			var spot: Vector2 = middle + one.pos * scale_by
			dots.append(spot - Vector2(DOT, 0))
			dots.append(spot + Vector2(DOT, 0))
			tones.append(OURS if one.team == 0 else VILLAGER if one.kind == Trooper.VILLAGER else THEIRS)
	for one in marked:
		if one.kind == Trooper.DRUMMER:
			draw_circle(middle + one.pos * scale_by, 5.0, FieldMap.EITHER)
	if not dots.is_empty():
		draw_multiline_colors(dots, tones, DOT * 2.0)
	for one in marked:
		if one.mentor != null and not one.plight in ["down", "left"]:
			JuniorMarks.dot(self, one, middle + one.pos * scale_by)
	for one: Fighter in sim.fighters:
		if one.standing() and not one.is_hero and (one.team == 0 or seen.call(one.pos)):
			var at: Vector2 = middle + one.pos * scale_by
			draw_circle(at, 7.0, FieldMap.INK)
			draw_circle(at, 5.2, OURS if one.team == 0 else (Color("ffd56a") if one.is_commander else Color("ff6a58")))
	if sim.commander != null and sim.commander.struck != null:
		var at: Vector2 = middle + sim.commander.struck.pos * scale_by
		draw_circle(at, 9.0, FieldMap.INK)
		draw_circle(at, 6.5, Color("9fd8c0"))
	if sim.ward != null:
		var at: Vector2 = middle + sim.ward.pos * scale_by
		draw_circle(at, 9.0, FieldMap.INK)
		draw_circle(at, 7.0, Color("fff3df") if sim.ward.standing() else Color("ff6a58"))
	var here: Vector2 = middle + sim.hero.pos * scale_by
	var ahead: Vector2 = -Vector2(camera.global_basis.z.x, camera.global_basis.z.z).normalized()
	draw_colored_polygon(PackedVector2Array([here, here + ahead.rotated(-0.5) * 40, here + ahead.rotated(0.5) * 40]), Color(FieldMap.INK, 0.2))
	FieldMap.draw_her(self, here, sim.hero.dir, 9.0)
	_point_on(here, middle, scale_by)
	for entry: Dictionary in sim.companies:
		if entry.who != sim.hero:
			CompanyList.mark(self, (middle + entry.who.pos * scale_by).clamp(Vector2.ONE * 14.0, size - Vector2.ONE * 14.0), CompanyList.tone_of(entry.who), 7.0)
	JuniorMarks.cries(self, sim, middle, scale_by)
	draw_rect(Rect2(Vector2.ZERO, size), FieldMap.INK, false, 6.0)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-3.0), Color("e3c98f"), false, 2.0)


## An arrow at the edge, by the road and not through the cliff.
func _point_on(here: Vector2, middle: Vector2, scale_by: float) -> void:
	var goal: Dictionary = errand
	if goal.is_empty() or not sim.duel.is_empty():
		return
	var at: Vector2 = middle + goal.pos * scale_by
	if Rect2(Vector2.ZERO, size).grow(-14.0).has_point(at):
		return
	var way: Vector2 = here.direction_to(middle + Ways.round_to_camp(sim, goal.camp, sim.hero.pos, goal.pos) * scale_by)
	var reach: float = (WIDE * 0.5 - 22.0) / maxf(absf(way.x), absf(way.y))
	var tip: Vector2 = size * 0.5 + way * reach
	var shape: PackedVector2Array = [tip + way * 13.0, tip + way.rotated(2.4) * 13.0, tip + way.rotated(-2.4) * 13.0]
	draw_colored_polygon(shape, Color("f0a51e"))
	shape.append(shape[0])
	draw_polyline(shape, FieldMap.INK, 2.0, true)
