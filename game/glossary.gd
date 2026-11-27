extends RefCounted

const Heroes = preload("res://game/heroes.gd")
const RunSkills = preload("res://game/run_skills.gd")
const SECTIONS: Array[String] = ["Персонажи", "Навыки", "Враги", "Боссы"]


class Entry:
	var title: String
	var description: String
	var icon: int
	var group: String
	var portrait: Heroes.Profile

	func _init(heading: String, body: String, tile: int = -1, category: String = "", hero: Heroes.Profile = null) -> void:
		title = heading
		description = body
		icon = tile
		group = category
		portrait = hero


static func entries(section: int, queen_health: float) -> Array[Entry]:
	match section:
		0:
			return _heroes()
		1:
			return _skills()
		2:
			return [
				Entry.new("Ползун", "Быстро догоняет героя и кусает вблизи. Если рядом есть хотя бы два других ползуна, получает на 50% меньше урона. Янтарный контур показывает, что защита стаи действует."),
				Entry.new("Стрелок", "Атакует с дистанции быстрыми иглами. Перед выстрелом на мгновение фиксирует направление. Уходи поперёк линии прицела."),
				Entry.new("Лоза-хранитель", "Защищает до двух ближайших ползунов или стрелков, снижая получаемый ими урон вдвое. При попадании по защищённой цели импульс по связи указывает на лозу."),
				Entry.new("Корневой узел", "Неподвижная цель в районе «Затопленные корни». Разрушь два узла по обе стороны канала, чтобы зачистить район."),
				Entry.new("Рогач", "Отмечает прямую траекторию, разгоняется по ней и бьёт героя на пути. Готовит следующий разгон две секунды."),
				Entry.new("Терновый лекарь", "Четверо появляются, когда у Сильварии остаётся 80% здоровья. Каждый периодически восстанавливает ей здоровье. Зелёная связь показывает, кто её лечит."),
			]
		_:
			return [
				Entry.new("Шипастый голем", "Мини-босс Тихой рощи. Бьёт перед собой в секторе 120° на втрое большей дистанции, чем ползун. Перед ударом отмечает сектор. После победы оставляет Печать Возвышения."),
				Entry.new("Сильвария", "Финальный босс · %d HP\n\nФаза 1. Стреляет веером. На 80%% HP зовёт четырёх терновых лекарей.\nФаза 2. На 65%% HP ненадолго становится неуязвимой и выпускает спираль снарядов. От луча можно укрыться за колонной.\nФаза 3. На 30%% HP усиливает веер и наказывает за выход за пределы безопасного круга в центре." % int(queen_health)),
			]


static func _heroes() -> Array[Entry]:
	var result: Array[Entry] = []
	for kind: Heroes.Kind in Heroes.Kind.values():
		var profile: Heroes.Profile = Heroes.profile(kind)
		result.append(Entry.new(profile.name, "%s · %d HP\n\n%s — %s\n%s (%s с) — %s\nПечать Возвышения — %s." % [
			profile.role, int(profile.health), profile.attack, profile.attack_description, profile.skill,
			str(profile.cooldown).replace(".", ","), profile.skill_description, profile.seal,
		], -1, "", profile))
	return result


static func _skills() -> Array[Entry]:
	var result: Array[Entry] = []
	for kind: RunSkills.Kind in RunSkills.Kind.values():
		var description: String = "Ранг 1. %s\nРанг 2. %s" % [
			RunSkills.description(kind, 1), RunSkills.description(kind, 2),
		]
		if kind == RunSkills.Kind.LEECH:
			description += "\nШанс появления в паре общих карт: %d%%." % roundi(RunSkills.LEECH_CHANCE * 100.0)
		result.append(Entry.new(RunSkills.NAMES[kind], description, int(kind), "Общие навыки"))
	for kind: Heroes.Kind in Heroes.Kind.values():
		var profile: Heroes.Profile = Heroes.profile(kind)
		var icon: int = 10 + int(kind) * 2
		result.append(Entry.new(profile.attack, profile.attack_description, -1, profile.name))
		result.append(Entry.new(profile.skill, profile.skill_description, -1, profile.name))
		result.append(_branch(kind, profile, true, icon))
		result.append(_branch(kind, profile, false, icon + 1))
		if kind == Heroes.Kind.VESPER:
			result.append(Entry.new("Веер Тысячи Игл", "При прокачке Пера и Янтаря до 3-го ранга дротики начинают пробивать врагов.", icon, profile.name))
	result.append(Entry.new("Боевая выучка", "Увеличивает наносимый урон. Карта появляется после полной прокачки обеих классовых веток.", -1, "Бонус за прокачку"))
	return result


static func _branch(kind: Heroes.Kind, profile: Heroes.Profile, weapon: bool, icon: int) -> Entry:
	var mastery: Heroes.Mastery = Heroes.Mastery.WEAPON if weapon else Heroes.Mastery.SPECIALTY
	var base: Heroes.Stats = Heroes.combat_stats(kind, 1, 0, 0, Heroes.Mastery.NONE, false)
	var first: Heroes.Stats = Heroes.combat_stats(kind, 1, int(weapon), int(not weapon), Heroes.Mastery.NONE, false)
	var preview: String = Heroes.upgrade_preview(kind, weapon, base, first).replace("\n", " · ")
	var title: String = profile.weapon if weapon else profile.specialty
	return Entry.new(title, "Ранг 1. %s\nСпециализация на 3-м ранге. %s" % [
		preview, Heroes.mastery_effect(kind, mastery),
	], icon, profile.name)
