extends RefCounted

const WakeCatalog = preload("res://game/wake_bestiary.gd")
const WakeMap = preload("res://game/wake_map.gd")
const Heroes = preload("res://game/heroes.gd")
const RunSkills = preload("res://game/run_skills.gd")
const SECTIONS: Array[String] = ["Персонажи", "Навыки", "Враги", "Боссы"]

enum FoePortrait {
	NONE = -1, CRAWLER = 0, SHOOTER, GUARDIAN, ROOT, ROGACH, HEALER, GOLEM, SYLVARIA,
	CLAW, SPITTER, MATRIARCH, WARDEN, BITER, MOTH, GARDENER, HEART
}


class Entry:
	var title: String
	var description: String
	var icon: int
	var awakened_icon: int = -1
	var awakening: String = ""
	var group: String
	var portrait: Heroes.Profile
	var visitor: int = -1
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
				_foe_entry(FoePortrait.CLAW, "Скрежетник", "Корневые водоводы. Перед ударом клешнёй замирает и фиксирует направление. Обойди сбоку и бей со спины, пока он разворачивается."),
				_foe_entry(FoePortrait.SPITTER, "Брызгун", "Корневые водоводы. Плюёт по прямой. Выйди из полосы после замаха. В заводи можно направить его плевок на отмель."),
				_foe_entry(FoePortrait.BITER, "Зубок", "Колыбель семени. Раскрывает челюсти перед коротким броском. Шагни поперёк красной полосы, затем атакуй его сбоку."),
				_foe_entry(FoePortrait.MOTH, "Пыльнокрыл", "Колыбель семени. Держится на расстоянии. Перед залпом поднимает крылья. Проскользни между тремя сгустками пыльцы. У венценосца их пять."),
				_foe_entry(FoePortrait.GARDENER, "Садовник", "Колыбель семени. Поднимает когти и вызывает шипы под ногами. Уйди из круга, пока он заполняется. Венценосец бьёт повторно чуть дальше по той же линии."),
				_visitor(WakeCatalog.Kind.LOUSE),
				_visitor(WakeCatalog.Kind.NAUTILUS),
				_visitor(WakeCatalog.Kind.BORER),
				_visitor(WakeCatalog.Kind.RETORT),
				_visitor(WakeCatalog.Kind.FOLIO),
				_visitor(WakeCatalog.Kind.RAY),
			]
		_:
			return [
				_foe_entry(FoePortrait.GOLEM, "Шипастый голем", "Мини-босс Тихой рощи. Бьёт перед собой в секторе 120° на втрое большей дистанции, чем ползун. Перед ударом отмечает сектор. После победы оставляет Печать Возвышения."),
				_foe_entry(FoePortrait.SYLVARIA, "Сильвария", "Хозяйка рощи · %d HP\n\nНа 80%% HP зовёт четырёх лекарей. На 65%% получает щит на 8 с и выпускает спираль шипов.\nПосле щита луч оставляет под ногами бутон. Выйди из круга. Колонна останавливает луч и не даёт бутону вырасти.\nНа 30%% держись ближе к центру зала. После взрыва бутона шипы бьют кольцом. Вернись внутрь или отойди за край." % int(queen_health)),
				_foe_entry(FoePortrait.MATRIARCH, "Матриарх", "Гнездо в Водоводах. Твёрдые соты поглощают большую часть урона. Направь поток в гнездо и атакуй, пока вода держит соты открытыми."),
				_foe_entry(FoePortrait.WARDEN, "Смотритель шлюзов", "Охраняет реактив Миры. При подъёме лопасти сместись на сухую дорожку. После сброса обойди Смотрителя и бей в спину. Северный шлюз ведёт в Колыбель."),
				_foe_entry(FoePortrait.HEART, "Сердце Терновника", "Колыбель семени. Проследи золотую нить до питающего узла и разрушь его. Сердце откроется на 10 секунд. Если щит вернётся, ищи следующий узел.\nНа 68% здоровья Сердце призывает венценосцев и разливает яд. На 34% вырывает корни и бросается вдогонку. Уходи в сторону и остерегайся топота."),
				_visitor(WakeCatalog.Kind.PILOT),
				_visitor(WakeCatalog.Kind.FOUNDER),
				_visitor(WakeCatalog.Kind.ARCHIVIST),
			]


static func _visitor(kind: WakeCatalog.Kind) -> Entry:
	var where: String = WakeMap.TITLES[int(kind / 3.0)]
	var entry: Entry = Entry.new(WakeCatalog.NAMES[kind],where+". "+WakeCatalog.DESCRIPTIONS[kind])
	entry.visitor = kind
	return entry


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
		var description: String = "I    %s\nII   %s" % [RunSkills.description(kind, 1), RunSkills.SECOND_RANK[kind]]
		if kind == RunSkills.Kind.LEECH:
			description += "\nШанс появления среди общих карт — %d%%." % roundi(RunSkills.LEECH_CHANCE * 100.0)
		var entry: Entry = Entry.new(RunSkills.NAMES[kind], description, RunSkills.icon_index(kind), "Общие навыки")
		entry.awakening = RunSkills.description(kind, RunSkills.Growth.MAX_RANK)
		entry.awakened_icon = RunSkills.icon_index(kind, RunSkills.Growth.MAX_RANK)
		result.append(entry)
	for kind: Heroes.Kind in Heroes.Kind.values():
		var profile: Heroes.Profile = Heroes.profile(kind)
		result.append(Entry.new(profile.attack, profile.attack_description, -1, profile.name))
		result.append(Entry.new(profile.skill, profile.skill_description, -1, profile.name))
	result.append(Entry.new("Боевая выучка", "Если все карты требуют замены, оставь свой билд и получи +3% ко всему урону до конца забега.", -1, "Бонус за прокачку"))
	return result
