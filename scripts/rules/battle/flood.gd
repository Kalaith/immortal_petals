extends RefCounted
## The way to one spot from every square that can walk to it, over the squares
## of ways.gd. Spreads outward a few squares at a time, so no tick pays for all.

const NEVER: int = 1 << 29
## What a step costs, in metres near enough: straight, and aslant.
const STRAIGHT: int = 2
const ASLANT: int = 3

## Metres to the spot by square, and the next square on the way there.
var far := PackedInt32Array()
var next := PackedInt32Array()
var done: bool = false
## The square it spreads from.
var root: int = -1
## Spots to walk straight at, by square, as they are asked for (ways.gd).
var aims: Dictionary = {}
var _at: int = 0
var _reach: int = NEVER
## Squares waiting, by their distance modulo four: no step is longer than three.
var _edge: Array = [[], [], [], []]


func _init(from: int, count: int, reach: int = NEVER) -> void:
	root = from
	_reach = reach
	far.resize(count)
	far.fill(NEVER)
	next.resize(count)
	next.fill(-1)
	if from < 0:
		done = true
		return
	far[from] = 0
	next[from] = from
	_edge[0].append(from)


## Settles at least `most` squares, or all that are left. Returns how many.
func spread(open: PackedByteArray, across: int, most: int) -> int:
	var settled: int = 0
	var empty: int = 0
	while not done and settled < most:
		var here: Array = _edge[_at & 3]
		if here.is_empty() or _at > _reach:
			empty += 1
			_at += 1
			done = empty > 3 or _at > _reach
			continue
		empty = 0
		_edge[_at & 3] = []
		for square: int in here:
			if far[square] != _at:
				continue
			settled += 1
			var left: bool = open[square - 1] == 1
			var right: bool = open[square + 1] == 1
			var up: bool = open[square - across] == 1
			var down: bool = open[square + across] == 1
			if left:
				_step(square, square - 1, STRAIGHT)
			if right:
				_step(square, square + 1, STRAIGHT)
			if up:
				_step(square, square - across, STRAIGHT)
				if left and open[square - across - 1] == 1:
					_step(square, square - across - 1, ASLANT)
				if right and open[square - across + 1] == 1:
					_step(square, square - across + 1, ASLANT)
			if down:
				_step(square, square + across, STRAIGHT)
				if left and open[square + across - 1] == 1:
					_step(square, square + across - 1, ASLANT)
				if right and open[square + across + 1] == 1:
					_step(square, square + across + 1, ASLANT)
		_at += 1
	return settled


func _step(from: int, to: int, cost: int) -> void:
	if _at + cost < far[to]:
		far[to] = _at + cost
		next[to] = from
		_edge[(_at + cost) & 3].append(to)
