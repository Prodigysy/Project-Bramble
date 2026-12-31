extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Heroes = preload("res://game/heroes.gd")
const ClassBuild = preload("res://game/class_build.gd")
const RunSkills = preload("res://game/run_skills.gd")

const WakeMap = preload("res://game/wake_map.gd")
const WakeRelics = preload("res://game/wake_relics.gd")

const Journey = preload("res://game/biome_journey.gd")

const VERSION: int = 1
const FILE: String = "user://waterworks_checkpoint.cfg"

var path: String
var data: Dictionary = {}
var build: ClassBuild
var skills: RunSkills
var journey: Journey


func _init(file_path: String = FILE) -> void:
	path = file_path


func read() -> bool:
	data.clear()
	build = null
	skills = null
	journey = null
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK or config.get_value("checkpoint", "version", 0) != VERSION:
		return false
	var raw: Variant = config.get_value("checkpoint", "run", {})
	if not raw is Dictionary:
		return false
	var snapshot: Dictionary = raw
	var chapter: Variant = snapshot.get("chapter", "waterworks")
	if not chapter is String:
		return false
	var index: int = WakeMap.CHAPTERS.find(chapter)
	var procedural: bool = snapshot.has("journey")
	if index >= 0:
		if not WakeRelics.valid(snapshot.get("relics"), WakeMap.TITLES.size() if procedural else index):
			return false
	elif chapter not in ["waterworks", "cradle"] or (procedural and chapter != "cradle"):
		return false
	var cap: int = Combat.Growth.BIOME_CAP if procedural else Combat.LEVEL_CAP
	var hero_id: Variant = snapshot.get("hero")
	var hp: Variant = snapshot.get("hp")
	var maximum: Variant = snapshot.get("max_hp")
	var level: Variant = snapshot.get("level")
	var limit: Variant = snapshot.get("level_cap", Combat.Growth.GROVE_LIMIT)
	var checkpoint_id: Variant = snapshot.get("id")
	if not hero_id is int or hero_id not in Heroes.Kind.values() or not level is int or level < 1 or level > cap:
		return false
	if not limit is int or limit < level or limit > cap or not snapshot.get("xp", 0) is int:
		return false
	if not hp is float or not maximum is float or not is_finite(hp) or not is_finite(maximum) or hp <= 0.0 or maximum < hp:
		return false
	if not checkpoint_id is String or checkpoint_id.is_empty():
		return false
	build = _read_build(hero_id, snapshot.get("branches"), snapshot.get("branch_ranks"))
	skills = _read_skills(snapshot.get("skills"), snapshot.get("skill_ranks"), snapshot.get("skill_timers"), snapshot.get("spore_kills"), level)
	if build == null or skills == null:
		return false
	if procedural:
		var candidate: Journey = Journey.new()
		if not candidate.restore(snapshot.journey, index, level) or limit != candidate.level_limit():
			return false
		if chapter == "cradle" and not WakeRelics.valid(snapshot.get("relics"), 0):
			return false
		var timers: Variant = snapshot.get("relic_timers", PackedFloat64Array())
		if not timers is PackedFloat64Array or timers.size() not in [0, 4]:
			return false
		for seconds: float in timers:
			if not is_finite(seconds) or seconds < 0.0 or seconds > 120.0:
				return false
		journey = candidate
	data = snapshot
	return true


func caption() -> String:
	if data.is_empty():
		return ""
	var kind: Heroes.Kind = data["hero"] as Heroes.Kind
	var index: int = wake_region()
	if journey != null and journey.crossroads:
		return "Выбор биома · " + Heroes.profile(kind).name
	if index>=0:
		var short_name: String = ["Гавань","Печи","Архив"][index]
		if journey != null:
			short_name += " %d/3" % journey.leg
		return short_name+" · "+Heroes.profile(kind).name
	return "Колыбель · " + Heroes.profile(kind).name if in_cradle() else "Продолжить · " + Heroes.profile(kind).name


func in_cradle() -> bool:
	return data.get("chapter", "waterworks") == "cradle"


func wake_region() -> int:
	return WakeMap.CHAPTERS.find(data.get("chapter","waterworks"))


func save(game: Combat, chapter: String = "waterworks", relics: PackedInt32Array = PackedInt32Array(), route: Journey = null, relic_timers: PackedFloat64Array = PackedFloat64Array()) -> String:
	var branches: PackedInt32Array = PackedInt32Array()
	var branch_ranks: PackedInt32Array = PackedInt32Array()
	for branch: ClassBuild.Branch in game.class_build.selected:
		branches.append(branch)
		branch_ranks.append(game.class_build.ranks[branch])
	var equipped: PackedInt32Array = PackedInt32Array()
	var skill_ranks: PackedInt32Array = PackedInt32Array()
	for kind: RunSkills.Kind in game.run_skills.slots:
		equipped.append(kind)
		skill_ranks.append(game.run_skills.ranks[kind])
	var checkpoint_id: String = Crypto.new().generate_random_bytes(12).hex_encode()
	var snapshot: Dictionary = {
		"id": checkpoint_id, "chapter": chapter,
		"relics": relics.duplicate(),
		"roots": game.root_run.snapshot(),
		"hero": game.hero,
		"hp": game.hp,
		"max_hp": game.max_hp,
		"level": game.level,
		"xp": game.xp,
		"level_cap": Combat.LEVEL_CAP,
		"drill_rank": game.drill_rank,
		"seal": game.mutated,
		"altar_blessing": game.altar_blessing,
		"auto_aim": game.auto_aim,
		"elapsed": game.time,
		"throne_elapsed": game.throne_time,
		"dash_cooldown": game.dash_cooldown,
		"fire_cooldown": game.fire_cooldown,
		"invulnerable": game.invulnerable,
		"rng_state": game.rng.state,
		"branches": branches,
		"branch_ranks": branch_ranks,
		"skills": equipped,
		"skill_ranks": skill_ranks,
		"skill_timers": PackedFloat64Array([
			game.run_skills.mirror_left, game.run_skills.leech_budget, game.run_skills.chain_left,
			game.run_skills.gale_left, game.run_skills.frost_left,
		]),
		"spore_kills": game.run_skills.spore_kills,
		"damage": game.skill_damage.duplicate(),
	}
	if route != null:
		snapshot.journey = route.snapshot()
		snapshot.relic_timers = relic_timers.duplicate()
		snapshot.level_cap = route.level_limit()
	var config: ConfigFile = ConfigFile.new()
	config.set_value("checkpoint", "version", VERSION)
	config.set_value("checkpoint", "run", snapshot)
	var temporary: String = path + "." + checkpoint_id + ".tmp"
	var result: Error = config.save(temporary)
	if result == OK:
		result = DirAccess.rename_absolute(temporary, path)
	if result != OK:
		DirAccess.remove_absolute(temporary)
		push_warning("Не удалось сохранить забег · %s" % error_string(result))
		return ""
	data = snapshot
	journey = route
	return checkpoint_id


func restore(game: Combat) -> String:
	game.hero = data["hero"] as Heroes.Kind
	game.hero_data = Heroes.profile(game.hero)
	game.root_run.restore(data.get("roots"), str(data["id"]))
	game.hp = float(data["hp"])
	game.max_hp = float(data["max_hp"])
	game.level = int(data["level"])
	var former_limit: int = int(data.get("level_cap", Combat.Growth.GROVE_LIMIT))
	game.xp = maxi(0, int(data.get("xp", 0))) if game.level < former_limit else 0
	game.drill_rank = maxi(0, int(data.get("drill_rank", 0)))
	game.mutated = bool(data.get("seal", false))
	game.altar_blessing = bool(data.get("altar_blessing", false))
	game.auto_aim = bool(data.get("auto_aim", game.auto_aim))
	game.time = maxf(0.0, float(data.get("elapsed", 0.0)))
	game.throne_time = maxf(0.0, float(data.get("throne_elapsed", 0.0)))
	game.dash_cooldown = maxf(0.0, float(data.get("dash_cooldown", 0.0)))
	game.fire_cooldown = maxf(0.0, float(data.get("fire_cooldown", 0.0)))
	game.invulnerable = maxf(0.0, float(data.get("invulnerable", 0.0)))
	game.rng.state = int(data.get("rng_state", game.rng.state))
	game.class_build = build
	game.run_skills = skills
	var damage: Variant = data.get("damage")
	if damage is Dictionary:
		for source: Variant in damage:
			if source is String and (damage[source] is int or damage[source] is float):
				game.skill_damage[source] = float(damage[source])
	game.run_started = true
	game._resume_play()
	return str(data["id"])


func clear_if_current(checkpoint_id: String) -> void:
	if checkpoint_id.is_empty() or not read() or data["id"] != checkpoint_id:
		return
	var result: Error = DirAccess.remove_absolute(path)
	if result != OK:
		push_warning("Не удалось удалить завершённое сохранение: %s" % error_string(result))
	else:
		data.clear()


func _read_build(hero_id: int, branches: Variant, ranks: Variant) -> ClassBuild:
	if not branches is PackedInt32Array or not ranks is PackedInt32Array or branches.size() != ranks.size() or branches.size() > 2:
		return null
	var reconstructed: ClassBuild = ClassBuild.new()
	for index: int in branches.size():
		if branches[index] not in ClassBuild.branches(hero_id) or branches.find(branches[index]) != index or ranks[index] < 1 or ranks[index] > ClassBuild.MAX_RANK:
			return null
		if not reconstructed.add_rank(hero_id, branches[index] as ClassBuild.Branch):
			return null
	for index: int in branches.size():
		for rank: int in range(1, ranks[index]):
			if not reconstructed.add_rank(hero_id, branches[index] as ClassBuild.Branch):
				return null
	return reconstructed


func _read_skills(slots: Variant, ranks: Variant, timers: Variant, kills: Variant, level: int) -> RunSkills:
	var reconstructed: RunSkills = RunSkills.new()
	reconstructed.set_level(level)
	if not slots is PackedInt32Array or not ranks is PackedInt32Array or slots.size() != ranks.size() or slots.size() > reconstructed.capacity:
		return null
	if not timers is PackedFloat64Array or timers.size() != 5 or not kills is int:
		return null
	for timer: float in timers:
		if not is_finite(timer) or timer < 0.0:
			return null
	for index: int in slots.size():
		if slots[index] not in RunSkills.Kind.values() or slots.find(slots[index]) != index or ranks[index] < 1 or ranks[index] > reconstructed.rank_limit:
			return null
		for rank: int in ranks[index]:
			if not reconstructed.select(slots[index] as RunSkills.Kind):
				return null
	reconstructed.mirror_left = timers[0]
	reconstructed.leech_budget = timers[1]
	reconstructed.chain_left = timers[2]
	reconstructed.gale_left = timers[3]
	reconstructed.frost_left = timers[4]
	reconstructed.spore_kills = clampi(kills, 0, RunSkills.SPORE_KILLS)
	return reconstructed
