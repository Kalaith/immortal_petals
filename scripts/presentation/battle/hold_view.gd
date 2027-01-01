extends Node3D
## A road being held (hold.gd): lanterns along the line nobody may pass, arrows
## running down the road the next company will take, and home behind it, the tea
## house and the sect's lower gate.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")
const TeaHouse = preload("res://scripts/presentation/world/tea_house.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")

const LINE := Color("ffd27a")
const ROAD := Color("ff7a4a")
const ROOF := Color("3f6f7a")
## Metres between arrows, and how fast they run.
const APART: float = 7.0
const PACE: float = 7.0
## Seconds the road stays marked after the horn.
const LINGERS: float = 4.0

var _line: ShaderMaterial
var _arrows: Array[Node3D] = []
var _paint: StandardMaterial3D
var _clock: float = 0.0
var _passed: int = 0
var _flash: float = 0.0


## What nothing grows on: (x, z, radius).
static func taken(land: Dictionary) -> Array[Vector3]:
	var home: Dictionary = land.hold.home
	return [Vector3(home.tea[0], home.tea[1], 9.0), Vector3(home.gate[0], home.gate[1], 9.0)]


func build(sim: RefCounted, clear: ClearView) -> void:
	if sim.front.is_empty():
		return
	var a: Vector2 = sim.front.a
	var b: Vector2 = sim.front.b
	var along: Vector2 = a.direction_to(b)
	_line = Fx._paint(Fx.DECAL, {"tone": LINE})
	var cord := MeshInstance3D.new()
	cord.mesh = Fx.strip(a.distance_to(b), 0.55)
	cord.material_override = _line
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cord.position = Vector3(a.x, 0.07, a.y)
	cord.rotation.y = atan2(along.x, along.y)
	add_child(cord)
	var count: int = int(a.distance_to(b) / 6.5)
	for step in count + 1:
		var at: Vector2 = a.lerp(b, float(step) / count)
		var lamp: MeshInstance3D = Buildings.lantern(0.9)
		lamp.position = Vector3(at.x, 0, at.y)
		add_child(lamp)
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	for step in 26:
		var arrow := Node3D.new()
		for side: float in [-1.0, 1.0]:
			# Two strokes swept back from the tip.
			var stroke := MeshInstance3D.new()
			stroke.mesh = Fx.strip(2.6, 0.75)
			stroke.material_override = _paint
			stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stroke.rotation.y = PI + side * 0.75
			arrow.add_child(stroke)
		arrow.visible = false
		add_child(arrow)
		_arrows.append(arrow)
	_build_home(sim.land.hold.home, clear)


func _build_home(home: Dictionary, clear: ClearView) -> void:
	var tea: Node3D = TeaHouse.build()
	tea.position = Vector3(home.tea[0], 0, home.tea[1])
	tea.rotation.y = float(home.tea[2])
	add_child(tea)
	clear.add(tea, Vector2(5.4, 4.4), 5.5, false)
	var at := Vector3(home.gate[0], 0, home.gate[1])
	var gate: MeshInstance3D = Halls.gate(7.5, 5.2, ROOF)
	gate.position = at
	add_child(gate)
	clear.add(gate, Vector2(4.5, 1.0), 7.0, false)
	for side: float in [-1.0, 1.0]:
		add_child(Halls.wall(at + Vector3(side * 4.4, 0, 0), at + Vector3(side * 19.0, 0, 1.5), 3.2))


func show_state(sim: RefCounted, delta: float) -> void:
	if sim.front.is_empty():
		return
	_clock += delta
	if int(sim.front.passed) != _passed:
		_passed = int(sim.front.passed)
		_flash = 1.0
	_flash = maxf(_flash - delta * 1.5, 0.0)
	_line.set_shader_parameter("tone", LINE.lerp(Color("ff4030"), _flash))
	_line.set_shader_parameter("alpha", 0.55 + 0.15 * sin(_clock * 2.0) + 0.3 * _flash)
	var coming: bool = sim.front.left >= 0.0
	var camp: int = Hold.next(sim) if coming else Hold.latest(sim)
	var shown: float = 1.0 if coming else clampf(1.0 - sim.front.since / LINGERS, 0.0, 1.0)
	if camp < 0 or not sim.outcome.is_empty():
		shown = 0.0
	_paint.albedo_color = Color(ROAD, 0.7 * shown)
	var places: Array = [] if shown <= 0.0 else _down_the_road(Hold.points(sim, camp), sim)
	for index in _arrows.size():
		_arrows[index].visible = index < places.size()
		if _arrows[index].visible:
			var at: Vector2 = places[index][0]
			var way: Vector2 = places[index][1]
			_arrows[index].position = Vector3(at.x, 0.09, at.y)
			_arrows[index].rotation.y = atan2(way.x, way.y)


## [[spot, way], ...] as far as the line.
func _down_the_road(road: Array, sim: RefCounted) -> Array:
	var found: Array = []
	var left: float = fmod(_clock * PACE, APART)
	for index in road.size() - 1:
		var from: Vector2 = Balance.vec(road[index])
		var to: Vector2 = Balance.vec(road[index + 1])
		var long: float = from.distance_to(to)
		while left < long:
			var at: Vector2 = from.lerp(to, left / long)
			if Hold.over(sim, at) > -1.0:
				return found
			found.append([at, from.direction_to(to)])
			left += APART
		left -= long
	return found
