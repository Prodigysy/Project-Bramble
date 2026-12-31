extends RefCounted

const SAVE: String = "user://refuge.cfg"
const Heroes = preload("res://game/heroes.gd")
const STARTING_ROSTER: Array[Heroes.Kind] = [
	Heroes.Kind.VESPER, Heroes.Kind.GARRUK, Heroes.Kind.MIRA,
	Heroes.Kind.LON, Heroes.Kind.SWORDSMAN, Heroes.Kind.ASSASSIN,
]

var path: String
var shard_found: bool = false
var amulet_trace: bool = false
var reagent: bool = false
var ending: String = ""
var biomes_open: bool = false
var unlocked_heroes: Array[Heroes.Kind] = STARTING_ROSTER.duplicate()


func _init(save_path: String = SAVE) -> void:
	path = save_path


func load_state() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK:
		return
	shard_found = config.get_value("evidence", "shard", false) == true
	amulet_trace = shard_found and config.get_value("evidence", "amulet_trace", false) == true
	reagent = config.get_value("evidence", "reagent", false) == true
	var result: Variant = config.get_value("evidence", "ending", "")
	ending = result if result in ["command", "refuse"] else ""
	biomes_open = not ending.is_empty() or config.get_value("evidence", "biomes", false) == true
	unlocked_heroes = STARTING_ROSTER.duplicate()
	for kind: int in config.get_value("roster", "unlocked", PackedInt32Array()):
		if kind >= 0 and kind < Heroes.profiles.size() and not unlocked_heroes.has(kind):
			unlocked_heroes.append(kind as Heroes.Kind)


func unlock_hero(kind: Heroes.Kind) -> bool:
	if unlocked_heroes.has(kind) or kind < 0 or kind >= Heroes.profiles.size():
		return false
	unlocked_heroes.append(kind)
	_save()
	return true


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


func recover_reagent() -> void:
	if not reagent:
		reagent = true
		_save()


func unlock_biomes() -> void:
	if not biomes_open:
		biomes_open = true
		_save()


func complete_story(take_command: bool) -> void:
	biomes_open = true
	reagent = true
	ending = "command" if take_command else "refuse"
	_save()


func _save() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("evidence", "shard", shard_found)
	config.set_value("evidence", "amulet_trace", amulet_trace)
	config.set_value("evidence", "reagent", reagent)
	config.set_value("evidence", "ending", ending)
	config.set_value("evidence", "biomes", biomes_open)
	config.set_value("roster", "unlocked", PackedInt32Array(unlocked_heroes))
	var pending: String = path + ".tmp"
	var result: Error = config.save(pending)
	if result == OK:
		result = DirAccess.rename_absolute(pending, path)
	if result != OK:
		push_warning("Не удалось сохранить улики Убежища: " + error_string(result))
