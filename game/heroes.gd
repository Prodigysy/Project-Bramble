extends RefCounted

enum Kind { VESPER, GARRUK, MIRA }
enum Mastery { NONE, WEAPON, SPECIALTY }

const BASIC_ATTACK_DAMAGE_FACTOR: float = 1.0 / 3.0

class Profile:
	var name: String
	var role: String
	var portrait_path: String
	var portrait_region: Rect2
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
	var weapon_summary: String
	var specialty_summary: String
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
	var sword_radius: float
	var sword_speed: float
	var slow: float
	var duration: float
	var burst_radius: float
	var burst: float
	var strip_duration: float


static var profiles: Array[Profile] = _build_profiles()


static func profile(kind: Kind) -> Profile:
	return profiles[kind]


static func mastery_effect(kind: Kind, mastery: Mastery) -> String:
	match kind:
		Kind.VESPER:
			if mastery == Mastery.WEAPON:
				return "Зазубренный веер · крайние дротики сильнее замедляют, если попали по разным врагам."
			return "Тень охотницы · следующий залп после рывка повторяет тень на старой позиции."
		Kind.GARRUK:
			if mastery == Mastery.WEAPON:
				return "Крюк глефы · край взмаха стягивает мелких врагов к центру дуги."
			return "Вихрь мечей · лезвия задевают врагов шире."
		_:
			if mastery == Mastery.WEAPON:
				return "Цепкие споры · гибель врага в кислоте создаёт малую лужу раз в 2 с."
			return "Перелив · кислотная полоса шире и сильнее замедляет."


static func _build_profiles() -> Array[Profile]:
	var vesper: Profile = Profile.new()
	vesper.name = "Веспер"
	vesper.role = "Стрелок"
	vesper.portrait_path = "res://art/ui/hero-portraits/vesper.png"
	vesper.portrait_region = Rect2(51.0, 0.0, 396.0, 208.0)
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
	vesper.weapon_summary = "Чаще стреляет и добавляет дротики в залп"
	vesper.specialty_summary = "Усиливает урон дротиков и криты"
	vesper.weapon_mastery = "Пять дротиков веером"
	vesper.specialty_mastery = "Тень атакует после рывка"

	var garruk: Profile = Profile.new()
	garruk.name = "Гаррук"
	garruk.role = "Ближний бой"
	garruk.portrait_path = "res://art/ui/hero-portraits/garruk.png"
	garruk.portrait_region = Rect2(66.0, 8.0, 396.0, 208.0)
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
	garruk.weapon = "Крюк глефы"
	garruk.specialty = "Вихрь мечей"
	garruk.weapon_summary = "Взмах шире и дальше, удары чаще"
	garruk.specialty_summary = "Два меча вращаются вокруг героя"
	garruk.weapon_mastery = "Край взмаха собирает врагов"
	garruk.specialty_mastery = "Более широкие лезвия"

	var mira: Profile = Profile.new()
	mira.name = "Мира"
	mira.role = "Контроль зон"
	mira.portrait_path = "res://art/ui/hero-portraits/mira.png"
	mira.portrait_region = Rect2(51.0, 0.0, 396.0, 208.0)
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
	mira.specialty = "Перелив"
	mira.weapon_summary = "Лужи шире, держатся дольше и сильнее замедляют"
	mira.specialty_summary = "Рывок растягивает лужу в кислотную полосу"
	mira.weapon_mastery = "Лужи дольше и бьют сильнее"
	mira.specialty_mastery = "Шире полоса кислоты"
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
			stats.dash = profile(kind).cooldown
			stats.ram = 105.0 + 12.0 * level
			stats.heal = 8.0
			stats.sword_radius = 60.0 + 17.0 * specialty if specialty > 0 else 0.0
			stats.sword_speed = 2.8 + 0.9 * specialty if specialty > 0 else 0.0
		_:
			stats.interval = 1.22 - 0.12 * weapon
			stats.radius = 61.0 + 12.0 * weapon + (18.0 if seal else 0.0)
			stats.slow = 19.0 + 5.5 * weapon + (10.0 if seal else 0.0)
			stats.duration = 2.0 + 0.22 * weapon + (0.55 if mastery_weapon else 0.0)
			stats.damage = (13.0 + level * 3.1) * (1.17 if mastery_weapon else 1.0)
			stats.dash = profile(kind).cooldown
			stats.burst_radius = 96.0 + 8.0 * weapon
			stats.burst = 72.0 + level * 7.0
			stats.strip_duration = 0.9 + specialty * 0.6 if specialty > 0 else 0.0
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
				_add_change(changes, "Урон дротика", before.damage * BASIC_ATTACK_DAMAGE_FACTOR, after.damage * BASIC_ATTACK_DAMAGE_FACTOR)
				_add_change(changes, "Шанс крита", before.crit, after.crit, "%")
				_add_change(changes, "Множитель крита", before.crit_multiplier, after.crit_multiplier, "×")
		Kind.GARRUK:
			if weapon:
				_add_change(changes, "Дальность", before.radius, after.radius)
				_add_change(changes, "Между ударами", before.interval, after.interval, " с")
				_add_change(changes, "Угол", before.angle, after.angle, "°")
				_add_change(changes, "Урон", before.damage * BASIC_ATTACK_DAMAGE_FACTOR, after.damage * BASIC_ATTACK_DAMAGE_FACTOR)
			else:
				_add_change(changes, "Радиус вращения", before.sword_radius, after.sword_radius)
				_add_change(changes, "Скорость вращения", before.sword_speed, after.sword_speed, " рад/с")
		_:
			if weapon:
				_add_change(changes, "Радиус лужи", before.radius, after.radius)
				_add_change(changes, "Время лужи", before.duration, after.duration, " с")
				_add_change(changes, "Между бросками", before.interval, after.interval, " с")
				_add_change(changes, "Замедление", before.slow, after.slow, "%")
				_add_change(changes, "Урон за тик", before.damage * BASIC_ATTACK_DAMAGE_FACTOR, after.damage * BASIC_ATTACK_DAMAGE_FACTOR)
			else:
				_add_change(changes, "Время полосы", before.strip_duration, after.strip_duration, " с")
	var lines: PackedStringArray = []
	for index in range(0, changes.size(), 2):
		lines.append(" · ".join(PackedStringArray(changes.slice(index, index + 2))))
	if not weapon:
		if kind == Kind.MIRA and before.strip_duration == 0.0:
			lines.append("Рывок растягивает ближайшую лужу в кислотную полосу вместо подрыва")
		elif kind == Kind.GARRUK and before.sword_radius == 0.0:
			lines.append("Два меча вращаются вокруг Гаррука и ранят врагов")
	return "\n".join(lines)


static func _add_change(changes: Array[String], label: String, old_value: float, new_value: float, unit: String = "") -> void:
	if not is_equal_approx(old_value, new_value):
		changes.append("%s %s → %s%s" % [label, _number(old_value), _number(new_value), unit])


static func _number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".").replace(".", ",")
