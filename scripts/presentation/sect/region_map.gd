extends Control
## The lands below the mountain as ink paintings, a page for each chapter: its
## territories joined by the roads that open them, coloured by who holds them.
## Each is a button of its own, so a pad can move between them.
const Chapters = preload("res://scripts/rules/chapters.gd")
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const LandSheet = preload("res://scripts/presentation/ui/land_sheet.gd")
const Catalog = preload("res://scripts/core/catalog.gd")

signal chosen(id: String)
## Pressed rather than only passed over: on to who leads.
signal settled
## Another chapter's page lies open; `picked` is a land on it, or "".
signal turned

const PAPER := Color("eadcbc")
const INK := Color("4a3a3c")
const HOME := Vector2(0.12, 0.86)

var run: RefCounted
## The land picked, unrolled in the corner.
var _sheet: LandSheet
var picked: String = ""
## The chapter whose page is open.
var page: String = ""
## To the page before and after.
var leaves: Array[Button] = []


func _init(campaign: RefCounted, start: String) -> void:
	run = campaign
	picked = start
	page = _page_of(start)
	custom_minimum_size = Vector2(880, 620)
	clip_contents = true


func _page_of(land: String) -> String:
	for chapter: Dictionary in Chapters.all():
		if Chapters.on_page(run, chapter.id).any(func(one: Dictionary) -> bool: return one.id == land):
			return chapter.id
	return Chapters.now(run).id


func _places() -> Array:
	return Chapters.on_page(run, page)


## Turns to the next page, or the one before; nothing past the ends.
func turn(by: int) -> void:
	var ids: Array = Chapters.all().map(func(chapter: Dictionary) -> String: return chapter.id)
	var to: int = ids.find(page) + by
	if to < 0 or to >= ids.size():
		return
	page = ids[to]
	picked = ""
	# The first land there still to be won, or the last that was.
	for land: Dictionary in _places():
		if picked.is_empty() or run.captured.has(picked):
			picked = land.id
	_lay_places()
	turned.emit()


func _ready() -> void:
	for by: int in [-1, 1]:
		var leaf: Button = Style.ui.button("<" if by < 0 else ">", turn.bind(by), false, 26)
		leaf.custom_minimum_size = Vector2(54, 48)
		leaf.tooltip_text = Text.label("map_before" if by < 0 else "map_after")
		add_child(leaf)
		leaves.append(leaf)
	_lay_places()
	resized.connect(_lay_out)


func _lay_places() -> void:
	for old: Node in _buttons():
		remove_child(old)
		old.queue_free()
	for land: Dictionary in _places():
		var button := Button.new()
		button.flat = true
		button.custom_minimum_size = Vector2(150, 130)
		button.size = button.custom_minimum_size
		button.tooltip_text = land.name
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_stylebox_override("focus", Style.ui.box(Color(0, 0, 0, 0), Color("b0303a"), 60, 0))
		button.pressed.connect(func() -> void:
			pick(land.id)
			settled.emit())
		button.focus_entered.connect(func() -> void: pick(land.id))
		add_child(button)
		button.set_meta("land", land.id)
	_unroll()
	_lay_out()


func _lay_out() -> void:
	for button: Node in _buttons():
		var land: Dictionary = Catalog.territory(button.get_meta("land"))
		button.position = _spot(land) - button.size * 0.5
	for index in leaves.size():
		leaves[index].position = Vector2(size.x - 78.0 - (1 - index) * 64.0, 24)
		leaves[index].size = leaves[index].custom_minimum_size
		leaves[index].disabled = Chapters.all()[0 if index == 0 else -1].id == page
	queue_redraw()


func _buttons() -> Array[Node]:
	return get_children().filter(func(child: Node) -> bool: return child.has_meta("land"))


func _unroll() -> void:
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
	var land: Dictionary = Catalog.territory(picked)
	if land.is_empty() or land.has("trial"):
		return
	_sheet = LandSheet.new(land, null, false)
	_sheet.fit(Vector2(230, 290))
	_sheet.position = Vector2(26, 26)
	add_child(_sheet)


func pick(id: String) -> void:
	if picked == id:
		return
	picked = id
	_unroll()
	queue_redraw()
	chosen.emit(id)


func button_for(id: String) -> Button:
	for button: Node in _buttons():
		if button.get_meta("land") == id:
			return button
	return null


## Right leaves the map for `next` from any land; up and down go between lands.
func lead_to(next: Control) -> void:
	for button: Button in _buttons():
		button.focus_neighbor_right = button.get_path_to(next)
	next.focus_neighbor_left = next.get_path_to(button_for(picked) if not picked.is_empty() else leaves[0])


func _spot(land: Dictionary) -> Vector2:
	return Vector2(float(land.map[0]), float(land.map[1])) * size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-10), Color(INK, 0.35), false, 2.0)
	var rng := RandomNumberGenerator.new()
	var chapter: int = Chapters.all().find_custom(func(one: Dictionary) -> bool: return one.id == page)
	rng.seed = 12 + chapter
	for step in 17:
		var foot := Vector2(rng.randf_range(0.04, 0.96), rng.randf_range(0.22, 0.95)) * size
		var clear: bool = foot.distance_to(HOME * size) > 90.0
		for land: Dictionary in _places():
			clear = clear and foot.distance_to(_spot(land) + Vector2(0, 20)) > 125.0
		if clear:
			_peak(foot, rng.randf_range(50, 120), rng)
	var river := PackedVector2Array()
	for step in 30:
		var share: float = step / 29.0
		river.append(Vector2(lerpf(0.0, 1.0, share), 0.8 - 0.28 * share + sin(share * 9.0 + chapter * 1.7) * 0.045) * size)
	draw_polyline(river, Color("7fa9b8"), 13.0, true)
	draw_polyline(river, Color("a9cbd3"), 6.0, true)
	for land: Dictionary in _places():
		var from: Array = [] if land.has("trial") else Chapters.roads_to(land)
		if from.is_empty():
			_road(HOME * size, _spot(land))
		for before: Dictionary in from:
			_road(_spot(before), _spot(land))
	var font: Font = Style.palette.display_font
	var about: Dictionary = Chapters.all()[chapter]
	draw_string(font, Vector2(290, 60), about.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK)
	draw_string(font, Vector2(290, 92), about.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(INK, 0.75))
	if _places().is_empty():
		draw_string(font, Vector2(60, size.y * 0.44), Text.label("map_to_come" if Chapters.reached(run, page) else "map_not_reached"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 120, 27, Color(INK, 0.6))
	_tree(HOME * size)
	draw_string(font, HOME * size + Vector2(-70, 48), Text.label("sect_name"), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	for land: Dictionary in _places():
		var at: Vector2 = _spot(land)
		var held: bool = run.captured.has(land.id)
		var open: bool = run.territory_block(land.id) != "land"
		var tone: Color = Color("3f72b5") if held else (Color("b0303a") if open else Color(INK, 0.45))
		if picked == land.id:
			draw_circle(at, 56, Color(tone, 0.18))
			draw_arc(at, 56, 0, TAU, 40, tone, 3.0, true)
		draw_line(at + Vector2(0, 22), at + Vector2(0, -36), INK, 4.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(2, -36), at + Vector2(40, -28), at + Vector2(30, -18), at + Vector2(40, -6), at + Vector2(2, -6)]), tone)
		draw_circle(at + Vector2(0, 24), 7, INK)
		draw_string(font, at + Vector2(-160, 86), land.name, HORIZONTAL_ALIGNMENT_CENTER, 320, 27, INK if open else Color(INK, 0.5))


func _peak(foot: Vector2, tall: float, rng: RandomNumberGenerator) -> void:
	var wide: float = tall * rng.randf_range(0.5, 0.75)
	var shape := PackedVector2Array([foot + Vector2(-wide, 0), foot + Vector2(-wide * 0.35, -tall * 0.7), foot + Vector2(0, -tall), foot + Vector2(wide * 0.3, -tall * 0.75), foot + Vector2(wide, 0)])
	draw_colored_polygon(shape, Color("9fae9c", 0.5))
	draw_polyline(shape, Color(INK, 0.5), 2.0, true)
	draw_line(foot + Vector2(0, -tall), foot + Vector2(wide * 0.12, -tall * 0.35), Color(INK, 0.3), 2.0, true)


func _road(from: Vector2, to: Vector2) -> void:
	for step in range(1, 15):
		var share: float = step / 15.0
		var at: Vector2 = from.lerp(to, share) + from.direction_to(to).orthogonal() * sin(share * PI) * 26.0
		draw_circle(at, 3.6, Color("8a5a44"))


func _tree(at: Vector2) -> void:
	draw_line(at + Vector2(0, 20), at + Vector2(-5, -18), Color("5b4036"), 7.0)
	for puff: Vector2 in [Vector2(-20, -24), Vector2(4, -38), Vector2(20, -20), Vector2(-2, -18)]:
		draw_circle(at + puff, 17, Color("e893b0"))
		draw_circle(at + puff + Vector2(-4, -4), 9, Color("f6bdd0"))
