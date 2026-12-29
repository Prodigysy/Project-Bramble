extends RefCounted

const Skills = preload("res://game/run_skills.gd")
const LIMIT: int = 5
const PATH: String = "user://run_history.cfg"


class Record:
	var won: bool = false
	var reason: String = ""
	var hero: String = ""
	var specialization: String = ""
	var level: int = 0
	var skills: Dictionary[int, int] = {}
	var elapsed: int = 0
	var reached: String = ""
	var reward: Vector2i = Vector2i.ZERO
	var reward_pending: bool = false
	var date: String = ""
	var build: PackedStringArray = []
	var damage: Dictionary[String, float] = {}

	func hero_title() -> String:
		return "%s  ·  Ур. %d" % [hero, level] if level > 0 else hero


var runs: Array[Record] = []
var storage_path: String


func _init(file_path: String = PATH) -> void:
	storage_path = file_path


func load_runs() -> void:
	runs.clear()
	var config: ConfigFile = ConfigFile.new()
	if config.load(storage_path) != OK:
		return
	for index: int in LIMIT:
		var slot: String = str(index)
		if not config.has_section_key("runs", slot):
			continue
		var data: Variant = config.get_value("runs", slot)
		if data is Dictionary:
			var record: Record = _decode(data)
			if not record.hero.is_empty():
				runs.append(record)


func add(record: Record) -> void:
	runs.push_front(record)
	if runs.size() > LIMIT:
		runs.resize(LIMIT)
	var config: ConfigFile = ConfigFile.new()
	for index: int in runs.size():
		var saved: Record = runs[index]
		config.set_value("runs", str(index), {
			"won": saved.won, "reason": saved.reason, "hero": saved.hero,
			"specialization": saved.specialization, "elapsed": saved.elapsed,
			"level": saved.level, "skills": PackedInt32Array(saved.skills.keys()),
			"skill_ranks": PackedInt32Array(saved.skills.values()),
			"reached": saved.reached, "date": saved.date, "build": saved.build, "damage": saved.damage,
			"reward": saved.reward, "reward_pending": saved.reward_pending,
		})
	var result: Error = config.save(storage_path)
	if result != OK:
		push_warning("Не удалось сохранить историю забегов: %s" % error_string(result))


func _decode(data: Dictionary) -> Record:
	var record: Record = Record.new()
	record.won = bool(data.get("won", false))
	record.reason = str(data.get("reason", ""))
	record.hero = str(data.get("hero", ""))
	record.specialization = str(data.get("specialization", ""))
	var level: Variant = data.get("level")
	if level is int and level > 0 and level <= Skills.Growth.LEVEL_CAP:
		record.level = level
		var skills: Variant = data.get("skills")
		var ranks: Variant = data.get("skill_ranks")
		if skills is PackedInt32Array and ranks is PackedInt32Array and skills.size() == ranks.size() and skills.size() <= Skills.Growth.slots(level):
			for index: int in skills.size():
				var kind: int = skills[index]
				var rank: int = ranks[index]
				if kind in Skills.Kind.values() and rank > 0 and rank <= Skills.Growth.rank_limit(level):
					record.skills[kind] = rank
	record.elapsed = int(data.get("elapsed", 0))
	record.reached = str(data.get("reached", ""))
	var reward: Variant = data.get("reward")
	if reward is Vector2i:
		record.reward = reward
	record.reward_pending = data.get("reward_pending", false) == true
	record.date = str(data.get("date", ""))
	var build: Variant = data.get("build")
	if build is PackedStringArray:
		record.build = build
	var damage: Variant = data.get("damage")
	if damage is Dictionary:
		for skill: Variant in damage:
			var amount: Variant = damage[skill]
			if skill is String and (amount is float or amount is int):
				record.damage[skill] = float(amount)
	return record
