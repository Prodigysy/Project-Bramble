extends RefCounted

enum Perk {
	VITALITY, RESTORE, STALWART, PAIN, BARK, HUNGER, CHALICE, GUARD, RISE, REBIRTH,
	EDGE, RHYTHM, ASSAULT, EXECUTE, DUEL, ROAR, CLEAVE, LIGHTNING, ARCHER, WAR,
	HASTE, MAGNET, PULL, HARVEST, STRIDE, LEAP, TRACK, MYCELIUM, OAK, WILD,
	TURNS, INSTINCT, CRITICAL, BRINK, REROLL, BANISH, TIME, STAR, VORTEX, CHOICE,
	STUDENT, RESEARCH, RELIC, ANATOMY, SALVAGE, LORE, RAVEN, ASTROLABE, GATE, FORESIGHT,
}

const Heroes = preload("res://game/heroes.gd")
const BRANCHES: Array[String] = ["Кровь", "Ярость", "Природа", "Судьба", "Познание"]
const COLORS: Array[Color] = [Color("ff424c"), Color("ff9226"), Color("b1dc43"), Color("c48aff"), Color("46eee5")]
const LENGTH: int = 24
const SIZE: int = 120
const LIMIT: int = 60
const STONES: Array[int] = [23, 5, 10, 15, 20]
const PATTERN: Array[int] = [0,1,2, 0,1,5,2,3,4,0,6,1,2, 3,4,7,0,1,2,3,8,4,3,9]
const NAMES: Array = [
	["Живица","Заживление","Стойкость","Порог боли","Кора","Волчий голод","Полная чаша","Багряный щит","Несломленность","Второе сердце"],
	["Заточка","Ритм","Натиск","Добивание","Дуэль","Звериный рёв","Раскол","Молния","Верный выстрел","Пламя войны"],
	["Передышка","Притяжение","Быстрый сбор","Жатва","Лёгкий шаг","Прыжок оленя","Хитрый след","Грибница","Древо жизни","Дикий бег"],
	["Каприз судьбы","Предчувствие","Хрупкая грань","На волоске","Второй шанс","Изгнание","Песочные часы","Путеводная звезда","Воронка","Четвёртая грань"],
	["Ученик","Исследователь","Реликвия","Анатомия","Запасы","Знание","Зов ворона","Астролябия","Забытые врата","Предвидение"],
]
const EFFECTS: Array = [
	["+10 к максимальному здоровью.", "+3% к получаемому лечению.", "При полном здоровье входящий урон ниже на 3%.", "При здоровье ниже трети входящий урон ниже на 2%.", "+1 к броне. Удар наносит минимум 1 урона.",
	"Урон выше на 10%, пока у тебя меньше половины здоровья.", "Лечение сильнее на 25%, когда осталось меньше трети здоровья.", "Первый удар в походе наносит вдвое меньше урона.", "После удара неуязвимость длится на 0,15 с дольше.", "Один раз за поход смертельный удар оставляет 30% здоровья и даёт 2 с неуязвимости."],
	["+3% к базовому урону.", "Время между атаками короче на 1%.", "+2% урона по целям с полным здоровьем.", "+2% урона по целям с запасом здоровья ниже 25%.", "+2% урона в радиусе 140 от героя.",
	"Пока рывок на перезарядке, урон выше на 6%.", "Первый удар по цели наносит на 18% больше урона.", "Время между атаками короче на 5%.", "+8% урона на расстоянии свыше 300.", "+18% урона по всем противникам, но герой получает на 10% больше урона."],
	["Перезарядка рывка короче на 3%.", "Радиус сбора опыта больше на 10%.", "Опыт летит к тебе на 10% быстрее.", "Захват Алтаря Жатвы ускорен на 5%.", "Скорость бега выше на 5%.",
	"Рывок перезаряжается на 8% быстрее.", "Получив удар, герой сокращает текущий откат рывка на 0,5 с.", "Лечебные эффекты сильнее на 12%.", "+20 к максимальному здоровью.", "Пока рывок восстанавливается, герой бежит на 15% быстрее и получает на 10% меньше урона."],
	["+1% урона, когда остались замены карт.", "−1% входящего урона, пока здоровье выше половины.", "Критические удары сильнее на 4%.", "+2% урона, если осталось меньше трети здоровья.", "Ещё одна замена общих навыков за забег.",
	"Можно изгнать один общий навык до конца забега.", "Ещё одно изгнание навыка и четвёртая карта на 3-м уровне.", "Ещё одно изгнание навыка.", "Четвёртая карта на уровнях 3 и 6.", "Четыре варианта на каждом выборе общих навыков начиная с 3-го уровня."],
	["+2% опыта до предела уровня.", "После достижения предела уровня +4% к опыту для смолы.", "+1 смола за победу над боссом биома.", "+2% урона по противникам с запасом здоровья выше половины.", "+1 опыта из разбитых бочек.",
	"Получаешь на 5% больше опыта до предела уровня.", "Первые пять стражей лозы или рогачей дают ещё по 1 смоле.", "Дополнительно 3 смолы за захват Алтаря Жатвы.", "Босс биома оставляет ещё одно сердце.", "Навсегда раскрывает свойства мест и бонус к добыче на карте для всех героев. Не требует активной ячейки."],
]
const EYE: int = 119

var owned: PackedInt32Array = []
var builds: Array[PackedInt32Array] = []
var hero: int = 0


func _init() -> void:
	for i: int in Heroes.Kind.size():
		builds.append(PackedInt32Array())


static func parent(id: int) -> int:
	match id % LENGTH:
		0: return -1
		13: return id - 11
		_: return id - 1


static func connected(id: int, active: PackedInt32Array) -> bool:
	return parent(id) == -1 or parent(id) in active or (id % LENGTH == 23 and id - 11 in active)


static func price(id: int) -> Vector2i:
	var pos: int = id % LENGTH
	if pos == 23:
		return Vector2i(105, 5)
	var depth: int = pos - 10 if pos >= 13 else pos
	if pos in STONES:
		return Vector2i(25 + depth * 3, 1 if depth == 5 else 2)
	return Vector2i(6 + depth * 2, int(depth >= 8))


static func valid_set(ids: Variant) -> bool:
	if not ids is PackedInt32Array or ids.size() > SIZE:
		return false
	for i: int in ids.size():
		if ids[i] < 0 or ids[i] >= SIZE or ids.find(ids[i]) != i:
			return false
	return true


static func valid_build(ids: Variant) -> bool:
	if not valid_set(ids) or ids.size() > LIMIT or EYE in ids:
		return false
	for id: int in ids:
		if not connected(id, ids):
			return false
	return true


func reason(id: int) -> String:
	if id < 0 or id >= SIZE:
		return "Выбери узел"
	var active: PackedInt32Array = builds[hero]
	if id == EYE and id in owned:
		return "Открыто для всех героев"
	if id in active:
		var remaining: PackedInt32Array = active.duplicate()
		remaining.remove_at(remaining.find(id))
		return "" if valid_build(remaining) else "Сначала отключи дальние узлы"
	if not connected(id, active):
		return "Активируй путь от центра"
	if active.size() >= LIMIT and id != EYE:
		return "Все 60 ячеек заняты"
	return ""


func toggle(id: int) -> void:
	if id not in owned:
		owned.append(id)
	if id == EYE:
		return
	if id in builds[hero]:
		builds[hero].remove_at(builds[hero].find(id))
	else:
		builds[hero].append(id)


func snapshot() -> Dictionary:
	return {"owned": owned.duplicate(), "hero": hero, "builds": builds.duplicate(true)}


func restore(data: Variant) -> bool:
	if not data is Dictionary or not valid_set(data.get("owned")) or not data.get("hero") is int or data.hero not in Heroes.Kind.values():
		return false
	if not data.get("builds") is Array or data.builds.size() != builds.size():
		return false
	for group: Variant in data.builds:
		if not valid_build(group):
			return false
		for id: int in group:
			if id not in data.owned:
				return false
	builds.assign(data.builds)
	hero = data.hero
	owned = data.owned
	return true
