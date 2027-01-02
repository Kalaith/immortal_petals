extends Control
## The sisters' faces above the leader's name: a bright ring for one who can be
## called, a closing one while she rests. Nothing at all when there is no sister.
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Figure = preload("res://scripts/presentation/world/figure.gd")
const ModelStage = preload("res://addons/hatchery/ui/model_stage.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const Text = preload("res://scripts/core/text.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const ACROSS: float = 92.0
const GAP: float = 16.0

var sim: RefCounted
var _stages: Dictionary = {}
var _over := Control.new()


func _init(battle: RefCounted) -> void:
	sim = battle
	name = "SisterFaces"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_rings)


## Those who are with her, and after them one written out (struck.gd): her face
## stays, struck through.
func _row() -> Array[Fighter]:
	var found: Array[Fighter] = Calls.sisters(sim)
	if sim.commander != null and sim.commander.struck != null:
		found.append(sim.commander.struck)
	return found


func _ready() -> void:
	for one in Calls.sisters(sim):
		_stage(one)
	add_child(_over)


func advance() -> void:
	visible = sim.outcome.is_empty()
	var place: int = 0
	var with_her: Array[Fighter] = _row()
	for one: Fighter in _stages:
		if not with_her.has(one):
			_stages[one].visible = false
	for one in with_her:
		var stage: Control = _stage(one)
		if not stage.visible:
			stage.visible = true
		# A face is drawn once, as nothing in it moves. Coming into view sets the
		# stage drawing every frame, so it is told again.
		if stage.room.render_target_update_mode not in [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_DISABLED]:
			stage.room.render_target_update_mode = SubViewport.UPDATE_ONCE
		stage.position = Vector2(place * (ACROSS + GAP), 0)
		stage.modulate = Color(0.3, 0.28, 0.4) if one.state == "struck" else Color.WHITE if one.call_rest <= 0.0 else Color(0.62, 0.62, 0.72)
		place += 1
	_over.move_to_front()
	_over.queue_redraw()


func _stage(one: Fighter) -> Control:
	if not _stages.has(one):
		var stage := ModelStage.new(Vector2.ONE * ACROSS, 26.0)
		stage.size = Vector2.ONE * ACROSS
		stage.ambient(Color("c3c9e6"), 0.8)
		stage.lamp(Vector3(-35, 30, 0), Color("fff0d8"), 0.8)
		var model := Figure.new(one.info.look, one.info.weapon, int(one.stats.realm))
		model.carry_light()
		stage.show_model(model)
		stage.aim(Vector3(0.16, 1.66, 1.15), Vector3(0, 1.6, 0))
		add_child(stage)
		_stages[one] = stage
	return _stages[one]


func _draw_rings() -> void:
	var place: int = 0
	for one in _row():
		var middle := Vector2(place * (ACROSS + GAP) + ACROSS * 0.5, ACROSS * 0.5)
		var tone: Color = Fx.TONES[one.element]
		var rested: float = clampf(1.0 - one.call_rest / float(sim.rules.call_rest), 0.0, 1.0)
		_over.draw_arc(middle, ACROSS * 0.5 + 3.0, 0.0, TAU, 40, Color(0.05, 0.05, 0.09, 0.7), 8.0, true)
		_over.draw_arc(middle, ACROSS * 0.5 + 3.0, -PI * 0.5, -PI * 0.5 + TAU * rested, 40, tone if rested >= 1.0 else Color(tone, 0.55), 4.0, true)
		# Close to the leader: an inner ring of her element, for what they cast together.
		if not Calls.Pairs.of(sim, one).is_empty():
			_over.draw_arc(middle, ACROSS * 0.5 - 2.0, 0.0, TAU, 40, Color(Fx.TONES[sim.hero.element], 1.0 if rested >= 1.0 else 0.4), 3.0, true)
		if one.state == "struck":
			_over.draw_line(middle + Vector2(-40, 30), middle + Vector2(42, -26), Color("9fd8c0"), 15.0, true)
			_over.draw_line(middle + Vector2(-38, 29), middle + Vector2(40, -25), Fx.TONES.ink, 10.0, true)
		place += 1
	if place == 0:
		return
	# Over the faces: beside three of them it would run under what is being said.
	var at := Vector2(2.0, -14.0)
	var words: String = Text.label("battle_call")
	_over.draw_string_outline(Style.palette.body_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 7, Color(0.05, 0.04, 0.08, 0.85))
	_over.draw_string(Style.palette.body_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("fff3df") if Calls.ready(sim) != null else Color(1, 1, 1, 0.5))
