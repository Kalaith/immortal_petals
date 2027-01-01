extends "res://scripts/presentation/sect/panel.gd"
## Big or Small, the cup-and-dice game of the tea house. The roll is settled
## and saved as the cup goes down; the page only shows it once the cup lifts.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")

const SHAKE: float = 1.3
const LIFT: float = 0.45
## The turn that brings each value of a die up.
const UP: Dictionary = {1: Vector3.ZERO, 2: Vector3(-PI * 0.5, 0, 0), 3: Vector3(0, 0, PI * 0.5), 4: Vector3(0, 0, -PI * 0.5), 5: Vector3(PI * 0.5, 0, 0), 6: Vector3(PI, 0, 0)}
const REST: Array[Vector3] = [Vector3(-0.38, 0.2, 0.16), Vector3(0.11, 0.2, -0.28), Vector3(0.4, 0.2, 0.25)]

var stake: int = 0
## The roll under the cup, {} when there is none.
var _rolled: Dictionary = {}
var _time: float = -1.0
var _rattle: float = 0.0
## What the purse showed before the cup went down.
var _shown: int = 0
var _cup: Node3D
var _dice: Array[Node3D] = []
var _purse: Label
var _outcome: Label
var _stakes: Dictionary = {}
var _calls: Dictionary = {}


func _init(owner_main: Node) -> void:
	super(owner_main)
	title = Text.label("dice_title")
	wide = Vector2(1100, 800)
	stake = int(Balance.list("dice.stakes")[0])
	_shown = run.stones


## The page is built once and its words changed after, so that the cup and the
## focus stay where they are.
func refresh() -> void:
	if _purse == null:
		super()
	_update()


func fill() -> void:
	body.add_child(note(Text.label("dice_rules"), Style.palette.muted, 22))
	body.add_child(_table())
	_outcome = note("", Style.palette.accent, 30)
	_outcome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outcome.text = Text.label("dice_ready")
	body.add_child(_outcome)
	var row: HBoxContainer = Style.ui.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_purse = Style.ui.label("", 24)
	_purse.custom_minimum_size.x = 300
	row.add_child(_purse)
	for amount: Variant in Balance.list("dice.stakes"):
		var button: Button = Style.ui.button(Text.format("dice_stake", {"count": int(amount)}), _choose.bind(int(amount)))
		button.toggle_mode = true
		button.custom_minimum_size.x = 150
		_stakes[int(amount)] = button
		row.add_child(button)
	body.add_child(row)
	var bets: HBoxContainer = Style.ui.hbox(20)
	bets.alignment = BoxContainer.ALIGNMENT_CENTER
	for call: String in run.DICE_CALLS:
		var button: Button = Style.ui.button(Text.format("dice_" + call, {"pays": Balance.integer("dice.pays." + call)}), _roll.bind(call), true)
		button.custom_minimum_size = Vector2(310, 64)
		_calls[call] = button
		bets.add_child(button)
	body.add_child(bets)
	close_button(Text.label("dice_leave"))


func _update() -> void:
	_purse.text = "%s %d" % [Text.label("store_stones"), _shown]
	for amount: int in _stakes:
		_stakes[amount].set_pressed_no_signal(amount == stake)
	for call: String in _calls:
		_calls[call].disabled = _time < 0.0 and run.stones < stake


func _choose(amount: int) -> void:
	if _time < 0.0:
		main.sound.cue("click")
		stake = amount
	_update()


func _roll(call: String) -> void:
	if _time >= 0.0:
		return
	_rolled = run.roll_dice(call, stake)
	if _rolled.is_empty():
		main.sound.cue("refuse")
		return
	main.save()
	_shown -= stake
	_time = 0.0
	_rattle = 0.0
	_outcome.text = Text.label("dice_shaking")
	_outcome.add_theme_color_override("font_color", Style.palette.muted)
	for index in 3:
		# Out of sight until the cup lifts: nothing may show through it.
		_dice[index].visible = false
		_dice[index].basis = Basis(Vector3.UP, randf() * TAU) * Basis.from_euler(UP[int(_rolled.dice[index])])
	_update()


func _process(delta: float) -> void:
	super(delta)
	if _time < 0.0:
		return
	_time += delta
	_rattle -= delta
	if _time < SHAKE:
		var fade: float = smoothstep(SHAKE, SHAKE - 0.3, _time)
		_cup.position = Vector3(sin(_time * 31.0) * 0.22, absf(sin(_time * 23.0)) * 0.12, cos(_time * 27.0) * 0.12) * fade
		_cup.rotation.z = sin(_time * 29.0) * 0.1 * fade
		if _rattle <= 0.0 and fade > 0.3:
			_rattle = 0.085
			main.sound.cue("rim", randf_range(1.7, 2.6), 8.0)
	else:
		var share: float = smoothstep(0.0, 1.0, (_time - SHAKE) / LIFT)
		for die in _dice:
			die.visible = true
		_cup.position = Vector3(-2.15 * smoothstep(0.35, 1.0, share), sin(share * PI * 0.85) * 1.5, 0)
		_cup.rotation.z = 0.5 * sin(share * PI)
		if share >= 1.0:
			_reveal()


func _reveal() -> void:
	_time = -1.0
	_cup.position = Vector3(-2.15, 0, 0)
	_cup.rotation = Vector3.ZERO
	_shown = run.stones
	var name_of: String = Text.label("dice_called_" + str(_rolled.fell))
	var words: Dictionary = {"dice": "%d, %d, %d" % _rolled.dice, "total": int(_rolled.total), "fell": name_of, "count": int(_rolled.paid) - stake if _rolled.won else stake}
	_outcome.text = Text.format("dice_won" if _rolled.won else "dice_lost", words)
	_outcome.add_theme_color_override("font_color", Style.palette.good if _rolled.won else Style.palette.text)
	main.sound.cue("perfect" if _rolled.won else "drum", 1.0, 2.0)
	changed.emit()
	_update()


## Leaving with the cup down changes nothing: the roll is already settled.
func close() -> void:
	if _time >= 0.0:
		_time = -1.0
		changed.emit()
	super()


# --- The table ----------------------------------------------------------------

func _table() -> Control:
	var stage := ModelStage.new(Vector2(1030, 330), 24.0)
	stage.ambient(Color("c9c6e0"), 0.55)
	stage.lamp(Vector3(-0.9, 0.5, 0), Color("fff0d8"), 0.6)
	stage.aim(Vector3(0, 4.0, 5.2), Vector3(-0.1, 0.3, 0))
	var root := Node3D.new()
	var parts := PartMesh.new()
	parts.fine = 2.0
	parts.block(Vector3(0, -0.1, 0), Vector3(7.4, 0.12, 2.9), Color("6b2530"))
	for side: float in [-1.0, 1.0]:
		parts.block(Vector3(0, -0.03, side * 1.36), Vector3(7.2, 0.02, 0.04), Buildings.GOLD)
	for at: Vector3 in [Vector3.ZERO, Vector3(-2.15, 0, 0)]:
		parts.rod(at - Vector3(0, 0.05, 0), at, 1.0 if at == Vector3.ZERO else 0.86, Color("2a1c20") if at == Vector3.ZERO else Color("7d2f38"))
	parts.ring(Vector3.ZERO, 1.0, 0.045, Buildings.GOLD)
	root.add_child(Buildings.node(parts))
	for index in 3:
		var die: Node3D = _die()
		die.position = REST[index]
		die.rotation = Vector3(0, index * 0.8, 0)
		die.visible = false
		_dice.append(die)
		root.add_child(die)
	var cup := PartMesh.new()
	cup.fine = 2.0
	cup.rod(Vector3.ZERO, Vector3(0, 0.1, 0), 0.9, Buildings.GOLD)
	cup.rod(Vector3(0, 0.05, 0), Vector3(0, 1.1, 0), 0.86, Color("a8382f"), 0.0, 0.64)
	cup.ring(Vector3(0, 0.78, 0), 0.72, 0.03, Buildings.GOLD)
	cup.ball(Vector3(0, 1.1, 0), Vector3(0.64, 0.14, 0.64), Color("b8463a"))
	_cup = Buildings.node(cup)
	root.add_child(_cup)
	stage.show_model(root)
	return stage


## One die, 1 upward; opposite faces make seven. The one and the four are red,
## as they are on dice from these parts.
static func _die() -> Node3D:
	var parts := PartMesh.new()
	parts.block(Vector3.ZERO, Vector3.ONE * 0.4, Color("f8f1e2"))
	parts.fine = 0.6
	var ways: Dictionary = {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.BACK, 5: Vector3.FORWARD, 3: Vector3.RIGHT, 4: Vector3.LEFT}
	for value: int in ways:
		var out: Vector3 = ways[value]
		var across: Vector3 = Vector3(out.y, out.z, out.x).abs()
		var along: Vector3 = Vector3(out.z, out.x, out.y).abs()
		for spot: Vector2 in _pips(value):
			var flat: Vector3 = Vector3.ONE * (0.07 if value == 1 else 0.042)
			flat = flat * (Vector3.ONE - out.abs()) + out.abs() * 0.012
			parts.ball(out * 0.2 + (across * spot.x + along * spot.y) * 0.11, flat, Color("c22f2a") if value in [1, 4] else Color("26222c"))
	return Buildings.node(parts)


static func _pips(value: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	if value % 2 == 1:
		found.append(Vector2.ZERO)
	if value >= 2:
		found.append_array([Vector2(-1, -1), Vector2(1, 1)])
	if value >= 4:
		found.append_array([Vector2(-1, 1), Vector2(1, -1)])
	if value == 6:
		found.append_array([Vector2(-1, 0), Vector2(1, 0)])
	return found
