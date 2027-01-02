extends RefCounted
## Which effects (fx.gd) make up each attack. A plain blow is its weapon's sweep
## and what it does to the ground; one with an element breaks out in that element
## over just the ground it strikes; a technique is cast from a circle and has a
## shape of its own: Lian's lotus of ice, Hong's birds of fire, Su's whirlwind and
## Yulan's lightning. What two cast together is made of both their elements.
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Pairs = preload("res://scripts/rules/battle/pairs.gd")
const Strokes = preload("res://scripts/rules/battle/strokes.gd")

const PLUM := Color("ffc4d8")
const CAST: Array[String] = ["art", "secret"]
## Seconds in which the vermilion bird comes down, ahead of the blow.
const DESCENT: float = 0.62

var fx: Fx


func _init(effects: Fx) -> void:
	fx = effects


## A move begun: a technique gathers itself before it strikes.
func swing(one: Fighter, move: Dictionary, what: String) -> void:
	if one.team != Fighter.OURS or what not in CAST:
		return
	var secret: bool = what == "secret"
	var element: String = one.element
	fx.circle(one, 3.6 if secret else 2.4, element, float(move.t))
	var first: float = maxf(float(move.hits[0].at), 0.2)
	fx.scatter(Fx._at(one.pos, 0.2), 34 if secret else 16, Fx.STREAK, Fx.TONES[element], Fx.CORES[element], 4.5 if secret else 3.0,
		{"size": 0.12, "long": 3.0, "speed": 0.0, "rise": 1.3, "pull": 0.95, "swirl": 1.4, "life": first, "high": 1.6, "wait": 0.3})
	if secret and element == "fire" and first > DESCENT:
		var at: Vector3 = _middle(one, move.hits[0])
		fx.bird(at + Vector3(-one.dir.x * 9.0, 12.0, -one.dir.y * 9.0), at + Vector3.UP * 0.6, 2.3, first)


## A blow landing.
func release(one: Fighter, hit: Dictionary, what: String, pose: String, reach: float) -> void:
	var element: String = Pairs.element(one, hit) if hit.get("element", false) else "none" if one.team == Fighter.OURS else "foe"
	var plain: bool = element in ["none", "foe"]
	match hit.shape:
		"arc":
			var far: float = float(hit.range) * reach
			fx.slash(one.pos, one.dir, far, float(hit.angle), pose, element)
			if not plain:
				_fan(one, far, float(hit.angle), element, what)
		"line":
			_line(one, hit, float(hit.range) * reach, pose, element)
		"circle":
			_round(one, hit, float(hit.radius) * reach, what, pose, element)
		"stroke":
			var from: Vector2 = Strokes.from(one, hit)
			var to: Vector2 = Strokes.to(one, hit)
			fx.thrust(from, from.direction_to(to), from.distance_to(to), float(hit.width) * 1.6, "ink")
		"bolt":
			# The arm that throws them.
			var thrown: String = one.element if one.team == Fighter.OURS else "foe"
			if pose in ["slash_r", "slash_l"]:
				fx.slash(one.pos, one.dir, 1.9, 130.0, pose, thrown)
			elif pose == "fans":
				fx.slash(one.pos, one.dir, 2.2, 150.0, "slash_r", thrown)
				fx.slash(one.pos, one.dir, 2.2, 150.0, "slash_l", thrown)
			if not plain:
				fx.fly_off(one.pos + one.dir, 1.4, element, one.dir, float(hit.spread) * int(hit.count) + 30.0)


static func _middle(one: Fighter, hit: Dictionary) -> Vector3:
	return Fx._at(one.pos + one.dir * float(hit.get("ahead", 0.0)), 0.0)


## An element over the fan of ground that was swept.
func _fan(one: Fighter, far: float, angle: float, element: String, what: String) -> void:
	var count: int = clampi(int(far * far * angle / 360.0 * (1.5 if element == "fire" else 0.95)), 8, 60)
	fx.break_out(one.pos + (one.dir * far * 0.5 if element == "wind" else Vector2.ZERO), Fx.spots(far, count, one.dir, angle) if element != "wind" else PackedVector3Array(), far * (0.5 if element == "wind" else 0.8), element)
	fx.scar(one.pos, far, element, 1.3, one.dir, angle)
	fx.fly_off(one.pos, far, element, one.dir, angle)
	if what in CAST:
		# It leaves the blade, and birds go with it.
		fx.slash(one.pos, one.dir, far * 1.05, angle, "slash_r", element, 0.55, 0.6, 0.6)
		if element == "fire":
			for side: float in [-0.55, 0.0, 0.55]:
				var way: Vector2 = one.dir.rotated(side)
				fx.bird(Fx._at(one.pos + way, 1.2), Fx._at(one.pos + way * far * 1.1, 2.2), 0.6 if side != 0.0 else 0.85, 0.6)


func _line(one: Fighter, hit: Dictionary, far: float, pose: String, element: String) -> void:
	var brush: String = "ink" if hit.get("ink", false) else element
	fx.thrust(one.pos, one.dir, far, float(hit.width), brush)
	if pose == "overhead":
		fx.slash(one.pos, one.dir, minf(far, 4.0), 170.0, pose, brush)
	if element in ["none", "foe"]:
		if pose == "overhead":
			fx.scar(one.pos + one.dir * far * 0.75, 1.5, element, 1.0)
			_dust(one.pos + one.dir * far * 0.75, 1.3, 8)
		else:
			fx.scatter(Fx._at(one.pos + one.dir, 1.1), 8, Fx.STREAK, Fx.TONES[element], Fx.CORES[element], 0.3,
				{"dir": one.dir, "angle": 26.0, "speed": far * 0.8, "rise": 0.1, "size": 0.13, "long": 4.0, "life": 0.3})
		return
	var wide: float = float(hit.width)
	if element == "wind":
		for step in 3:
			fx.whirl(one.pos + one.dir * far * (0.3 + step * 0.3), 1.1 + step * 0.2, 1.8, 0.6)
	else:
		fx.break_out(one.pos, Fx.row(one.dir, far, wide, int(far * 1.9)), 3.2, element)
	for step in 2:
		var at: Vector2 = one.pos + one.dir * far * (0.35 + step * 0.45)
		fx.scar(at, wide * 0.85, element)
		fx.fly_off(at, wide * 0.7, element)


func _round(one: Fighter, hit: Dictionary, wide: float, what: String, pose: String, element: String) -> void:
	var middle: Vector2 = one.pos + one.dir * float(hit.ahead)
	var plain: bool = element in ["none", "foe"]
	var cast: bool = what in CAST
	if pose in ["spin", "slash_r"]:
		fx.slash(one.pos, one.dir, wide, 340.0, "spin", element, 0.38)
		if cast or what == "heavy":
			fx.slash(one.pos, -one.dir, wide * 0.72, 300.0, "slash_l", element, 0.44, 1.7)
	elif pose in ["rise", "overhead"]:
		fx.slash(one.pos, one.dir, 3.4, 170.0, pose, element)
	# A casting that drives nobody off draws them in.
	var draws: bool = cast and element == "wind" and float(hit.push) <= 0.0
	fx.ring(middle, wide, Fx.TONES[element], 0.5, 0.08, draws)
	if plain:
		if pose != "spin":
			fx.scar(middle, wide * 0.9, element, 1.0)
		_dust(middle, wide * 0.8, clampi(int(wide * 4.0), 8, 24))
	elif cast:
		_casting(one, hit, middle, wide, what, element, draws)
	else:
		fx.burst(middle, wide, element)
		if what == "finish":
			fx.scatter(Fx._at(middle, 1.0), 26, Fx.STREAK, Fx.TONES[element], Fx.CORES[element], 0.5, {"speed": wide * 1.2, "rise": 2.5, "size": 0.2, "long": 4.5, "life": 0.5, "high": 1.0})


func _casting(one: Fighter, hit: Dictionary, middle: Vector2, wide: float, what: String, element: String, draws: bool) -> void:
	var last: bool = hit == one.move.hits.back()
	var secret: bool = what == "secret"
	fx.scar(middle, wide * 1.05, element, 1.6)
	match element:
		"frost":
			fx.lotus(middle, wide * (0.75 if secret else 0.6), 3 if last else 2, 1.25 if last else 0.7)
			# Ice only along the rim: the flower has the middle.
			var rim := PackedVector3Array()
			for index in int(wide * 2.6):
				var turn: float = index * TAU / int(wide * 2.6)
				var out: float = wide * randf_range(0.8, 1.0)
				rim.append(Vector3(sin(turn) * out, cos(turn) * out, 0.9))
			fx.break_out(middle, rim, wide * 0.8, element)
			fx.fly_off(middle, wide, element)
			fx.scatter(Fx._at(middle, 0.4), clampi(int(wide * 6.0), 20, 70), Fx.PETAL, PLUM, Color.WHITE, wide * 0.8,
				{"size": 0.24, "speed": 1.4, "rise": 2.6, "swirl": 2.6, "life": 1.3, "high": 1.4})
		"fire":
			fx.burst(middle, wide, element)
			if last:
				fx.ring(middle, wide * 1.2, Fx.CORES.fire, 0.7)
				for side in 5 if secret else 3:
					var way := Vector2.from_angle(one.dir.angle() + TAU * side / (5.0 if secret else 3.0))
					fx.bird(Fx._at(middle + way * 1.5, 1.0), Fx._at(middle + way * wide, 4.5), 0.9 if secret else 0.6, 0.75)
		"wind":
			fx.whirl(middle, wide * (1.0 if draws else 0.8), minf(2.4 + wide * 0.18, 4.0), 0.75 if draws else 1.0, draws)
			fx.whirl(middle, wide * 0.5, minf(4.0 + wide * 0.2, 6.0), 0.8, draws)
			fx.scatter(Fx._at(middle, 0.4), clampi(int(wide * 8.0), 24, 80), Fx.LEAF, Fx.TONES.wind, Fx.CORES.wind, wide,
				{"size": 0.34, "speed": 0.0 if draws else wide * 0.5, "rise": 1.6 if draws else 4.0, "swirl": 2.8, "pull": 0.8 if draws else 0.0, "life": 0.85, "high": 1.5})
			if last:
				fx.slash(middle, one.dir, wide, 340.0, "spin", element, 0.6, 1.0, 0.5)
		"earth":
			var peaks := PackedVector3Array()
			var count := 9 if secret else 6
			for i in count:
				var way := Vector2.from_angle(one.dir.angle() + TAU * i / count)
				for tier in 3:
					var point := way * wide * (0.43 + tier * 0.18)
					if (middle + point).distance_squared_to(one.pos) < 4.0:
						continue
					peaks.append(Vector3(point.x, point.y, 0.4 + tier * 0.45))
			fx.break_out(middle, peaks, wide, element)
			fx.fly_off(middle, wide, element)
			_dust(middle, wide, 28)
		"thunder":
			# One bolt as thick as a tree, and then the rest round it.
			fx.strike(middle, [Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3.ZERO)], PackedColorArray([Color(0, 0, 0, 0)]), 0.6, 0.0, 2.6)
			fx.break_out(middle, Fx.spots(wide, clampi(int(wide * 7.0), 28, 90)), wide * 0.8, element)
			fx.fly_off(middle, wide, element)
			fx.ring(middle, wide * 0.6, Fx.CORES.thunder, 0.35, 0.1)
			_dust(middle, wide * 0.6, 18)
			if secret:
				fx.scatter(Fx._at(middle, 8.0), 90, Fx.RAIN, Color("b9a6f2"), Color("efe9ff"), wide * 1.1,
					{"size": 0.1, "long": 9.0, "speed": 0.0, "rise": -10.0, "high": 3.0, "life": 0.9, "wait": 0.6})


func _dust(at: Vector2, radius: float, count: int) -> void:
	fx.scatter(Fx._at(at, 0.25), count, Fx.PUFF, Fx.DUST, Color("efe2c8"), radius * 0.6, {"size": 1.1, "speed": radius * 0.7, "rise": 0.5, "life": 0.7, "high": 0.1, "wait": 0.1})
