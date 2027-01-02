extends "res://addons/hatchery/testing/capture_runner.gd"
## Somebody joins: the scene's three parts for one of them.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_joining.gd -GameArgs @('--x','--who=sang') -TimeoutSeconds 50
## `--who=`: xiaoyu, zhen, ping, sang, hong, yulan, su (brought) or healed (Su).
## `--grown`: with every land held and every hall and work in place.
const Run = preload("res://scripts/rules/run.gd")
const Growth = preload("res://tools/growth.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Juniors = preload("res://scripts/rules/juniors.gd")
const Joining = preload("res://scripts/presentation/sect/joining.gd")


func tour() -> void:
	var id: String = "xiaoyu"
	var grown: bool = false
	for arg: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--who="):
			id = arg.trim_prefix("--who=")
		grown = grown or arg == "--grown"
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3) if grown else Run.new_game(4)
	if grown:
		for hall: String in Catalog.BUILDINGS:
			run.buildings[hall] = maxi(1, int(run.buildings[hall]))
		for work: Dictionary in Catalog.works():
			if not run.works.has(work.id):
				run.works.append(work.id)
	run.first_time("intro")
	run.join("hong")
	var healed: bool = id == "healed"
	var who: String = "su" if healed else id
	var kind: String = "disciple"
	if not Catalog.junior(who).is_empty():
		kind = Catalog.junior(who).how
		if not run.juniors.has(who):
			Juniors.join(run, who, "lian" if who in ["xiaoyu", "sang"] else "hong")
	elif id == "su":
		kind = "guest"
		run.guests.append(who)
	else:
		run.join(who)
	if healed:
		run.buildings["lodge"] = maxi(1, int(run.buildings["lodge"]))
	main.run = run
	main.show_sect()
	await seconds(0.8)
	var sect: Node = main.screens.current
	sect._show_joining({"id": who, "kind": kind}, Callable(), healed)
	var scene: RefCounted = sect._joining
	var label: String = "joining_%s%s_" % [id, "_grown" if grown else ""]
	var met: float = Joining.COMES + Joining.MET[kind]
	for moment: Array in [[1.2, "road"], [Joining.COMES + 2.5, "met"], [met + 1.5, "name"], [met + 3.1, "name_late"]]:
		if moment[1] == "met" and kind == "guest":
			continue
		while not scene.over and scene.time < float(moment[0]):
			await process_frame
		await shot(label + moment[1])
	while sect._joining != null:
		await process_frame
	await seconds(0.8)
	await shot(label + "talk")
