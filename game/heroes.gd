extends RefCounted

enum Kind { VESPER, GARRUK, MIRA }
enum Mastery { NONE, WEAPON, SPECIALTY }

class Profile:
	var name: String
	var role: String
	var preview: Texture2D
	var attack: String
	var attack_description: String
	var skill: String
	var skill_description: String
	var health: float
	var speed: float
	var armor: float
	var cooldown: float
	var color: Color
	var seal: String
	var weapon: String
	var specialty: String
	var weapon_mastery: String
	var specialty_mastery: String


class Stats:
	var interval: float
	var count: int
	var spread: float
	var damage: float
	var crit: int
	var crit_multiplier: float
	var dash: float
	var radius: float
	var angle: int
	var ram: float
	var heal: float
	var ring: float
	var slow: float
	var duration: float
	var burst_radius: float
	var burst: float
	var keeps_pool: bool


static var profiles: Array[Profile] = _build_profiles()


static func profile(kind: Kind) -> Profile:
	return profiles[kind]


static func mastery_effect(kind: Kind, mastery: Mastery) -> String:
	match kind:
		Kind.VESPER:
			if mastery == Mastery.WEAPON:
				return "Зазубренный веер · боковые дротики отталкивают ползунов и стрелков.\nПопадание замедляет на 25% на 1 с."
			return "Метка охотницы · каждый третий залп помечает цель.\nСледующий удар по ней наносит +40% урона и сокращает перезарядку рывка на 0,35 с."
		Kind.GARRUK:
			if mastery == Mastery.WEAPON:
				return "Широкий размах · каждый третий взмах задевает врагов сзади на 60% урона.\nУдар по трём врагам сокращает перезарядку тарана на 0,6 с."
			return "Перехват · первое попадание тараном уничтожает снаряды в радиусе 108.\nСледующая атака по врагу, задетому тараном, наносит +20% урона."
		_:
			if mastery == Mastery.WEAPON:
				return "Цепкие споры · каждый третий бросок оставляет малую лужу под Мирой.\nЗамедление сохраняется до 1,2 с после выхода из лужи."
			return "Двойная реакция · в перекрытии взрывов цель получает +25% урона.\nПерекрытие на двух врагах сокращает перезарядку подрыва на 0,75 с."


static func _build_profiles() -> Array[Profile]:
	var vesper: Profile = Profile.new()
	vesper.name = "Веспер"
	vesper.role = "Стрелок"
	vesper.attack = "Теневой дротик"
	vesper.attack_description = "Стреляет дротиками с дистанции. Развивай веер для толпы или криты для сильных целей."
	vesper.skill_description = "Быстрый рывок в сторону движения с неуязвимостью на время рывка."
	vesper.health = 120.0
	vesper.speed = 252.0
	vesper.armor = 0.0
	vesper.cooldown = 5.0
	vesper.color = Color("#efc67a")
	vesper.skill = "Рывок"
	vesper.seal = "Дротики возвращаются бумерангами"
	vesper.weapon = "Зазубренное перо"
	vesper.specialty = "Осколок янтаря"
	vesper.weapon_mastery = "Пять дротиков веером"
	vesper.specialty_mastery = "Криты наносят ×2,45 урона"

	var garruk: Profile = Profile.new()
	garruk.name = "Гаррук"
	garruk.role = "Ближний бой"
	garruk.preview = preload("res://art/sprites/garruk-idle-preview.png")
	garruk.attack = "Рубящий полумесяц"
	garruk.attack_description = "Рубит глефой перед собой. Броня поглощает часть входящего урона."
	garruk.skill_description = "Таранит врагов на пути. Первое попадание за рывок восстанавливает здоровье."
	garruk.health = 170.0
	garruk.speed = 228.0
	garruk.armor = 3.0
	garruk.cooldown = 6.0
	garruk.color = Color("#e9a16b")
	garruk.skill = "Таран"
	garruk.seal = "Полумесяц выпускает волну шипов"
	garruk.weapon = "Сталь полумесяца"
	garruk.specialty = "Кровавая кора"
	garruk.weapon_mastery = "Дальше и сильнее взмах"
	garruk.specialty_mastery = "Чаще и сильнее таран"

	var mira: Profile = Profile.new()
	mira.name = "Мира"
	mira.role = "Контроль зон"
	mira.attack = "Гнилостная колба"
	mira.attack_description = "Бросает колбы. Лужи замедляют врагов и наносят урон, пока те стоят в кислоте."
	mira.skill_description = "Уходит рывком и взрывает все активные лужи. Без луж навык работает как рывок."
	mira.health = 105.0
	mira.speed = 242.0
	mira.armor = 0.0
	mira.cooldown = 6.5
	mira.color = Color("#89dfcd")
	mira.skill = "Подрыв"
	mira.seal = "Лужи расширяются и сильнее замедляют"
	mira.weapon = "Грибница"
	mira.specialty = "Катализатор"
	mira.weapon_mastery = "Лужи дольше и бьют сильнее"
	mira.specialty_mastery = "Шире и сильнее подрыв"
	return [vesper, garruk, mira]


static func combat_stats(kind: Kind, level: int, weapon: int, specialty: int, mastery: Mastery, seal: bool) -> Stats:
	var stats: Stats = Stats.new()
	var mastery_weapon: bool = mastery == Mastery.WEAPON
	var mastery_specialty: bool = mastery == Mastery.SPECIALTY
	match kind:
		Kind.VESPER:
			stats.interval = 0.74 - 0.07 * weapon
			stats.count = 5 if mastery_weapon else (3 if weapon >= 2 else 1)
			stats.spread = 0.24 if weapon == 3 else 0.18
			stats.damage = 34.0 + 5.0 * (level - 1) + 13.0 * specialty
			stats.crit = 10 + 12 * specialty
			stats.crit_multiplier = 2.45 if mastery_specialty else (2.0 if specialty == 3 else 1.65)
			stats.dash = profile(kind).cooldown
		Kind.GARRUK:
			stats.interval = 0.76 - 0.08 * weapon
			stats.radius = 121.0 + 16.0 * weapon + (23.0 if mastery_weapon else 0.0)
			stats.angle = 156 if weapon == 3 else 120
			stats.damage = (86.0 + level * 10.0 + 12.0 * weapon) * (1.15 if mastery_weapon else 1.0)
			stats.dash = profile(kind).cooldown * (1.0 if specialty < 2 else (0.53 if mastery_specialty else 0.70))
			stats.ram = 105.0 + 12.0 * level + 33.0 * specialty + (70.0 if mastery_specialty else 0.0)
			stats.heal = 8.0
			stats.ring = 100.0 + level * 11.0 + (65.0 if mastery_specialty else 0.0) if specialty == 3 else 0.0
		_:
			stats.interval = 1.22 - 0.12 * weapon
			stats.radius = 61.0 + 12.0 * weapon + (18.0 if seal else 0.0)
			stats.slow = 19.0 + 5.5 * weapon + (10.0 if seal else 0.0)
			stats.duration = 2.0 + 0.22 * weapon + (0.55 if mastery_weapon else 0.0)
			stats.damage = (13.0 + level * 3.1) * (1.17 if mastery_weapon else 1.0)
			stats.dash = profile(kind).cooldown * (0.72 if specialty >= 2 else 1.0)
			stats.burst_radius = 96.0 + 8.0 * weapon + (36.0 if mastery_specialty else 0.0)
			stats.burst = (72.0 + level * 7.0 + specialty * 36.0) * (1.50 if mastery_specialty else 1.0)
			stats.keeps_pool = specialty == 3
	return stats


static func upgrade_preview(kind: Kind, weapon: bool, before: Stats, after: Stats) -> String:
	var changes: Array[String] = []
	match kind:
		Kind.VESPER:
			if weapon:
				_add_change(changes, "Между залпами", before.interval, after.interval, " с")
				_add_change(changes, "Дротики", before.count, after.count)
				_add_change(changes, "Шаг веера", rad_to_deg(before.spread), rad_to_deg(after.spread), "°")
			else:
				_add_change(changes, "Урон дротика", before.damage, after.damage)
				_add_change(changes, "Шанс крита", before.crit, after.crit, "%")
				_add_change(changes, "Множитель крита", before.crit_multiplier, after.crit_multiplier, "×")
		Kind.GARRUK:
			if weapon:
				_add_change(changes, "Дальность", before.radius, after.radius)
				_add_change(changes, "Между ударами", before.interval, after.interval, " с")
				_add_change(changes, "Угол", before.angle, after.angle, "°")
				_add_change(changes, "Урон", before.damage, after.damage)
			else:
				_add_change(changes, "Урон тарана", before.ram, after.ram)
				_add_change(changes, "Перезарядка", before.dash, after.dash, " с")
				_add_change(changes, "Урон кольца", before.ring, after.ring)
		_:
			if weapon:
				_add_change(changes, "Радиус лужи", before.radius, after.radius)
				_add_change(changes, "Время лужи", before.duration, after.duration, " с")
				_add_change(changes, "Между бросками", before.interval, after.interval, " с")
				_add_change(changes, "Замедление", before.slow, after.slow, "%")
				_add_change(changes, "Урон за тик", before.damage, after.damage)
			else:
				_add_change(changes, "Урон подрыва", before.burst, after.burst)
				_add_change(changes, "Перезарядка", before.dash, after.dash, " с")
				_add_change(changes, "Радиус подрыва", before.burst_radius, after.burst_radius)
	var lines: PackedStringArray = []
	for index in range(0, changes.size(), 2):
		lines.append(" · ".join(PackedStringArray(changes.slice(index, index + 2))))
	if kind == Kind.MIRA and not weapon and after.keeps_pool and not before.keeps_pool:
		lines.append("После подрыва остаётся одна лужа")
	return "\n".join(lines)


static func _add_change(changes: Array[String], label: String, old_value: float, new_value: float, unit: String = "") -> void:
	if not is_equal_approx(old_value, new_value):
		changes.append("%s %s → %s%s" % [label, _number(old_value), _number(new_value), unit])


static func _number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".").replace(".", ",")
