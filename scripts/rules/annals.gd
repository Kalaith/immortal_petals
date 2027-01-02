extends RefCounted
## The sect's annals, as Su writes them: a page for every land held, in the order
## they were won within each chapter, one for the juniors who died, and a last one
## for whoever climbed Heaven's Step. Nothing is kept for it in the save: what can be read is what has been
## done, so nothing still to come is ever named. The words are in annals.json; a
## land without any shows its name alone.
const Catalog = preload("res://scripts/core/catalog.gd")
const Chapters = preload("res://scripts/rules/chapters.gd")


## {title, heading, text, land} for each page; `land` is "" on the last two, which
## have `who` is shown there.
static func pages(run: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for chapter: Dictionary in Chapters.all():
		for id: String in run.captured:
			var land: Dictionary = Catalog.territory(id)
			if land.chapter == chapter.id:
				found.append({"title": land.name, "heading": "%s.  %s" % [chapter.name, chapter.title], "text": _told(run, id), "land": id})
	if not run.fallen.is_empty():
		var words: Dictionary = Catalog.data.file("annals").fallen
		var lines: PackedStringArray = []
		for id: String in run.fallen:
			var entry: Dictionary = run.fallen[id]
			lines.append(str(words.line).format({"name": Catalog.junior(id).name, "title": Catalog.junior(id).title, "mentor": Catalog.disciple(entry.mentor).name, "land": Catalog.territory(entry.land).name}))
		found.append({"title": words.title, "heading": "", "text": "\n\n".join(lines), "land": "", "who": run.fallen.keys()[-1]})
	if not run.heaven.is_empty():
		var words: Dictionary = Catalog.data.file("annals").heaven
		var lines: PackedStringArray = []
		for id: String in run.heaven:
			lines.append(str(words[run.heaven[id]]).format({"name": Catalog.disciple(id).name}))
		found.append({"title": words.title, "heading": "", "text": "\n\n".join(lines), "land": "", "who": run.heaven.keys()[-1]})
	return found


static func _told(run: RefCounted, id: String) -> String:
	var entry: Dictionary = {}
	for one: Dictionary in Catalog.data.entries("annals", "entries"):
		if one.land == id:
			entry = one
	var text: String = entry.get("text", "")
	# Whoever might have been met there, if she was.
	for who: String in entry.get("with", {}):
		if run.knows(who):
			text += "\n\n" + entry["with"][who]
	return text
