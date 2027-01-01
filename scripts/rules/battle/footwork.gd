extends RefCounted
## How the played disciple's feet carry her: she sweeps round into a new
## direction instead of snapping to it, keeps some way on through her blows,
## and can bend a dodge while it lasts.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")

## Blows she can still steer through. A finishing blow and the secret art are
## fixed to their spot.
const FLOWING: Array[String] = ["light", "heavy", "dash", "art"]


## Running: `wish` is the velocity the player asks for.
static func run(sim: RefCounted, wish: Vector2) -> void:
	var hero: Fighter = sim.hero
	var rule: Dictionary = sim.rules.footwork
	var going: float = hero.velocity.length()
	var apart: float = hero.velocity.angle_to(wish)
	if wish.length() < 0.1 or going < 1.0:
		hero.velocity = hero.velocity.move_toward(wish, float(rule.gain) * sim.STEP)
	elif absf(apart) > float(rule.about):
		# Turning right about: she plants a foot rather than running a loop.
		hero.velocity = hero.velocity.move_toward(wish, float(rule.plant) * sim.STEP)
	else:
		var most: float = float(rule.turn) * sim.STEP
		var pace: float = move_toward(going, wish.length(), float(rule.gain) * sim.STEP)
		hero.velocity = (hero.velocity / going).rotated(clampf(apart, -most, most)) * pace
	# She looks where she means to go a little before her feet take her there.
	if sim._steer.length() > 0.1:
		hero.dir = sim._turn(hero.dir, sim._steer, float(rule.face) * sim.STEP)


## On top of the step an attack takes by itself. The aim holds until the last
## hit has fallen; after it she already comes round to where she is going.
static func through_blow(sim: RefCounted, towards: Vector2) -> void:
	var hero: Fighter = sim.hero
	if hero.state != "attack" or hero.move_kind not in FLOWING or towards.length() < 0.1:
		return
	var rule: Dictionary = sim.rules.footwork
	hero.velocity += towards * hero.speed * float(rule.blow)
	if hero.next_hit >= hero.move.hits.size() and sim.locked == null:
		hero.dir = sim._turn(hero.dir, towards, float(rule.follow) * sim.STEP)


static func through_dodge(sim: RefCounted, towards: Vector2) -> void:
	var hero: Fighter = sim.hero
	if towards.length() > 0.2:
		hero.dir = sim._turn(hero.dir, towards, float(sim.rules.footwork.dodge) * sim.STEP)
	hero.velocity = hero.dir * float(sim.rules.dodge_speed) * (1.0 - 0.6 * hero.time / float(sim.rules.dodge_time))
