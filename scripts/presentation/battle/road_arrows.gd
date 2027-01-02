extends Node3D
## Arrows running down the road a company will take (hold.gd, relief.gd).
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")

const ROAD := Color("ff7a4a")
const MOST: int = 26
## Metres between arrows, and how fast they run.
const APART: float = 7.0
const PACE: float = 7.0

var _arrows: Array[Node3D] = []
var _paint: StandardMaterial3D
var _clock: float = 0.0


func _init() -> void:
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	for step in MOST:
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


## `shown` is how plainly, 0 for not at all. They end where `ends` says so of a spot.
func run_down(road: Array, shown: float, delta: float, ends: Callable) -> void:
	_clock += delta
	_paint.albedo_color = Color(ROAD, 0.7 * shown)
	var places: Array = [] if shown <= 0.0 else _along(road, ends)
	for index in _arrows.size():
		_arrows[index].visible = index < places.size()
		if _arrows[index].visible:
			var at: Vector2 = places[index][0]
			var way: Vector2 = places[index][1]
			_arrows[index].position = Vector3(at.x, 0.09, at.y)
			_arrows[index].rotation.y = atan2(way.x, way.y)


## [[spot, way], ...]
func _along(road: Array, ends: Callable) -> Array:
	var found: Array = []
	var left: float = fmod(_clock * PACE, APART)
	for index in road.size() - 1:
		var from: Vector2 = Balance.vec(road[index])
		var to: Vector2 = Balance.vec(road[index + 1])
		var long: float = from.distance_to(to)
		while left < long:
			var at: Vector2 = from.lerp(to, left / long)
			if ends.call(at):
				return found
			found.append([at, from.direction_to(to)])
			left += APART
		left -= long
	return found
