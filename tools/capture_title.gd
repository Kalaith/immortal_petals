extends "res://addons/hatchery/testing/title_capture.gd"
## The startup screen alone, at the game's capture size.
## Run: godot --path . --audio-driver Dummy --script res://tools/capture_title.gd


func window_size() -> Vector2i:
	return Vector2i(1920, 1080)


func label() -> String:
	return "title"


func details() -> void:
	var art := preload("res://scripts/presentation/ui/title_art.gd").new()
	root.add_child(art)
	art.page = art.Page.LOADING
	await seconds(0.2)
	await shot("loading")
	if root.get_texture().get_image().save_png("res://assets/title/splash.png") != OK:
		_failed = true
	art.page = art.Page.TRAILER
	art.queue_redraw()
	await shot("youtube")
	var result: Error = root.get_texture().get_image().save_jpg("res://docs/verification/youtube.jpg", 0.96)
	if result != OK:
		_failed = true
	art.queue_free()
