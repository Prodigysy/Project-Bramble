extends RefCounted

const Heroes = preload("res://game/heroes.gd")
const RunSkills = preload("res://game/run_skills.gd")
const SECTIONS: Array[String] = ["Персонажи", "Навыки", "Враги", "Боссы"]

enum FoePortrait { NONE = -1, CRAWLER = 0, SHOOTER, GUARDIAN, ROOT, ROGACH, HEALER, GOLEM, SYLVARIA }


class Entry:
	var title: String
	var description: String
	var icon: int
	var group: String
	var portrait: Heroes.Profile
	var foe_portrait: FoePortrait = FoePortrait.NONE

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
				_foe_entry(FoePortrait.CRAWLER, "Ползун", "Быстро догоняет героя и кусает вблизи. Если рядом есть хотя бы два других ползуна, получает на 50% меньше урона. Янтарный контур показывает, что защита стаи действует."),
				_foe_entry(FoePortrait.SHOOTER, "Стрелок", "Атакует с дистанции быстрыми иглами. Перед выстрелом на мгновение фиксирует направление. Уходи поперёк линии прицела."),
				_foe_entry(FoePortrait.GUARDIAN, "Лоза-хранитель", "Защищает до двух ближайших ползунов или стрелков, снижая получаемый ими урон вдвое. При попадании по защищённой цели импульс по связи указывает на лозу."),
				_foe_entry(FoePortrait.ROOT, "Корневой узел", "Неподвижная цель в районе «Затопленные корни». Разрушь два узла по обе стороны канала, чтобы зачистить район."),
				_foe_entry(FoePortrait.ROGACH, "Рогач", "Отмечает прямую траекторию, разгоняется по ней и бьёт героя на пути. Готовит следующий разгон две секунды."),
				_foe_entry(FoePortrait.HEALER, "Терновый лекарь", "Четверо появляются, когда у Сильварии остаётся 80% здоровья. Каждый периодически восстанавливает ей здоровье. Зелёная связь показывает, кто её лечит."),
			]
		_:
			return [
				_foe_entry(FoePortrait.GOLEM, "Шипастый голем", "Мини-босс Тихой рощи. Бьёт перед собой в секторе 120° на втрое большей дистанции, чем ползун. Перед ударом отмечает сектор. После победы оставляет Печать Возвышения."),
				_foe_entry(FoePortrait.SYLVARIA, "Сильвария", "Хозяйка рощи · %d HP\n\nНа 80%% HP зовёт четырёх лекарей. На 65%% получает щит на 8 с и выпускает спираль шипов.\nПосле щита луч оставляет под ногами бутон. Выйди из круга. Колонна останавливает луч и не даёт бутону вырасти.\nНа 30%% держись ближе к центру зала. После взрыва бутона шипы бьют кольцом. Вернись внутрь или отойди за край." % int(queen_health)),
			]


static func _foe_entry(portrait: FoePortrait, heading: String, body: String) -> Entry:
	var entry: Entry = Entry.new(heading, body)
	entry.foe_portrait = portrait
	return entry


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
			description += "\nШанс появления среди общих карт: %d%%." % roundi(RunSkills.LEECH_CHANCE * 100.0)
		result.append(Entry.new(RunSkills.NAMES[kind], description, RunSkills.icon_index(kind), "Общие навыки"))
	for kind: Heroes.Kind in Heroes.Kind.values():
		var profile: Heroes.Profile = Heroes.profile(kind)
		result.append(Entry.new(profile.attack, profile.attack_description, -1, profile.name))
		result.append(Entry.new(profile.skill, profile.skill_description, -1, profile.name))
	result.append(Entry.new("Боевая выучка", "Увеличивает наносимый урон. Появляется, если нет доступных общих навыков.", -1, "Бонус за прокачку"))
	return result
