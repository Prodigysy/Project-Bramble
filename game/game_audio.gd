extends Node

enum Cue {
	GLAIVE_SWING, GLAIVE_HIT, DART_SHOT, DART_HIT, DART_CRITICAL,
	FLASK_BREAK, ACID_TICK, DANGER_CHARGE, PLAYER_HURT, MENU_CONFIRM,
}

const BUSES: Array[StringName] = [&"Master", &"Music", &"SFX"]
const SETTINGS_KEYS: Array[String] = ["master", "music", "sfx"]
const MENU_TRACK: String = "res://art/audio/throne-hall.ogg"
const FILES: Array[String] = [
	"res://art/audio/sfx/glaive-swing.wav",
	"res://art/audio/sfx/glaive-hit.wav",
	"res://art/audio/sfx/dart-shot.wav",
	"res://art/audio/sfx/dart-hit.wav",
	"res://art/audio/sfx/dart-critical.wav",
	"res://art/audio/sfx/flask-break.wav",
	"res://art/audio/sfx/acid-tick.wav",
	"res://art/audio/sfx/danger-charge.wav",
	"res://art/audio/sfx/player-hurt.wav",
	"res://art/audio/sfx/menu-confirm.wav",
]
const COOLDOWNS_MS: Array[int] = [130, 110, 90, 115, 155, 165, 460, 480, 180, 75]
const PRIORITIES: Array[int] = [1, 0, 1, 0, 1, 1, 0, 2, 2, 1]
const VOICE_COUNT: int = 8

var levels: PackedFloat32Array = PackedFloat32Array([0.55, 0.40, 0.50])
var music: AudioStreamPlayer = AudioStreamPlayer.new()
var music_fade: Tween
var menu_music_enabled: bool = false
var samples: Array[AudioStream] = []
var voices: Array[AudioStreamPlayer] = []
var voice_priorities: PackedInt32Array = []
var next_play: PackedInt64Array = []
var pitch_random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for index: int in BUSES.size():
		set_level(index, levels[index])

	var theme: AudioStreamOggVorbis = _load_stream(MENU_TRACK) as AudioStreamOggVorbis
	if theme != null:
		theme.loop = true
	music.stream = theme
	music.bus = &"Music"
	add_child(music)

	for path: String in FILES:
		samples.append(_load_stream(path))
	next_play.resize(FILES.size())
	voice_priorities.resize(VOICE_COUNT)
	for index: int in VOICE_COUNT:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = &"SFX"
		voice.volume_db = -6.0
		add_child(voice)
		voices.append(voice)


func set_level(channel: int, volume: float) -> void:
	var level: float = clampf(volume, 0.0, 1.0)
	levels[channel] = level
	var bus: int = AudioServer.get_bus_index(BUSES[channel])
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(level, 0.001)))
	AudioServer.set_bus_mute(bus, is_zero_approx(level))


func set_menu_music(enabled: bool) -> void:
	if menu_music_enabled == enabled or music.stream == null:
		return
	menu_music_enabled = enabled
	if music_fade != null and music_fade.is_valid():
		music_fade.kill()
	if enabled and not music.playing:
		music.volume_db = -37.0
		music.play()
	music_fade = create_tween()
	music_fade.tween_property(music, "volume_db", -2.0 if enabled else -40.0, 0.75 if enabled else 0.52)
	if not enabled:
		music_fade.tween_callback(music.stop)


func play(cue: Cue, pitch: float = 1.0) -> void:
	var now: int = Time.get_ticks_msec()
	var sample: AudioStream = samples[cue]
	if sample == null or now < next_play[cue]:
		return
	var priority: int = PRIORITIES[cue]
	var slot: int = _voice_slot(priority)
	if slot == -1:
		return
	var voice: AudioStreamPlayer = voices[slot]
	voice.stream = sample
	voice.pitch_scale = pitch * pitch_random.randf_range(0.95, 1.05)
	voice.play()
	voice_priorities[slot] = priority
	next_play[cue] = now + COOLDOWNS_MS[cue]


func _voice_slot(priority: int) -> int:
	var fallback: int = -1
	var lowest_priority: int = priority
	for index: int in voices.size():
		if not voices[index].playing:
			return index
		if voice_priorities[index] < lowest_priority:
			lowest_priority = voice_priorities[index]
			fallback = index
	return fallback


func _load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path, "AudioStream"):
		var stream: AudioStream = load(path) as AudioStream
		if stream != null:
			return stream
	if not FileAccess.file_exists(path):
		return null
	if path.ends_with(".ogg"):
		return AudioStreamOggVorbis.load_from_file(path)
	return AudioStreamWAV.load_from_file(path)
