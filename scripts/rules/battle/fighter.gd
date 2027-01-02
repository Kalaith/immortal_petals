extends RefCounted
## A named fighter on the battlefield: the disciple being played, her sisters
## and every enemy officer. Plain state; battle_sim.gd moves it.

const OURS: int = 0
const THEIRS: int = 1

var id: String = ""
var name: String = ""
var team: int = THEIRS
var is_hero: bool = false
var is_commander: bool = false
## An officer who has come over to her: fights beside her, and is not called.
var friend: bool = false
## How far along its road a marching captain has come (hold.gd).
var leg: int = 1
## The disciple id whose body and weapon this is, or "".
var disciple: String = ""
var element: String = "none"
## The data entry: a disciple's or an officer's.
var info: Dictionary = {}
## A disciple's numbers from run.gd `stats`; empty for enemy officers.
var stats: Dictionary = {}

## Whom a sister stays with when it is not whoever is played, and whether a
## leader waits for her soldiers (companies.gd).
var lead: RefCounted = null
var waits: bool = false
## Seconds left of stepping round something small that stands in her road.
var sidles: float = -1.0
## Which way round she goes: 1 or -1.
var side: float = 1.0
## The soldier a sister is after.
var quarry: RefCounted = null
var pos := Vector2.ZERO
var prev := Vector2.ZERO
var home := Vector2.ZERO
var dir := Vector2(0, -1)
var velocity := Vector2.ZERO
var push := Vector2.ZERO
var radius: float = 0.6
var speed: float = 5.0
var hp: float = 100.0
var max_hp: float = 100.0
var power: float = 10.0
var poise: float = 100.0
var max_poise: float = 100.0

## "free", "windup", "attack", "dodge", "hurt", "stunned", "thrown" (by a
## finishing blow), "bow", "turning" (second.gd), "struck" (struck.gd), "down",
## "yielded".
var state: String = "free"
## Seconds in this state.
var time: float = 0.0
var move: Dictionary = {}
## "light", "heavy", "dash", "finish", "art" or "secret" while attacking.
var move_kind: String = ""
var next_hit: int = 0
var rest: float = 0.0
## Counts attacks begun, so a view can tell a new one from the same one.
var swings: int = 0
## Camp index this officer guards, or -1.
var camp: int = -1
var awake: bool = false
var shielded: bool = false
# A commander only (second.gd): whether the second half has begun, moves made of
# the chain under way, and the last two picked.
var turned: bool = false
var chain: int = 0
var picked: Array[Dictionary] = []
var special_in: float = 0.0
# Where the character being written lies (strokes.gd).
var spot := Vector2.ZERO
# Whether the sister was struck from the register yet, who it is for now, and for
# how many seconds more (struck.gd).
var named: bool = false
var struck: RefCounted = null
var struck_left: float = 0.0

# A sister only: seconds until she can be called again, seconds she has left to
# run in once called, and where and which way she casts.
var call_rest: float = 0.0
var call_left: float = 0.0
var call_spot := Vector2.ZERO
var call_dir := Vector2(0, -1)

# The played disciple only.
var combo: int = 0
var combo_left: float = 0.0
var spirit: float = 0.0
var wanted: String = ""
var wanted_left: float = 0.0
var dodge_gap: float = 0.0
var dodge_rewarded: bool = false
## The technique under way was paid for by a bloom.
var bloomed: bool = false
var since_hurt: float = 99.0
## Seconds with nobody near, and how far she has broken into her light run, 0 to 1.
var alone: float = 0.0
var lightness: float = 0.0
## The officer a finishing blow is falling on.
var victim: RefCounted = null

var chill: float = 0.0
## Seconds it is still caught by the wind, or charged: thunder leaps from it.
var swept: float = 0.0
var burn: float = 0.0
var burn_rate: float = 0.0


func standing() -> bool:
	return state not in ["down", "yielded", "struck"]


func enter(next: String) -> void:
	state = next
	time = 0.0


func afflicted() -> bool:
	return chill > 0.0 or burn > 0.0
