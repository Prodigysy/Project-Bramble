extends RefCounted

enum Kind { VOLLEY, MIRROR, SPORES, LEECH, CHAIN, ORBIT, MINE, GALE, SUNDER, FROST, BREAKTHROUGH }

const Growth = preload("res://game/run_progression.gd")
const SLOT_COUNT: int = Growth.MAX_SLOTS
const AWAKENED_ICON_BASE: int = 16
const NAMES: Array[String] = [
	"Шиповой залп", "Зеркальный осколок", "Споровый заряд", "Вампиризм",
	"Грозовая ветвь", "Колючая орбита", "Корневая ловушка", "Подхват ветра",
	"Распад щита", "Холодная печать", "Прорыв",
]
const SECOND_RANK: Array[String] = [
	"Каждый шип пробивает первую цель.",
	"Отражённый снаряд пробивает первую цель.",
	"Радиус взрыва увеличивается на 50%.",
	"Возвращает 3% урона в виде здоровья, до 1,4 HP/с.",
	"Молния бьёт до двух соседей. По одиночной цели урон растёт до 33.",
	"Второй шип вращается с противоположной стороны.",
	"После взрыва корни замедляют врагов в течение 1,6 с.",
	"Ускорение бега и атаки длится 2,2 с.",
	"Уязвимость элиты длится 2 с. После гибели лозы её подопечные уязвимы 3 с.",
	"Снятие печати замедляет мелких врагов рядом.",
	"Волна возвращает 40% перезарядки рывка.",
]
const AWAKENED: Array[String] = [
	"Первая атака после рывка выпускает пять шипов. Они сходятся перед героем и пробивают первую цель.",
	"Раз в 14 с блокирует удар или снаряд и отвечает пробивающим осколком с тройным уроном.",
	"Убийство или удар по элите (1 в секунду) даёт спору, рывок — две. После 6 спор атака взрывается на 55 урона в радиусе 108.",
	"Лечит на 3% урона, до 1,8 HP/с. При полном здоровье вместо лечения сокращает перезарядку рывка на 0,06 с за 1 HP.",
	"Раз в 3 с молния бьёт до двух соседей и возвращается к первой цели. Каждый удар наносит 44 урона, даже если цель одна.",
	"Три шипа вращаются вокруг героя. Их орбита то расширяется, то сужается, задевая врагов на разной дистанции.",
	"Рывок оставляет ловушку на 105 урона. Корни замедляют врагов и через 1,6 с взрываются повторно на 53 урона.",
	"Рывок или сбор опыта на 2,2 с ускоряет бег и атаку на 15% и удваивает радиус сбора опыта.",
	"Обходит половину защиты лоз. После рывка первый удар по элите или боссу на 3 с увеличивает весь урон по цели на 25%.",
	"Раз в 6 с метит элиту. Следующий удар сильнее на 25%. Взрыв печати наносит 36 урона всем рядом и замедляет мелких врагов.",
	"Задень рывком двух врагов или одного элитного противника. Волна нанесёт 75 урона и вернёт 40% отката рывка.",
]
const MIRROR_COOLDOWN: float = 14.0
const SPORE_KILLS: int = 6
const SPORE_INTERVAL: float = 1.0
const SPORE_DAMAGE: float = 55.0
const SPORE_RADIUS: Array[float] = [0.0, 72.0, 108.0, 108.0]
const LEECH_RATES: Array[float] = [0.0, 0.02, 0.03, 0.03]
const LEECH_LIMITS: Array[float] = [0.0, 1.0, 1.4, 1.8]
const LEECH_CHANCE: float = 0.15
const CHAIN_COOLDOWN: float = 3.0
const CHAIN_DAMAGE: float = 44.0
const SOLO_DAMAGE: Array[float] = [0.0, 22.0, 33.0, CHAIN_DAMAGE]
const CHAIN_RANGE: float = 155.0
const ORBIT_DAMAGE: float = 48.0
const ORBIT_RADIUS: float = 56.0
const ORBIT_CONTACT: float = 26.0
const MINE_RADIUS: float = 84.0
const MINE_DAMAGE: float = 105.0
const MINE_ARM: float = 0.6
const GALE_BONUS: float = 0.15
const GALE_TIMES: Array[float] = [0.0, 1.2, 2.2, 2.2]
const SUNDER_BONUS: float = 0.50
const FROST_COOLDOWN: float = 6.0
const BREAKTHROUGH_TARGETS: int = 3
const BREAKTHROUGH_RADIUS: float = 96.0
const BREAKTHROUGH_DAMAGE: float = 75.0
const BREAKTHROUGH_REFUND: float = 0.4

var capacity: int = Growth.slots(1)
var rank_limit: int = Growth.rank_limit(1)
var slots: Array[Kind] = []
var ranks: Array[int] = []
var mirror_left: float = 0.0
var spore_kills: int = 0
var leech_budget: float = 0.0
var chain_left: float = 0.0
var gale_left: float = 0.0
var frost_left: float = 0.0


func _init() -> void:
	ranks.resize(NAMES.size())
	ranks.fill(0)


func set_level(level: int) -> void:
	capacity = Growth.slots(level)
	rank_limit = Growth.rank_limit(level)


func candidates(rng: RandomNumberGenerator, count: int = 3, excluded: Array[Kind] = [], previous: Array[Kind] = []) -> Array[Kind]:
	var pool: Array[Kind] = []
	var reserve: Array[Kind] = []
	for kind: Kind in Kind.values():
		if kind == Kind.LEECH or ranks[kind] >= rank_limit or kind in excluded:
			continue
		if kind in previous:
			reserve.append(kind)
		else:
			pool.append(kind)
	var result: Array[Kind] = []
	for index: int in mini(count, pool.size() + reserve.size()):
		if pool.is_empty():
			pool = reserve
		var pick: int = rng.randi_range(0, pool.size() - 1)
		result.append(pool[pick])
		pool.remove_at(pick)
	if not result.is_empty() and ranks[Kind.LEECH] < rank_limit and Kind.LEECH not in excluded and Kind.LEECH not in previous and rng.randf() < LEECH_CHANCE:
		result[rng.randi_range(0, result.size() - 1)] = Kind.LEECH
	if count > 1 and not result.is_empty() and (slots.size() >= capacity or rank_limit == Growth.MAX_RANK):
		_include_upgrade(result, rng, excluded, previous)
	return result


func _include_upgrade(offers: Array[Kind], rng: RandomNumberGenerator, excluded: Array[Kind], previous: Array[Kind]) -> void:
	for offered: Kind in offers:
		if ranks[offered] > 0:
			return
	var upgrades: Array[Kind] = []
	for kind: Kind in slots:
		if kind != Kind.LEECH and ranks[kind] < rank_limit and kind not in excluded and kind not in previous:
			upgrades.append(kind)
	if upgrades.is_empty():
		return
	var index: int = rng.randi_range(0, offers.size() - 1)
	if offers[index] == Kind.LEECH:
		index = (index + 1) % offers.size()
	offers[index] = upgrades[rng.randi_range(0, upgrades.size() - 1)]


func only_replacements(offers: Array[Kind]) -> bool:
	for kind: Kind in offers:
		if not needs_replacement(kind):
			return false
	return true


func needs_replacement(kind: Kind) -> bool:
	return ranks[kind] == 0 and slots.size() >= capacity


func select(kind: Kind, replacement_slot: int = -1) -> bool:
	if ranks[kind] >= rank_limit:
		return false
	if needs_replacement(kind):
		if replacement_slot < 0 or replacement_slot >= slots.size():
			return false
		var removed: Kind = slots[replacement_slot]
		ranks[removed] = 0
		_reset_skill(removed)
		slots[replacement_slot] = kind
	elif ranks[kind] == 0:
		slots.append(kind)
	ranks[kind] += 1
	return true


func _reset_skill(kind: Kind) -> void:
	match kind:
		Kind.MIRROR: mirror_left = 0.0
		Kind.SPORES: spore_kills = 0
		Kind.LEECH: leech_budget = 0.0
		Kind.CHAIN: chain_left = 0.0
		Kind.GALE: gale_left = 0.0
		Kind.FROST: frost_left = 0.0


func equipped_text() -> String:
	var equipped: PackedStringArray = []
	for kind: Kind in slots:
		equipped.append("%s %d/%d" % [NAMES[kind], ranks[kind], Growth.MAX_RANK])
	return " · ".join(equipped)


static func description(kind: Kind, rank: int) -> String:
	if rank == Growth.MAX_RANK:
		return AWAKENED[kind]
	var text: String
	match kind:
		Kind.VOLLEY:
			text = "Первая атака после рывка выпускает ещё три шипа в направлении прицела."
			if rank == 2:
				text += " Каждый пробивает первого врага."
		Kind.MIRROR:
			text = "Раз в 14 с отражает попавший в героя снаряд к стрелку."
			if rank == 2:
				text += " Снаряд пробивает первую цель."
		Kind.SPORES:
			text = "Копи споры за убийства и удары по элите (1 в секунду). После 6 спор атака взрывается на 55 урона в радиусе %d." % int(SPORE_RADIUS[rank])
		Kind.LEECH:
			text = "Восстанавливает %d%% нанесённого урона, до %s HP/с." % [
				roundi(LEECH_RATES[rank] * 100.0), str(LEECH_LIMITS[rank]).replace(".", ",").trim_suffix(",0"),
			]
		Kind.CHAIN:
			var targets: String = "врагу рядом с целью" if rank == 1 else "двум врагам рядом с целью"
			text = "Раз в 3 с молния наносит %d урона %s. Если цель одна, она получает %d урона." % [int(CHAIN_DAMAGE), targets, int(SOLO_DAMAGE[rank])]
		Kind.ORBIT:
			text = "Вокруг героя вращается шип, ранящий врагов при контакте."
			if rank == 2:
				text = "Два шипа вращаются с противоположных сторон."
		Kind.MINE:
			text = "Рывок оставляет ловушку на 105 урона. Она взводится за 0,6 с."
			if rank == 2:
				text += " После взрыва остаются замедляющие корни."
		Kind.GALE:
			text = "Рывок или сбор опыта ускоряет бег и атаку на 15%% на %s с." % str(GALE_TIMES[rank]).replace(".", ",")
		Kind.SUNDER:
			text = "Игнорируешь 50% защиты лоз и бьёшь их на 50% сильнее. Удар после рывка ослабляет элиту на 1 с (+25% урона)."
			if rank == 2:
				text = "После рывка первый удар ослабит элиту на 2 с. Гибель лозы ослабит её стаю на 3 с. Ослабленные получают +25% урона."
		Kind.FROST:
			text = "Раз в 6 с удар замедляет элиту и ставит печать. Следующий удар сильнее на 25%."
			if rank == 2:
				text += " Снятие печати замедляет мелких врагов рядом."
		Kind.BREAKTHROUGH:
			text = "Задень %d разных врагов за один рывок, чтобы вызвать ударную волну на %d урона." % [
				BREAKTHROUGH_TARGETS, int(BREAKTHROUGH_DAMAGE),
			]
			if rank == 2:
				text += " Волна возвращает %d%% перезарядки рывка." % roundi(BREAKTHROUGH_REFUND * 100.0)
	return text


static func icon_index(kind: Kind, rank: int = 1) -> int:
	if rank == Growth.MAX_RANK:
		return AWAKENED_ICON_BASE + int(kind)
	return AWAKENED_ICON_BASE + NAMES.size() if kind == Kind.BREAKTHROUGH else int(kind)


func card(kind: Kind) -> String:
	var rank: int = ranks[kind] + 1
	var tag: String = "  ·  На замену" if needs_replacement(kind) else ""
	return "%s · %d/%d%s\n%s" % [NAMES[kind], rank, Growth.MAX_RANK, tag, description(kind, rank)]


func tick(delta: float) -> void:
	mirror_left = maxf(0.0, mirror_left - delta)
	chain_left = maxf(0.0, chain_left - delta)
	gale_left = maxf(0.0, gale_left - delta)
	frost_left = maxf(0.0, frost_left - delta)
	var rate: float = LEECH_LIMITS[ranks[Kind.LEECH]]
	leech_budget = minf(rate, leech_budget + rate * delta)


func block_shot() -> bool:
	if ranks[Kind.MIRROR] == 0 or mirror_left > 0.0:
		return false
	mirror_left = MIRROR_COOLDOWN
	return true


func leech(damage: float) -> float:
	var heal: float = minf(leech_budget, damage * LEECH_RATES[ranks[Kind.LEECH]])
	leech_budget -= heal
	return heal
