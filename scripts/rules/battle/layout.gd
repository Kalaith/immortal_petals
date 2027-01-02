extends RefCounted
## Lays a battle out before it begins: the camps with their captains, the rocks,
## and the circles over buildings that nobody can walk through.
const Balance = preload("res://addons/hatchery/core/balance.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Ground = preload("res://scripts/rules/battle/ground.gd")
const Relief = preload("res://scripts/rules/battle/relief.gd")
const Returns = preload("res://scripts/rules/returns.gd")
const Fighter = preload("res://scripts/rules/battle/fighter.gd")


## `kind` is "stronghold", "outpost" (posts.gd), "band" (camps.gd) or "seat",
## where the commander is.
static func add_camp(sim: RefCounted, entry: Dictionary, kind: String = "stronghold") -> void:
	var seat: bool = kind == "seat"
	var returns: String = sim.returns if entry.get("optional", false) else ""
	if not returns.is_empty():
		entry = _as_found_again(entry, returns)
	var index: int = sim.camps.size()
	var at: Vector2 = Balance.vec(entry.pos)
	sim.camps.append({
		"id": entry.id, "name": entry.name, "pos": at, "radius": float(entry.radius), "troops": int(entry.troops),
		# How many must fall before the rest throw down their arms.
		"hold": ceili(int(entry.troops) * float(sim.rules.break_share)), "archers": int(entry.get("archers", 0)) if not sim.vows.has("archers") else maxi(int(entry.get("archers", 0)) * 2, 3),
		"shields": int(entry.get("shields", 0)), "drummers": int(entry.get("drummers", 0)), "taken": false, "awake": false,
		"optional": bool(entry.get("optional", false)), "kind": kind, "rides": float(entry.get("rides", -1.0)), "gives": entry.get("gives", ""), "captain": null,
		"treasure": entry.get("treasure", ""), "returns": returns, "holds": entry.get("holds", ""), "relief": Relief.read(entry), "villagers": int(entry.get("villagers", 0)), "drains": bool(entry.get("drains", false)), "comes": entry.get("comes", ""),
		# A ring garrison waits round its court, then closes on her from all sides.
		"ring": bool(entry.get("ring", false)), "sprung": false, "spurned": false, "honour": false, "full": ceili(int(entry.troops) * float(sim.rules.break_share)),
	})
	if not entry.has("captain"):
		return
	# A disciple already won over does not stand against you a second time.
	var info: Dictionary = entry.info if entry.has("info") else Catalog.officer(entry.instead if entry.has("instead") and sim.bowed.has(entry.captain) else entry.captain)
	if info.has("disciple") and info.disciple != sim._meet and not entry.has("info"):
		if not entry.has("again"):
			return
		info = Catalog.officer(entry.again)
	var one: Fighter = officer(info, at)
	if entry.has("info"):
		# A disciple of ours fought for practice, or her reflection: in the robes of
		# her realm with her own weapon, and nobody to be won over.
		one.stats = entry.stats
		one.disciple = ""
	if not returns.is_empty() or (entry.get("matched", false) and one.id == entry.captain):
		# One from a harder land, or an easier, is made a match for this one.
		var match_here: float = sim.level / Returns.home_level(one.id)
		one.max_hp *= match_here
		one.hp = one.max_hp
		one.power *= match_here
	one.camp = index
	one.is_commander = seat
	one.shielded = seat
	sim.camps[index].captain = one
	sim.fighters.append(one)
	if seat:
		sim.commander = one


## Small companies on the roads between places.
static func add_bands(sim: RefCounted) -> void:
	for band: Dictionary in sim.land.get("bands", []):
		var entry: Dictionary = band.duplicate()
		entry.merge({"id": "band", "name": "", "radius": 2.2 + int(band.troops) * 0.14})
		add_camp(sim, entry, "band")


## An officer of theirs as the data has him, standing at a spot.
static func officer(info: Dictionary, at: Vector2) -> Fighter:
	var one := Fighter.new()
	one.id = info.id
	one.name = info.name
	one.disciple = info.get("disciple", "")
	one.info = info
	one.element = info.element
	one.power = float(info.power)
	one.speed = float(info.speed)
	one.max_hp = float(info.hp)
	one.hp = one.max_hp
	one.poise = float(info.poise)
	one.max_poise = one.poise
	one.radius = 0.6 * float(info.scale)
	one.pos = at
	one.prev = at
	one.home = at
	one.dir = Vector2(0, 1)
	return one


## The optional camp on a return: no treasure a second time, captives only when
## it holds prisoners, and a captain only when one has come.
static func _as_found_again(entry: Dictionary, returns: String) -> Dictionary:
	var made: Dictionary = entry.duplicate()
	made.erase("treasure")
	made.holds = "captives" if returns == Returns.PRISONERS else ""
	if returns not in [Returns.CACHE, Returns.PRISONERS]:
		made.captain = returns
	return made


## What stands by the road where nobody is: no wider than the thing itself.
static func add_sights(sim: RefCounted) -> void:
	for sight: Dictionary in sim.land.get("sights", []):
		sim.solids.append(Vector3(sight.pos[0], sight.pos[1], 0.8 if sight.kind == "shrine" else 1.3))


## The same land always has the same rocks, whatever the battle's seed.
static func place_obstacles(sim: RefCounted, start: Vector2) -> void:
	var ground := RandomNumberGenerator.new()
	ground.seed = hash(sim.land.id)
	for attempt in 90:
		if sim.obstacles.size() >= 16:
			return
		var size: float = ground.randf_range(1.2, 2.8)
		var at := Vector2(ground.randf_range(-sim.half.x + 4.0, sim.half.x - 4.0), ground.randf_range(-sim.half.y + 4.0, sim.half.y - 4.0))
		var clear: bool = at.distance_to(start) > 12.0
		for camp in sim.camps:
			clear = clear and at.distance_to(camp.pos) > float(camp.radius) + size + 2.0
		for other in sim.obstacles:
			clear = clear and at.distance_to(Vector2(other.x, other.y)) > other.z + size + 5.0
		# A road is never narrowed by one.
		clear = clear and (sim.ground == null or (sim.ground.inside(at) > size + 6.0 and _off_the_road(sim.land, at, size + 3.0)))
		if clear:
			sim.obstacles.append(Vector3(at.x, at.y, size))


static func _off_the_road(land: Dictionary, at: Vector2, spare: float) -> bool:
	for road: Dictionary in land.get("roads", []):
		for index in road.points.size() - 1:
			if Ground.to_line(at, Balance.vec(road.points[index]), Balance.vec(road.points[index + 1])) < spare:
				return false
	return true


## Where friends come in once a camp has fallen: from the field's near edge, or
## down the road from the start where the edge is shut.
static func way_in(sim: RefCounted, camp: Dictionary) -> Vector2:
	if sim.ground == null:
		return Vector2(sim.half.x * (1.0 if camp.pos.x > 0.0 else -1.0), camp.pos.y)
	var at: Vector2 = sim.ground.nearest(camp.pos + camp.pos.direction_to(Balance.vec(sim.land.start)) * (float(camp.radius) + 8.0))
	# Never on the far side of a shut gate.
	return camp.pos if sim.ways != null and sim.ways.to_place(sim.camps.find(camp), at) > 60.0 else at


## Circles over a camp's buildings, where battle_view's `_build_camp` stands them.
static func add_buildings(sim: RefCounted, camp: Dictionary) -> void:
	var wide: float = camp.radius
	if camp.kind == "band":
		return
	var back: Vector2 = camp.pos + Vector2(0, -wide - 3.5)
	if camp.kind == "outpost":
		sim.solids.append(Vector3(camp.pos.x, camp.pos.y - wide + 0.5, 1.5))
		return
	if camp.kind == "seat":
		for step: float in [-4.2, 0.0, 4.2]:
			sim.solids.append(Vector3(back.x + step, back.y - 3.0, 3.3))
	elif camp.optional:
		sim.solids.append(Vector3(back.x, back.y, 2.5))
	for tent: Vector2 in tents(sim, camp):
		sim.solids.append(Vector3(tent.x, tent.y, 2.0))


## Where a camp's tents stand, one to each side, but never in the mouth of a road.
static func tents(sim: RefCounted, camp: Dictionary) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = camp.pos + Vector2(side * (float(camp.radius) + 3.0), -float(camp.radius) * 0.35)
		if sim.ground == null or _off_the_road(sim.land, at, 7.0):
			found.append(at)
	return found
