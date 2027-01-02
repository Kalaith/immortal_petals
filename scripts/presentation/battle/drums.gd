extends Node3D
## Each beating drum as it is seen and heard: a ring on the ground round all it
## drives, pulsing with the beat, and the beat itself from where it stands.
const Trooper = preload("res://scripts/rules/battle/trooper.gd")
const Ranks = preload("res://scripts/rules/battle/ranks.gd")
const Fx = preload("res://scripts/presentation/battle/fx.gd")
const Synth = preload("res://addons/hatchery/audio/synth.gd")

const TONE := Color("ffb03a")
const BEAT: float = 0.55

## Drummer -> {ring, paint, voice}.
var _drums: Dictionary = {}
var _clock: float = 0.0
static var _stream: AudioStream


func show_state(sim: RefCounted, blend: float, delta: float) -> void:
	var before: int = int(_clock / BEAT)
	_clock += delta
	var struck: bool = int(_clock / BEAT) != before
	for one: Trooper in _drums.keys():
		if not Ranks.beating(sim, one) or not sim.outcome.is_empty():
			_drums[one].ring.queue_free()
			_drums.erase(one)
	if not sim.outcome.is_empty():
		return
	for one: Trooper in sim.troops:
		if one.kind != Trooper.DRUMMER or not Ranks.beating(sim, one):
			continue
		if not _drums.has(one):
			_drums[one] = _start(float(sim.rules.drum.radius))
		var drum: Dictionary = _drums[one]
		var at: Vector2 = one.prev.lerp(one.pos, blend)
		drum.ring.position = Vector3(at.x, 0.06, at.y)
		var share: float = fmod(_clock, BEAT) / BEAT
		drum.paint.set_shader_parameter("wave", 0.25 + 0.75 * sqrt(share))
		drum.paint.set_shader_parameter("alpha", 0.5 * (1.0 - share) + 0.08)
		if struck:
			drum.voice.pitch_scale = 1.0 if int(_clock / BEAT) % 4 else 0.84
			drum.voice.play()


func _start(radius: float) -> Dictionary:
	var ring := Node3D.new()
	add_child(ring)
	var wave: ShaderMaterial = Fx._paint(Fx.DECAL, {"tone": TONE})
	# A steady edge, and the wave that runs out to it.
	for part: Array in [[Fx.sector(radius - 0.22, radius, 360.0), Fx._paint(Fx.DECAL, {"tone": TONE, "fill": 1.0, "alpha": 0.8})], [Fx.sector(0.0, 1.0, 360.0), wave]]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = part[1]
		# The wave is drawn on a disc one metre out.
		node.scale = Vector3(radius, 1.0, radius) if part[1] == wave else Vector3.ONE
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.add_child(node)
	var voice := AudioStreamPlayer3D.new()
	if _stream == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		_stream = Synth.tone(rng, [[74.0, 0.9], [111.0, 0.45], [205.0, 0.15]], 0.5, 0.1, 8.0)
	voice.stream = _stream
	voice.bus = &"Effects"
	voice.volume_db = -2.0
	voice.unit_size = 14.0
	voice.max_distance = 60.0
	voice.position.y = 1.2
	ring.add_child(voice)
	return {"ring": ring, "paint": wave, "voice": voice}
