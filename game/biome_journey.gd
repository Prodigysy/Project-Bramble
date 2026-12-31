extends RefCounted

const Growth = preload("res://game/run_progression.gd")
const Map = preload("res://game/wake_map.gd")
const MAPS: int = 3
const MAX_SEED: int = 2147483646
enum Path { POWER, TEMPO, ARMOR }
const UNLOCKS: Array[int] = [3, 7, 12]
const STATS: Array[String] = ["Урон", "Откат атаки и рывка", "Получаемый урон"]
const TRAITS: Array[String] = ["Раскол", "Режущий след", "Панцирь"]
const RUPTURE_DAMAGE: Array[float] = [0.0, 74.0, 106.0, 143.0]
const TRAIL_DAMAGE: Array[float] = [0.0, 110.0, 167.0, 228.0]
const SHIELD_TIME: Array[float] = [0.0, 9.0, 7.0, 5.0]
const SHIELD_REDUCTION: float = 0.60
const RUPTURE_INTERVAL: float = 2.0
const MASTERIES: Array[String] = ["Натиск", "Темп", "Закалка"]

var run_seed: int = 0
var region: int = -1
var leg: int = 0
var completed: int = 0
var skip_first: int = -1
var cargo: int = 0
var crossroads: bool = true
var ranks: PackedInt32Array = PackedInt32Array([0, 0, 0])


func start(roll: int, skip: int = -1) -> void:
	skip_first = skip if skip >= 0 and skip < Map.TITLES.size() else -1
	cargo = 0
	run_seed = clampi(roll, 1, MAX_SEED)
	region = -1
	leg = 0
	completed = 0
	crossroads = true
	ranks.fill(0)


func options() -> PackedInt32Array:
	var choices: PackedInt32Array = PackedInt32Array()
	for id: int in Map.TITLES.size():
		if id != (region if region >= 0 else skip_first):
			choices.append(id)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash([run_seed, completed, region])
	var first: int = dice.randi_range(0, choices.size() - 1)
	var next: int = (first + dice.randi_range(1, choices.size() - 1)) % choices.size()
	return PackedInt32Array([choices[first], choices[next]])


func choose(index: int) -> void:
	if not crossroads or index not in [0, 1]:
		return
	region = options()[index]
	skip_first = -1
	cargo = 0
	leg = 1
	crossroads = false


func advance(treasure: bool = false) -> void:
	if crossroads:
		return
	cargo += 2 if treasure else 1
	if leg < MAPS:
		leg += 1
	else:
		completed += 1
		crossroads = true


func depth() -> int:
	return completed * MAPS + (0 if crossroads else leg)


func map_seed() -> int:
	return 1 + hash([run_seed, region, depth()]) % MAX_SEED


func level_limit() -> int:
	return Growth.biome_limit(depth())


func life_scale() -> float:
	var steps: int = clampi(depth() - 1, 0, Growth.LAST_GROWTH_MAP - 1)
	return 1.0 + 0.075 * mini(steps, Growth.FAST_MAPS) + 0.032 * maxi(0, steps - Growth.FAST_MAPS)


func danger_scale() -> float:
	var steps: int = clampi(depth() - 1, 0, Growth.LAST_GROWTH_MAP - 1)
	var middle: int = clampi(steps - Growth.FAST_MAPS, 0, 15)
	return 1.0 + 0.022 * mini(steps, Growth.FAST_MAPS) + 0.038 * middle + 0.010 * maxi(0, steps - Growth.FAST_MAPS - 15)


func pressure() -> int:
	return int(completed >= 1) + int(completed >= 3) + int(completed >= 6)


func power(rank: int) -> float:
	return 0.05 * mini(rank, 10) + 0.025 * maxi(0, rank - 10)


func tempo(rank: int) -> float:
	return 0.48 * rank / (rank + 11.0)


func armor(rank: int) -> float:
	return 0.56 * rank / (rank + 12.0)


func allocated() -> int:
	var points: int = 0
	for rank: int in ranks:
		points += rank
	return points


func grade(index: int, increase: int = 0) -> int:
	var rank: int = ranks[index] + increase
	return int(rank >= UNLOCKS[0]) + int(rank >= UNLOCKS[1]) + int(rank >= UNLOCKS[2])


func trait_text(index: int, tier: int) -> String:
	match index:
		Path.POWER:
			return "Три удара по одной цели вызывают взрыв на %d урона. Раз в %d с." % [int(RUPTURE_DAMAGE[tier]), int(RUPTURE_INTERVAL)]
		Path.TEMPO:
			return "Рывок оставляет след. Он наносит %d урона и замедляет мелких врагов." % int(TRAIL_DAMAGE[tier])
	return "После %d с без урона следующий удар по герою слабее на %d%%." % [int(SHIELD_TIME[tier]), roundi(SHIELD_REDUCTION * 100.0)]


func modifier(index: int, increase: int = 0) -> String:
	var value: float = percent(index, increase)
	if value <= 0.0:
		return "0%"
	var number: String = ("%.2f" % value).trim_suffix("0").trim_suffix(".0") if ranks[index] > 45 else ("%.1f" % value).trim_suffix(".0")
	number = number.replace(".", ",")
	return ("+" if index == Path.POWER else "−") + number + "%"


func change(index: int) -> String:
	return "%s   %s → %s" % [STATS[index], modifier(index), modifier(index, 1)]


func details() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for i: int in MASTERIES.size():
		if ranks[i] < 1:
			continue
		var tier: int = grade(i)
		lines.append("%s %d  ·  %s %s" % [MASTERIES[i], ranks[i], STATS[i], modifier(i)])
		if tier > 0:
			lines.append("%s. %s" % [TRAITS[i], trait_text(i, tier)])
		if tier < UNLOCKS.size():
			lines.append("Ранг %d  ·  %s" % [UNLOCKS[tier], TRAITS[i] if tier == 0 else "Усиление приёма"])
	return "\n".join(lines)


func percent(index: int, increase: int = 0) -> float:
	var rank: int = ranks[index] + increase
	match index:
		Path.POWER:
			return power(rank) * 100.0
		Path.TEMPO:
			return tempo(rank) * 100.0
	return armor(rank) * 100.0


func summary() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for i: int in MASTERIES.size():
		if ranks[i] > 0:
			lines.append("%s %d" % [MASTERIES[i], ranks[i]])
	return "  ·  ".join(lines)


func snapshot() -> Dictionary:
	return {
		"seed": run_seed, "region": region, "leg": leg, "completed": completed,
		"crossroads": crossroads, "ranks": ranks.duplicate(),
		"cargo": cargo, "skip_first": skip_first,
	}


func restore(data: Variant, expected_region: int, level: int) -> bool:
	if not data is Dictionary or not data.get("crossroads") is bool:
		return false
	for key: String in ["seed", "region", "leg", "completed"]:
		if not data.get(key) is int:
			return false
	if data.seed < 1 or data.seed > MAX_SEED or data.region != expected_region or data.completed < 0 or data.completed > 1000000:
		return false
	if expected_region == -1:
		if data.leg != 0 or data.completed != 0 or not data.crossroads:
			return false
	elif data.leg < 1 or data.leg > MAPS or (data.crossroads and (data.leg != MAPS or data.completed == 0)):
		return false
	var pending: Variant = data.get("cargo", 0)
	var avoid: Variant = data.get("skip_first", -1)
	if not pending is int or pending < 0 or pending > (0 if data.crossroads else (data.leg - 1) * 2):
		return false
	if not avoid is int or avoid < -1 or avoid >= Map.TITLES.size() or (expected_region >= 0 and avoid != -1):
		return false
	var saved: Variant = data.get("ranks")
	if not saved is PackedInt32Array or saved.size() != MASTERIES.size():
		return false
	var total: int = 0
	for rank: int in saved:
		if rank < 0:
			return false
		total += rank
	cargo = pending
	skip_first = avoid
	run_seed = data.seed
	region = expected_region
	leg = data.leg
	completed = data.completed
	crossroads = data.crossroads
	ranks = saved.duplicate()
	if level > level_limit() or total > maxi(0, level - Growth.LEVEL_CAP):
		return false
	return true
