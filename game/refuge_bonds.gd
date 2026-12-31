extends RefCounted

enum Step { POPPY, FAN, BELLS }

const GIFTS: Array[String] = ["Соляная роза", "Перо из стекла", "Звёздная нить"]
const MOVES: Array[String] = ["Алый след", "Шёлковый заслон", "Перезвон"]
const COST: Array[int] = [1, 3]
const MAX_LESSON: int = 3
const MAX_SEED: int = 2147483646
const LIMIT: int = 999999

var gifts: PackedInt32Array = PackedInt32Array([0, 0, 0])
var favor: PackedInt32Array = PackedInt32Array([0, 0, 0])
var lessons: PackedInt32Array = PackedInt32Array([0, 0, 0])
var active: int = -1
var inspired: bool = false
var offer_seed: int = 0
var lost_region: int = -1


func snapshot() -> Dictionary:
	return {
		"gifts": gifts.duplicate(), "favor": favor.duplicate(), "lessons": lessons.duplicate(),
		"active": active, "inspired": inspired, "offer_seed": offer_seed, "lost_region": lost_region,
	}


func restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key: String in ["gifts", "favor", "lessons"]:
		if not data.get(key) is PackedInt32Array or data[key].size() != GIFTS.size():
			return false
	for i: int in GIFTS.size():
		if data.gifts[i] < 0 or data.gifts[i] > LIMIT or data.favor[i] < 0 or data.favor[i] > COST.size():
			return false
		if data.lessons[i] < 0 or data.lessons[i] > data.favor[i] + 1:
			return false
	for key: String in ["active", "offer_seed", "lost_region"]:
		if not data.get(key) is int:
			return false
	if data.active < -1 or data.active >= GIFTS.size() or (data.active >= 0 and data.lessons[data.active] == 0):
		return false
	if not data.get("inspired") is bool or data.offer_seed < 0 or data.offer_seed > MAX_SEED:
		return false
	if data.lost_region < -1 or data.lost_region >= GIFTS.size() or (data.lost_region == -1) != (data.offer_seed == 0):
		return false
	gifts = data.gifts.duplicate()
	favor = data.favor.duplicate()
	lessons = data.lessons.duplicate()
	active = data.active
	inspired = data.inspired
	offer_seed = data.offer_seed
	lost_region = data.lost_region
	return true


func next_lesson(index: int) -> int:
	return mini(lessons[index] + 1, favor[index] + 1)


func offer(index: int) -> bool:
	if index < 0 or index >= GIFTS.size() or favor[index] >= COST.size():
		return false
	var price: int = COST[favor[index]]
	if gifts[index] < price or lessons[index] <= favor[index]:
		return false
	gifts[index] -= price
	favor[index] += 1
	return true


func learn(index: int, lesson: int) -> bool:
	if index < 0 or index >= GIFTS.size() or lesson != next_lesson(index):
		return false
	lessons[index] = lesson
	active = index
	inspired = true
	return true


func equip(index: int) -> bool:
	if index < -1 or index >= GIFTS.size() or (index >= 0 and lessons[index] == 0):
		return false
	active = index
	return true


func reroll(region: int, seed_value: int) -> void:
	lost_region = region
	offer_seed = seed_value


func receive(region: int, count: int) -> void:
	gifts[region] = mini(LIMIT, gifts[region] + count)
	lost_region = -1
	offer_seed = 0


func preparation() -> String:
	if active < 0:
		return ""
	return "%s   ·   %s%s" % [MOVES[active], ["I", "II", "III"][lessons[active] - 1], "   ·   Вдохновение" if inspired else ""]
