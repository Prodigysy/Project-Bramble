extends Node

const PRISCILLA: String = "res://art/audio/refuge-witcher/The_Wolven_Storm_Russian.mp3"
const WITCHER_TRACKS: Array[String] = [
	"res://art/audio/refuge-witcher/Kaer_Morhen.mp3",
	"res://art/audio/refuge-witcher/Spikeroog.mp3",
	"res://art/audio/refuge-witcher/The_Fields_of_Ard_Skellig.mp3",
	PRISCILLA,
	"res://art/audio/refuge-witcher/The_Slopes_of_the_Blessure.mp3",
]
const SAVE: String = "user://refuge-records.cfg"

var paths: PackedStringArray = []
var chosen: int = 0
var player: AudioStreamPlayer = AudioStreamPlayer.new()
var active: bool = false
var wants_music: bool = true
var status: String = ""


func _ready() -> void:
	player.bus = &"Music"
	player.volume_db = -10.0
	add_child(player)
	player.finished.connect(_repeat_record)
	for path: String in WITCHER_TRACKS:
		if ResourceLoader.exists(path, "AudioStream") or FileAccess.file_exists(path):
			paths.append(path)
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE) == OK:
		for path: String in config.get_value("records", "paths", PackedStringArray()):
			if FileAccess.file_exists(path) and not paths.has(path):
				paths.append(path)
		chosen = maxi(0, paths.find(str(config.get_value("records", "chosen", ""))))
		wants_music = bool(config.get_value("records", "playing", true))


func record_name(index: int) -> String:
	if index < 0 or index >= paths.size():
		return ""
	var path: String = paths[index]
	return "Волчья буря (песня Присциллы)" if path == PRISCILLA else path.get_file().get_basename().replace("_", " ")


func set_active(open: bool) -> void:
	if active == open:
		return
	active = open
	if not open:
		player.stop()
	elif wants_music:
		_play()


func select_record(index: int) -> bool:
	if index < 0 or index >= paths.size():
		return false
	var stream: AudioStream = _load_track(paths[index])
	if stream == null:
		status = "Пластинку не удалось прочитать."
		return false
	chosen = index
	status = ""
	wants_music = true
	player.stream = stream
	_play()
	_save()
	return true


func add_record(path: String) -> bool:
	var index: int = paths.find(path)
	if index >= 0:
		return select_record(index)
	paths.append(path)
	if select_record(paths.size() - 1):
		return true
	paths.remove_at(paths.size() - 1)
	return false


func toggle_playback() -> void:
	wants_music = not wants_music
	if wants_music:
		if player.playing:
			player.stream_paused = false
		else:
			_play()
	elif player.playing:
		player.stream_paused = true
	_save()


func is_playing() -> bool:
	return player.playing and not player.stream_paused


func _repeat_record() -> void:
	if active and wants_music:
		player.play()


func _play() -> void:
	if not active or paths.is_empty():
		return
	if player.stream == null:
		player.stream = _load_track(paths[chosen])
	if player.stream != null:
		player.stream_paused = false
		player.play()


func _load_track(path: String) -> AudioStream:
	if path.begins_with("res://") and ResourceLoader.exists(path, "AudioStream"):
		return load(path) as AudioStream
	if not FileAccess.file_exists(path):
		return null
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


func _save() -> void:
	var config: ConfigFile = ConfigFile.new()
	var local_paths: PackedStringArray = []
	for path: String in paths:
		if path not in WITCHER_TRACKS:
			local_paths.append(path)
	config.set_value("records", "paths", local_paths)
	config.set_value("records", "chosen", "" if paths.is_empty() else paths[chosen])
	config.set_value("records", "playing", wants_music)
	config.save(SAVE)
