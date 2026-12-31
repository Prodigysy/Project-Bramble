extends RefCounted

enum Kind { VESPER, GARRUK, MIRA, LON, SWORDSMAN, ASSASSIN }

const PRECISION_RANGE: float = 150.0
const BASIC_ATTACK_DAMAGE_FACTOR: float = 1.0 / 3.0
const LYNX_ALERT: float = 570.0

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


class Stats:
	var interval: float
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


static var profiles: Array[Profile] = _build_profiles()


static func profile(kind: Kind) -> Profile:
	return profiles[kind]


static func _build_profiles() -> Array[Profile]:
	var vesper: Profile = Profile.new()
	vesper.name = "Веспер"
	vesper.role = "Стрелок"
	vesper.portrait_path = "res://art/ui/hero-portraits/vesper.png"
	vesper.portrait_region = Rect2(51.0, 0.0, 396.0, 208.0)
	vesper.attack = "Теневой дротик"
	vesper.attack_description = "Прямой дротик пробивает цель и бьёт на 50%% сильнее с расстояния от %d. Опыт притягивается издалека." % int(PRECISION_RANGE)
	vesper.skill_description = "Неуязвимость на время рывка и ещё 0,32 с. Следующий прямой дротик наносит критический удар."
	vesper.health = 120.0
	vesper.speed = 252.0
	vesper.armor = 0.0
	vesper.cooldown = 4.5
	vesper.color = Color("#efc67a")
	vesper.skill = "Рывок"
	vesper.seal = "Дротики возвращаются бумерангами"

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
	garruk.armor = 2.0
	garruk.cooldown = 6.0
	garruk.color = Color("#e9a16b")
	garruk.skill = "Таран"
	garruk.seal = "Полумесяц выпускает волну шипов"

	var mira: Profile = Profile.new()
	mira.name = "Мира"
	mira.role = "Контроль зон"
	mira.portrait_path = "res://art/ui/hero-portraits/mira.png"
	mira.portrait_region = Rect2(51.0, 0.0, 396.0, 208.0)
	mira.attack = "Гнилостная колба"
	mira.attack_description = "Колба бьёт при падении. Лужа обжигает, замедляет и гасит один снаряд. Опыт притягивается издалека."
	mira.skill_description = "Уходит рывком и взрывает все активные лужи. Без луж навык работает как рывок."
	mira.health = 110.0
	mira.speed = 248.0
	mira.armor = 0.0
	mira.cooldown = 5.5
	mira.color = Color("#89dfcd")
	mira.skill = "Подрыв"
	mira.seal = "Лужи расширяются и сильнее замедляют"

	var lon: Profile = Profile.new()
	lon.name = "Лон"
	lon.role = "Лесной друид"
	lon.portrait_path = "res://art/ui/hero-portraits/lon.res"
	lon.portrait_region = Rect2(0, 0, 420, 222)
	lon.attack = "Терновая плеть"
	lon.attack_description = "Плеть бьёт две цели. Рядом с рысью сильнее против элиты. Рысь собирает опыт и охотится в радиусе %d." % int(LYNX_ALERT)
	lon.skill = "Охота"
	lon.skill_description = "На 4 с посылает рысь за целью в радиусе 495. На охоте укус сильнее, рядом с Лоном рысь снижает урон по нему на 18%."
	lon.health = 115.0
	lon.speed = 239.0
	lon.armor = 0.0
	lon.cooldown = 5.0
	lon.color = Color("#b2cc91")
	lon.seal = "Рысь восстанавливает Лону здоровье при возвращении"

	var swordsman: Profile = Profile.new()
	swordsman.name = "Мечник"
	swordsman.role = "Южный двор"
	swordsman.portrait_path = "res://art/ui/hero-portraits/swordsman.res"
	swordsman.portrait_region = Rect2(0, 0, 454, 239)
	swordsman.attack = "Смена гарды"
	swordsman.attack_description = "Чередует широкие удары. Третий удар сильнее по элите и боссам. Серия копит до пяти зарядов ярости."
	swordsman.skill = "Прорыв"
	swordsman.skill_description = "Рывок расходует ярость. Каждый заряд ускоряет и усиливает один следующий удар."
	swordsman.health = 150.0
	swordsman.speed = 243.0
	swordsman.armor = 2.0
	swordsman.cooldown = 4.5
	swordsman.color = Color("#dfb472")
	swordsman.seal = "Прорыв добавляет два усиленных удара"

	var assassin: Profile = Profile.new()
	assassin.name = "Убийца"
	assassin.role = "Мастер кинжалов"
	assassin.portrait_path = "res://art/ui/hero-portraits/assassin.res"
	assassin.portrait_region = Rect2(0, 0, 408, 215)
	assassin.attack = "Парный рез"
	assassin.attack_description = "Каждый третий удар по одной цели критический. Крит сильнее по элите и боссам. Крит по боссу или добивание критом лечит."
	assassin.skill = "Подмена"
	assassin.skill_description = "Проскальзывает мимо врагов. Первый удар за следующие 2 с гарантированно критический."
	assassin.health = 110.0
	assassin.speed = 273.0
	assassin.armor = 0.0
	assassin.cooldown = 4.0
	assassin.color = Color("#d5a5ba")
	assassin.seal = "Первый удар после рывка повторяется из тени"
	return [vesper, garruk, mira, lon, swordsman, assassin]


static func combat_stats(kind: Kind, level: int, seal: bool) -> Stats:
	var stats: Stats = Stats.new()
	stats.dash = profile(kind).cooldown
	match kind:
		Kind.VESPER:
			stats.interval = 0.70 - 0.012 * mini(level - 1, 10)
			stats.damage = 41.0 + 8.8 * (level - 1)
			stats.crit = 10
			stats.crit_multiplier = 2.0
		Kind.GARRUK:
			stats.interval = 0.76
			stats.radius = 121.0
			stats.angle = 120
			stats.damage = 86.0 + level * 9.0
			stats.ram = 105.0 + 12.0 * level
			stats.heal = 6.0
		Kind.MIRA:
			stats.interval = 0.99
			stats.radius = 93.0 if seal else 76.0
			stats.slow = 35.0 if seal else 26.0
			stats.duration = 2.0
			stats.damage = 20.0 + level * 3.2
			stats.burst_radius = 96.0
			stats.burst = 72.0 + level * 7.0
		Kind.LON:
			stats.interval = 0.80
			stats.radius = 392.0
			stats.damage = 41.0 + 6.9 * level
		Kind.SWORDSMAN:
			stats.interval = 0.63
			stats.radius = 101.0
			stats.angle = 130
			stats.damage = 66.0 + 8.0 * level
		Kind.ASSASSIN:
			stats.interval = 0.35
			stats.radius = 83.0
			stats.angle = 112
			stats.crit_multiplier = 2.15
			stats.damage = 30.0 + 4.5 * level
	return stats
