extends Node3D
## Junior disciples in the field: each drawn as herself and not as one of the
## crowd, in her mentor's sash, with plain strokes and nothing that shines.
const Catalog = preload("res://scripts/core/catalog.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const STROKES: Array[String] = ["slash_r", "slash_l"]
## How far she steps back from whoever dances after a victory.
const ROUND: float = 5.5

var _figures: Dictionary = {}
var _strokes: Dictionary = {}


## Her look with the sash of whoever teaches her.
static func look_of(id: String, mentor: String) -> Dictionary:
	var worn: Dictionary = Catalog.junior(id).look.duplicate()
	worn["sash"] = Catalog.disciple(mentor).look.sash
	return worn


func figure_of(one: Trooper) -> Figure:
	if not _figures.has(one):
		var made := Figure.new(look_of(one.junior, one.mentor.id), Catalog.junior(one.junior).weapon)
		made.carry_light()
		add_child(made)
		made.rotation.y = atan2(one.dir.x, one.dir.y)
		_figures[one] = made
	return _figures[one]


func show_state(sim: RefCounted, blend: float, delta: float, won: float) -> void:
	for one: Trooper in sim.novices:
		_draw(sim, one, figure_of(one), blend, delta, won)
	for one: Trooper in _figures.keys():
		if sim.novices.has(one):
			continue
		# Out of it: on one knee for a moment, and then away.
		var body: Figure = _figures[one]
		if one.grounded_for >= 1.8 or not sim.troops.has(one):
			body.queue_free()
			_figures.erase(one)
			continue
		body.position = Vector3(one.pos.x, 0, one.pos.y)
		body.hold_kneel()
		body.advance(delta)


func _draw(sim: RefCounted, one: Trooper, body: Figure, blend: float, delta: float, won: float) -> void:
	var at: Vector2 = one.prev.lerp(one.pos, blend)
	var facing: Vector2 = one.dir
	if won > 0.0:
		var apart: Vector2 = at - sim.hero.pos
		if apart.length() > 0.05:
			at = sim.hero.pos + apart.normalized() * lerpf(apart.length(), maxf(apart.length(), ROUND), smoothstep(0.0, 1.0, won))
			facing = -apart.normalized()
	body.position = Vector3(at.x, one.height, at.y)
	body.rotation.y = lerp_angle(body.rotation.y, atan2(facing.x, facing.y), 1.0 - exp(-16.0 * delta))
	var rule: Dictionary = sim.rules.troop.foot
	var pose: String = STROKES[int(_strokes.get(one, 0)) % STROKES.size()]
	if won > 0.0:
		body.hold_walk(0.0, delta)
	elif one.state == Trooper.TUMBLE:
		body.hold(body.Poses.HURT, 30.0)
	elif one.state == Trooper.WINDUP:
		body.hold_windup(pose, one.time / float(rule.windup))
	elif one.state == Trooper.STRIKE:
		body.strike(pose, one.time + 0.06, 0.08, 0.41)
		if one.time + sim.STEP >= 0.35:
			_strokes[one] = int(_strokes.get(one, 0)) + 1
	else:
		body.hold_walk(one.velocity.length(), delta)
	body.tint(Color(1, 1, 1, minf(one.flash * 3.0, 0.4)))
	body.advance(delta)
