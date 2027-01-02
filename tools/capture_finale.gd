extends "res://addons/hatchery/testing/capture_runner.gd"
## After the Registry: what the sect is told to do next, and the peak on the map
## before and after somebody is strong enough for it.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_finale.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	run.captured.append("white_jade_registry")
	for id: String in ["intro", "ending", "ending_two", "ending_three", "ending_four"]:
		run.first_time(id)
	for land: String in run.captured:
		run.first_time("after_" + land)
	main.run = run
	for ready: bool in [false, true]:
		for id: String in run.roster:
			run.roster[id].merge({"realm": Catalog.highest_realm() if ready and id == "lian" else 2, "stage": 0, "qi": 0}, true)
		var named: String = "ready" if ready else "waiting"
		main.show_sect()
		await seconds(0.6)
		await shot("finale_%s" % named)
		main.screens.current.use_place("map")
		await seconds(0.4)
		main.screens.current.panel._map.button_for(Catalog.trial().id).pressed.emit()
		await seconds(0.4)
		await shot("finale_map_%s" % named)
