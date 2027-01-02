extends "res://addons/hatchery/testing/check_module.gd"
## Every disciple has a voice, and she shouts now and then, not at every blow.
const Sound = preload("res://scripts/presentation/audio/sound.gd")
const Catalog = preload("res://scripts/core/catalog.gd")


func check_shouts_come_now_and_then():
	var sound := Sound.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(sound)
	for id: String in Catalog.disciple_ids():
		_check("%s is a disciple with a voice" % id, Catalog.disciple(id).id == id and Sound.VOICES.has(Catalog.disciple(id).voice.of))
	var heard: int = 0
	for blow in 400:
		sound._process(Sound.SHOUT_GAP)
		heard += int(sound.shout("lian", "light"))
	_check("a light blow sometimes has a shout", heard > 50 and heard < 170, str(heard))
	sound._process(Sound.SHOUT_GAP)
	_check("a technique always has one", sound.shout("lian", "art"))
	var again: bool = false
	for blow in 50:
		again = again or sound.shout("lian", "heavy")
	_check("no blow shouts straight after", not again)
	sound.free()
	return verdict()
