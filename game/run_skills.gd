extends RefCounted

enum Kind { TRAIL, MIRROR, SPORES, DUEL, LEECH }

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
const NAMES: Array[String] = ["Шипастый след", "Зеркальный осколок", "Споровый заряд", "Один на один", "Вампиризм"]

var slots: Array[Kind] = []
var ranks: Array[int] = [0, 0, 0, 0, 0]
var mirror_left: float = 0.0
var spores_left: float = 0.0
var leech_budget: float = 0.0


func candidates(rng: RandomNumberGenerator) -> Array[Kind]:
	var pool: Array[Kind] = [Kind.TRAIL, Kind.MIRROR, Kind.SPORES, Kind.DUEL, Kind.LEECH]
	for index in range(pool.size() - 1, -1, -1):
		if ranks[pool[index]] >= 2:
			pool.remove_at(index)
	var result: Array[Kind] = []
	for index in mini(2, pool.size()):
		var pick: int = rng.randi_range(0, pool.size() - 1)
		result.append(pool[pick])
		pool.remove_at(pick)
	return result


func select(kind: Kind) -> void:
	if ranks[kind] == 0:
		if slots.size() >= 2:
			var index: int = _replacement()
			ranks[slots[index]] = 0
			slots.remove_at(index)
		slots.append(kind)
	ranks[kind] += 1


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
		_:
			description = "Восстанавливает HP от %s%% урона по врагам. Предел: %s HP/с." % [
				_change(roundi(LEECH_RATES[rank - 1] * 100), roundi(LEECH_RATES[rank] * 100), rank),
				_change(int(LEECH_LIMITS[rank - 1]), int(LEECH_LIMITS[rank]), rank),
			]
	var label: String = "%s · %d/2\n%s" % [NAMES[kind], rank, description]
	if ranks[kind] == 0 and slots.size() >= 2:
		label += "\nЗаменит «%s»" % NAMES[slots[_replacement()]]
	return label


func tick(delta: float) -> void:
	mirror_left = maxf(0.0, mirror_left - delta)
	spores_left = maxf(0.0, spores_left - delta)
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
