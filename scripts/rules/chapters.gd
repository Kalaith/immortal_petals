extends RefCounted
## The campaign's chapters (`chapters` in territories.json): each is over when
## all its `lands` are held. One whose lands are not all made yet cannot end.
const Catalog = preload("res://scripts/core/catalog.gd")


static func all() -> Array:
	return Catalog.data.entries("territories", "chapters")


static func lands(chapter: String) -> Array:
	return Catalog.territories().filter(func(land: Dictionary) -> bool: return land.chapter == chapter)


static func done(run: RefCounted, chapter: String) -> bool:
	var its: Array = lands(chapter)
	return its.size() >= int(Catalog.data.find("territories", "chapters", chapter).lands) and its.all(func(land: Dictionary) -> bool: return run.captured.has(land.id))


## How many are over.
static func behind(run: RefCounted) -> int:
	return all().filter(func(chapter: Dictionary) -> bool: return done(run, chapter.id)).size()


## The one she is in: the first not over, or the last.
static func now(run: RefCounted) -> Dictionary:
	for chapter: Dictionary in all():
		if not done(run, chapter.id):
			return chapter
	return all()[-1]


## Whether the road goes there yet: every chapter before it is over.
static func reached(run: RefCounted, chapter: String) -> bool:
	for one: Dictionary in all():
		if one.id == chapter:
			return true
		if not done(run, one.id):
			return false
	return false


## The lands on a chapter's page, and on the last page that has any the summit
## above the sect, once there is no land left to take.
static func on_page(run: RefCounted, chapter: String) -> Array:
	var found: Array = lands(chapter) if reached(run, chapter) else []
	return found + ([Catalog.trial()] if run.finished() and chapter == Catalog.territories()[-1].chapter else [])


## Where the road to a land comes from: the last lands before it that are on its
## own page, or none for a road from the sect.
static func roads_to(land: Dictionary) -> Array:
	var before: Array = land.needs.captured.map(func(id: String) -> Dictionary: return Catalog.territory(id)).filter(func(one: Dictionary) -> bool: return one.chapter == land.chapter)
	return before.filter(func(one: Dictionary) -> bool: return not before.any(func(other: Dictionary) -> bool: return other.needs.captured.has(one.id)))


## One that is over and whose ending has not been seen, or {}.
static func untold(run: RefCounted) -> Dictionary:
	for chapter: Dictionary in all():
		if done(run, chapter.id) and not run.seen.has(chapter.ending):
			return chapter
	return {}


## The lands that can be set out to and are not held, those she can lead to
## first.
static func open_lands(run: RefCounted) -> Array:
	var found: Array = Catalog.territories().filter(func(land: Dictionary) -> bool: return not run.captured.has(land.id) and run.territory_block(land.id) != "land")
	var ready: Array = found.filter(func(land: Dictionary) -> bool: return run.territory_block(land.id).is_empty())
	return ready + found.filter(func(land: Dictionary) -> bool: return not ready.has(land))
