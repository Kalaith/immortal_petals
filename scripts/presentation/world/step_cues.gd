extends RefCounted
## What shows of the steps within a realm (`Cultivation.cue`): in Qi
## Condensation wisps of qi that gather low about her, two in its middle layers
## and four in its last; in every later realm a thin gold lotus at her feet
## once it is perfected.
const PartMesh = preload("res://scripts/presentation/world/part_mesh.gd")
const Cultivation = preload("res://scripts/rules/cultivation.gd")

const GOLD := Color("ffd27a")
## How far a wisp reaches round her, and in how many pieces it is drawn.
const REACH: float = 1.7
const PIECES: int = 9


static func parts(cue: int, glow: Color) -> PartMesh:
	var made := PartMesh.new()
	if cue == Cultivation.PERFECTED:
		_lotus(made)
	else:
		for pair in cue:
			for side in 2:
				_wisp(made, glow, PI * side + 0.5 * PI * pair, 0.16 + 0.34 * pair, 0.54)
	return made


## One wisp, rising as it goes round and thin at both its ends.
static func _wisp(made: PartMesh, glow: Color, from: float, high: float, wide: float) -> void:
	var points: Array = []
	var sizes: Array = []
	for step in PIECES:
		var along: float = float(step) / (PIECES - 1)
		var turn: float = from + REACH * along
		points.append(Vector3(sin(turn) * wide, high + 0.2 * along, cos(turn) * wide))
		sizes.append(0.002 + 0.013 * sin(PI * along))
	made.tube(points, sizes, glow.darkened(0.12), 0.45)


static func _lotus(made: PartMesh) -> void:
	made.ring(Vector3(0, 0.03, 0), 0.38, 0.008, GOLD.darkened(0.12), 0.4)
	for step in 12:
		var turn: float = TAU * step / 12.0
		var out := Vector3(sin(turn), 0, cos(turn))
		var side := Vector3(out.z, 0, -out.x)
		made.tube([out * 0.41 + Vector3(0, 0.03, 0), out * 0.47 + Vector3(0, 0.035, 0), out * 0.54 + Vector3(0, 0.05, 0)],
			[Vector2(0.006, 0.004), Vector2(0.036, 0.005), Vector2(0.002, 0.002)], GOLD.darkened(0.12), 0.35, 0.0, null, side)
