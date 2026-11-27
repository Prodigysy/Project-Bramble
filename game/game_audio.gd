extends Node

const BUSES: Array[StringName] = [&"Master", &"Music"]
const SETTINGS_KEYS: Array[String] = ["master", "music"]
const MENU_TRACK: String = "res://art/audio/throne-hall.ogg"

var levels: PackedFloat32Array = PackedFloat32Array([0.55, 0.40])
var music: AudioStreamPlayer = AudioStreamPlayer.new()
var music_fade: Tween
var menu_music_enabled: bool = false


func _ready() -> void:
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for index: int in BUSES.size():
		set_level(index, levels[index])

	var theme: AudioStreamOggVorbis = _load_theme()
	if theme != null:
		theme.loop = true
	music.stream = theme
	music.bus = &"Music"
	add_child(music)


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


func _load_theme() -> AudioStreamOggVorbis:
	if ResourceLoader.exists(MENU_TRACK, "AudioStreamOggVorbis"):
		var stream: AudioStreamOggVorbis = load(MENU_TRACK) as AudioStreamOggVorbis
		if stream != null:
			return stream
	if not FileAccess.file_exists(MENU_TRACK):
		return null
	return AudioStreamOggVorbis.load_from_file(MENU_TRACK)
