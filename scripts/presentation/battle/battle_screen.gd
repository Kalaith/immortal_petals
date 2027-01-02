extends Control
## Plays one expedition: reads the player's hands, ticks the simulation at a
## steady sixty a second, and hands what happens to the view, the instruments
## and the sound. When it is decided it lingers a moment, then tells main.
const BattleSim = preload("res://scripts/rules/battle/battle_sim.gd")
const BattleView = preload("res://scripts/presentation/battle/battle_view.gd")
const Hud = preload("res://scripts/presentation/battle/hud.gd")
const JuniorMarks = preload("res://scripts/presentation/battle/junior_marks.gd")
const Threats = preload("res://scripts/presentation/battle/threats.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Text = preload("res://scripts/core/text.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Display = preload("res://addons/hatchery/settings/display.gd")

const BUTTONS: Dictionary = {"attack_light": "light", "attack_heavy": "heavy", "dodge": "dodge", "art": "art", "secret_art": "secret"}
## Seconds on the field once it is lost, or won: long enough to see the dance out.
const LINGER: float = 4.0
const LINGER_WON: float = 6.4
## The call button held this long changes places instead.
const HOLD: float = 0.3
## Running sideways, the camera comes round with her at this many radians a
## second, so a held direction runs a curve. It leaves off for a moment after
## the player has turned the camera, and while locked on.
const SWING: float = 0.75
const SWING_AFTER: float = 0.8

var main: Node
var sim: RefCounted
var view: BattleView
var hud: Hud
## Something with `act(sim)` that plays instead of the player (captures).
var autopilot: RefCounted = null
## The rank our soldiers gain by watching this bout, or 0.
var lesson: int = 0

## Into how many companies it set out.
var companies: int = 1

## The tick of the last joint technique.
var _joined: int = -1000
var _stilled: float = 0.0
var _after: float = -1.0
## How often the one she is after has run.
var _runs: int = 0
var _told: bool = false
## A press of the attack buttons held down keeps the light chain going.
var _held: float = 0.0
## Seconds the call button has been down, or below nothing when it is not.
var _calling: float = -1.0
## Seconds since the player last turned the camera, and its own turn just now.
var _unlooked: float = SWING_AFTER
var _swing: float = 0.0


func _init(owner_main: Node, setup: Dictionary) -> void:
	main = owner_main
	name = "BattleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sim = BattleSim.new(setup)
	companies = maxi(sim.companies.size(), 1)


func _ready() -> void:
	view = BattleView.new(sim)
	add_child(view)
	hud = Hud.new(sim, view.camera, main.run.battles < 2 or is_spar())
	hud.corner.seen = view.lamps.seen
	add_child(hud)
	_follow_settings()
	main.settings.changed.connect(_follow_settings)
	hud.announce(sim.land.name, Text.format("battle_goal_" + ("spar" if is_spar() else _here(sim.land.get("job", "strongholds"))), {"rival": sim.land.rival, "name": sim.commander.name, "ward": sim.ward.name if sim.ward != null else ""}) if sim.trial.is_empty() else Text.label("trial_goal"))
	if sim.climb.is_empty() and not Calls.sisters(sim).is_empty() and main.run.first_time("call_sister"):
		hud.teach("call")
	_speak("start")
	main.sound.set_mood("battle" if sim.trial.is_empty() else "duel")
	main.sound.cue("gong")
	_take_mouse()


## A bout for practice (spar.gd): it teaches nothing that the run remembers.
func is_spar() -> bool:
	return sim.land.has("spar")


## Settings can be changed from the pause menu, in the middle of a fight.
func _follow_settings(_key: String = "") -> void:
	view.shake.enabled = bool(main.settings.store.values.shake)
	hud.numbers.enabled = bool(main.settings.store.values.damage_numbers)


func _take_mouse() -> void:
	if not main.scripted:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	# Freed a moment after the next screen has started: only the title wants the
	# mouse back, a battle or the sanctuary has taken it already.
	if main.run == null:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sim.release()


## The territory's own words for a moment in the fight, if it has any.
## Words that are others beside the lake, where there are no monks.
func _here(key: String) -> String:
	return key + "_mirror" if sim.land.has("mirror") else key


## Her own reflection has other things to say to her than a sister's.
func _moment(what: String, who: RefCounted) -> String:
	return what + ("self_" if sim.land.has("mirror") and who.is_commander else "") + who.id


func _speak(moment: String) -> void:
	var key: String = "say_%s_%s" % [sim.land.id, moment]
	# A captain from another land says what they said there.
	for land: Dictionary in Catalog.territories():
		if not Text.has(key):
			key = "say_%s_%s" % [land.id, moment] if not sim.returns.is_empty() and moment.ends_with(sim.returns) else key
	if not Text.has(key):
		return
	for line in Text.label(key).split("\n"):
		var parts: PackedStringArray = line.split("|")
		hud.say(sim.hero.name if parts[0] == "leader" else parts[0], parts[1])


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rate: float = 0.0012 + 0.0042 * float(main.settings.store.values.camera_speed)
		_unlooked = 0.0
		view.yaw -= event.relative.x * rate
		view.pitch = clampf(view.pitch - event.relative.y * rate, -1.1, 0.25)
		return
	# A browser lets go of the mouse by itself; the next click takes it back.
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not main.scripted:
		_take_mouse()
		get_viewport().set_input_as_handled()
		return
	for action: String in BUTTONS:
		if event.is_action_pressed(action):
			sim.press(BUTTONS[action])
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("call_sister"):
		_calling = 0.0
		get_viewport().set_input_as_handled()
	elif event.is_action_released("call_sister") and _calling >= 0.0:
		_calling = -1.0
		Calls.call_sister(sim)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("field_map") or event.is_action_released("field_map"):
		hud.open_map(event.is_pressed())
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("bow") or (event is not InputEventJoypadButton and event.is_action_pressed("interact")):
		if is_spar():
			main.spar_over()
		elif not Ladder.ask(sim) and (Challenge.offer(sim) != null or not Hold.set_down(sim)):
			Challenge.bow(sim)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("rally") and not sim.companies.is_empty():
		if not Calls.Companies.rally(sim):
			main.sound.cue("refuse")
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("lock_on"):
		sim.toggle_lock()
		hud.learned("lock")
		get_viewport().set_input_as_handled()


func _steer(delta: float) -> void:
	var push: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	sim.steer(view.to_field(push))
	if push.length() > 0.3:
		hud.learned("move")
	_held = _held + delta if Input.is_action_pressed("attack_light") else 0.0
	if _held > 0.25 and sim.hero.wanted.is_empty():
		sim.press("light")
	if _calling >= 0.0:
		_calling += delta
		if _calling > HOLD and Calls.change_block(sim) != "busy":
			_calling = -1.0
			Calls.change_places(sim)
	var look: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	var rate: float = (1.4 + 3.2 * float(main.settings.store.values.camera_speed)) * delta
	view.yaw -= look.x * rate
	_unlooked = 0.0 if look != Vector2.ZERO else _unlooked + delta
	var swing: float = push.x * SWING if sim.locked == null and _unlooked > SWING_AFTER else 0.0
	_swing = lerpf(_swing, swing, 1.0 - exp(-(4.0 if _unlooked > 0.0 else 20.0) * delta))
	view.yaw -= _swing * delta
	view.pitch = clampf(view.pitch - look.y * rate * 0.6, -1.1, 0.25)


# --- Running ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _after >= 0.0:
		return
	if _stilled > 0.0:
		_stilled -= delta
		return
	if autopilot != null:
		autopilot.act(sim)
	else:
		_steer(delta)
	sim.tick()
	for event in sim.take_events():
		_react(event)
	if sim.drummed and _after < 0.0:
		_teach("drummed")
	elif _after < 0.0 and Challenge.offer(sim) != null:
		_teach("duel")
	elif _after < 0.0 and sim.props.any(func(prop: Dictionary) -> bool: return not prop.used and prop.pos.distance_to(sim.hero.pos) < 7.0):
		_teach("prop")


func _process(delta: float) -> void:
	var blend: float = Engine.get_physics_interpolation_fraction()
	if _after >= 0.0:
		_after += delta
		view.ending = maxf(view.ending, 0.01)
		blend = 1.0
		if _after > (LINGER_WON if sim.outcome == "won" else LINGER) and not _told:
			_told = true
			if is_spar():
				main.spar_over()
			else:
				main.battle_over(sim.result().merged({"companies": companies}))
			return
	view.draw_state(blend, delta)
	hud.advance(delta)


## Runs the fight on without drawing it (captures).
func skip(seconds: float) -> void:
	hud.advance(seconds)
	for step in int(seconds * 60.0):
		if autopilot != null:
			autopilot.act(sim)
		sim.tick()
		for event in sim.take_events():
			if event.kind in ["captured", "won", "lost"]:
				_react(event)


## Whether something happened where another company is, out of her sight and
## hearing. Whoever of ours is out of the fight is told of all the same.
func _beyond(event: Dictionary) -> bool:
	if sim.companies.is_empty() or event.kind.begins_with("junior_"):
		return false
	var who: Variant = event.get("who")
	return Calls.Companies.far(sim, event.get("pos", who.pos if who is Fighter and who.team == Fighter.THEIRS and not who.is_commander else sim.hero.pos))


func _react(event: Dictionary) -> void:
	if _beyond(event):
		return
	view.react(event)
	var sound: Node = main.sound
	match event.kind:
		"swing":
			if event.who.is_hero:
				hud.learned(event.what)
				if event.what == "heavy" and event.move != sim.hero.info.heavies[0]:
					hud.learned("launch")
				sound.swing(event.who.info.weapon, event.what != "light")
				sound.shout(event.who.info.id, event.what)
		"windup":
			var at: Vector2 = event.who.pos
			if Threats.covers_her(sim, event.who) and not view.camera.is_position_in_frustum(Vector3(at.x, 1.0, at.y)):
				sound.cue("danger")
		"release":
			if event.who.team == Fighter.OURS and event.hit.get("element", false) and (event.who.is_hero or randf() < 0.3):
				sound.cue(Calls.Pairs.element(event.who, event.hit), randf_range(0.9, 1.1), 0.0 if event.who.is_hero else -8.0)
		"hit":
			if event.by.is_hero:
				if event.amount > 0.0:
					hud.wound(event.pos, event.amount, event.big, event.who != null)
			if event.who != null:
				sound.cue("clash", randf_range(0.9, 1.1))
				if event.by.is_hero and event.big:
					_stilled = 0.05
			else:
				sound.cue("hit", randf_range(0.85, 1.2))
		"blocked":
			sound.cue("clash", 0.7)
		"hurt":
			sound.cue("hurt")
			hud.hurt(event.big)
		"dodge":
			hud.learned("dodge")
			sound.cue("dodge")
		"perfect":
			sound.cue("perfect")
			_stilled = 0.07
		"reaction":
			sound.cue({"steam": "fire", "spread": "fire", "shatter": "frost", "leap": "thunder"}[event.what], {"steam": 1.7, "spread": 0.8, "shatter": 1.3, "leap": 1.4}[event.what])
			sound.cue({"steam": "wind", "spread": "wind", "shatter": "clash", "leap": "arrow"}[event.what], 1.2)
			# What two cast together has its name up: the lesson waits for the next.
			if sim.ticks - _joined > 180:
				_teach("reaction_" + event.what)
		"warded":
			if event.by.is_hero:
				sound.cue("clash", randf_range(0.75, 0.85), -2.0)
				_teach("warded")
		"drum_silenced":
			sound.cue("drum", 0.7, 8.0)
			hud.announce(Text.label("drum_silenced"))
		"patch":
			sound.cue("wind" if event.element == "ink" else event.element, 0.5 if event.element == "ink" else 0.7, -3.0)
			_teach("patch_" + event.element)
		"prop":
			sound.cue("fire", 0.8 if event.what == "jar" else 1.2, 3.0)
			if event.what == "jar":
				sound.cue("drum", 0.6, 9.0)
		"vent":
			var off: float = event.pos.distance_to(sim.hero.pos)
			if off < 30.0:
				sound.cue("fire", 0.7, -off * 0.5)
				_teach("vent")
		"gust_coming":
			sound.cue("wind", 0.5, 2.0)
			_teach("gust")
		"gust":
			sound.cue("wind", 0.35, 9.0)
			sound.cue("wind", 0.6, 5.0)
		"blown_off":
			sound.cue("hurt", 0.7)
			hud.announce(Text.label("blown_off"), Text.label("blown_off_note"))
		"bell_struck":
			sound.cue("clash", randf_range(0.5, 0.6), 2.0)
			if event.by.is_hero:
				hud.wound(event.pos, event.amount, event.big, true)
		"toll":
			sound.cue("bell", 0.5, 4.0 - event.pos.distance_to(sim.hero.pos) * 0.4)
		"bell_broken":
			sound.cue("gong", 0.5, 4.0)
			sound.cue("clash", 0.4, 4.0)
			_speak("bell_" + str(sim.camps[event.camp].id))
		"villager_down":
			_teach("villager_down")
		"risen_folk":
			if main.run.first_time("risen_folk"):
				_speak("risen_folk")
		"tithed":
			sound.cue("bell", 1.7, -4.0)
			_teach("tithed")
		"drained":
			sound.cue("bell", 1.7, -6.0)
			_teach("drained")
		"washed":
			sound.cue(event.element, 1.2, -2.0)
		"thrown_down":
			sound.cue("hit" if event.how == "wall" else "wind", 0.6, 3.0)
		"bolt":
			sound.cue("drum", randf_range(1.1, 1.5), 2.0)
			sound.cue("frost", 1.5, -8.0)
		"storm":
			sound.cue("gong", 0.5)
			hud.announce(Text.label("trial_storm"), Text.label("trial_storm_note"))
		"heart_down":
			sound.cue("bell", 0.6, 3.0)
			hud.announce(Text.label("trial_heart"), Text.label("trial_heart_note"))
		"heart_up":
			sound.cue("wind", 0.6)
		"shade":
			sound.cue("bell", 0.5, 2.0)
			hud.announce(event.who.name, Text.label("trial_shade_note"))
			_speak("shade_" + event.who.id)
		"bloom":
			sound.cue("perfect", 0.75, 3.0)
			_teach("bloom")
		"bloom_lost":
			sound.cue("refuse", 0.8)
		"wave":
			sound.cue("bell", 0.62, 5.0)
			_teach("wave")
		"second":
			sound.cue("gong", 0.6, 2.0)
			sound.cue("fire", 0.6)
			hud.hush()
			_speak("second_" + event.who.id)
		"struck":
			sound.cue("gong", 0.5, 3.0)
			hud.hush()
			_speak("struck_" + event.by.id)
			hud.announce(Text.format("struck", {"name": event.who.name}), Text.label("struck_note"))
		"restored":
			sound.cue(event.who.element, 1.1)
			sound.cue("perfect", 0.8, 2.0)
			if sim.outcome.is_empty():
				hud.hush()
				_speak(("reached_" if event.reached else "dried_") + event.by.id)
		"bowed":
			sound.cue("bell", 0.8)
			hud.hush()
			_speak(_moment("bow_", event.who))
		"duel_broken":
			sound.cue("drum", 0.8, 8.0)
			sound.cue("gong", 0.7)
			hud.announce(Text.label("duel_broken"), Text.format("duel_broken_note", {"name": event.who.name}))
			_witness(event.who.camp, "refuses")
		"called":
			hud.learned("call")
			sound.shout(event.who.id, "art")
		"joined":
			sound.cue("gong", 1.35, -6.0)
			_joined = sim.ticks
			hud.announce(event.name, Text.format("battle_joined", {"one": event.who.info.short, "other": event.with.info.short}))
		"changed":
			sound.cue("cast", 1.25, -3.0)
			sound.shout(event.who.id, "art")
		"refused":
			sound.cue("refuse")
		"cast":
			sound.cue("cast")
			if event.who.element == "frost":
				sound.cue("frost_cast")
			_stilled = 0.1
		"turned":
			sound.cue("clash", randf_range(1.5, 1.7), 2.0 if event.back else -3.0)
		"arrow":
			sound.cue("arrow")
		"finish":
			sound.cue("gong", 1.5, -4.0)
			sound.cue(sim.hero.element)
			_stilled = 0.14
		"stunned":
			sound.cue("bell", 1.6, -6.0)
		"challenge":
			if event.who.is_commander:
				sound.set_mood("duel")
			_speak(event.who.id)
			_witness(event.who.camp, "offers")
		"captured":
			var camp: Dictionary = sim.camps[event.camp]
			sound.cue("bell")
			hud.announce(Text.format("battle_taken" if event.by == sim.hero else "battle_taken_by", {"name": camp.name, "who": event.by.info.get("short", event.by.name)}), Text.label("post_taken_" + camp.gives) if camp.kind == "outpost" else _taken_note(camp) + ("" if str(camp.holds).is_empty() else ".  " + Text.label("lifted_" + camp.holds)) + _friends_note(event.get("friends", [])) + _juniors_note(event.get("juniors", [])))
			if camp.honour and camp.captain != null:
				_speak("fair_" + camp.captain.id)
			if not camp.spurned:
				_witness(event.camp, "agrees" if camp.honour else "refuses")
		"company_joined":
			sound.cue("bell", 1.2, -4.0)
			hud.announce(Text.format("company_joined", {"name": event.who.info.short}), Text.label("company_joined_last" if sim.companies.is_empty() else "company_joined_note"))
		"rallied":
			sound.cue("drum", 1.1, 2.0)
			hud.announce(Text.label("company_back" if event.back else "company_on"), Text.label("company_back_note" if event.back else "company_on_note"))
		"junior_leaves":
			sound.cue("danger", 0.8)
			hud.say(", ".join([Catalog.junior(event.id).name, JuniorMarks.where(sim, event.id)].filter(func(part: String) -> bool: return not part.is_empty())), Text.label("junior_leaves"))
		"junior_returns":
			sound.cue("bell", 1.4, -4.0)
			hud.say(Catalog.junior(event.id).name, Text.label("junior_returns"))
		"junior_down":
			sound.cue("gong", 1.2)
			var there: String = JuniorMarks.where(sim, event.id)
			hud.announce(Text.format("junior_falls", Catalog.junior(event.id)), Text.format("junior_falls_note" if there.is_empty() else "junior_falls_there", {"seconds": roundi(float(sim.rules.peril.window)), "where": there}))
		"junior_rescued":
			sound.cue("bell", 1.5)
			hud.hush()
			hud.say(Catalog.junior(event.id).name, Text.label("junior_rescued"))
		"junior_missed":
			sound.cue("gong", 0.6)
			hud.announce(Text.format("junior_missed", Catalog.junior(event.id)), Text.label("junior_missed_note" if event.fair else "junior_missed_far"))
		"carried":
			sound.cue("gong", 0.7)
			hud.announce(Text.label("battle_carried"), Text.format("battle_carried_note", {"name": sim.camps[event.camp].name}))
		"mended":
			sound.cue("bell", 1.2)
			hud.announce(Text.label("battle_mended"), Text.format("battle_mended_note", {"share": roundi(float(sim.flask.rule.heals) * 100.0)}))
		"remedy":
			sound.cue("bell", 1.7, -6.0)
			hud.numbers.mend(event.pos, event.amount)
		"risen":
			sound.cue("bell", 0.9)
			hud.announce(Text.label("battle_risen"), Text.label("battle_risen_note"))
		"found":
			sound.cue("bell", 1.4)
			var find: Dictionary = event.find
			hud.announce(Text.label("found_" + find.kind), Text.format("found_%s_%s" % [find.kind, "friends" if int(find.friends) > 0 else "note"], {"count": int(find.friends) + int(find.amount)}))
			if not str(find.says).is_empty():
				for line in Text.label(find.says).split("\n"):
					var parts: PackedStringArray = line.split("|")
					hud.say(sim.hero.name if parts[0] == "leader" else parts[0], parts[1])
		"gate_open":
			sound.cue("gong", 1.3)
		"ringed":
			sound.cue("gong")
			hud.announce(Text.label("battle_ringed"), Text.label("battle_ringed_note"))
			_speak("ring")
		"shield_down":
			sound.cue("gong")
			_speak("shield")
		"runs":
			sound.cue("cast", 1.5, -2.0)
			_runs += 1
			_speak("runs_%d" % _runs)
			hud.announce(Text.format("battle_runs", {"name": event.who.name}), Text.format("battle_runs_note", {"place": sim.camps[event.camp].name}))
		"sheltered":
			if event.last:
				sound.cue("gong")
				_speak("cornered")
				hud.announce(Text.format("battle_cornered", {"name": event.who.name}))
		"tea":
			sound.cue("bell", 1.4, -3.0)
			hud.announce(Text.label(_here("climb_tea")), Text.label(_here("climb_tea_note")))
		"riders":
			sound.cue("gong", 1.2)
			hud.announce(Text.label("battle_riders"), Text.format("battle_riders_note", {"name": sim.ward.name}))
			_speak("riders")
		"side_calls":
			var side: Dictionary = sim.sides[event.side]
			sound.cue("gong", 1.4)
			hud.announce(Text.format("side_calls", {"side": side.name}), Text.format("side_calls_note", {"name": event.who.name if event.who != null else ""}))
			if event.who != null:
				_speak("calls_" + event.who.id)
		"side_won":
			hud.announce(Text.format("side_won_title", {"side": event.side.name}), Text.label("side_won_note"))
			_speak("side_won")
		"joined":
			hud.announce(Text.label("joined"), Text.label("joined_note"))
			_speak("joined")
		"horn":
			var camp: Dictionary = sim.camps[event.camp]
			sound.cue("gong", 0.8)
			hud.announce(Text.format("battle_horn", {"name": camp.name}), Text.label("battle_horn_note"))
			_speak("horn_" + camp.id)
		"relief", "relief_in":
			sound.cue("gong", 0.8 if event.kind == "relief" else 0.6)
			hud.announce(Text.label("battle_" + event.kind), Text.format("battle_%s_note" % event.kind, {"name": sim.camps[event.camp].name}))
			if event.kind == "relief":
				_speak("relief_" + sim.camps[event.camp].id)
		"breath":
			sound.cue("bell", 1.1)
			hud.announce(Text.label("battle_breath"), Text.format("battle_breath_note", {"name": sim.camps[event.camp].name}))
		"befriended":
			sound.cue("bell", 1.3)
			hud.announce(Text.format("battle_befriended", {"name": event.who.name}), Text.label("battle_befriended_note"))
			_speak("friend_" + event.who.id)
		"set_down":
			sound.cue("clash", 0.6, -8.0)
		"through":
			sound.cue("hurt", 0.7, -8.0)
			if event.passed * 2 == sim.front.most:
				hud.announce(Text.label("hold_half"))
		"ward_hurt":
			sound.cue("hurt", 0.8, -4.0)
		"ward_down":
			sound.cue("bell", 0.6)
			_speak("ward_down")
			if not event.lost:
				hud.announce(Text.format("battle_ward_down", {"name": event.who.name}), Text.label("battle_ward_down_%d" % event.left))
		"ward_up":
			sound.cue("bell", 1.2)
			_speak("ward_up")
		"rescued":
			_speak("rescued")
		"yielded":
			sound.cue("bell", 0.8)
			var own: String = _moment("yielded_", event.who)
			_speak(own if Text.has("say_%s_%s" % [sim.land.id, own]) else "yielded")
		"beaten":
			sound.cue("gong", 1.3)
			if not event.who.is_commander:
				hud.announce(Text.format("battle_beaten", {"name": event.who.name}))
		"won", "lost":
			if is_spar():
				_after = 0.0
				sound.cue("bell", 0.9)
				var words: String = Text.format("spar_%s_note" % event.kind, {"name": sim.hero.name, "foe": sim.commander.name})
				hud.announce(Text.label("spar_" + event.kind), words if lesson == 0 else Text.format("spar_lesson", {"words": words, "rank": lesson}))
				return
			var overrun: bool = event.kind == "lost" and not sim.front.is_empty() and sim.hero.standing()
			_after = 0.0
			sound.set_mood("")
			sound.cue("bell" if event.kind == "won" else "gong", 0.75)
			if not sim.trial.is_empty():
				hud.announce(Text.label("trial_" + event.kind), Text.format("trial_%s_note" % event.kind, {"name": sim.hero.name}))
				return
			hud.announce(Text.label("battle_" + event.kind), Text.label("hold_lost_note") if overrun else Text.label("side_lost_note") if event.kind == "lost" and not sim.sides.is_empty() and sim.hero.standing() else Text.format(_here("climb_won_note") if event.kind == "won" and not sim.climb.is_empty() else "battle_%s_note" % event.kind, {"land": sim.land.name}))


## Explains something in the field the first time it is met.
func _teach(what: String) -> void:
	if not is_spar() and main.run.first_time(what):
		hud.announce(Text.label(what), Text.label(what + "_note"))


func _friends_note(names: Array) -> String:
	if names.is_empty():
		return ""
	var told: String = ", ".join(names.slice(0, -1)) + " and " + names[-1] if names.size() > 1 else names[0]
	return ".  " + Text.format("friends_came", {"names": told})


## What one of theirs says who may be won over by how her captain is fought.
func _witness(camp: int, moment: String) -> void:
	for one: Dictionary in sim.juniors:
		if camp >= 0 and one.how == "honour" and one.camp == sim.camps[camp].id:
			var parts: PackedStringArray = Text.label("say_junior_%s_%s" % [one.id, moment]).split("|")
			hud.say(parts[0], parts[1])


## Who was among those held there, by name.
func _juniors_note(found: Array) -> String:
	return "".join(found.map(func(one: Dictionary) -> String: return ".  " + Text.format("junior_freed" if one.how == "rescue" else "junior_moved", {"name": Catalog.junior(one.id).name})))


func _taken_note(camp: Dictionary) -> String:
	if not sim.climb.is_empty():
		return Text.label(_here("climb_won"))
	if camp.honour:
		return Text.label("duel_won")
	if camp.returns == "cache":
		return Text.label("returned_cache")
	if not str(camp.treasure).is_empty():
		return Text.format("battle_treasure", {"name": Catalog.treasure(camp.treasure).name})
	if not sim.chase.is_empty():
		return Text.format("battle_fewer_shelters", {"name": sim.commander.name})
	return Text.label("battle_last_camp") if sim.camps_left() == 0 else Text.format("battle_camps_left", {"count": sim.camps_left()})
