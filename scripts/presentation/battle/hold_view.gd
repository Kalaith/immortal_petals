extends Node3D
## A road being held (hold.gd): lanterns along the line nobody may pass, arrows
## running down the road the next company will take, and home behind it, the tea
## house and the sect's lower gate.
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Halls = preload("res://scripts/presentation/world/sect_halls.gd")
const TeaHouse = preload("res://scripts/presentation/world/tea_house.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const RoadArrows = preload("res://scripts/presentation/battle/road_arrows.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")

const LINE := Color("ffd27a")
const ROOF := Color("3f6f7a")
## Seconds the road stays marked after the horn.
const LINGERS: float = 4.0

var _line: ShaderMaterial
var _arrows: RoadArrows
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
	_arrows = RoadArrows.new()
	add_child(_arrows)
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
	_arrows.run_down([] if camp < 0 else Hold.points(sim, camp), shown, delta, func(at: Vector2) -> bool: return Hold.over(sim, at) > -1.0)
