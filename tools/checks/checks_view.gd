extends "res://addons/hatchery/testing/check_module.gd"
## What the player must always be able to see in a battle.
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")
const Plants = preload("res://scripts/presentation/world/plants.gd")


func check_clear_view():
	var hall := Vector2(6.0, 3.5)
	var eye := Vector3(0, 4.7, 8.0)
	var hides := func(at: Vector2, turn: float, half: Vector2, tall: float) -> bool: return ClearView.covers(Vector2.ZERO, eye, at, turn, half, tall, ClearView.WIDE)
	_check("in the way", hides.call(Vector2(0, 4.5), 0.0, hall, 8.0))
	_check("beside her", not hides.call(Vector2(6.7, 4.0), 0.0, hall, 8.0))
	_check("beyond her", not hides.call(Vector2(0, -4.1), 0.0, hall, 8.0))
	_check("a wide hall's corner", hides.call(Vector2(5.5, 5.0), 0.0, hall, 8.0))
	_check("turned on its side it is clear", not hides.call(Vector2(5.5, 5.0), PI * 0.5, hall, 8.0))
	# Turned as the 3D world turns it: the long side points to (sin, cos) of its turn.
	_check("its turn is the world's", ClearView.covers(Vector2.ZERO, eye, Vector2(3, 7), PI * 0.25, Vector2(0.2, 5.0), 8.0, 0.1) \
		and not ClearView.covers(Vector2.ZERO, eye, Vector2(3, 7), -PI * 0.25, Vector2(0.2, 5.0), 8.0, 0.1))
	_check("the eye inside", hides.call(Vector2(0, 11.0), 0.0, hall, 8.0))
	_check("seen over its top", not hides.call(Vector2(0, 7.0), 0.0, Vector2(1, 1), 1.5))
	_check("a soldier by the lens", ClearView.soldier_covers(Vector2.ZERO, Vector3(0, 0.6, 8), Vector2(0.2, 6), 2.6))
	_check("one in reach of her stays", not ClearView.soldier_covers(Vector2.ZERO, Vector3(0, 0.6, 8), Vector2(0.2, 2), 2.6))
	_check("one seen over stays", not ClearView.soldier_covers(Vector2.ZERO, eye, Vector2(0, 6), 2.6))
	return verdict()


func check_clear_view_gives_back():
	var place := Transform3D(Basis(Vector3.UP, 1.1).scaled(Vector3.ONE * 1.3), Vector3(0, 0.4, 4))
	var planted: MultiMeshInstance3D = Plants.plant("willow", [place])
	var clear := ClearView.new()
	clear.add_copies(planted.multimesh, [place], Vector2.ONE * 2.0, 4.0, false)
	for step in 40:
		clear.update(Vector2.ZERO, Vector3(0, 4.7, 8), 1.0 / 60.0)
	_check("sunk in well under a second", clear._blockers[0].now < 0.05 and ClearView.sunk_to(place, clear._blockers[0].now, false).basis.get_scale().y < 0.1)
	for step in 90:
		clear.update(Vector2.ZERO, Vector3(0, 4.7, -8), 1.0 / 60.0)
	_check("back exactly as it was", clear._blockers[0].now == 1.0 and ClearView.sunk_to(place, 1.0, false) == place)
	planted.free()
	return verdict()
