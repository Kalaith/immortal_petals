extends RefCounted
## The one save file, through the toolkit's JsonSave: validated before and
## after writing, staged, the previous file kept as .bak, a damaged file
## preserved as .corrupt, a file from a newer version never overwritten. A
## failed save never loses progress.
##
## When the snapshot changes shape: raise VERSION and add a step to STEPS
## that turns the old shape into the next one (see the toolkit's
## storage/migrations.gd), so older saves keep loading.
const JsonSave = preload("res://addons/hatchery/storage/json_save.gd")
const JsonIO = preload("res://addons/hatchery/core/json_io.gd")
const Migrations = preload("res://addons/hatchery/storage/migrations.gd")
const Run = preload("res://scripts/rules/run.gd")

const PATH: String = "user://save.json"
const VERSION: int = 16
const KEY: String = "schema_version"
## schema -> Callable(data: Dictionary) -> Variant, upgrading it to schema + 1.
static var STEPS: Dictionary = {1: _add_works, 2: _add_returns, 3: _add_heaven, 4: _add_bowed, 5: _add_training, 6: _add_forms, 7: _add_steps, 8: _add_party, 9: _add_bonds, 10: _add_flasks, 11: _add_edges, 12: _add_juniors, 13: _add_service, 14: _add_recovery, 15: _add_fallen}

## Checks and captures set this false: nothing is read or written.
static var enabled: bool = true
static var _store: JsonSave = null
static var _path: String = PATH


## Points the store at another file (checks use a scratch file). Without an
## argument it goes back to the real one.
static func use_path(path: String = PATH) -> void:
	_path = path
	_store = null


static func store() -> JsonSave:
	if _store == null:
		_store = JsonSave.new(_path, VERSION, valid)
		_store.schema_key = KEY
		_store.migrate = _migrate
		_store.noun = "the saved game"
	_store.enabled = enabled
	return _store


static func exists() -> bool:
	return enabled and store().exists()


## The saved run, or null when there is none or it cannot be used (then
## `last_error` says why, if anything went wrong).
static func load_run() -> RefCounted:
	var data: Dictionary = store().load_data()
	if data.is_empty():
		return null
	return Run.from_snapshot(JsonIO.whole_numbers(data))


## True when the run was written; otherwise `last_error` says why.
static func save_run(run: RefCounted) -> bool:
	var data: Dictionary = run.snapshot()
	data[KEY] = VERSION
	return store().save_data(data)


static func last_error() -> String:
	return store().last_error


## Before a new game replaces the save, the old one is kept as .previous.
static func start_over() -> bool:
	return store().keep_previous()


static func valid(data: Dictionary) -> bool:
	return Run.problems(JsonIO.whole_numbers(data)).is_empty()


## 1 -> 2: works on the grounds.
static func _add_works(data: Dictionary) -> Variant:
	data["works"] = []
	return data


## 2 -> 3: vows kept, and what waits in the optional camps.
static func _add_returns(data: Dictionary) -> Variant:
	data["vows_kept"] = {}
	data["returns"] = {}
	return data


## 3 -> 4: what came of the tribulation.
static func _add_heaven(data: Dictionary) -> Variant:
	data["heaven"] = {}
	return data


## 4 -> 5: officers beaten in duels. Nobody wrote them down before.
static func _add_bowed(data: Dictionary) -> Variant:
	data["bowed"] = []
	return data


## 5 -> 6: what the soldiers have been taught.
static func _add_training(data: Dictionary) -> Variant:
	data["training"] = 0
	return data


## 6 -> 7: whose forms the soldiers know. Any their rank has earned is still to choose.
static func _add_forms(data: Dictionary) -> Variant:
	data["forms"] = []
	return data


## 7 -> 8: the step each has reached in her realm. Every realm had three stages,
## at a third and two thirds of these prices, each a fifth of the way to the
## next realm. Nine layers go by half as much, so one stage is worth four.
static func _add_steps(data: Dictionary) -> Variant:
	if data.get("roster") is Dictionary:
		for id: String in data.roster:
			if not data.roster[id] is Dictionary:
				continue
			var realm: int = clampi(int(data.roster[id].get("realm", 0)), 0, 3)
			var marks: Array = [[34, 67], [107, 214], [834, 1667], [1500, 3000]][realm]
			var stage: int = marks.filter(func(mark: int) -> bool: return int(data.roster[id].get("qi", 0)) >= mark).size()
			data.roster[id]["stage"] = stage * 4 if realm == 0 else stage
	return data


## 8 -> 9: who goes with a leader. Everyone did, and nobody had been chosen.
static func _add_party(data: Dictionary) -> Variant:
	data["party"] = []
	return data


## 9 -> 10: who has sat over tea with whom. Nobody had been asked.
static func _add_bonds(data: Dictionary) -> Variant:
	data["bonds"] = {}
	data["tea_after"] = 0
	return data


## 10 -> 11: flasks for an expedition. None had been brewed.
static func _add_flasks(data: Dictionary) -> Variant:
	data["flasks"] = {}
	data["flask"] = ""
	return data


## 11 -> 12: the edge of each weapon. Nobody had chosen one: whoever's weapon has
## been tempered often enough may, for nothing.
static func _add_edges(data: Dictionary) -> Variant:
	if data.get("roster") is Dictionary:
		for id: String in data.roster:
			if data.roster[id] is Dictionary:
				data.roster[id]["edge"] = ""
	return data


## 12 -> 13: junior disciples. Nobody had been looking for any.
static func _add_juniors(data: Dictionary) -> Variant:
	data["juniors"] = {}
	return data


## 13 -> 14: what juniors have served, and who of them travels. The first two of
## each mentor had been about to.
static func _add_service(data: Dictionary) -> Variant:
	var with_her: Dictionary = {}
	if data.get("juniors") is Dictionary:
		for id: String in data.juniors:
			if data.juniors[id] is Dictionary:
				var mentor: String = str(data.juniors[id].get("mentor", ""))
				with_her[mentor] = int(with_her.get(mentor, 0)) + 1
				data.juniors[id].merge({"active": with_her[mentor] <= 2, "grade": 0, "served": 0})
	return data


## 14 -> 15: juniors who came home hurt. Until then they were all well by the next day.
static func _add_recovery(data: Dictionary) -> Variant:
	if data.get("juniors") is Dictionary:
		for id: String in data.juniors:
			if data.juniors[id] is Dictionary:
				data.juniors[id]["hurt"] = 0
	return data


## 15 -> 16: juniors who died. Nobody could before.
static func _add_fallen(data: Dictionary) -> Variant:
	data["fallen"] = {}
	return data


static func _migrate(data: Dictionary) -> Dictionary:
	return Migrations.run(data, STEPS, VERSION, KEY)
