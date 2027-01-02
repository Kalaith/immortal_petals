extends RefCounted
## One soldier of the crowd. Plain state; battle_sim.gd moves it.

enum {WALK, WINDUP, STRIKE, TUMBLE, DEAD}
enum {FOOT, ARCHER, SHIELD, DRUMMER, VILLAGER}
## Each kind's numbers in balance.json `battle.troop`.
const NAMES: Array[String] = ["foot", "archer", "shield", "drummer", "villager"]

var pos := Vector2.ZERO
var prev := Vector2.ZERO
## Its place in the camp, kept until there is someone to fight.
var home := Vector2.ZERO
var dir := Vector2(0, 1)
var velocity := Vector2.ZERO
var team: int = 1
var kind: int = FOOT
## Seconds left of the last beat of a drum it stands under (ranks.gd).
var driven: float = 0.0
## Set out from its camp to meet her (holdings.gd).
var marching: bool = false
## One of a company that comes back for its stronghold (relief.gd).
var relief: bool = false
## How far along its road it has come, and whether it is over the line (hold.gd).
var leg: int = 1
var through: bool = false
## One who lives at the sect: knocked down, never lost.
var helper: bool = false
## A junior disciple, by her id, whom she follows, what her blow takes off and
## her whole health (novices.gd); "" for everybody else.
var junior: String = ""
var mentor: RefCounted = null
## Whom one of ours follows when it is not whoever is played (companies.gd).
var lead: RefCounted = null
var blow: float = 0.0
## "sword", "guard" or "bow" for a junior, her grade, and what balance.json says
## of the role.
var role: String = ""
var grade: int = 0
var rule: Dictionary = {}
var full: float = 0.0
## How she fares once she is badly hurt (peril.gd): "" while she fights, how far
## she has been helped up, whether somebody did, and whether anybody could have
## come in time. Then
## seconds since that changed, the safe place she makes for and the camp it is
## (-1: where they set out), where she was a tick ago, and seconds left of
## stepping round something in her way, and to which side.
var plight: String = ""
var helped: float = 0.0
var saved: bool = false
var fair: bool = false
## Whether she has once come back into the battle; how many things she has said at
## rest, seconds her words still stand over her, and until she says another.
var returned: bool = false
var said: int = 0
var speaking: float = 0.0
var quiet: float = 0.0
var since: float = 0.0
var rally := Vector2.ZERO
var rally_by: int = -1
var prev_step := Vector2.ZERO
var sidles: float = 0.0
var side: float = 1.0
## Which band from another land it came with, or -1 (friends.gd).
var band: int = -1
## One of ours who was taught to carry a shield (Still Water).
var bearer: bool = false
## Metres run since its last blow, and the id of whoever it last struck (Ember Charge).
var run_up: float = 0.0
var struck_last: int = 0
## The id of a marked enemy its blow was begun at, or 0 (Following Thunder).
var follows: int = 0
## Whoever last threw it through the air.
var thrown_by: RefCounted = null
var hp: float = 20.0
var state: int = WALK
var time: float = 0.0
var rest: float = 0.0
var camp: int = -1
## Height above the ground and rise, while thrown.
var height: float = 0.0
var rise: float = 0.0
## The direction of the fatal blow outlasts the slide across the ground.
var fall_dir := Vector2.DOWN
## How far it has been knocked over, and was a tick ago: upright at 0, lying at
## a quarter turn. `spin` carries it towards `lean_to` while it is in the air.
var lean: float = 0.0
var lean_was: float = 0.0
var lean_to: float = 0.0
var spin: float = 0.0
## What sets this one apart from the next: how it is thrown, and how it lies.
var make: int = 0
var grounded_for: float = 0.0
## Distance walked, for the legs.
var stride: float = 0.0
var flash: float = 0.0
var chill: float = 0.0
var swept: float = 0.0
var burn: float = 0.0
var burn_rate: float = 0.0
## The fighter or trooper this one is after.
var target: RefCounted = null
## The corner to make for while the ground between is shut (ways.gd).
var corner := Vector2.ZERO
var going_round: bool = false
## Which share of ticks it thinks on, and which side it circles to.
var slot: int = 0


## One of our soldiers who knows the forms taught in the yard.
func drilled() -> bool:
	return not helper and junior.is_empty()


## Gives a little ground before a blow it has warded off.
func push_back(from: Vector2) -> void:
	if state == WALK:
		velocity = from.direction_to(pos) * 1.6
