extends Control
## The battle's instruments, drawn over the field: her health and spirit, the
## map, what is left to take, the officer she faces, the count of the fallen,
## and the voices of both sides.
const Text = preload("res://scripts/core/text.gd")
const Style = preload("res://scripts/presentation/ui/style.gd")
const DamageNumbers = preload("res://scripts/presentation/battle/damage_numbers.gd")
const Threats = preload("res://scripts/presentation/battle/threats.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Openings = preload("res://scripts/rules/battle/openings.gd")
const SisterFaces = preload("res://scripts/presentation/battle/sister_faces.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Challenge = preload("res://scripts/rules/battle/challenge.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Calls = preload("res://scripts/rules/battle/calls.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Gust = preload("res://scripts/rules/battle/gust.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Jobs = preload("res://scripts/rules/battle/jobs.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const CompanyList = preload("res://scripts/presentation/battle/company_list.gd")
const CornerMap = preload("res://scripts/presentation/battle/corner_map.gd")
const LandSheet = preload("res://scripts/presentation/ui/land_sheet.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

## Metres within which a junior is named.
const NAMED: float = 16.0
const GROUND := Color(0.05, 0.05, 0.09, 0.62)
const OURS := Color("7fb6ff")
const THEIRS := Color("ef6650")

var sim: RefCounted
var camera: Camera3D
var numbers: DamageNumbers
## Shown large in the middle for a moment.
var _banner: String = ""
var _banner_small: String = ""
var _banner_left: float = 0.0
## Waiting and current spoken lines: [name, words].
var _lines: Array = []
var _line_left: float = 0.0
var _hp_trail: float = 1.0
var _foe: Fighter = null
var _foe_trail: float = 1.0
var _clock: float = 0.0
var _hurt: float = 0.0
## The dark that falls while she is carried from the field.
var _dark: float = 0.0
var _display: Font
var _plain: Font
## Moves still to be tried, in the order of the lines of `battle_controls`:
## name -> times left. A line goes once its move has been used.
var _to_learn: Dictionary = {}
var _faces: SisterFaces
var corner: CornerMap
## The whole land, while the map is held open; none on the summit.
var sheet: LandSheet
## Where she is to go next (jobs.gd), asked once a tick for the list, the marker
## and the corner map: to find it every soldier may have to be looked at.
var _errand: Dictionary = {}
var _asked: int = -1
## How far down the list of goals comes.
var _list_ends: float = 240.0
## Where the goal marker stands, drawn after the corner it makes for.
var _marker := Vector3.INF


func _init(battle: RefCounted, view_camera: Camera3D, with_hints: bool) -> void:
	sim = battle
	camera = view_camera
	name = "Hud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_display = Style.palette.display_font
	_plain = Style.palette.body_font
	numbers = DamageNumbers.new(_display, _on_screen)
	if with_hints:
		_to_learn = {"move": 60, "light": 4, "heavy": 2, "launch": 1, "dodge": 2, "dash": 2, "art": 1, "lock": 1}
		if not Calls.sisters(sim).is_empty():
			teach("call")
		if sim.ground != null:
			teach("map")
	_faces = SisterFaces.new(sim)
	add_child(_faces)
	corner = CornerMap.new(sim, camera)
	add_child(corner)
	if sim.trial.is_empty():
		sheet = LandSheet.new(sim.land, sim)
		sheet.visible = false
		add_child(sheet)


## Shows the hint for one move until it has been used.
func teach(what: String) -> void:
	_to_learn[what] = 1


## Opens the whole map, or folds it away.
func open_map(open: bool) -> void:
	if sheet == null or sheet.visible == open:
		return
	sheet.visible = open
	if open:
		sheet.fit(Vector2(1180, size.y - 110.0))
		sheet.position = ((size - sheet.size) * 0.5).round()
		learned("map")


func say(who: String, words: String) -> void:
	_lines.append([who, words])
	if _lines.size() == 1:
		_line_left = _line_time(words)


## Whatever was still to be said gives way to what comes next.
func hush() -> void:
	_lines.clear()


static func _line_time(words: String) -> float:
	return 2.2 + words.length() * 0.035


func announce(words: String, small: String = "") -> void:
	_banner = words
	_banner_small = small
	_banner_left = 3.0


## Her blow landed on an officer, or on a soldier of the crowd.
func wound(at: Vector2, amount: float, big: bool, officer: bool) -> void:
	if officer:
		var right: Vector3 = camera.global_basis.x
		numbers.strike_officer(at, amount, big, Vector2(right.x, right.z))
	else:
		numbers.strike_soldier(at, amount)


func hurt(big: bool) -> void:
	_hurt = 1.0 if big else 0.5


func advance(delta: float) -> void:
	_clock += delta
	_banner_left -= delta
	_hurt = maxf(_hurt - delta * 2.2, 0.0)
	var falling: bool = sim.hero.state == "down" and sim.outcome.is_empty()
	_dark = move_toward(_dark, 1.0 if falling else 0.0, delta * (0.75 if falling else 1.6))
	numbers.step(delta)
	_hp_trail = move_toward(_hp_trail, sim.hero.hp / sim.hero.max_hp, delta * 0.35)
	if not _lines.is_empty():
		_line_left -= delta
		if _line_left <= 0.0:
			_lines.pop_front()
			if not _lines.is_empty():
				_line_left = _line_time(_lines[0][1])
	_pick_foe(delta)
	if _asked != sim.ticks:
		_asked = sim.ticks
		_errand = Jobs.errand(sim)
		corner.errand = _errand
	_faces.position = Vector2(60, size.y - 276.0)
	_faces.advance()
	corner.position = Vector2(size.x - corner.size.x - 44, 40)
	queue_redraw()


func _pick_foe(delta: float) -> void:
	var found: Fighter = sim.locked
	var best: float = 15.0
	if found == null:
		for one: Fighter in sim.fighters:
			if one.team == Fighter.THEIRS and one.awake and one.standing() and one.pos.distance_to(sim.hero.pos) < best:
				best = one.pos.distance_to(sim.hero.pos)
				found = one
	if found != _foe:
		_foe = found
		_foe_trail = 1.0 if found == null else found.hp / found.max_hp
	if _foe != null:
		_foe_trail = move_toward(_foe_trail, _foe.hp / _foe.max_hp, delta * 0.4)


func _on_screen(at: Vector2) -> Vector2:
	var spot := Vector3(at.x, 2.1, at.y)
	return Vector2(-999, -999) if camera.is_position_behind(spot) else camera.unproject_position(spot)


# --- Drawing ------------------------------------------------------------------

func _words(font: Font, at: Vector2, words: String, size_px: int, colour: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wide: float = -1.0) -> void:
	draw_string_outline(font, at, words, align, wide, size_px, 7, Color(0.05, 0.04, 0.08, 0.85))
	draw_string(font, at, words, align, wide, size_px, colour)


func _bar(at: Rect2, share: float, trail: float, colour: Color) -> void:
	draw_rect(at.grow(4), GROUND)
	draw_rect(Rect2(at.position, Vector2(at.size.x * clampf(trail, 0, 1), at.size.y)), Color(1, 1, 1, 0.45))
	draw_rect(Rect2(at.position, Vector2(at.size.x * clampf(share, 0, 1), at.size.y)), colour)
	draw_rect(Rect2(at.position, Vector2(at.size.x * clampf(share, 0, 1), at.size.y * 0.35)), Color(1, 1, 1, 0.18))


func _draw() -> void:
	if _hurt > 0.0:
		for step in 5:
			var edge: float = 26.0 * (step + 1)
			draw_rect(Rect2(Vector2.ZERO, size).grow(-edge * 0.5), Color(0.8, 0.08, 0.08, 0.13 * _hurt), false, edge)
	# A won field is left to the dancers.
	if sim.outcome == "won":
		_draw_banner()
		_draw_line_of_speech()
		return
	_draw_juniors()
	_draw_hero()
	_draw_goals()
	_draw_count()
	_draw_foe()
	_draw_gates()
	_draw_marker()
	_draw_ward()
	_draw_bells()
	_draw_line_held()
	_draw_sides()
	CompanyList.draw(self, sim, _plain, corner.position + Vector2(0, corner.size.y), corner.size.x)
	_draw_wind()
	if sim.outcome.is_empty():
		Threats.draw(self, sim, camera)
	numbers.draw(self)
	if _dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.05, _dark))
	_draw_banner()
	_draw_line_of_speech()
	_draw_hints()


func _draw_hero() -> void:
	var hero: Fighter = sim.hero
	var left: float = 56.0
	var low: float = size.y - 128.0
	_words(_display, Vector2(left, low - 18), hero.name, 34, Color("fff3df"))
	var realm: String = Catalog.realms()[int(hero.stats.realm)].name
	var across: float = _display.get_string_size(hero.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_words(_plain, Vector2(left + across + 18, low - 20), realm, 22, Color(hero.info.look.glow))
	if not sim.flask.is_empty():
		var wide: float = _plain.get_string_size(realm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		_words(_plain, Vector2(left + across + wide + 44, low - 20), Text.label("flask_" + sim.flask.id), 20, Color(1, 1, 1, 0.4) if sim.flask.used and sim.flask.rule.has("heals") else Color("a8e6b0"))
	var share: float = hero.hp / hero.max_hp
	_bar(Rect2(left, low, 460, 24), share, _hp_trail, Color("7fd38b") if share > 0.35 else Color("ef6f6c"))
	_words(_plain, Vector2(left + 10, low + 20), "%d / %d" % [ceili(hero.hp), ceili(hero.max_hp)], 20, Color.WHITE)
	var tone: Color = Fx.TONES[hero.element]
	_bar(Rect2(left, low + 38, 380, 14), hero.spirit / 100.0, 0.0, tone)
	var mark: float = left + 380.0 * sim.cast_cost("art") / 100.0
	draw_line(Vector2(mark, low + 34), Vector2(mark, low + 56), Color.WHITE, 2.0)
	var ready: float = 0.72 + 0.28 * sin(_clock * 7.0)
	var open: bool = int(hero.stats.realm) >= 1
	if sim.bloom:
		tone = Color("ffc4dc")
	_words(_plain, Vector2(left, low + 86), Text.format("battle_art", {"name": hero.info.art.name}), 22, Color(tone, ready) if sim.can_cast("art") else Color(1, 1, 1, 0.5))
	var secret: String = Text.format("battle_secret", {"name": hero.info.secret.name}) if open else Text.label("battle_secret_shut")
	_words(_plain, Vector2(left + 400, low + 86), secret, 22, Color(Color("ffe08a"), ready) if sim.can_cast("secret") else Color(1, 1, 1, 0.5))


## The juniors near her by name, each with a mark in her mentor's colour.
func _draw_juniors() -> void:
	for one: RefCounted in sim.novices:
		if one.pos.distance_to(sim.hero.pos) < NAMED:
			var at: Vector2 = _on_screen(one.pos)
			var name_of: String = Catalog.junior(one.junior).short
			CompanyList.mark(self, at + Vector2(-_plain.get_string_size(name_of, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 0.5 - 10, -10), CompanyList.tone_of(one.mentor), 4.0)
			_words(_plain, at + Vector2(-80, -4), name_of, 17, CompanyList.tone_of(one.mentor), HORIZONTAL_ALIGNMENT_CENTER, 160)


func _draw_goals() -> void:
	var at := Vector2(56, 74)
	_words(_display, at, sim.land.name, 30, Color("ffe9bd"))
	at.y += 36
	if not sim.trial.is_empty():
		var order: Array = sim.trial.plan.order
		_words(_plain, at, Text.format("trial_step", {"step": maxi(sim.trial.step + 1, 1), "all": order.size()}), 22, Color("fff3df"))
		return
	# Shade behind the list, so that it reads over snow and salt too.
	draw_rect(Rect2(36, 84, 590, _list_ends - 78), Color(0.05, 0.04, 0.08, 0.3))
	# What bars the way to all the rest comes before it.
	var first: int = _errand.camp if not _errand.is_empty() and sim.camps[_errand.camp].kind == "outpost" else -1
	if first >= 0:
		_post_lines(at, "goal_first", sim.camps[first])
		at.y += 52
	for goal: Dictionary in Jobs.goals(sim):
		var camp: Dictionary = goal.camp
		var words: String = Text.format(goal.key, {"name": goal.name, "place": goal.place})
		if goal.tone == "todo" and camp.awake and goal.key != "goal_bell":
			var held: bool = camp.captain != null and camp.captain.standing()
			words += "  " + (Text.format("goal_left", {"count": camp.hold}) if int(camp.hold) > 0 else Text.format("goal_captain", {"name": camp.captain.name}) if held else "")
		_words(_plain, at, words, 22, {"todo": Color("fff3df"), "open": Color("ffe08a"), "shut": Color(1, 1, 1, 0.6), "ours": Color(OURS, 0.85)}[goal.tone])
		at.y += 30
		var key: String = "" if goal.tone != "todo" or (camp.holds == "bell" and goal.key != "goal_bell") or goal.key in ["goal_relief", "goal_retake"] else Holdings.words(sim.land.id, camp, sim.returns)
		if not key.is_empty():
			var held: String = Text.format(key, {"name": camp.captain.name if camp.captain != null else ""})
			if not camp.spurned:
				for one: Dictionary in sim.juniors:
					if one.how == "honour" and one.camp == camp.id:
						held = Text.format("junior_honour", {"captain": camp.captain.name, "name": Catalog.junior(one.id).name})
			draw_string_outline(_plain, at + Vector2(16, -5), held, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 4, Color(0.05, 0.04, 0.08, 0.9))
			draw_string(_plain, at + Vector2(16, -5), held, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("f3d9ae"))
			at.y += 22
	_list_ends = at.y + (30.0 if first < 0 and _draw_post(at) else -22.0)


## One line for the outpost she would come to first.
func _draw_post(at: Vector2) -> bool:
	var near: Dictionary = {}
	var best: float = 60.0
	for index in sim.camps.size():
		var far: float = Ways.walk_to_camp(sim, index, sim.hero.pos) if sim.camps[index].kind == "outpost" and not sim.camps[index].taken else INF
		if far < best:
			best = far
			near = sim.camps[index]
	if near.is_empty():
		return false
	_post_lines(at, "goal_outpost", near)
	return true


func _post_lines(at: Vector2, key: String, post: Dictionary) -> void:
	_words(_plain, at, Text.format(key, {"name": post.name}) + ("  " + Text.format("goal_left", {"count": post.hold}) if post.awake else ""), 22, Color("ffe08a"))
	_words(_plain, at + Vector2(16, 25), Text.label("post_" + post.gives), 19, Color("f3d9ae"))


## Over a shut gate she has come near: whose fall opens it.
func _draw_gates() -> void:
	for gate: Dictionary in sim.gates:
		var spot := Vector3(gate.pos.x, 3.4, gate.pos.y)
		if gate.open or gate.pos.distance_to(sim.hero.pos) > 24.0 or camera.is_position_behind(spot):
			continue
		var at: Vector2 = camera.unproject_position(spot)
		if at.x > 690.0 and at.x < size.x - 440.0:
			_words(_plain, Vector2(at.x - 250.0, maxf(at.y, 250.0)), Text.format("gate_shut", {"name": Posts.keeper(sim, gate)}), 23, Color("ffcf8a"), HORIZONTAL_ALIGNMENT_CENTER, 500)


func _draw_count() -> void:
	if not sim.trial.is_empty() or not sim.climb.is_empty():
		return
	var right: float = size.x - 60
	_words(_display, Vector2(right - 300, size.y - 64), str(sim.kos), 54, Color("fff3df"), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_words(_plain, Vector2(right - 300, size.y - 34), Text.label("battle_kos"), 20, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if sim.streak >= 5:
		_words(_display, Vector2(right - 500, size.y - 142), Text.format("battle_streak", {"count": sim.streak}), 40, Color("ffcf5a"), HORIZONTAL_ALIGNMENT_RIGHT, 500)


func _draw_foe() -> void:
	if _foe == null:
		return
	var wide: float = 640.0 if _foe.is_commander else 480.0
	var at := Rect2((size.x - wide) * 0.5, 84, wide, 18)
	_words(_display, Vector2(at.position.x, 72), _foe.name, 28, Color("ffe9bd"), HORIZONTAL_ALIGNMENT_CENTER, wide)
	if sim.land.has("spar"):
		# Only her guard counts here.
		_bar(at, 0.0 if _foe.state == "stunned" else _foe.poise / _foe.max_poise, 0.0, Color("ffe08a"))
		_words(_plain, Vector2(0, size.y * 0.9), Text.label("spar_leave_pad" if Text.on_pad else "spar_leave"), 24, Color("fff0c0"), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	_bar(at, _foe.hp / _foe.max_hp, _foe_trail, Color("b9a5d8") if _foe.shielded else Color("e2593b"))
	if _foe.shielded:
		_words(_plain, Vector2(at.position.x, 134), Text.format("foe_shielded", {"count": sim.camps_left()}), 21, Color("ffcf8a"), HORIZONTAL_ALIGNMENT_CENTER, wide)
		return
	# Where a commander changes, until he has.
	if _foe.info.has("second") and not _foe.turned:
		var mark: float = at.position.x + wide * float(_foe.info.second.at)
		draw_line(Vector2(mark, at.position.y - 5), Vector2(mark, at.end.y + 5), Color("fff3df"), 3.0)
	if _foe.info.has("heart"):
		return
	var guard: float = 0.0 if _foe.state == "stunned" else _foe.poise / _foe.max_poise
	draw_rect(Rect2(at.position + Vector2(0, 28), Vector2(wide, 6)), GROUND)
	draw_rect(Rect2(at.position + Vector2(0, 28), Vector2(wide * guard, 6)), Color("ffe08a"))
	if _foe.state == "stunned":
		_words(_display, Vector2(at.position.x, 150), Text.label("foe_open"), 26, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER, wide)


## Points the way to the nearest stronghold still to take, or the commander.
func _draw_marker() -> void:
	var goal: Dictionary = _errand
	if not goal.is_empty() and sim.duel.is_empty():
		if goal.far > goal.near:
			# By the road: over the next corner, until the place itself is in sight.
			var to: Vector2 = Ways.round_to_camp(sim, goal.camp, sim.hero.pos, goal.pos)
			var spot := Vector3(to.x, 6.5 if to == goal.pos else 3.0, to.y)
			_marker = spot if _marker == Vector3.INF or _marker.distance_to(spot) > 60.0 else _marker.lerp(spot, 0.12)
			_mark(_marker, goal.name if not goal.name.is_empty() else Text.label("goal_road_on" if sim.front.is_empty() else "goal_stand"), goal.far)
	if not sim.trial.is_empty() and sim.trial.kind == "heart" and sim.hero.pos.distance_to(sim.trial.heart.pos) > 4.0:
		_mark(Vector3(sim.trial.heart.pos.x, 4.0, sim.trial.heart.pos.y), sim.trial.heart.name, sim.hero.pos.distance_to(sim.trial.heart.pos))
	var open: Fighter = Openings.open_officer(sim)
	if open != null and sim.hero.victim == null:
		var over: Vector2 = camera.unproject_position(Vector3(open.pos.x, 2.9 * float(open.info.scale), open.pos.y))
		_words(_display, over + Vector2(-250, sin(_clock * 9.0) * 4.0), Text.label("battle_finish"), 32, Color("ffe08a"), HORIZONTAL_ALIGNMENT_CENTER, 500)
	var captain: Fighter = Challenge.offer(sim)
	if captain != null:
		var over: Vector2 = camera.unproject_position(Vector3(captain.pos.x, 2.9 * float(captain.info.scale), captain.pos.y))
		_words(_plain, over + Vector2(-250, 0), Text.format("duel_offer_pad" if Text.on_pad else "duel_offer", {"name": captain.name}), 26, Color("fff0c0"), HORIZONTAL_ALIGNMENT_CENTER, 500)
	if Ladder.offers(sim) >= 0 and sim.hero.hp < sim.hero.max_hp:
		_words(_plain, Vector2(0, size.y * 0.68), Text.label("climb_ask" + ("_mirror" if sim.land.has("mirror") else "") + ("_pad" if Text.on_pad else "")), 26, Color("fff0c0"), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if sim.climb.is_empty() and not sim.duel.is_empty() and sim.hero.pos.distance_to(sim.duel.middle) > float(sim.duel.radius) - 0.4:
		_words(_plain, Vector2(0, size.y * 0.68), Text.label("duel_edge"), 26, Color("ffcf8a"), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if sim.locked != null:
		var at: Vector2 = camera.unproject_position(Vector3(sim.locked.pos.x, 1.2, sim.locked.pos.y))
		draw_arc(at, 46.0, _clock * 2.0, _clock * 2.0 + 4.6, 28, Color("ffe08a"), 3.0)


## Over a bell she has come near: how much of it is left, and its next toll.
func _draw_bells() -> void:
	for bell: Dictionary in sim.bells:
		var spot := Vector3(bell.pos.x, 5.6, bell.pos.y)
		if bell.broken or bell.pos.distance_to(sim.hero.pos) > 32.0 or camera.is_position_behind(spot):
			continue
		var at: Vector2 = camera.unproject_position(spot)
		at.y = maxf(at.y, 250.0)
		_words(_plain, at + Vector2(-200, -14), Text.format("bell_name", {"name": sim.camps[bell.camp].name}), 22, Color("ffe9bd"), HORIZONTAL_ALIGNMENT_CENTER, 400)
		_bar(Rect2(at.x - 110, at.y - 6, 220, 12), bell.hp / bell.max, 0.0, Color("cdb2f0"))
		draw_rect(Rect2(at.x - 110, at.y + 9, 220.0 * bell.clock / float(sim.rules.bells.beat), 4), Color("fff3df"))


## Under the map: how many have got past the line, and what a breath is for.
func _draw_line_held() -> void:
	if sim.front.is_empty() or not sim.outcome.is_empty():
		return
	var share: float = float(sim.front.passed) / sim.front.most
	var at := Vector2(corner.position.x, corner.position.y + corner.size.y + 34)
	draw_rect(Rect2(at - Vector2(10, 28), Vector2(corner.size.x + 20, 62)), Color(0.05, 0.04, 0.08, 0.4))
	_words(_plain, at, Text.format("hold_meter", {"passed": sim.front.passed, "most": sim.front.most}), 22, Color("fff3df") if share < 0.5 else Color("ff9a8a"))
	_bar(Rect2(at + Vector2(0, 12), Vector2(corner.size.x, 14)), share, 0.0, Color("ffb13d") if share < 0.5 else Color("ef4f3c"))
	if sim.front.left < 0.0 or not sim.duel.is_empty():
		return
	_words(_plain, Vector2(0, size.y * 0.655), Text.label("hold_stand"), 22, Color("ffe9bd"), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if Hold.can_set(sim):
		_words(_plain, Vector2(0, size.y * 0.62), Text.format("hold_set_pad" if Text.on_pad else "hold_set", {"what": Text.label("hold_" + Hold.gift(sim)), "count": sim.front.stock}), 26, Color("fff0c0"), HORIZONTAL_ALIGNMENT_CENTER, size.x)


## Under the map: both sides of a field cut in two, and how steady each is.
func _draw_sides() -> void:
	if sim.sides.is_empty() or not sim.outcome.is_empty():
		return
	var here: int = Fronts.side_of(sim, sim.hero.pos)
	var wide: float = corner.size.x
	var at := Vector2(corner.position.x, corner.position.y + corner.size.y + 34)
	draw_rect(Rect2(at - Vector2(10, 28), Vector2(wide + 20, 138)), Color(0.05, 0.04, 0.08, 0.4))
	for place in 2:
		var side: Dictionary = sim.sides[place]
		var who: Fighter = Fronts.keeper(sim)
		var key: String = "side_won" if side.won else "side_led" if place == here else "side_kept"
		var low: bool = side.steady < 0.5 and not side.won
		var tone := Color("ff9a8a") if low and sin(_clock * 8.0) > -0.3 else Color(OURS, 0.9) if side.won else Color("fff3df")
		_words(_plain, at, Text.format(key, {"side": side.name, "name": who.name.get_slice(" ", 0) if who != null else ""}), 21, tone)
		_bar(Rect2(at + Vector2(0, 10), Vector2(wide, 11)), side.steady, 0.0, Color("ef4f3c") if low else Color("8fb8e8"))
		at.y += 48
	if sim.duel.is_empty():
		_words(_plain, at, Text.label("side_change"), 20, Color("ffe08a") if sim.sides[1 - here].steady < 0.5 else Color("f3d9ae"))


## Which way the wind is about to blow, as she looks at it, and how soon.
func _draw_wind() -> void:
	var lifted: float = Gust.lifted(sim) if sim.outcome.is_empty() else 0.0
	if lifted <= 0.0:
		return
	var blows: bool = lifted >= 1.0
	var tone := Color("fff3df") if blows else Color("ffe08a")
	var at := Vector2(size.x * 0.5 - 130, 172)
	var seen: Vector3 = camera.global_basis.inverse() * Vector3(sim.air.way.x, 0, sim.air.way.y)
	var way: Vector2 = Vector2(seen.x, seen.z).normalized()
	var side: Vector2 = way.orthogonal()
	draw_circle(at, 44, Color(0.05, 0.04, 0.08, 0.45))
	draw_arc(at, 40, -PI * 0.5, -PI * 0.5 + TAU * lifted, 48, tone, 5.0, true)
	draw_line(at - way * 21, at + way * 6, tone, 8.0, true)
	draw_colored_polygon(PackedVector2Array([at + way * 27, at + way * 3 + side * 15, at + way * 3 - side * 15]), tone)
	var safe: bool = not Gust.open_to(sim, sim.hero.pos)
	_words(_plain, at + Vector2(60, 9), Text.label("wind_sheltered" if safe else "wind_blows" if blows else "wind_coming"), 24, Color("bfe8c4") if safe else tone)


## Over the one she is bringing across: how they are, and the helping up.
func _draw_ward() -> void:
	if sim.ward == null or not sim.outcome.is_empty():
		return
	var spot := Vector3(sim.ward.pos.x, 2.5, sim.ward.pos.y)
	if camera.is_position_behind(spot):
		return
	var at: Vector2 = camera.unproject_position(spot)
	var down: bool = sim.ward.state == "down"
	_words(_plain, at + Vector2(-150, -14), sim.ward.name, 21, Color("ff9a8a") if down else Color("fff3df"), HORIZONTAL_ALIGNMENT_CENTER, 300)
	var share: float = sim.way.help / float(sim.rules.escort.help) if down else sim.ward.hp / sim.ward.max_hp
	_bar(Rect2(at.x - 55, at.y - 6, 110, 9), minf(share, 1.0), 0.0, Color("ffe08a") if down else Color("7fd38b"))


func _mark(spot: Vector3, title: String, far: float) -> void:
	var at: Vector2 = camera.unproject_position(spot)
	var behind: bool = camera.is_position_behind(spot)
	# Clear of the list of goals and the keys, down the left side.
	var area := Rect2(Vector2(690, 210), size - Vector2(1130, 420))
	if behind:
		at = Vector2(size.x - at.x, area.end.y)
	at = at.clamp(area.position, area.end)
	var bob: float = sin(_clock * 4.0) * 5.0
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, 16 + bob), at + Vector2(-13, -4 + bob), at + Vector2(0, -12 + bob), at + Vector2(13, -4 + bob)]), Color("ffcf5a"))
	_words(_plain, at + Vector2(-150, -24 + bob), "%s  %d m" % [title, roundi(far)], 21, Color("ffe9bd"), HORIZONTAL_ALIGNMENT_CENTER, 300)


func _draw_banner() -> void:
	if _banner_left <= 0.0:
		return
	var seen: float = minf(minf(_banner_left * 2.0, (3.0 - _banner_left) * 5.0), 1.0)
	var at: float = size.y * 0.31
	draw_rect(Rect2(0, at - 76, size.x, 124), Color(0.05, 0.04, 0.08, 0.5 * seen))
	draw_rect(Rect2(0, at - 76, size.x, 2), Color(1, 0.85, 0.5, 0.7 * seen))
	draw_rect(Rect2(0, at + 46, size.x, 2), Color(1, 0.85, 0.5, 0.7 * seen))
	_words(_display, Vector2(0, at), _banner, 60, Color(Color("ffe9bd"), seen), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if not _banner_small.is_empty():
		_words(_plain, Vector2(0, at + 34), _banner_small, 24, Color(1, 1, 1, seen), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _draw_line_of_speech() -> void:
	if _lines.is_empty():
		return
	var wide: float = maxf(900.0, _plain.get_string_size(_lines[0][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 52.0)
	var at := Rect2((size.x - wide) * 0.5, size.y - 300, wide, 96)
	draw_rect(at, Color(0.06, 0.05, 0.1, 0.78))
	draw_rect(Rect2(at.position, Vector2(4, at.size.y)), Color("ffcf5a"))
	_words(_display, at.position + Vector2(24, 36), _lines[0][0], 25, Color("ffe08a"))
	_words(_plain, at.position + Vector2(24, 74), _lines[0][1], 24, Color("fff3df"))


## The player did this: once is enough for most moves, a few times for the basics.
func learned(what: String) -> void:
	if _to_learn.has(what):
		_to_learn[what] -= 1
		if _to_learn[what] <= 0:
			_to_learn.erase(what)


func _draw_hints() -> void:
	if _to_learn.is_empty():
		return
	var lines: PackedStringArray = Text.label("battle_controls_pad" if Text.on_pad else "battle_controls").split("\n")
	var names: Array[String] = ["move", "light", "heavy", "launch", "dodge", "dash", "art", "lock", "call", "map"]
	var at := Vector2(56, clampf(_list_ends + 8.0, 414.0, 428.0))
	draw_rect(Rect2(at, Vector2(470, 32.0 * _to_learn.size() + 28.0)), Color(0.05, 0.05, 0.09, 0.62))
	# The one to try now stands out; a technique waits until it can be cast.
	var next: String = ""
	for what in names:
		if next.is_empty() and _to_learn.has(what) and (what != "art" or sim.can_cast("art")):
			next = what
	var row: int = 0
	for index in names.size():
		if _to_learn.has(names[index]):
			_words(_plain, at + Vector2(20, 36 + row * 32), lines[index], 21, Color("ffcf5a") if names[index] == next else Color(Color("fff3df"), 0.75))
			row += 1
