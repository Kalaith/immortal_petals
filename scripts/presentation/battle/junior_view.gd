extends Node3D
## Junior disciples in the field: each drawn as herself and not as one of the
## crowd, in her mentor's sash, with plain strokes and nothing that shines.
const Catalog = preload("res://scripts/core/catalog.gd")
const Faces = preload("res://scripts/rules/faces.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Marks = preload("res://scripts/presentation/battle/junior_marks.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const STROKES: Array[String] = ["slash_r", "slash_l"]
## How far she steps back from whoever dances after a victory.
const ROUND: float = 5.5

var _figures: Dictionary = {}
var _strokes: Dictionary = {}


## Her look with the sash of whoever teaches her, and her own face.
static func look_of(id: String, mentor: String) -> Dictionary:
	var worn: Dictionary = Catalog.junior(id).look.duplicate()
	worn["sash"] = Catalog.disciple(mentor).look.sash
	worn["face"] = Faces.of(id, worn.get("face", {}))
	return worn


## Her whole figure, with the shield of one whose role it is to carry it. From
## her first realm on she wears a shawl: that much can be seen of how far she is.
static func body(id: String, mentor: String, grade: int = 0) -> Figure:
	var info: Dictionary = Catalog.junior(id)
	var made := Figure.new(look_of(id, mentor), info.weapon, mini(grade, 1))
	if info.role == "guard":
		made.weapons.append(made._put("fore_l", _shield(Color(info.look.trim), Color(Catalog.disciple(mentor).look.sash))))
	return made


## A round one on the forearm, rimmed, with her mentor's colour in the middle.
static func _shield(rim: Color, middle: Color) -> PartMesh:
	var parts := PartMesh.new()
	var at := Vector3(0.05, -0.16, 0)
	parts.rod(at, at + Vector3(0.025, 0, 0), 0.34, Color("6b4a34"))
	parts.ring(at + Vector3(0.02, 0, 0), 0.34, 0.02, rim, 0.0, Vector3(0, 0, PI * 0.5))
	parts.rod(at + Vector3(0.02, 0, 0), at + Vector3(0.04, 0, 0), 0.2, middle)
	parts.ball(at + Vector3(0.05, 0, 0), Vector3(0.05, 0.08, 0.08), Color("d8dfe6"))
	return parts


func figure_of(one: Trooper) -> Figure:
	if not _figures.has(one):
		var made: Figure = body(one.junior, one.mentor.id, one.grade)
		made.carry_light()
		add_child(made)
		made.rotation.y = atan2(one.dir.x, one.dir.y)
		_figures[one] = made
	return _figures[one]


func show_state(sim: RefCounted, blend: float, delta: float, won: float) -> void:
	for one: Trooper in sim.novices:
		# One nobody came for has crawled away out of sight.
		if one.plight == "left" and one.since > float(sim.rules.peril.window) + Marks.FADES:
			if _figures.has(one):
				_figures[one].queue_free()
				_figures.erase(one)
		else:
			_draw(sim, one, figure_of(one), blend, delta, won if one.plight.is_empty() else 0.0)


func _draw(sim: RefCounted, one: Trooper, her: Figure, blend: float, delta: float, won: float) -> void:
	var at: Vector2 = one.prev.lerp(one.pos, blend)
	var facing: Vector2 = one.dir
	if won > 0.0:
		var apart: Vector2 = at - sim.hero.pos
		if apart.length() > 0.05:
			at = sim.hero.pos + apart.normalized() * lerpf(apart.length(), maxf(apart.length(), ROUND), smoothstep(0.0, 1.0, won))
			facing = -apart.normalized()
	her.position = Vector3(at.x, one.height, at.y)
	her.rotation.y = lerp_angle(her.rotation.y, atan2(facing.x, facing.y), 1.0 - exp(-16.0 * delta))
	var rule: Dictionary = sim.rules.troop[Trooper.NAMES[one.kind]]
	var pose: String = STROKES[int(_strokes.get(one, 0)) % STROKES.size()] if one.role != "bow" else "draw"
	if won > 0.0:
		her.hold_walk(0.0, delta)
	elif one.plight == "safe":
		her.hold_sit()
	elif one.plight in ["down", "left"]:
		her.hold_kneel()
	elif one.state == Trooper.TUMBLE:
		her.hold(her.Poses.HURT, 30.0)
	elif one.state == Trooper.WINDUP:
		her.hold_windup(pose, one.time / float(rule.windup))
	elif one.state == Trooper.STRIKE:
		her.strike(pose, one.time + 0.06, 0.08, 0.41)
		if one.time + sim.STEP >= 0.35:
			_strokes[one] = int(_strokes.get(one, 0)) + 1
	else:
		her.hold_walk(one.velocity.length(), delta)
	her.tint(Color(1, 1, 1, minf(one.flash * 3.0, 0.4)))
	her.advance(delta)
