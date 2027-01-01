extends Node
## Every sound in the game. Blades, ice, shouts and the forest are recordings
## (assets/audio, sources in its CREDITS.txt); the rest is made in code at
## start: impacts, bells, and a guqin that plays itself. The music is a wandering pentatonic tune
## plucked note by note; in battle it quickens over a drum.
const Synth = preload("res://addons/hatchery/audio/synth.gd")
const VoicePool = preload("res://addons/hatchery/audio/voice_pool.gd")
const CueBank = preload("res://addons/hatchery/audio/cue_bank.gd")
const Ambience = preload("res://addons/hatchery/audio/ambience.gd")
const Levels = preload("res://addons/hatchery/audio/levels.gd")

## Semitones above the root of a five-note scale, over two octaves.
const SCALE: Array = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]
const FOREST := preload("res://assets/audio/forest.ogg")
const SLASHES: Array = [
	preload("res://assets/audio/slash_1.ogg"), preload("res://assets/audio/slash_2.ogg"),
	preload("res://assets/audio/slash_3.ogg"), preload("res://assets/audio/slash_4.ogg"),
]
const HEAVY_SLASHES: Array = [preload("res://assets/audio/slash_heavy_1.ogg"), preload("res://assets/audio/slash_heavy_2.ogg")]
const ICE := preload("res://assets/audio/ice.ogg")
const ICE_STORM := preload("res://assets/audio/ice_storm.ogg")
const LIAN_SHOUTS: Array = [preload("res://assets/audio/lian_hah_1.ogg"), preload("res://assets/audio/lian_hah_2.ogg"), preload("res://assets/audio/lian_hah_3.ogg")]
const HONG_SHOUTS: Array = [preload("res://assets/audio/hong_hah_1.ogg"), preload("res://assets/audio/hong_hah_2.ogg"), preload("res://assets/audio/hong_hah_3.ogg")]
## Disciple -> her shouts and the pitch they are played at.
const VOICES: Dictionary = {
	"lian": {"clips": LIAN_SHOUTS, "pitch": 1.0},
	"hong": {"clips": HONG_SHOUTS, "pitch": 1.0},
	"su": {"clips": LIAN_SHOUTS, "pitch": 0.9},
	"yulan": {"clips": HONG_SHOUTS, "pitch": 0.86},
}
## How often an attack of each kind comes with a shout.
const SHOUT_CHANCE: Dictionary = {"light": 0.25, "heavy": 0.55, "dash": 0.4, "finish": 1.0, "art": 1.0, "secret": 1.0}
## Seconds of quiet after a shout; only a technique breaks it.
const SHOUT_GAP: float = 1.6

var cues := CueBank.new()
var strings := CueBank.new()
## Her voice has players of its own, so a burst of blows never cuts it off.
var voice := VoicePool.new()
var ambience := Ambience.new()
## "", "calm", "battle" or "duel".
var mood: String = ""

var _rng := RandomNumberGenerator.new()
var _beat: float = 0.0
var _step: int = 0
var _note: int = 4
var _shout_wait: float = 0.0
## The last clip used of each set, so none is heard twice running.
var _last: Dictionary = {}


func _init() -> void:
	name = "Sound"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for bus in ["Effects", "Music"]:
		Levels.ensure_bus(bus)
	cues.bus = &"Effects"
	cues.voices = 14
	voice.bus = &"Effects"
	voice.voices = 2
	strings.bus = &"Music"
	ambience.bus = &"Music"
	for node: Node in [cues, strings, voice, ambience]:
		add_child(node)
	_rng.seed = 11
	_make_cues()
	_make_strings()


func _make_cues() -> void:
	cues.add("fan", Synth.tone(_rng, [[180.0, 0.2]], 0.16, 0.85, 22.0), -17.0, 0.05)
	for index in SLASHES.size():
		cues.add("slash_%d" % index, SLASHES[index], -11.0, 0.05)
	for index in HEAVY_SLASHES.size():
		cues.add("slash_heavy_%d" % index, HEAVY_SLASHES[index], -9.0, 0.08)
	cues.add("hit", Synth.tone(_rng, [[150.0, 0.7], [95.0, 0.5]], 0.14, 0.45, 26.0), -11.0, 0.045)
	cues.add("clash", Synth.tone(_rng, [[1240.0, 0.3], [1870.0, 0.25], [2630.0, 0.16], [210.0, 0.3]], 0.45, 0.12, 12.0), -14.0, 0.07)
	cues.add("hurt", Synth.tone(_rng, [[88.0, 0.9], [130.0, 0.4]], 0.24, 0.3, 14.0), -6.0, 0.15)
	cues.add("dodge", Synth.tone(_rng, [[420.0, 0.1]], 0.22, 0.9, 14.0), -18.0)
	cues.add("perfect", Synth.tone(_rng, [[1318.0, 0.4], [1976.0, 0.3]], 0.8, 0.0, 5.0), -12.0, 0.2)
	cues.add("frost", ICE, -9.0, 0.1)
	cues.add("frost_cast", ICE_STORM, -7.0, 0.2)
	cues.add("fire", Synth.tone(_rng, [[70.0, 0.6]], 0.75, 0.8, 5.5), -8.0, 0.1)
	cues.add("wind", Synth.tone(_rng, [[520.0, 0.15], [780.0, 0.1]], 0.65, 0.88, 6.0), -12.0, 0.1)
	cues.add("thunder", Synth.tone(_rng, [[54.0, 0.8], [81.0, 0.5], [1900.0, 0.08]], 0.9, 0.7, 6.5), -7.0, 0.1)
	cues.add("cast", Synth.tone(_rng, [[392.0, 0.4], [587.0, 0.3], [784.0, 0.25]], 1.4, 0.03, 2.6), -9.0, 0.2)
	cues.add("bell", Synth.tone(_rng, [[196.0, 0.5], [294.0, 0.3], [523.0, 0.2], [830.0, 0.12]], 3.2, 0.0, 1.3), -6.0, 0.4)
	cues.add("gong", Synth.tone(_rng, [[82.0, 0.5], [123.0, 0.4], [207.0, 0.25], [311.0, 0.15]], 3.6, 0.05, 1.1), -5.0, 0.5)
	cues.add("drum", Synth.tone(_rng, [[62.0, 0.9], [92.0, 0.35]], 0.4, 0.08, 11.0), -9.0)
	cues.add("rim", Synth.tone(_rng, [[340.0, 0.5]], 0.07, 0.4, 50.0), -20.0)
	cues.add("click", Synth.tone(_rng, [[880.0, 0.4], [1320.0, 0.2]], 0.1, 0.0, 30.0), -17.0, 0.04)
	cues.add("build", Synth.tone(_rng, [[130.0, 0.6], [392.0, 0.25]], 0.7, 0.2, 7.0), -7.0, 0.2)
	cues.add("refuse", Synth.tone(_rng, [[175.0, 0.6], [165.0, 0.4]], 0.2, 0.0, 14.0), -12.0, 0.2)
	cues.add("danger", Synth.tone(_rng, [[466.0, 0.4], [494.0, 0.35]], 0.35, 0.05, 9.0), -15.0, 0.15)
	cues.add("arrow", Synth.tone(_rng, [[950.0, 0.1]], 0.12, 0.85, 26.0), -24.0, 0.08)


func _make_strings() -> void:
	for index in SCALE.size():
		strings.add("string_%d" % index, Synth.pluck(Synth.pitch(146.83, SCALE[index]), 2.2, 1.7, 0.5), -13.0)
	strings.add("low", Synth.pluck(73.42, 2.8, 1.2, 0.6), -11.0)


func cue(key: String, pitch: float = 1.0, db: float = 0.0) -> void:
	cues.cue(key, pitch, db)


## A weapon through the air: fans only whisper, blades ring.
func swing(weapon: String, heavy: bool) -> void:
	if weapon == "fans":
		cue("fan", randf_range(0.8, 0.9) if heavy else randf_range(0.95, 1.15), 3.0)
		return
	var index: int = _fresh("heavy" if heavy else "light", HEAVY_SLASHES.size() if heavy else SLASHES.size())
	cue(("slash_heavy_%d" if heavy else "slash_%d") % index, randf_range(0.93, 1.07))


## Lets a disciple shout with an attack ("light", "heavy", "art", "secret"):
## now and then for a blow, always for a technique. True when she did.
func shout(who: String, what: String) -> bool:
	var chance: float = float(SHOUT_CHANCE.get(what, 0.0))
	if not VOICES.has(who) or (chance < 1.0 and (_shout_wait > 0.0 or randf() >= chance)):
		return false
	_shout_wait = SHOUT_GAP
	var mine: Dictionary = VOICES[who]
	voice.play(mine.clips[_fresh(who, mine.clips.size())], -5.0 if chance < 1.0 else -3.0, float(mine.pitch) * randf_range(0.96, 1.04))
	return true


## A random index below `count`, never the one `set_name` gave last time.
func _fresh(set_name: String, count: int) -> int:
	var index: int = randi() % count
	if index == int(_last.get(set_name, -1)):
		index = (index + 1 + randi() % (count - 1)) % count
	_last[set_name] = index
	return index


func set_mood(next: String) -> void:
	if mood == next:
		return
	mood = next
	_step = 0
	_beat = 0.6
	if next.is_empty():
		ambience.stop()
	else:
		var wind: RandomNumberGenerator = RandomNumberGenerator.new()
		wind.seed = 5
		# Birds and leaves in the open; a battle drowns most of them out.
		ambience.play_bed("calm" if next == "calm" else "battle", [
			{"stream": FOREST, "db": -6.5 if next == "calm" else -12.5},
			{"stream": Synth.wind_loop(wind, 6.0), "db": -20.5 if next == "calm" else -16.5},
		])


func _process(delta: float) -> void:
	_shout_wait = maxf(_shout_wait - delta, 0.0)
	if mood.is_empty() or (mood != "calm" and get_tree().paused):
		return
	_beat -= delta
	if _beat > 0.0:
		return
	_beat += {"calm": 0.52, "battle": 0.24, "duel": 0.2}[mood]
	_play_step()
	_step += 1


func _play_step() -> void:
	var place: int = _step % 16
	if mood != "calm":
		if place in ([0, 6, 8, 14] if mood == "battle" else [0, 3, 6, 8, 11, 14]):
			cues.cue("drum", 1.0, -6.0 if place == 0 else -10.0)
		if place % 4 == 2:
			cues.cue("rim")
	if place == 0 or (place == 8 and mood != "calm"):
		strings.cue("low", 1.0 if (_step / 16) % 4 < 3 else 0.89)
	# Sparse when calm; a phrase, then a breath.
	var chance: float = (0.5 if place < 11 else 0.1) if mood == "calm" else (0.7 if place % 2 == 0 else 0.35)
	if _rng.randf() < chance:
		_note = clampi(_note + _rng.randi_range(-2, 2), 0, SCALE.size() - 1)
		strings.cue("string_%d" % _note, 1.0, _rng.randf_range(-5.0, 0.0))
