extends Node3D
## The bells that hold a village: each in its own timber frame, drawn back before
## it tolls, a ring of sound running out over the ground, and its fall.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Buildings = preload("res://scripts/presentation/world/buildings.gd")
const Wayside = preload("res://scripts/presentation/world/wayside.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const ClearView = preload("res://scripts/presentation/battle/clear_view.gd")

const TONE := Color("cdb2f0")
## Height of the beam it hangs from, and seconds it takes to come down.
const BEAM: float = 4.3
const FALLS: float = 0.45

## [{bell, glow, swing, struck, down}], in the order of the simulation's.
var _shown: Array[Dictionary] = []


func build(sim: RefCounted, clear: ClearView) -> void:
	for one: Dictionary in sim.bells:
		var root := Node3D.new()
		root.position = Vector3(one.pos.x, 0, one.pos.y)
		add_child(root)
		var frame: MeshInstance3D = Buildings.node(_frame(), true)
		root.add_child(frame)
		clear.add(frame, Vector2(2.0, 0.5), BEAM + 0.5, false)
		var parts := PartMesh.new()
		Wayside.bell(parts, 1.15)
		var bell: MeshInstance3D = Buildings.node(parts, true)
		# Hung by its crown, so that it swings from there.
		bell.position.y = BEAM
		root.add_child(bell)
		_shown.append({"bell": bell, "swing": 0.0, "struck": 0.0, "down": -1.0})


func struck(at: Vector2, sim: RefCounted) -> void:
	for index in _shown.size():
		if sim.bells[index].pos == at:
			_shown[index].struck = 0.35


func broken(at: Vector2, sim: RefCounted) -> void:
	for index in _shown.size():
		if sim.bells[index].pos == at:
			_shown[index].down = 0.0


func show_state(sim: RefCounted, delta: float) -> void:
	for index in _shown.size():
		var one: Dictionary = _shown[index]
		var bell: Dictionary = sim.bells[index]
		if one.down >= 0.0:
			one.down = minf(one.down + delta, FALLS)
			var share: float = one.down / FALLS
			one.bell.position.y = lerpf(BEAM, 1.55, share * share)
			one.bell.rotation = Vector3(0.95 * share, 0.3 * share, 0.35 * share)
			continue
		var beat: float = float(sim.rules.bells.beat)
		# Drawn back through the last second, then let go.
		var back: float = smoothstep(beat - 1.1, beat, float(bell.clock)) * 0.5
		var after: float = float(bell.clock)
		one.struck = maxf(one.struck - delta, 0.0)
		one.bell.rotation.x = back if back > 0.0 else cos(after * 4.2) * 0.5 * exp(-after * 0.9) if sim.camps[bell.camp].awake else 0.0
		one.bell.rotation.z = sin(one.struck * 55.0) * one.struck * 0.35


static func _frame() -> PartMesh:
	var parts := PartMesh.new()
	var wood := Color("5a4438")
	for side: float in [-1.0, 1.0]:
		parts.rod(Vector3(side * 1.95, 0, 0), Vector3(side * 1.65, BEAM + 0.35, 0), 0.17, wood)
		for foot: float in [-1.0, 1.0]:
			parts.rod(Vector3(side * 1.9, 0, foot * 0.95), Vector3(side * 1.75, 2.3, 0), 0.1, wood.darkened(0.12))
	parts.block(Vector3(0, BEAM + 0.18, 0), Vector3(4.6, 0.3, 0.34), wood.lightened(0.06))
	# Strips of paper with what is owed on them.
	for strip in 6:
		var x: float = -1.25 + strip * 0.5
		if absf(x) > 0.5:
			parts.block(Vector3(x, BEAM - 0.3, 0.1), Vector3(0.2, 0.66 + 0.12 * (strip % 2), 0.02), Color("f2ead6"))
	return parts
