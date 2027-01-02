extends RefCounted
## The one flask an expedition carries (rules/flasks.gd). What gives spirit or
## makes her element last is drunk as they set out; what mends is kept until the
## leader is badly hurt, and works once. `sim.flask` is {id, used}, or empty.
const Balance = preload("res://addons/hatchery/core/balance.gd")


static func set_out(sim: RefCounted, setup: Dictionary) -> void:
	var id: String = setup.get("flask", "")
	if id.is_empty():
		return
	var rule: Dictionary = Balance.dict("flasks." + id)
	sim.flask = {"id": id, "used": false, "rule": rule}
	if rule.has("spirit"):
		sim.hero.spirit = minf(sim.hero.spirit + float(rule.spirit), float(sim.rules.spirit_max))
	if rule.has("element_time"):
		sim.hero.stats.element_time *= float(rule.element_time)
	sim.flask.used = not rule.has("heals")


static func tick(sim: RefCounted) -> void:
	if sim.flask.is_empty() or sim.flask.used or not sim.hero.standing():
		return
	# Nothing heals her in a duel.
	if sim.hero.hp > sim.hero.max_hp * float(sim.flask.rule.at) or not sim.duel.is_empty():
		return
	sim.flask.used = true
	sim.heal(float(sim.flask.rule.heals))
	sim.emit("mended", {"pos": sim.hero.pos})
