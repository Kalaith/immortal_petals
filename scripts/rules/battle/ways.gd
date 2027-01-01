extends RefCounted
## The way round what is shut (ground.gd), for everyone who walks. One flood
## runs out from the played disciple and is renewed as she moves; one more from
## each place is laid at the start, and again when a gate opens. Only a land
## with shut ground has any of it.
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Flood = preload("res://scripts/rules/battle/flood.gd")

const SQUARE: float = 2.0
## Metres of road from her that her own flood covers. Beyond that they make for
## the place nearest to her.
const REACH: int = 84
## Squares settled a tick, for her and for the places.
const SHARE: int = 40
## Room kept from an edge when a corner is cut.
const ROOM: float = 0.7
## Room a body needs to walk past a corner.
const BODY: float = 0.55
## Squares looked ahead for one that can be walked at straight.
const AHEAD: int = 12

var open := PackedByteArray()
var across: int = 0
var down: int = 0
var places: Array[Flood] = []
var _ground: Ground
var _bands: int = -1
var _corner := Vector2.ZERO
var _hers: Flood = null
var _coming: Flood = null
## The place nearest to her.
var _by: int = 0
var _spots: Array[Vector2] = []
## Places whose ways are being laid anew.
var _renewing: Array[int] = []
var _renewed: Flood = null


## `bands` is the first of the spots that only its own people ever walk to, and
## only from near by; -1 when there is none.
func _init(ground: Ground, spots: Array[Vector2], her: Vector2, bands: int = -1) -> void:
	_bands = bands
	_ground = ground
	_spots = spots
	_corner = Vector2(ground.corner) - Vector2.ONE * SQUARE
	across = ceili(ground.across / SQUARE) + 3
	down = ceili(ground.down / SQUARE) + 3
	open.resize(across * down)
	_look(Rect2i(1, 1, across - 2, down - 2))
	for index in spots.size():
		var laid := Flood.new(_square(spots[index]), open.size(), _reach(index))
		laid.spread(open, across, Flood.NEVER)
		places.append(laid)
	_hers = Flood.new(_square(her), open.size(), REACH)
	_hers.spread(open, across, Flood.NEVER)
	_nearest_place(her)


func _reach(index: int) -> int:
	return REACH if _bands >= 0 and index >= _bands and index < _spots.size() - 1 else Flood.NEVER


## Notes which squares of an area are open. The outermost never are.
func _look(area: Rect2i) -> void:
	area = area.intersection(Rect2i(1, 1, across - 2, down - 2))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			open[y * across + x] = 1 if _ground.inside(_corner + Vector2(x, y) * SQUARE) >= ROOM else 0


## The ground about a spot has opened or shut: every way is laid anew. Until
## they are, the old ones serve.
func changed(at: Vector2, reach: float) -> void:
	var from := Vector2i(((at - _corner) / SQUARE - Vector2.ONE * (reach / SQUARE + 1.0)).floor())
	_look(Rect2i(from, Vector2i.ONE * (ceili(reach / SQUARE) * 2 + 4)))
	_renewing.assign(range(places.size()))
	_renewed = null
	_coming = null
	_hers.root = -1


func tick(her: Vector2) -> void:
	if _coming == null:
		var square: int = _square(her)
		if square >= 0 and square != _hers.root:
			_coming = Flood.new(square, open.size(), REACH)
	if _coming != null:
		_coming.spread(open, across, SHARE)
		if _coming.done:
			_hers = _coming
			_coming = null
			_nearest_place(her)
	elif not _renewing.is_empty():
		if _renewed == null:
			_renewed = Flood.new(_square(_spots[_renewing[0]]), open.size(), _reach(_renewing[0]))
		_renewed.spread(open, across, SHARE * 2)
		if _renewed.done:
			places[_renewing.pop_front()] = _renewed
			_renewed = null


## A flood to one more spot, for those who go back to it. Gates do not renew it.
func lay(spot: Vector2) -> Flood:
	var laid := Flood.new(_square(spot), open.size(), Flood.NEVER)
	laid.spread(open, across, Flood.NEVER)
	return laid


func _nearest_place(her: Vector2) -> void:
	for index in places.size():
		if far(places[index], her) < far(places[_by], her):
			_by = index


## Metres to her by the way round; INF where there is none.
func to_her(from: Vector2) -> float:
	return far(_hers, from)


func to_place(index: int, from: Vector2) -> float:
	return far(places[index], from)


## The spot to walk straight at from `from`, to come to her.
func next_to_her(from: Vector2) -> Vector2:
	return _next(_hers if far(_hers, from) < INF else places[_by], from)


func next_to_place(index: int, from: Vector2) -> Vector2:
	return _next(places[index], from)


func far(flood: Flood, from: Vector2) -> float:
	var square: int = _square(from)
	return INF if square < 0 or flood.far[square] == Flood.NEVER else float(flood.far[square])


func _next(flood: Flood, from: Vector2) -> Vector2:
	var square: int = _square(from)
	if square < 0 or flood.next[square] < 0:
		return from
	if flood.aims.has(square):
		return flood.aims[square]
	var middle: Vector2 = _middle(square)
	var step: int = flood.next[square]
	var found: Vector2 = _middle(step)
	for ahead in AHEAD:
		step = flood.next[step]
		if not _ground.clear(middle, _middle(step), ROOM):
			break
		found = _middle(step)
	flood.aims[square] = found
	return found


func _middle(square: int) -> Vector2:
	return _corner + Vector2(square % across, square / across) * SQUARE


## The open square a spot lies in, or the nearest beside it; -1 when none is.
func _square(at: Vector2) -> int:
	var cell := Vector2i(((at - _corner) / SQUARE).round())
	if cell.x < 2 or cell.y < 2 or cell.x > across - 3 or cell.y > down - 3:
		return -1
	var square: int = cell.y * across + cell.x
	if open[square] == 1:
		return square
	var found: int = -1
	var best: float = INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var other: int = square + y * across + x
			if open[other] == 1 and _middle(other).distance_squared_to(at) < best:
				best = _middle(other).distance_squared_to(at)
				found = other
	return found


# --- For the rules, whatever the land -----------------------------------------

## Whether anyone could walk straight from one spot to another.
static func straight(sim: RefCounted, from: Vector2, to: Vector2) -> bool:
	return sim.ground == null or sim.ground.clear(from, to, 0.0)


## The same with room for a body past every corner on the way; no more is asked
## at either end than there is, for those who stand against a wall.
static func passable(sim: RefCounted, from: Vector2, to: Vector2) -> bool:
	if sim.ground == null:
		return true
	return sim.ground.clear(from, to, clampf(minf(sim.ground.inside(from), sim.ground.inside(to)) - 0.02, 0.0, BODY))


## How far someone is from her on foot.
static func walk_to_her(sim: RefCounted, from: Vector2) -> float:
	return from.distance_to(sim.hero.pos) if straight(sim, from, sim.hero.pos) else maxf(sim.ways.to_her(from), from.distance_to(sim.hero.pos))


## How far a camp is from a spot on foot.
static func walk_to_camp(sim: RefCounted, index: int, from: Vector2) -> float:
	var apart: float = from.distance_to(sim.camps[index].pos)
	return apart if sim.ground == null else maxf(sim.ways.to_place(index, from), apart)


## Where to head from `from` to come to `to`, which is near her.
static func round_to_her(sim: RefCounted, from: Vector2, to: Vector2) -> Vector2:
	return to if passable(sim, from, to) else sim.ways.next_to_her(from)


## Where to head from `from` to come to `to`, in or near a camp.
static func round_to_camp(sim: RefCounted, index: int, from: Vector2, to: Vector2) -> Vector2:
	return to if passable(sim, from, to) else sim.ways.next_to_place(index, from)
