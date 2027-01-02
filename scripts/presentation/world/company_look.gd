extends RefCounted
## How far our soldiers have been taught, as it shows: four looks, a new one
## every three ranks of training, from washed-out novices to an army in white
## armour. Always blue, so that they are never taken for the enemy.
const SPAN: int = 3
## `cloth` is the pale of hems and lapels, `trim` the blue of coat and shoulders;
## `plate` and `edge` are the breastplate and its rims, where there is one.
## `sash` is worn by the outer disciples at the sect as well.
const LOOKS: Array[Dictionary] = [
	{"cloth": "d3dbe2", "trim": "8fadcf", "sash": "a9b4bf"},
	{"cloth": "dbe7f3", "trim": "5f8fc9", "sash": "dbe7f3"},
	{"cloth": "dbe7f3", "trim": "3a6cc4", "sash": "3a6cc4", "plate": "93a9c2", "edge": "dbe7f3"},
	{"cloth": "f3f6fa", "trim": "2c56ac", "sash": "2c56ac", "plate": "e3ebf4", "edge": "d9ae58"},
]


## Which look a rank of training has earned.
static func of(rank: int) -> int:
	return clampi(floori(rank / float(SPAN)), 0, LOOKS.size() - 1)


## An outer disciple's own clothes with the sash of the sect's training.
static func sashed(look: Dictionary, rank: int) -> Dictionary:
	var worn: Dictionary = look.duplicate()
	worn["sash"] = LOOKS[of(rank)].sash
	return worn
