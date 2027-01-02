extends Node3D
## The road a company comes back by for its stronghold (relief.gd): marked with
## running arrows from the horn until they are in, or beaten.
const RoadArrows = preload("res://scripts/presentation/battle/road_arrows.gd")

## The arrows of each camp that has such a company, by its place.
var _roads: Dictionary = {}


func build(sim: RefCounted) -> void:
	for index in sim.camps.size():
		if not sim.camps[index].relief.is_empty():
			_roads[index] = RoadArrows.new()
			add_child(_roads[index])


func show_state(sim: RefCounted, delta: float) -> void:
	for index: int in _roads:
		var camp: Dictionary = sim.camps[index]
		var from: Vector2 = camp.relief.pos
		var shown: float = 1.0 if camp.relief.state == "coming" and not camp.taken and sim.outcome.is_empty() else 0.0
		_roads[index].run_down([[from.x, from.y], [camp.pos.x, camp.pos.y]], shown, delta, func(at: Vector2) -> bool: return at.distance_to(camp.pos) < float(camp.radius))
