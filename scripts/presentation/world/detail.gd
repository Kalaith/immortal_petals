extends RefCounted
## How finely the world is drawn. A player with a slower computer turns on
## "Simpler graphics" in the settings: the world is drawn at fewer points and
## scaled up under full-size words, edges are not smoothed, shadows are coarser
## and nearer, grass is left out, and soldiers turn plain closer to the eye.
## Nothing that the rules of a battle know of is ever left out. It can be
## changed in the middle of a fight.

## Group of the plants that are only there to be looked at.
const FINE: StringName = &"fine_plants"
const KINDS: Array[String] = ["grass", "flower"]
## Share of the picture's width and height that the world is drawn at.
const SCALE: float = 0.7
const SHADOWS: int = 2048
const COARSE_SHADOWS: int = 1024
## Share of the usual distance at which shadows end, and at which soldiers turn
## plain and then lose theirs.
const NEARER: float = 0.6
const SOLDIERS: float = 0.4
## Dots by which a plainer mesh may differ before the finer one is drawn.
const OFF_BY: float = 1.0
const COARSE_OFF_BY: float = 4.0

static var simple: bool = false


static func apply(tree: SceneTree, simpler: bool) -> void:
	if simpler == simple:
		return
	simple = simpler
	tree.root.scaling_3d_scale = SCALE if simple else 1.0
	tree.root.msaa_3d = Viewport.MSAA_DISABLED if simple else Viewport.MSAA_2X
	tree.root.mesh_lod_threshold = COARSE_OFF_BY if simple else OFF_BY
	RenderingServer.directional_shadow_atlas_set_size(COARSE_SHADOWS if simple else SHADOWS, true)
	for plants: Node in tree.get_nodes_in_group(FINE):
		plants.visible = not simple


## Tells of plants just made, so that they come and go with the setting.
static func note(kind: String, plants: Node3D) -> void:
	if kind in KINDS:
		plants.add_to_group(FINE)
		plants.visible = not simple


## What a distance from the eye comes to now.
static func reach(metres: float, share: float = NEARER) -> float:
	return metres * share if simple else metres
