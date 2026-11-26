extends RefCounted

enum Kind { VESPER, GARRUK, MIRA }
enum Mastery { NONE, WEAPON, SPECIALTY }

const DATA := {
	Kind.VESPER: {
		"name": "Веспер", "role": "Стрелок",
		"attack": "Теневой дротик",
		"attack_description": "Стреляет дротиками с дистанции. Развивай веер для толпы или криты для сильных целей.",
		"skill_description": "Быстрый рывок в сторону движения с неуязвимостью на время рывка.",
		"health": 120.0, "speed": 252.0, "armor": 0.0, "cooldown": 5.0,
		"color": Color("#efc67a"), "skill": "Рывок",
		"seal": "Дротики возвращаются бумерангами",
		"weapon": "Зазубренное перо", "specialty": "Осколок янтаря",
		"weapon_mastery": "Пять дротиков веером", "specialty_mastery": "Криты наносят ×2,45 урона",
	},
	Kind.GARRUK: {
		"name": "Гаррук", "role": "Ближний бой",
		"preview": preload("res://art/sprites/garruk-idle-preview.png"),
		"attack": "Рубящий полумесяц",
		"attack_description": "Рубит глефой перед собой. Броня поглощает часть входящего урона.",
		"skill_description": "Таранит врагов на пути. Первое попадание за рывок восстанавливает здоровье.",
		"health": 170.0, "speed": 228.0, "armor": 3.0, "cooldown": 6.0,
		"color": Color("#e9a16b"), "skill": "Таран",
		"seal": "Полумесяц выпускает волну шипов",
		"weapon": "Сталь полумесяца", "specialty": "Кровавая кора",
		"weapon_mastery": "Дальше и сильнее взмах", "specialty_mastery": "Чаще и сильнее таран",
	},
	Kind.MIRA: {
		"name": "Мира", "role": "Контроль зон",
		"attack": "Гнилостная колба",
		"attack_description": "Бросает колбы. Лужи замедляют врагов и наносят урон, пока те стоят в кислоте.",
		"skill_description": "Уходит рывком и взрывает все активные лужи. Без луж навык работает как рывок.",
		"health": 105.0, "speed": 242.0, "armor": 0.0, "cooldown": 6.5,
		"color": Color("#89dfcd"), "skill": "Подрыв",
		"seal": "Лужи расширяются и сильнее замедляют",
		"weapon": "Грибница", "specialty": "Катализатор",
		"weapon_mastery": "Лужи дольше и бьют сильнее", "specialty_mastery": "Шире и сильнее подрыв",
	},
}


static func combat_stats(kind: Kind, level: int, weapon: int, specialty: int, mastery: Mastery, seal: bool) -> Dictionary:
	var mastery_weapon := mastery == Mastery.WEAPON
	var mastery_specialty := mastery == Mastery.SPECIALTY
	match kind:
		Kind.VESPER:
			return {
				"interval": 0.74 - 0.07 * weapon,
				"count": 5 if mastery_weapon else (3 if weapon >= 2 else 1),
				"spread": 0.24 if weapon == 3 else 0.18,
				"damage": 34.0 + 5.0 * (level - 1) + 13.0 * specialty,
				"crit": 10 + 12 * specialty,
				"crit_multiplier": 2.45 if mastery_specialty else (2.0 if specialty == 3 else 1.65),
				"dash": DATA[kind].cooldown,
			}
		Kind.GARRUK:
			return {
				"interval": 0.76 - 0.08 * weapon,
				"radius": 121.0 + 16.0 * weapon + (23.0 if mastery_weapon else 0.0),
				"angle": 156 if weapon == 3 else 120,
				"damage": (86.0 + level * 10.0 + 12.0 * weapon) * (1.15 if mastery_weapon else 1.0),
				"dash": DATA[kind].cooldown * (1.0 if specialty < 2 else (0.53 if mastery_specialty else 0.70)),
				"ram": 105.0 + 12.0 * level + 33.0 * specialty + (70.0 if mastery_specialty else 0.0),
				"heal": 8.0 + 5.0 * specialty,
				"ring": 100.0 + level * 11.0 + (65.0 if mastery_specialty else 0.0) if specialty == 3 else 0.0,
			}
		_:
			return {
				"interval": 1.22 - 0.12 * weapon,
				"radius": 61.0 + 12.0 * weapon + (18.0 if seal else 0.0),
				"slow": 19.0 + 5.5 * weapon + (10.0 if seal else 0.0),
				"duration": 2.0 + 0.22 * weapon + (0.55 if mastery_weapon else 0.0),
				"damage": (13.0 + level * 3.1) * (1.17 if mastery_weapon else 1.0),
				"dash": DATA[kind].cooldown * (0.72 if specialty >= 2 else 1.0),
				"burst_radius": 96.0 + 8.0 * weapon + (36.0 if mastery_specialty else 0.0),
				"burst": (72.0 + level * 7.0 + specialty * 36.0) * (1.50 if mastery_specialty else 1.0),
				"keeps_pool": specialty == 3,
			}


static func upgrade_preview(kind: Kind, weapon: bool, before: Dictionary, after: Dictionary) -> String:
	var fields: Array
	match kind:
		Kind.VESPER:
			fields = [["interval", "Между залпами", " с"], ["count", "Дротики", ""], ["spread", "Шаг веера", "°"]] if weapon else [
				["damage", "Урон дротика", ""], ["crit", "Шанс крита", "%"], ["crit_multiplier", "Множитель крита", "×"],
			]
		Kind.GARRUK:
			fields = [["radius", "Дальность", ""], ["interval", "Между ударами", " с"], ["angle", "Угол", "°"], ["damage", "Урон", ""]] if weapon else [
				["ram", "Урон тарана", ""], ["heal", "Лечение", " HP"], ["dash", "Перезарядка", " с"], ["ring", "Урон кольца", ""],
			]
		_:
			fields = [["radius", "Радиус лужи", ""], ["duration", "Время лужи", " с"], ["interval", "Между бросками", " с"], ["slow", "Замедление", "%"], ["damage", "Урон за тик", ""]] if weapon else [
				["burst", "Урон подрыва", ""], ["dash", "Перезарядка", " с"], ["burst_radius", "Радиус подрыва", ""],
			]
	var changes: PackedStringArray = []
	for field in fields:
		var old: float = before[field[0]]
		var new: float = after[field[0]]
		if is_equal_approx(old, new):
			continue
		if field[0] == "spread":
			old = rad_to_deg(old)
			new = rad_to_deg(new)
		changes.append("%s %s → %s%s" % [field[1], _number(old), _number(new), field[2]])
	var lines: PackedStringArray = []
	for index in range(0, changes.size(), 2):
		lines.append(" · ".join(changes.slice(index, index + 2)))
	if kind == Kind.MIRA and not weapon and after.keeps_pool and not before.keeps_pool:
		lines.append("После подрыва остаётся одна лужа")
	return "\n".join(lines)


static func _number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".").replace(".", ",")
