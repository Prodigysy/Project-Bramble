extends RefCounted

enum Kind { TRAIL, MIRROR, SPORES, DUEL, LEECH, CHAIN, ORBIT, RETORT, MINE, ANCHOR, GALE, TEMPO, MAGNET, STEP, SUNDER }

const TRAIL_TIMES: Array[float] = [0.0, 1.5, 2.2]
const MIRROR_TIMES: Array[float] = [0.0, 18.0, 13.0]
const SPORE_TIMES: Array[float] = [0.0, 12.0, 9.0]
const DUEL_BONUSES: Array[float] = [0.0, 0.12, 0.20]
const LEECH_RATES: Array[float] = [0.0, 0.03, 0.05]
const LEECH_LIMITS: Array[float] = [0.0, 4.0, 6.0]
const DUEL_RADIUS: float = 140.0
const TRAIL_DAMAGE: float = 38.0
const SPORE_DAMAGE: float = 55.0
const SPORE_RADIUS: float = 70.0
const LEECH_CHANCE: float = 0.15
const CHAIN_TARGETS: Array[int] = [0, 1, 2]
const CHAIN_COOLDOWN: float = 3.0
const CHAIN_DAMAGE: float = 44.0
const CHAIN_RANGE: float = 155.0
const ORBIT_DAMAGE: Array[float] = [0.0, 48.0, 74.0]
const ORBIT_RADIUS: float = 56.0
const ORBIT_CONTACT: float = 26.0
const RETORT_RADIUS: Array[float] = [0.0, 95.0, 125.0]
const RETORT_DAMAGE: float = 75.0
const MINE_RADIUS: Array[float] = [0.0, 84.0, 105.0]
const MINE_DAMAGE: float = 105.0
const MINE_ARM: float = 0.6
const ANCHOR_BONUS: Array[float] = [0.0, 0.18, 0.28]
const ANCHOR_TIME: float = 0.65
const GALE_BONUS: Array[float] = [0.0, 0.12, 0.20]
const GALE_TIME: float = 1.5
const TEMPO_BONUS: Array[float] = [0.0, 0.10, 0.16]
const MAGNET_RANGE: Array[float] = [0.0, 36.0, 65.0]
const STEP_TIME: Array[float] = [0.0, 0.12, 0.20]
const SUNDER_BONUS: Array[float] = [0.0, 0.50, 1.0]
const SUNDER_HUNTER: Array[float] = [0.0, 0.18, 0.28]
const NAMES: Array[String] = [
	"Шипастый след", "Зеркальный осколок", "Споровый заряд", "Один на один", "Вампиризм",
	"Грозовая ветвь", "Колючая орбита", "Ответный круг", "Корневая ловушка", "Крепкая стойка",
	"Подхват ветра", "Ритм охоты", "Сборщик осколков", "Скользящий шаг", "Распад щита",
]

var slots: Array[Kind] = []
var ranks: Array[int] = []
var mirror_left: float = 0.0
var spores_left: float = 0.0
var leech_budget: float = 0.0
var chain_left: float = 0.0
var orbit_left: float = 0.0
var retort_left: float = 0.0
var anchor_time: float = 0.0
var gale_left: float = 0.0
var step_left: float = 0.0


func _init() -> void:
	ranks.resize(NAMES.size())
	ranks.fill(0)


func candidates(rng: RandomNumberGenerator) -> Array[Kind]:
	var pool: Array[Kind] = []
	for kind: Kind in Kind.values():
		if kind != Kind.LEECH and ranks[kind] < 2:
			pool.append(kind)
	var result: Array[Kind] = []
	for index in mini(2, pool.size()):
		var pick: int = rng.randi_range(0, pool.size() - 1)
		result.append(pool[pick])
		pool.remove_at(pick)
	if not result.is_empty() and ranks[Kind.LEECH] < 2 and rng.randf() < LEECH_CHANCE:
		result[rng.randi_range(0, result.size() - 1)] = Kind.LEECH
	return result


func select(kind: Kind) -> void:
	if ranks[kind] == 0:
		if slots.size() >= 2:
			var index: int = _replacement()
			ranks[slots[index]] = 0
			slots.remove_at(index)
		slots.append(kind)
	ranks[kind] += 1


func equipped_text() -> String:
	var equipped: PackedStringArray = []
	for kind: Kind in slots:
		equipped.append("%s %d/2" % [NAMES[kind], ranks[kind]])
	return " · ".join(equipped)


func _replacement() -> int:
	return 0 if ranks[slots[0]] <= ranks[slots[1]] else 1


func card(kind: Kind) -> String:
	var rank: int = ranks[kind] + 1
	var description: String
	match kind:
		Kind.TRAIL:
			description = "Активный навык оставляет шипы на %s с. По %d урона один раз каждому врагу." % [_seconds(TRAIL_TIMES, rank), int(TRAIL_DAMAGE)]
		Kind.MIRROR:
			description = "Блокирует один вражеский снаряд каждые %s с." % _seconds(MIRROR_TIMES, rank)
		Kind.SPORES:
			description = "Раз в %s с попадание взрывает споры вокруг цели на %d урона." % [_seconds(SPORE_TIMES, rank), int(SPORE_DAMAGE)]
		Kind.DUEL:
			description = "+%s%% урона, если в радиусе %d от цели нет других врагов." % [
				_change(roundi(DUEL_BONUSES[rank - 1] * 100), roundi(DUEL_BONUSES[rank] * 100), rank), int(DUEL_RADIUS),
			]
		Kind.LEECH:
			description = "Восстанавливает HP от %s%% урона по врагам. Предел: %s HP/с." % [
				_change(roundi(LEECH_RATES[rank - 1] * 100), roundi(LEECH_RATES[rank] * 100), rank),
				_change(int(LEECH_LIMITS[rank - 1]), int(LEECH_LIMITS[rank]), rank),
			]
		Kind.CHAIN:
			description = "Раз в 3 с удар пускает разряд по %s соседям. Урон каждого разряда: %d." % [_count(CHAIN_TARGETS, rank), int(CHAIN_DAMAGE)]
		Kind.ORBIT:
			description = "Вращающийся шип задевает врагов на пути. Урон: %s, не чаще раза в 0,75 с." % _whole(ORBIT_DAMAGE, rank)
		Kind.RETORT:
			description = "При потере здоровья раз в 8 с выпускает круг шипов на %d урона. Радиус: %s." % [int(RETORT_DAMAGE), _whole(RETORT_RADIUS, rank)]
		Kind.MINE:
			description = "В начале рывка оставляет ловушку. Через 0,6 с она готова взорваться при приближении врага. Урон: %d, радиус: %s." % [int(MINE_DAMAGE), _whole(MINE_RADIUS, rank)]
		Kind.ANCHOR:
			description = "Простой 0,65 с на месте, чтобы получить +%s%% урона. Движение снимает бонус." % _percent(ANCHOR_BONUS, rank)
		Kind.GALE:
			description = "После рывка скорость бега растёт на %s%% на 1,5 с." % _percent(GALE_BONUS, rank)
		Kind.TEMPO:
			description = "Перезарядка автоатаки короче на %s%%." % _percent(TEMPO_BONUS, rank)
		Kind.MAGNET:
			description = "Радиус притяжения кристаллов увеличивается на %s." % _whole(MAGNET_RANGE, rank)
		Kind.STEP:
			description = "После рывка неуязвимость длится ещё %s с." % _seconds(STEP_TIME, rank)
		Kind.SUNDER:
			description = "Игнорирует %s%% защиты лозы. +%s%% урона по лозам и стражам Сильварии." % [
				_percent(SUNDER_BONUS, rank), _percent(SUNDER_HUNTER, rank),
			]
	var label: String = "%s · %d/2\n%s" % [NAMES[kind], rank, description]
	if ranks[kind] == 0 and slots.size() >= 2:
		label += "\nЗаменит «%s»" % NAMES[slots[_replacement()]]
	return label


func tick(delta: float) -> void:
	mirror_left = maxf(0.0, mirror_left - delta)
	spores_left = maxf(0.0, spores_left - delta)
	chain_left = maxf(0.0, chain_left - delta)
	orbit_left = maxf(0.0, orbit_left - delta)
	retort_left = maxf(0.0, retort_left - delta)
	gale_left = maxf(0.0, gale_left - delta)
	step_left = maxf(0.0, step_left - delta)
	var rate: float = LEECH_LIMITS[ranks[Kind.LEECH]]
	leech_budget = minf(rate, leech_budget + rate * delta)


func block_shot() -> bool:
	var rank: int = ranks[Kind.MIRROR]
	if rank == 0 or mirror_left > 0.0:
		return false
	mirror_left = MIRROR_TIMES[rank]
	return true


func trigger_spores() -> bool:
	var rank: int = ranks[Kind.SPORES]
	if rank == 0 or spores_left > 0.0:
		return false
	spores_left = SPORE_TIMES[rank]
	return true


func leech(damage: float) -> float:
	var heal: float = minf(leech_budget, damage * LEECH_RATES[ranks[Kind.LEECH]])
	leech_budget -= heal
	return heal


static func _seconds(values: Array[float], rank: int) -> String:
	var next: String = str(values[rank]).replace(".", ",")
	return next if rank == 1 else "%s → %s" % [str(values[rank - 1]).replace(".", ","), next]


static func _change(previous: int, next: int, rank: int) -> String:
	return str(next) if rank == 1 else "%d → %d" % [previous, next]


static func _count(values: Array[int], rank: int) -> String:
	return _change(values[rank - 1], values[rank], rank)


static func _whole(values: Array[float], rank: int) -> String:
	return _change(roundi(values[rank - 1]), roundi(values[rank]), rank)


static func _percent(values: Array[float], rank: int) -> String:
	return _change(roundi(values[rank - 1] * 100.0), roundi(values[rank] * 100.0), rank)
