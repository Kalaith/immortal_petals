extends "res://addons/hatchery/testing/capture_runner.gd"
## Two of the sect asked to tea: the choice, and a talk at the tea house and at
## the table on the pond.
## Run: .\\tools\\Capture.ps1 -Tour res://tools/capture_tea.gd -TimeoutSeconds 55
const Growth = preload("res://tools/growth.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Growth.sect_before("white_jade_registry", "lian", 3)
	for id: String in ["intro", "ending", "ending_two", "ending_three", "mei_meet"]:
		run.first_time(id)
	for land: String in run.captured:
		run.first_time("after_" + land)
	run.works.assign(["pond"])
	run.bonds = {"hong+lian": 3, "lian+su": 1}
	main.run = run
	main.show_sect()
	await seconds(0.5)
	var sect: Node = main.screens.current
	for row: Array in [["house", "tea", "lian+yulan"], ["pond", "pond", "hong+su"]]:
		run.battles += 1
		var seat: int = sect.view._seats.find_custom(func(one: Dictionary) -> bool: return one.home == row[1] and not sect.view.folk.sits_at(one.at))
		sect.view.master_at = sect.view._seats[seat].rise
		await seconds(0.3)
		sect._offer_tea(seat)
		await seconds(0.4)
		if row[0] == "house":
			await shot("tea_choice")
		sect.panel.asked.emit(row[2])
		await seconds(1.0)
		await shot("tea_%s_one" % row[0])
		sect._next_line()
		await seconds(0.8)
		await shot("tea_%s_other" % row[0])
		while not sect._speaker.is_empty():
			sect._next_line()
		await seconds(0.3)
	print("bonds: ", run.bonds, " after ", run.tea_after, " of ", run.battles)
