extends RefCounted
## A land as an ink drawing: where the roads go, what bars the way between
## them, its gates and who holds what. One picture a land, painted once; the
## marks are drawn over it. Used in the corner of a battle, for the whole land
## while the map is held open, and on the map table.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Finds = preload("res://scripts/rules/battle/finds.gd")

const PAPER := Color("ead9b4")
const INK := Color("4a3a3c")
const OURS := Color("2f62a8")
const THEIRS := Color("b0303a")
const EITHER := Color("b67a1c")
const CLIFF := Color("b3a28c")
const THICKET := Color("9dab7c")
const HOUSES := Color("9a94a0")
const WATER := Color("86b0bd")
const MOLTEN := Color("d9683a")
const ROAD := Color("a9825a")
const CLOUD := Color("c9d3e4")
## Pixels to a metre of the finished picture.
const FINE: int = 3

static var _pictures: Dictionary = {}


## The picture of a land, `half` to each side of its middle.
static func picture(land: Dictionary) -> Texture2D:
	var key: String = "%s:%d" % [land.id, land.hash()]
	if not _pictures.has(key):
		_pictures[key] = _paint(land)
	return _pictures[key]


## What lies outside the picture: more of what bars the way, or bare dark paper.
static func beyond(ground: Ground) -> Color:
	if ground == null:
		return PAPER.darkened(0.3)
	return {"cliff": CLIFF, "thicket": THICKET, "street": HOUSES, "lake": WATER, "cloud": CLOUD}[ground.shut]


static func _paint(land: Dictionary) -> Texture2D:
	var half: Vector2 = Balance.vec(land.half)
	var wide: int = int(half.x * 2.0)
	var tall: int = int(half.y * 2.0)
	var ground: Ground = Ground.of(land)
	var image := Image.create_empty(wide, tall, false, Image.FORMAT_RGB8)
	image.fill(PAPER)
	if ground != null:
		var bar: Color = beyond(ground)
		for y in tall:
			for x in wide:
				var deep: float = ground.depth[(y - int(half.y) - ground.corner.y) * ground.across + x - int(half.x) - ground.corner.x]
				if deep < 0.9:
					image.set_pixel(x, y, INK if deep > -0.5 else bar.lerp(INK, 0.35 * clampf(1.0 + (deep + 0.5) / 3.0, 0.0, 1.0)))
	for water: Dictionary in _waters(land):
		for index in water.points.size() - 1:
			_wet(image, half, ground, Balance.vec(water.points[index]), Balance.vec(water.points[index + 1]), float(water.width) * 0.5, MOLTEN if land.theme == "ember" else WATER)
	image.resize(wide * FINE, tall * FINE, Image.INTERPOLATE_CUBIC)
	for road: Dictionary in land.get("roads", []):
		for index in road.points.size() - 1:
			var a: Vector2 = Balance.vec(road.points[index])
			var b: Vector2 = Balance.vec(road.points[index + 1])
			for step in int(a.distance_to(b) / 3.0):
				var at := Vector2i(((a.move_toward(b, step * 3.0) + half) * FINE).round())
				image.fill_rect(Rect2i(at - Vector2i.ONE, Vector2i.ONE * 3), ROAD)
	return ImageTexture.create_from_image(image)


## The land's waters, with the painted river of a land without roads as one.
static func _waters(land: Dictionary) -> Array:
	if not land.has("river"):
		return land.get("waters", [])
	var points: Array = []
	for step in 13:
		var x: float = lerpf(-float(land.half[0]), float(land.half[0]), step / 12.0)
		points.append([x, float(land.river[0]) + sin(x * 0.07) * 3.0])
	return [{"width": float(land.river[1]) * 2.0, "points": points}]


static func _wet(image: Image, half: Vector2, ground: Ground, a: Vector2, b: Vector2, wide: float, wet: Color) -> void:
	var from := Vector2i((a.min(b) + half - Vector2.ONE * (wide + 1.0)).floor()).max(Vector2i.ZERO)
	var to := Vector2i((a.max(b) + half + Vector2.ONE * (wide + 1.0)).ceil()).min(image.get_size() - Vector2i.ONE)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var at := Vector2(x, y) - half
			if Ground.to_line(at, a, b) <= wide:
				# A ford, or a painted river, is pale: she can cross there.
				var crossed: bool = ground == null or ground.inside(at) > 0.0
				image.set_pixel(x, y, wet.lerp(PAPER, 0.5) if crossed else wet)


## What the map tells of: {kind, name, pos, held, shut, dir, width}. Before a
## battle everything is theirs and every gate shut. Bands are never told of, and
## a find only once it has been seen; until then the end of a road that leads
## nowhere else is a "rumour" that something may be there.
static func marks(land: Dictionary, sim: RefCounted = null) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if sim != null:
		for gate: Dictionary in sim.gates:
			found.append({"kind": "gate", "name": "", "pos": gate.pos, "held": gate.open, "shut": not gate.open, "dir": gate.dir, "width": gate.width})
		for camp: Dictionary in sim.camps:
			if camp.kind != "band":
				found.append({"kind": "optional" if camp.optional else "bell" if camp.holds == "bell" else camp.kind, "name": camp.name, "pos": camp.pos, "held": camp.taken})
		for find: Dictionary in sim.finds:
			if find.seen:
				found.append({"kind": "find", "name": "", "pos": find.pos, "held": find.taken})
			elif find.blind:
				found.append({"kind": "rumour", "name": "", "pos": find.pos, "held": false})
		for jar: Dictionary in sim.remedies:
			if not jar.taken:
				found.append({"kind": "remedy", "name": "", "pos": jar.pos, "held": false})
		return found
	for gate: Dictionary in land.get("gates", []):
		var made: Dictionary = Posts.place_gate(land, gate)
		found.append({"kind": "gate", "name": "", "pos": made.pos, "held": false, "shut": true, "dir": made.dir, "width": made.width})
	for hold: Dictionary in land.strongholds:
		found.append({"kind": "optional" if hold.get("optional", false) else "bell" if hold.get("holds", "") == "bell" else "stronghold", "name": hold.name, "pos": Balance.vec(hold.pos), "held": false})
	for post: Dictionary in land.get("outposts", []):
		found.append({"kind": "outpost", "name": post.name, "pos": Balance.vec(post.pos), "held": false})
	if land.has("commander"):
		found.append({"kind": "seat", "name": land.commander.name, "pos": Balance.vec(land.commander.pos), "held": false})
	var blind: Array[Vector2] = Finds.ends(land)
	for find: Dictionary in land.get("finds", []):
		if Finds.at_end(blind, Balance.vec(find.pos)):
			found.append({"kind": "rumour", "name": "", "pos": Balance.vec(find.pos), "held": false})
	return found


## Draws one mark at a spot of `canvas`. Each kind has its own shape, what is
## held a tick, and a gate a cross while it is shut, so colour is never needed.
static func draw_mark(canvas: CanvasItem, mark: Dictionary, at: Vector2, size: float, scale_by: float) -> void:
	if mark.kind == "gate":
		size *= 1.35
		var across: Vector2 = mark.dir.orthogonal() * maxf(mark.width * 0.5 * scale_by, size * 0.8)
		if mark.shut:
			canvas.draw_line(at - across, at + across, PAPER, size * 0.62)
			canvas.draw_line(at - across, at + across, INK, size * 0.36)
			for turn: float in [-0.7, 0.7]:
				var arm: Vector2 = mark.dir.rotated(turn) * size * 0.62
				canvas.draw_line(at - arm, at + arm, THEIRS, size * 0.22, true)
		else:
			for side: float in [-1.0, 1.0]:
				# Two leaves folded back against the edges of the road.
				var post: Vector2 = at + across * side * 0.72
				canvas.draw_line(post - mark.dir * size * 0.7, post + mark.dir * size * 0.7, INK, size * 0.5)
				canvas.draw_line(post - mark.dir * size * 0.55, post + mark.dir * size * 0.55, OURS.lightened(0.2), size * 0.24)
		return
	if mark.kind == "rumour":
		var font: Font = Style.palette.display_font
		var tall: int = roundi(size * 2.2)
		var from: Vector2 = at + Vector2(-size, size * 0.75)
		canvas.draw_string_outline(font, from, "?", HORIZONTAL_ALIGNMENT_CENTER, size * 2.0, tall, maxi(roundi(size * 0.5), 3), PAPER)
		canvas.draw_string(font, from, "?", HORIZONTAL_ALIGNMENT_CENTER, size * 2.0, tall, EITHER.darkened(0.3))
		return
	if mark.kind == "remedy":
		for part: Array in [[INK, 0.0], [Color("7fe09a"), size * 0.14]]:
			canvas.draw_circle(at + Vector2(0, size * 0.3), size * 0.5 - part[1], part[0])
			canvas.draw_circle(at - Vector2(0, size * 0.35), size * 0.34 - part[1], part[0])
		return
	var tone: Color = OURS if mark.held else EITHER if mark.kind in ["optional", "outpost", "find"] else THEIRS
	var shape: PackedVector2Array
	match mark.kind:
		"outpost":
			shape = [Vector2(-0.55, 0.6), Vector2(0, -0.75), Vector2(0.55, 0.6)]
		"find":
			for point in 10:
				shape.append(Vector2.from_angle(PI * point / 5.0 - PI * 0.5) * (0.8 if point % 2 == 0 else 0.36))
		"optional":
			shape = [Vector2(0, -0.9), Vector2(0.8, 0), Vector2(0, 0.9), Vector2(-0.8, 0)]
		"bell":
			shape = [Vector2(-0.95, 0.7), Vector2(-0.6, 0.35), Vector2(-0.55, -0.35), Vector2(-0.25, -0.8), Vector2(0.25, -0.8), Vector2(0.55, -0.35), Vector2(0.6, 0.35), Vector2(0.95, 0.7)]
		"seat":
			shape = [Vector2(-1.1, 0.8), Vector2(-1.1, -0.9), Vector2(-0.5, -0.1), Vector2(0, -1.1), Vector2(0.5, -0.1), Vector2(1.1, -0.9), Vector2(1.1, 0.8)]
		_:
			shape = [Vector2(-0.8, 0.8), Vector2(-0.8, -0.8), Vector2(-0.3, -0.8), Vector2(-0.3, -0.45), Vector2(0.3, -0.45), Vector2(0.3, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8)]
	for index in shape.size():
		shape[index] = at + shape[index] * size
	canvas.draw_colored_polygon(shape, tone)
	shape.append(shape[0])
	canvas.draw_polyline(shape, INK, maxf(size * 0.16, 1.5), true)
	if mark.held:
		canvas.draw_polyline(PackedVector2Array([at + Vector2(-0.4, 0.15) * size, at + Vector2(-0.08, 0.45) * size, at + Vector2(0.45, -0.25) * size]), Color.WHITE, size * 0.22, true)


## Her own mark: where she is and which way she faces.
static func draw_her(canvas: CanvasItem, at: Vector2, dir: Vector2, size: float) -> void:
	var shape: PackedVector2Array = [at + dir * size * 1.25, at + dir.rotated(2.5) * size, at - dir * size * 0.35, at + dir.rotated(-2.5) * size]
	canvas.draw_colored_polygon(shape, Color("fff6e0"))
	shape.append(shape[0])
	canvas.draw_polyline(shape, INK, maxf(size * 0.18, 1.5), true)
