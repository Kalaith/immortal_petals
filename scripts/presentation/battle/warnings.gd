extends RefCounted
## What an officer's move is about to do, for the marks on the ground: one for
## each of its hits still to come, where it will land and how near it is.
const Strokes = preload("res://scripts/rules/battle/strokes.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")

## How plainly the next hit is marked, and those after it.
const NEXT: float = 0.75
const LATER: float = 0.3
## The whole of a character has to be read at once, to see what it leaves blank.
const WRITTEN: float = 0.5


## [{index, hit, pos, dir, fill, alpha}] for `one`: nothing unless it is winding up
## or in mid-move. Each mark fills from the hit before it to its own moment.
static func marks(one: Fighter) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if one.team != Fighter.THEIRS or one.state not in ["windup", "attack"]:
		return found
	var striking: bool = one.state == "attack"
	var hits: Array = one.move.hits
	# Seconds since the move itself began: below nothing while it winds up.
	var now: float = one.time if striking else one.time - float(one.move.windup)
	var from: int = one.next_hit if striking else 0
	for index in range(from, hits.size()):
		var at: float = float(hits[index].at)
		var before: float = -float(one.move.windup) if index == 0 else float(hits[index - 1].at)
		found.append({
			"index": index, "hit": hits[index], "pos": landing(one, index, maxf(now, 0.0)),
			"dir": one.dir if hits[index].shape != "stroke" else Strokes.from(one, hits[index]).direction_to(Strokes.to(one, hits[index])),
			"fill": clampf((now - before) / maxf(at - before, 0.01), 0.0, 1.0), "alpha": NEXT if index == from else WRITTEN if hits[index].shape == "stroke" else LATER,
		})
	return found


## Where a hit of the move under way falls: the step carries it forward first
## (battle_sim.gd `run_move`).
static func landing(one: Fighter, index: int, now: float) -> Vector2:
	var hits: Array = one.move.hits
	if hits[index].shape == "stroke":
		return Strokes.from(one, hits[index])
	var last: float = maxf(float(hits[hits.size() - 1].at), 0.1)
	var left: float = maxf(minf(float(hits[index].at), last) - now, 0.0)
	return one.pos + one.dir * (float(one.move.step) * left / last + float(hits[index].get("ahead", 0.0)))


## The furthest from where it stands that any of a move's hits can reach.
static func reach(move: Dictionary) -> float:
	var most: float = 0.0
	for hit: Dictionary in move.hits:
		# A character is written wherever she stood.
		most = 40.0 if hit.shape == "stroke" else maxf(most, float(hit.get("range", hit.get("radius", 0.0))) + float(hit.get("ahead", 0.0)))
	return most + maxf(float(move.step), 0.0)
