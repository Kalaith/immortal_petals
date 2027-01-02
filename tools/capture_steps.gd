extends "res://addons/hatchery/testing/capture_runner.gd"
## What shows of the steps within a realm, on the same body from the same place:
## Layers 1, 5 and 9 of Qi Condensation for each disciple, then the first step
## and perfection of each later realm.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_steps.gd
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Catalog = preload("res://scripts/core/catalog.gd")
const Cultivation = preload("res://scripts/rules/cultivation.gd")

var _stage: Node3D


func tour() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	Scenery.light(_stage, "sect")
	Scenery.ground(_stage, "sect", [], [], Vector2(20, 20))
	var camera := Camera3D.new()
	camera.fov = 40.0
	_stage.add_child(camera)
	camera.position = Vector3(0, 2.1, 7.6)
	camera.look_at(Vector3(0, 0.95, 0))
	camera.make_current()
	for id: String in ["lian", "yulan"]:
		await _row("steps_qi_" + id, id, [[0, 0], [0, 4], [0, 8]])
	await _row("steps_perfected", "lian", [[1, 0], [1, 3], [2, 0], [2, 3], [3, 0], [3, 3]])


func _row(name: String, id: String, steps: Array) -> void:
	var info: Dictionary = Catalog.disciple(id)
	var all: Array[Figure] = []
	for index in steps.size():
		var one := Figure.new(info.look, info.weapon, steps[index][0], 0, Cultivation.cue(steps[index][0], steps[index][1]))
		one.position = Vector3((index - (steps.size() - 1) * 0.5) * 1.65, 0, 0)
		_stage.add_child(one)
		all.append(one)
	for step in 50:
		for one in all:
			one.hold_walk(0.0, 0.016)
			one.advance(0.016)
	await seconds(0.3)
	await shot(name)
	for one in all:
		one.queue_free()
