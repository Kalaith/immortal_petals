extends "res://addons/hatchery/testing/capture_runner.gd"
## She is answered: the choice, her last words, the closing page, and the sect
## with her light over it. Run: .\tools\Capture.ps1 -Tour res://tools/capture_ascension.gd
const Trial = preload("res://tools/checks/checks_trial.gd")
const Ascension = preload("res://scripts/rules/ascension.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	main.run = Trial.ready_sect()
	main.run.seen = ["intro", "ending"]
	for id in ["alchemy", "forge", "lodge"]:
		main.run.buildings[id] = 1
	main.show_sect(main.run.finish_battle({"territory": "heaven_step", "leader": "lian", "won": true}).merged({"leader": "lian", "territory": "heaven_step"}))
	await seconds(0.6)
	var sect: Node = main.screens.current
	await shot("ascension_gains")
	sect.panel.close()
	await seconds(0.5)
	await shot("ascension_choice")
	sect.panel.chosen.emit("lian", true)
	await seconds(1.2)
	await shot("ascension_words")
	while sect._talk.visible:
		sect._next_line()
	await seconds(0.5)
	await shot("ascension_page")
	sect.panel.close()
	await seconds(0.8)
	print("gone: ", Ascension.gone(main.run), " roster: ", main.run.roster.keys())
	await shot("ascension_sect")
