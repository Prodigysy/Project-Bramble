extends RefCounted

const SAVE: String = "user://refuge.cfg"

var path: String
var shard_found: bool = false
var amulet_trace: bool = false


func _init(save_path: String = SAVE) -> void:
	path = save_path


func load_state() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK:
		return
	shard_found = config.get_value("evidence", "shard", false) == true
	amulet_trace = shard_found and config.get_value("evidence", "amulet_trace", false) == true


func find_shard() -> bool:
	if shard_found:
		return false
	shard_found = true
	_save()
	return true


func reveal_amulet_trace() -> void:
	if shard_found and not amulet_trace:
		amulet_trace = true
		_save()


func _save() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("evidence", "shard", shard_found)
	config.set_value("evidence", "amulet_trace", amulet_trace)
	var pending: String = path + ".tmp"
	var result: Error = config.save(pending)
	if result == OK:
		result = DirAccess.rename_absolute(pending, path)
	if result != OK:
		push_warning("Не удалось сохранить улики Убежища: " + error_string(result))
