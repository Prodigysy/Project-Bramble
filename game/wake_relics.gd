extends RefCounted

enum Gift { FATHOM, KNOT, CINDER, QUENCH, MIDNIGHT, SHELTER }

const TITLES: Array[String] = [
	"Глубинный зуб", "Узел спасателя",
	"Дыхание горна", "Закалённое стекло",
	"Полночное перо", "Тихая заводь",
]
const EFFECTS: Array[String] = [
	"После рывка или способности героя весь урон растёт на 32% на 3 секунды.",
	"Первое попадание каждые 15 секунд не наносит урона. Щит действует 0,7 секунды.",
	"По врагам, у которых меньше половины здоровья, ты наносишь на 29% больше урона.",
	"Урон от каждого попадания снижается на 17%. Действует и против боссов.",
	"Пока у тебя больше половины здоровья, весь урон растёт на 23%.",
	"Рывок или способность героя восстанавливается на 26% быстрее.",
]

var gifts: PackedInt32Array = PackedInt32Array()
var guard: float = 0.0
var empowered: float = 0.0
var surge: float = 0.0
var previous: float = 0.0


func add(region: int, side: int, replace: bool = false) -> void:
	var gift: int = region*2+side
	if region < 0 or region >= 3 or side not in [0, 1]:
		return
	if replace and has_region(region):
		var other: int = gifts.find(region * 2 + 1 - side)
		if other >= 0:
			gifts[other] = gift
			if region == 0:
				empowered = 0.0
				guard = 0.0
		return
	if not has_region(region) and gift>=0 and gift<TITLES.size():
		gifts.append(gift)


func has_region(region: int) -> bool:
	return gifts.has(region*2) or gifts.has(region*2+1)


func damage(ratio: float, hero_ratio: float) -> float:
	var bonus: float = 0.0
	if empowered>0.0:
		bonus += 0.32
	if Gift.CINDER in gifts and ratio < 0.5:
		bonus += 0.29
	if Gift.MIDNIGHT in gifts and hero_ratio>0.5:
		bonus += 0.23
	if surge > 0.0:
		bonus += 0.12
	return 1.0+bonus


func timers() -> PackedFloat64Array:
	return PackedFloat64Array([guard, empowered, surge, previous])


func restore_timers(values: PackedFloat64Array) -> void:
	if values.size() == 4:
		guard = values[0]
		empowered = values[1]
		surge = values[2]
		previous = values[3]


func tick(delta: float, cooldown: float) -> void:
	guard = maxf(0.0,guard-delta)
	empowered = maxf(0.0,empowered-delta)
	surge = maxf(0.0,surge-delta)
	if cooldown > previous+0.1 and Gift.FATHOM in gifts:
		empowered = 3.0
	previous = cooldown


func block() -> bool:
	if Gift.KNOT not in gifts or guard>0.0:
		return false
	guard = 15.0
	return true


func description() -> String:
	var titles: PackedStringArray = PackedStringArray()
	for gift: int in gifts:
		titles.append(TITLES[gift])
	return " · ".join(titles)


static func valid(data: Variant, chapter: int) -> bool:
	if not data is PackedInt32Array or data.size()>chapter:
		return false
	var seen: Array[int] = []
	for n: int in data:
		if n<0 or n>=chapter*2 or (n>>1) in seen:
			return false
		seen.append(n>>1)
	return true
