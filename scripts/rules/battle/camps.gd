extends RefCounted
## The camps of a battle as it goes on: waking when she comes near, springing a
## ring, falling, and going back to sleep once she has left them behind. A band
## on the road is a camp of a kind that is never a goal and gives nothing.
const Fighter = preload("res://scripts/rules/battle/fighter.gd")
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Bells = preload("res://scripts/rules/battle/bells.gd")
const Fronts = preload("res://scripts/rules/battle/fronts.gd")
const Hold = preload("res://scripts/rules/battle/hold.gd")
const Ladder = preload("res://scripts/rules/battle/ladder.gd")
const Crowd = preload("res://scripts/rules/battle/crowd.gd")
const Layout = preload("res://scripts/rules/battle/layout.gd")
const Holdings = preload("res://scripts/rules/battle/holdings.gd")
const Friends = preload("res://scripts/rules/battle/friends.gd")
const Relief = preload("res://scripts/rules/battle/relief.gd")
const Posts = preload("res://scripts/rules/battle/posts.gd")
const Companies = preload("res://scripts/rules/battle/companies.gd")
const Ways = preload("res://scripts/rules/battle/ways.gd")

## Ticks between two looks at whether a camp she has left may sleep.
const LOOK: int = 40
## Metres of road beyond its waking at which a camp may sleep again.
const SPARE: float = 14.0


static func tick(sim: RefCounted) -> void:
	for index in sim.camps.size():
		var camp: Dictionary = sim.camps[index]
		if camp.taken:
			continue
		var near: float = float(sim.rules.wake_distance) + float(camp.radius)
		var marches: bool = Hold.marches(sim, index)
		if not camp.awake:
			if marches:
				continue
			# Straight first: it is never further by road than that.
			if sim.hero.pos.distance_to(camp.pos) < near and Ways.walk_to_camp(sim, index, sim.hero.pos) < near * (1.0 if sim.ground == null else 1.25) or Companies.wakes(sim, index, near):
				camp.awake = true
				if camp.kind != "band":
					sim.emit("camp_seen", {"camp": index})
			continue
		if sim.ground != null and not marches and (sim.ticks + index) % LOOK == 0 and _left_behind(sim, index, near):
			camp.awake = false
			continue
		if camp.ring and not camp.sprung and sim.duel.is_empty() and not camp.honour and (sim.hero.pos.distance_to(camp.pos) < float(camp.radius) * 0.5 or int(camp.hold) < int(camp.full)):
			camp.sprung = true
			for one: Trooper in sim.troops:
				if one.camp == index and one.state != Trooper.DEAD:
					one.target = sim.hero
					# A breath to see what she has walked into.
					one.rest = sim.rng.randf_range(2.0, 4.5)
			sim.emit("ringed", {"camp": index})
		var captain: Fighter = camp.captain
		if camp.holds == "bell":
			Bells.stand_down(sim, index)
			if not Bells.of(sim, index).broken:
				continue
			# With it goes whatever kept them there, all but their captain.
			Bells.let_go(sim, index)
			camp.hold = 0
		Relief.tick(sim, index)
		if camp.kind != "seat" and int(camp.hold) <= 0 and (captain == null or not captain.standing()) and not Relief.sets_out(sim, index):
			take(sim, index)


## Whether she is well away and everyone is back in place.
static func _left_behind(sim: RefCounted, index: int, near: float) -> bool:
	if int(sim.camps[index].hold) <= 0 or Ways.walk_to_camp(sim, index, sim.hero.pos) < near * 1.25 + SPARE or Companies.wakes(sim, index, near + SPARE):
		return false
	var captain: Fighter = sim.camps[index].captain
	if captain != null and captain.standing() and captain.pos.distance_to(captain.home) > 3.0:
		return false
	for one: Trooper in sim.troops:
		if one.camp == index and not one.marching and one.state != Trooper.DEAD and (one.target != null or one.pos.distance_squared_to(one.home) > 9.0):
			return false
	if captain != null:
		captain.awake = false
	sim.camps[index].sprung = false
	return true


static func take(sim: RefCounted, index: int) -> void:
	var camp: Dictionary = sim.camps[index]
	camp.taken = true
	if not sim.climb.is_empty():
		Ladder.won(sim, index)
		return
	Crowd.rout(sim, index)
	Bells.let_go(sim, index)
	if camp.kind == "band":
		return
	var by: Fighter = Companies.taker(sim, camp.pos)
	if camp.kind == "outpost":
		sim.emit("captured", {"camp": index, "by": by})
		Posts.fall(sim, camp)
		Fronts.taken(sim, index)
		return
	# What a stronghold gives whoever takes it, she has who is there.
	if by == sim.hero:
		sim.refuge = index
		sim.heal(float(sim.rules.capture_heal))
		sim.add_spirit(25.0)
	# More of the sect come in from the near edge of the field.
	Crowd.muster_allies(sim, int(sim.rules.capture_allies), Layout.way_in(sim, camp))
	Crowd.muster_allies(sim, Holdings.lift(sim, camp), camp.pos + Vector2(0, -float(camp.radius) * 0.6))
	var friends: Array = Friends.come(sim, int(sim.rules.friends.then), Layout.way_in(sim, camp))
	var juniors: Array = sim.juniors.filter(func(one: Dictionary) -> bool: return one.camp == camp.id and (one.how == "rescue" or camp.honour))
	for one: Dictionary in juniors:
		sim.freed[one.id] = by.id
	sim.emit("captured", {"camp": index, "by": by, "friends": friends, "juniors": juniors})
	if not str(camp.treasure).is_empty():
		sim.treasures.append(camp.treasure)
	if camp.returns == "cache":
		sim.cache = true
	var plan: Dictionary = sim.land.get("recruit", {})
	if not sim._meet.is_empty() and plan.get("how") == "rescue" and plan.stronghold == camp.id:
		sim.recruit = sim._meet
		sim.emit("rescued", {"who": sim.add_disciple(sim._meet, sim._meet_stats, camp.pos + Vector2(0, -float(camp.radius)))})
	if not sim.front.is_empty() and camp.honour and sim.land.strongholds.any(func(hold: Dictionary) -> bool: return hold.id == camp.id and hold.has("instead") and hold.captain == camp.captain.id):
		# Beaten fairly here and now is as good as long ago.
		Hold.befriend(sim, camp.captain.id, camp.captain.pos, camp.captain)
		camp.captain = null
	Fronts.taken(sim, index)
	if sim.camps_left() == 0 and sim.commander.shielded:
		sim.commander.shielded = false
		# She gathers herself before the last duel.
		sim.heal(float(sim.rules.last_camp_heal))
		sim.emit("shield_down", {"who": sim.commander})
