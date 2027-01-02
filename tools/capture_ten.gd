extends "res://addons/hatchery/testing/capture_runner.gd"
## Every page that lists the disciples, and a battle, with a sect of ten.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_ten.gd -TimeoutSeconds 55
const Ten = preload("res://tools/checks/checks_ten.gd")


func tour() -> void:
	Ten.stand_in()
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Ten.sect_of_ten("white_jade_registry")
	for id: String in ["intro", "ending", "ending_two", "ending_three"]:
		main.run.first_time(id)
	main.show_sect()
	await seconds(0.6)
	for place: String in ["map", "meditation", "forge", "yard"]:
		main.screens.current.use_place(place)
		await seconds(0.6)
		await shot("ten_" + place)
		if main.screens.current.panel != null:
			main.screens.current.panel.close()
		await seconds(0.3)
	main.screens.current.use_place("map")
	await seconds(0.4)
	var panel: Control = main.screens.current.panel
	panel.land = "moonlit_tombs"
	panel._tell()
	await seconds(0.4)
	await shot("ten_map_held")
	panel.close()
	await seconds(0.2)
	main.start_battle("white_jade_registry", "lian")
	await seconds(2.4)
	await shot("ten_battle")
