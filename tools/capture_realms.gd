extends "res://addons/hatchery/testing/capture_runner.gd"
## Each disciple at the two highest realms, side by side.
## Run: .\tools\Capture.ps1 -Tour res://tools/capture_realms.gd
const Figure = preload("res://scripts/presentation/world/figure.gd")
const Scenery = preload("res://scripts/presentation/world/scenery.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func tour() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	Scenery.light(stage, "sect")
	var half := Vector2(20, 20)
	Scenery.ground(stage, "sect", [], [], half)
	var camera := Camera3D.new()
	camera.fov = 40.0
	stage.add_child(camera)
	camera.position = Vector3(0, 1.7, 7.6)
	camera.look_at(Vector3(0, 1.0, 0))
	camera.make_current()
	var all: Array = []
	for index in 3:
		var info: Dictionary = Catalog.disciple(["lian", "hong", "su"][index])
		for rank in 2:
			var one := Figure.new(info.look, info.weapon, 2 + rank)
			one.position = Vector3(-3.6 + index * 2.9 + rank * 1.45, 0, 0)
			stage.add_child(one)
			all.append(one)
	for step in 50:
		for one: Figure in all:
			one.hold_walk(0.0, 0.016)
			one.advance(0.016)
	await seconds(0.3)
	await shot("realms_front")
	camera.position = Vector3(0, 2.4, -7.6)
	camera.look_at(Vector3(0, 1.0, 0))
	await seconds(0.2)
	await shot("realms_back")
