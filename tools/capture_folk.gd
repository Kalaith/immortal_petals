extends "res://addons/hatchery/testing/capture_runner.gd"
## Those who live at the sect: the full grounds, each attendant at work, a bout,
## the drill, and a talk. Run: .\tools\Capture.ps1 -Tour res://tools/capture_folk.gd
const Run = preload("res://scripts/rules/run.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func tour() -> void:
	var main: Node = await open_scene("res://scenes/main.tscn")
	var run: RefCounted = Run.new_game(4)
	run.first_time("intro")
	run.captured.append_array(["willow_ford", "mist_vale", "crimson_gate"])
	run.join("hong")
	run.join("su")
	for id: String in run.buildings:
		run.buildings[id] = 2 if id == "meditation" else 1
	for work: Dictionary in Catalog.works():
		run.works.append(work.id)
	main.run = run
	main.show_sect()
	await seconds(1.5)
	var sect: Node = main.screens.current
	var view: Node = sect.view
	await shot("folk_arriving")
	await _look(view, Vector3(-1, 7, 17), Vector3(0, 0, -2), "folk_court")
	await _look(view, Vector3(-2.5, 3.4, 12.5), Vector3(-14, 0.8, 7), "folk_drill")
	var rolling: Dictionary = view.folk._bouts[0]
	if not rolling.is_empty():
		for blow in 4:
			await _look(view, Vector3(-3.4, 1.5, 1.6), Vector3(-7, 1.0, 0.1), "folk_spar_%d" % blow)
	for id: String in ["bai", "ning", "tao", "gu", "wen", "shan", "yue", "deng", "lan", "kong"]:
		var who: Dictionary = view.people[id]
		if who.doing != "work":
			view.folk._work(id, who)
			view.folk._put_there(who)
		who.left = 60.0
		var at := Vector3(who.pos.x, 0.8 + who.high, who.pos.y)
		var side: Vector2 = (who.face as Vector2).rotated(-0.9 if id in ["tao", "gu"] else 0.75) * 3.1
		await _look(view, at + Vector3(side.x, 0.5, side.y), at, "folk_" + id)
	view.gaze = {}
	view.master_at = view.people.qin.pos + Vector2(1.6, 0.6)
	sect.talk_to("qin")
	await seconds(0.8)
	await shot("folk_talk")
	while not sect._speaker.is_empty():
		await press_action("interact", 1, 2)
	view.master_at = Vector2(0, 15)
	view.yaw = 0.0
	await seconds(2.5)
	var rate: float = Engine.get_frames_per_second()
	await shot("folk_play")
	print("%d people, %d k triangles, %d draws, %d frames a second" % [view.people.size(), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), rate])
	sect.use_place("grounds")
	await seconds(0.3)
	await shot("folk_plans")


func _look(view: Node, from: Vector3, at: Vector3, label: String) -> void:
	view.gaze = {"from": from, "at": at}
	view._eye = from
	await seconds(0.35)
	await shot(label)
