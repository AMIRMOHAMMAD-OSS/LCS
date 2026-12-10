extends Node

# All sounds are synthesized locally. Separate voice pools let volume controls
# affect playing notes, and keep short interface cues clear of the score.
const SAMPLE_RATE := 16000
const SCORE := [50, 57, 62, 0, 64, 57, 0, 54, 47, 54, 59, 0, 62, 54, 0, 57,
	43, 50, 55, 0, 59, 55, 0, 54, 45, 52, 57, 0, 61, 57, 0, 0]
const BEAT_SECONDS := 0.68

var _music_voices: Array[AudioStreamPlayer] = []
var _effect_voices: Array[AudioStreamPlayer] = []
var _notes: Dictionary = {}
var _cues: Dictionary = {}
var _beat := 0
var _until_beat := 0.5
var _music_index := 0
var _effect_index := 0

func _ready() -> void:
	for i in range(4):
		_music_voices.append(_voice())
		_effect_voices.append(_voice())
	_cues = {
		"tap": _tone(430.0, 0.11, true),
		"buy": _tone(590.0, 0.32, true),
		"reward": _tone(784.0, 0.68, true),
		"open": _tone(349.2, 0.14, false),
		"close": _tone(293.7, 0.14, false),
		"error": _tone(196.0, 0.17, false)
	}
	Workshop.options_changed.connect(_apply_mix)
	_apply_mix()

func _voice() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player

func _apply_mix() -> void:
	for player in _music_voices:
		player.volume_db = _volume_db(float(Workshop.options.get("music_volume", 0.45)), -12.0)
		if not bool(Workshop.options.get("music_enabled", true)):
			player.stop()
	for player in _effect_voices:
		player.volume_db = _volume_db(float(Workshop.options.get("sfx_volume", 0.65)), -5.0)
		if not bool(Workshop.options.get("sfx_enabled", true)):
			player.stop()

func _volume_db(volume: float, trim_db: float) -> float:
	if volume <= 0.0:
		return -80.0
	return linear_to_db(volume) + trim_db

func _process(delta: float) -> void:
	if not bool(Workshop.options.get("music_enabled", true)) or float(Workshop.options.get("music_volume", 0.45)) <= 0.0:
		return
	_until_beat -= delta
	if _until_beat > 0.0:
		return
	_until_beat = BEAT_SECONDS
	var midi: int = SCORE[_beat]
	_beat = (_beat + 1) % SCORE.size()
	if midi == 0:
		return
	if not _notes.has(midi):
		var hz := 440.0 * pow(2.0, float(midi - 69) / 12.0)
		_notes[midi] = _tone(hz, 1.65, false)
	var voice := _music_voices[_music_index]
	_music_index = (_music_index + 1) % _music_voices.size()
	voice.stream = _notes[midi]
	voice.play()

func play_cue(kind: String) -> void:
	if bool(Workshop.options.get("vibration", true)) and OS.has_feature("mobile"):
		if kind == "tap" or kind == "buy" or kind == "reward":
			Input.vibrate_handheld(12 if kind == "tap" else 24)
	if not bool(Workshop.options.get("sfx_enabled", true)) or float(Workshop.options.get("sfx_volume", 0.65)) <= 0.0:
		return
	if not _cues.has(kind) or _effect_voices.is_empty():
		return
	var player := _effect_voices[_effect_index]
	_effect_index = (_effect_index + 1) % _effect_voices.size()
	player.stream = _cues[kind]
	player.play()

func _tone(hz: float, seconds: float, bright: bool) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * seconds)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var attack := 0.004 if bright else 0.035
	for index in range(count):
		var t := float(index) / float(SAMPLE_RATE)
		var phase := TAU * hz * t
		var envelope := minf(1.0, t / attack) * exp(-4.3 * t / seconds)
		envelope *= clampf((seconds - t) / 0.035, 0.0, 1.0)
		var fundamental := sin(phase)
		var harmonic := sin(phase * 2.0) * (0.25 if bright else 0.09)
		if bright:
			harmonic += 0.12 * sin(phase * 3.0) * exp(-12.0 * t)
		bytes.encode_s16(index * 2, int(23000.0 * envelope * (fundamental + harmonic)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
