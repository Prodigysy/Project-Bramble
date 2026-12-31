extends RefCounted

signal wave(site: Map.Site, number: int)
signal fight
signal announce(text: String)

const Unit = preload("res://game/wake_unit.gd")
const Map = preload("res://game/wake_map.gd")
const Danger = preload("res://game/wake_dangers.gd")
const Combat = Danger.Combat
const Relics = preload("res://game/wake_relics.gd")
const Site = Map.Site
const Region = Map.Region
const REACH: float = 102.0
const LABELS: Array[String] = [
	"Спустись на причал","Проверь весы","Поверни шпиль","Поверни шпиль","Забери осколок","К печам","Сними соль","Судовой сундук",
	"Дойди до двора","Открой жёлоб","Перелей ковш","Перелей ковш","Установи линзу","В архив","Остуди раны","Клеймо мастера",
	"Найди атлас","Раскрой атлас","Поверни сферу","Сверь каталог","Коснись купели","Отплыть","Лунная вода","Тайная опись",
]
const POSTS: Array[String] = [
	"Дай сигнал", "Разожги мехи", "Сними печать",
	"Подними флаг", "Отопри литейный зал", "Начни затмение",
	"Помяни моряков", "Запусти молот", "Разбуди зал",
	"Брось монету", "Принеси клятву", "Храни молчание",
]
const STASHES: Array[Site] = [Site.MARKET, Site.RUINS, Site.COVE]
const PASSIVE: Array[Site] = [Site.ENTRY, Site.PASS, Site.NORTH, Site.SOUTH, Site.LINK, Site.FORT, Site.HEIGHTS]
const HINTS: Array[String] = [
	"Северный шпиль открывает палубу. Южный ведёт к якорю.",
	"Центр быстрее. Два боковых ковша остудят стекло.",
	"Сфера ведёт на балкон или в галереи. Оба пути ведут к купели.",
]
const JOURNAL: Array[String] = [
	"Соль скрыла ступени. Вода отступит, когда маяк снова увидит море.",
	"На ободе линзы клеймо. Её выдули для подземного архива.",
	"Поля атласа залиты дождём. Последняя запись указывает час отлива.",
]

var map: Map
var relics: Relics
var region: Region
var visited: PackedInt32Array = PackedInt32Array()
var cleared: PackedInt32Array = PackedInt32Array()
var complete: PackedInt32Array = PackedInt32Array()
var left: PackedInt32Array = PackedInt32Array()
var remaining: PackedInt32Array = PackedInt32Array()
var delay: PackedFloat32Array = PackedFloat32Array()
var finds: int = 0
var bounty: bool = false
var trial_left: float = 0.0
var trial_age: float = 0.0
var trial_pulse: int = 0
var trial_done: bool = false
var sacrifice: bool = false
var blessing: float = 0.0
var finished: bool = false
var victory: bool = false
var choosing: bool = false
var orbit_pending: bool = false
var hero: Vector2
var surge: float = 6.54
var elapsed: float = 0.0
var route_timer: float = 0.0
var path: PackedVector2Array = PackedVector2Array()
var goal: Vector2
var tracking: bool = false
var pinned: int = -1
var objectives: PackedInt32Array = PackedInt32Array()
var crisis: String = ""
var focus_site: Site = Site.HALL


func _init(layout: Map, loadout: Relics) -> void:
	map = layout
	relics = loadout
	region = layout.region
	hero = map.spawn
	left.resize(map.places.size())
	remaining.resize(left.size())
	delay.resize(left.size())
	visited.append(Site.LANDING)
	cleared.append(Site.LANDING)
	complete.append(Site.LANDING)
	if map.leg == 1:
		complete.append(Site.WATCH)
	elif map.leg == 2:
		complete.append(Site.LOCK)
		visited.append(Site.LOCK)
		cleared.append(Site.LOCK)
	_update_guide()


func _start(id: Site) -> void:
	visited.append(id)
	if id == Site.ARENA and map.leg not in [1, 2]:
		pinned = -1
		map.sealed = true
		map.rebuild()
		fight.emit()
		return
	var groups: int = 2 if id in [Site.LOCK, Site.HALL, Site.FOCUS, Site.VAULT, Site.WATCH] else 1
	if id in [Site.REST, Site.SANCTUARY, Site.ALTAR, Site.HUNT]:
		groups = 0
	if region == Region.ARCHIVE and id == Site.WEST:
		groups = 2
	if id == Site.ARENA or (map.leg == 1 and id == Site.FOCUS):
		groups = 3
	elif map.leg == 2 and id in STASHES:
		groups = 2
	elif map.leg in [1, 2] and id in [Site.HALL, Site.WEST, Site.EAST] and (map.map_seed + id) % 2 == 0:
		groups = 1
	if groups==0:
		cleared.append(id)
		return
	remaining[id] = groups - 1
	wave.emit(id,0)


func _clear(game: Combat, site: Site) -> void:
	cleared.append(site)
	game.root_run.reward("%s_%d" % [map.chapter_key(),site],3 if site != Site.VAULT else 6)
	var gift: String = ""
	if _exit(site):
		game._gain_experience(64 + maxi(game.level - 20, 0) * 4)
		gift = "Охрана разбита. Подойди к метке и нажми E, чтобы идти дальше."
	elif site == Site.ARENA:
		gift = "Охрана разбита. Забери награду из казны."
	elif map.leg == 2 and site in STASHES:
		gift = "Забери печать из тайника."
	elif map.leg in [1, 2] and site in [Site.HALL, Site.WEST, Site.EAST, Site.FOCUS, Site.LOCK] and not interactable(site):
		gift = ""
	elif site == Site.LOCK:
		gift = ["Ударь в колокол башни. Мост к весовой опустится.", "В мехах тлеет уголь. Подай воздух в цех.", "Прикоснись к лунной печати. Проявится мост."][region]
	elif site == Site.WATCH:
		gift = "Открой последние ворота. Дальше отступить не получится."
	elif site == Site.HUNT:
		if trial_left > 0.0:
			bounty = true
			game.root_run.reward(map.chapter_key() + "_hunt", 10, 2)
			game._heal_with_feedback(game.max_hp * 0.31)
			gift = "Охота удалась · +18% урона элите." if map.leg in [1, 2] else "Охота удалась · против босса этой главы +18% урона."
		else:
			gift = "Стражи повержены, но время охоты истекло."
		trial_done = true
		trial_left = 0.0
	elif site in STASHES:
		gift = "Загляни в тайник. В нём спрятан фрагмент."
	elif site == Site.HALL:
		gift = ["Весовая свободна. Выбери один из двух шпилей.","Нажми E у тигля или перелей оба ковша.","Подойди к атласу и нажми E."][region]
	elif site == Site.FOCUS:
		gift = "Путь свободен. Забери реликвию перед боем."
	elif site == Site.VAULT:
		gift = "Тайник больше никто не охраняет."
	elif site in [Site.WEST,Site.EAST]:
		gift = "%s · %s" % [map.places[site].title,label(site)]
	if not gift.is_empty():
		announce.emit(gift)
	route_timer = 0.0


func _exit(site: Site) -> bool:
	return (map.leg == 1 and site == Site.FOCUS) or (map.leg == 2 and site == Site.WATCH)


func label(site: Site) -> String:
	if _exit(site):
		return "Перейти на карту %d/3" % (map.leg + 1)
	if site == Site.ARENA and map.leg in [1, 2]:
		return "Забрать награду из казны"
	if site == Site.ARENA and map.leg == 3:
		return "Возвращение в убежище"
	if map.leg == 2 and site in STASHES:
		return "Взять печать"
	match site:
		Site.LOCK:
			return POSTS[region]
		Site.WATCH:
			return POSTS[region + 3]
		Site.HUNT:
			return POSTS[region + 6]
		Site.ALTAR:
			return POSTS[region + 9]
		Site.SANCTUARY:
			return "Передохнуть"
	if site in STASHES:
		return "Взять фрагмент"
	if site in PASSIVE:
		return map.places[site].title
	return LABELS[region * 8 + site]


func _swell(game: Combat, danger: Danger, dt: float) -> void:
	crisis = ""
	if map.sealed or victory:
		return
	if (region == Region.HARBOR and Site.REST in complete) or (region == Region.ARCHIVE and Site.EAST in complete):
		return
	if game.enemies.is_empty() and not (region==Region.KILNS and map.direct and not (map.first and map.second)):
		return
	surge -= dt
	if surge > 0.0:
		if surge < 1.56:
			crisis = ["Прилив","Жар","Эхо атласа"][region]+" · %.1f с" % surge
		return
	surge = 8.86
	match region:
		Region.HARBOR:
			if Site.REST not in complete:
				var p: Vector2 = hero
				danger.lane(p-Vector2(481,87),p+Vector2(481,87),61.0,1.51,13.0,"Волна прилива",Danger.BELL)
		Region.KILNS:
			if map.direct and not (map.first and map.second) and map.on_channel(hero) and map.ground(hero) < 0:
				danger.disk(hero,87.0,1.17,16.0,"Жёлоб",Danger.FIRE,1.06)
				surge = 2.67
			elif not game.enemies.is_empty():
				danger.disk(hero,86.0,1.26,14.0,"Искра горна",Danger.FIRE,0.64)
		Region.ARCHIVE:
			if Site.EAST not in complete:
				danger.disk(hero,72.0,1.47,14.0,"Эхо атласа",Danger.STARS)
				danger.ring(hero,149.0,215.0,2.27,13.0,"След звезды",Danger.STARS)


func advance(game: Combat, danger: Danger, dt: float, units: Dictionary[Combat.Enemy, Unit]) -> void:
	elapsed += dt
	hero = game.player
	blessing = maxf(0.0, blessing - dt)
	if trial_left > 0.0 and not map.sealed:
		trial_left = maxf(0.0, trial_left - dt)
		trial_age += dt
		if trial_left <= 0.0:
			announce.emit("Охота окончена. Стражи остались на острове.")
		elif trial_age > (trial_pulse + 1) * 4.0 and trial_pulse < 2:
			trial_pulse += 1
			wave.emit(Site.HUNT, trial_pulse)
	route_timer -= dt
	if not victory and not map.sealed:
		for i: int in map.places.size():
			var site: Site = i as Site
			if not map.unlocked(site):
				continue
			var range_now: float = map.places[i].distance(hero)
			var arrived: bool = range_now < -17.0
			if site == Site.ARENA:
				arrived = map.districts[4].contains(hero, 52.0 if map.leg in [1, 2] else 103.0)
			if site not in visited and arrived and map.ground(hero) == map.places[i].land:
				_start(site)
				route_timer = 0.0
				if map.sealed:
					break
			if site in visited and site not in cleared and left[i] == 0:
				if site == Site.HUNT and trial_pulse < 2 and trial_left > 0.0:
					continue
				if remaining[i]>0:
					delay[i] += dt
					if delay[i]>0.76:
						remaining[i] -= 1
						delay[i] = 0.0
						wave.emit(site,1)
				else:
					_clear(game,site)
	_swell(game,danger,dt)
	if route_timer<=0.0:
		_update_guide(units)


func candidates() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	if map.leg == 1:
		ids.append(Site.FOCUS if map.started else Site.LOCK)
	elif map.leg == 2:
		if map.final_open:
			ids.append(Site.WATCH)
		else:
			for site: Site in STASHES:
				if site not in complete:
					ids.append(site)
	elif victory or map.vigil:
		ids.append(Site.ARENA)
	elif map.final_open:
		ids.append(Site.WATCH)
	elif not map.started:
		ids.append(Site.LOCK)
	elif Site.HALL not in cleared or (region==Region.ARCHIVE and Site.HALL not in complete):
		ids.append(Site.HALL)
	elif map.unlocked(Site.FOCUS):
		if region == Region.ARCHIVE and map.second and not map.first and Site.EAST not in complete:
			ids.append(Site.EAST)
		else:
			ids.append(Site.FOCUS)
	elif region == Region.ARCHIVE:
		ids.append(Site.WEST)
	else:
		if region==Region.KILNS and not map.first and not map.second:
			ids.append(Site.HALL)
		if not map.first:
			ids.append(Site.WEST)
		if not map.second:
			ids.append(Site.EAST)
	return ids


func can_mark(id: int) -> bool:
	if id < 0 or id >= map.places.size() or map.sealed:
		return false
	var site: Site = id as Site
	if map.leg in [1, 2]:
		return interactable(site)
	if site in [Site.EAST, Site.WEST, Site.FOCUS] and Site.HALL not in cleared:
		return false
	if site == Site.FOCUS and region == Region.ARCHIVE and map.second and not map.first and Site.EAST not in complete:
		return false
	return map.unlocked(site) and (site == Site.ARENA or interactable(site))


func describe(site: Site) -> String:
	if _exit(site):
		return label(site) if site in cleared else "Одолей охрану перехода"
	if map.leg in [1, 2] and site == Site.ARENA:
		return "Три волны охраны   ·   12 смолы и Сердце Древа"
	if map.leg == 2 and site in STASHES:
		return "Две печати откроют врата. Третья даст защиту и доступ к казне."
	if map.leg == 1 and site in STASHES:
		return "Собери три фрагмента для защиты и доступа к казне."
	if map.leg in [1, 2]:
		if site == Site.REST:
			return "Восстановить 43% здоровья"
		if site == Site.HUNT:
			return "Три отряда за 32 с  ·  +18% урона элите"
	match site:
		Site.HUNT:
			return "Три отряда за 32 с  ·  +18% урона боссу"
		Site.SANCTUARY:
			return "Восстановить 42% здоровья и получить 3 с защиты"
		Site.VAULT:
			return "Тайник  ·  +12% урона на 90 с"
		Site.ALTAR:
			return "Отдать 18% здоровья за +25% урона"
		Site.ARENA:
			return label(site) if victory else "Вход на арену закроется за тобой"
		Site.FOCUS:
			return "Одна из двух реликвий до конца забега"
		Site.REST:
			return ["Якорь ослабит прилив", "Сними ожоги", "Расширь укрытие при затмении"][region]
		Site.MARKET, Site.RUINS, Site.COVE:
			return "Фрагмент талисмана  ·  Собери три для защиты от урона"
	return label(site)


func select_goal(id: int, units: Dictionary[Combat.Enemy, Unit]) -> void:
	if not can_mark(id):
		return
	pinned = -1 if pinned == id else id
	_update_guide(units)


func _update_guide(units: Dictionary[Combat.Enemy, Unit] = {}) -> void:
	route_timer = 0.24
	objectives = candidates()
	focus_site = objectives[0] as Site
	for id: int in objectives:
		if hero.distance_to(map.features[id]) < hero.distance_to(map.features[focus_site]):
			focus_site = id as Site
	if not map.sealed:
		for i: int in visited:
			if i not in cleared and map.places[i].distance(hero)<120.0:
				focus_site = i as Site
	if can_mark(pinned):
		focus_site = pinned as Site
	else:
		pinned = -1
	var target: Vector2 = map.approach(focus_site)
	if focus_site == Site.ARENA and not victory and Site.ARENA not in cleared:
		target = map.center(Site.ARENA)
	tracking = false
	if not map.sealed and left[focus_site] in [1, 2]:
		var best: float = INF
		for unit: Unit in units.values():
			if unit.fading or unit.target.hp <= 0.0 or unit.site != focus_site:
				continue
			var distance: float = hero.distance_squared_to(unit.target.pos)
			if distance < best:
				best = distance
				target = unit.target.pos
				tracking = true
	path = map.route(hero,target) if not map.sealed or victory else PackedVector2Array()
	goal = target
	for p: Vector2 in path:
		if p.distance_to(hero)>77.0:
			goal = p
			break
	if not tracking and hero.distance_to(target)<236.0:
		goal = map.features[focus_site]


func interactable(id: Site) -> bool:
	if id == Site.ARENA:
		return (map.vigil and id not in complete) if map.leg in [1, 2] else victory
	if id in PASSIVE or id == Site.LANDING or not map.unlocked(id) or map.sealed:
		return false
	if map.leg in [1, 2]:
		return id not in complete and (_exit(id) or (map.leg == 1 and id == Site.LOCK) or id in STASHES or id in [Site.HUNT, Site.ALTAR, Site.VAULT, Site.REST, Site.SANCTUARY])
	if id==Site.WEST and region==Region.ARCHIVE:
		return not map.final_open and Site.HALL in complete and not (map.first and map.second)
	if id in complete:
		return false
	if id==Site.HALL and region==Region.KILNS:
		return not map.unlocked(Site.FOCUS)
	return not map.sealed


func nearest() -> int:
	var nearest_id: int = -1
	var closest: float = INF
	for i: int in map.features.size():
		if not interactable(i as Site):
			continue
		var distance: float = hero.distance_to(map.features[i])
		if distance < closest and distance <= reach(i as Site):
			nearest_id = i
			closest = distance
	return nearest_id


func reach(id: Site) -> float:
	var limit: float = REACH
	for disk: Vector3 in map.solids:
		if map.features[id].is_equal_approx(Vector2(disk.x,disk.y)):
			limit = maxf(limit,disk.z+76.0)
	return limit


func interact(game: Combat) -> void:
	hero = game.player
	var id: int = nearest()
	if choosing or id<0:
		return
	var site: Site = id as Site
	if site==Site.ARENA and victory:
		finished = true
		return
	if site not in cleared:
		announce.emit("Сначала одолей стражей площадки.")
		return
	if site == Site.ARENA:
		complete.append(site)
		game.root_run.reward(map.chapter_key() + "_treasury", 12, 1)
		announce.emit("Казна открыта · +12 смолы, Сердце Древа и подарок.")
		refocus()
		return
	if _exit(site):
		finished = true
		return
	if site in [Site.EAST,Site.WEST,Site.FOCUS] and Site.HALL not in cleared:
		announce.emit("Вернись в начало. Осталась охрана.")
		return
	if site==Site.FOCUS:
		if region==Region.ARCHIVE and map.second and not map.first and Site.EAST not in complete:
			announce.emit("Сверь атлас с Большим каталогом за мостом.")
			return
		choosing = true
		orbit_pending = false
		return
	if site==Site.WEST and region==Region.ARCHIVE:
		if map.first or map.second:
			align(1 if map.first else 0)
		else:
			choosing = true
			orbit_pending = true
		return
	if site == Site.LOCK:
		map.started = true
		if map.leg == 1:
			map.first = true
			map.second = true
			map.final_open = true
			complete.append(site)
			announce.emit("Мосты открыты. Цель · " + map.places[Site.FOCUS].title)
			refocus()
			return
		announce.emit(["Башня ответила. Иди к весам через причал.", "Пламя вернулось. Проверь тигель в разливочном дворе.", "Печать разомкнулась. Найди атлас за мостом."][region])
	elif site == Site.WATCH:
		map.vigil = true
		game._heal_with_feedback(game.max_hp * 0.23)
		announce.emit("Путь к боссу открыт. До перехода можно вернуться за добычей.")
	elif site == Site.SANCTUARY:
		game._heal_with_feedback(game.max_hp * 0.42)
		game.invulnerable = maxf(game.invulnerable, 3.0)
		announce.emit("Укрытие · восстановлено здоровье, 3 секунды защиты.")
	elif site in STASHES:
		finds += 1
		game._heal_with_feedback(game.max_hp * 0.12)
		if map.leg == 2 and finds == 2:
			map.final_open = true
			announce.emit("Обе печати у тебя. Врата открыты. Третья печать даст защиту.")
		elif map.leg == 2 and finds == 1:
			announce.emit("Первая печать. Выбери ещё один тайник.")
		elif finds == STASHES.size():
			game.root_run.reward(map.chapter_key() + "_fragments", 15, 2)
			if map.leg in [1, 2]:
				map.vigil = true
				announce.emit("Урон по герою −15%. Казна открыта и отмечена на карте.")
			else:
				announce.emit("Талисман собран · до конца главы входящий урон снижен на 15%.")
		else:
			announce.emit("Фрагмент талисмана · %d из 3. Ещё один тайник отмечен на карте." % finds)
	elif site == Site.HUNT:
		trial_left = 32.0
		cleared.remove_at(cleared.find(site))
		wave.emit(site, 0)
		announce.emit("Охота · одолей три отряда за 32 секунды.")
	elif site == Site.ALTAR:
		if game.hp <= game.max_hp * 0.19:
			announce.emit("Слишком мало здоровья для подношения.")
			return
		sacrifice = true
		blessing = 110.0
		game.hp -= game.max_hp * 0.18
		announce.emit("Подношение принято · весь урон +25% на 110 секунд.")
	elif site==Site.REST:
		game._heal_with_feedback(game.max_hp*0.43)
		announce.emit("Здоровье восстановлено." if map.leg in [1, 2] else ["Якорь ослабит прилив. Здоровье восстановлено.","Вода для закалки остудила ожоги.","Лунная вода расширит укрытие при затмении."][region])
	elif site==Site.VAULT:
		game.root_run.reward(map.chapter_key()+"_cache",9,1)
		game._heal_with_feedback(game.max_hp*0.18)
		relics.surge = 90.0
		announce.emit("Тайник · смола, сердце и +12% урона на 90 секунд.")
	elif site==Site.HALL:
		if region==Region.KILNS:
			map.direct = true
			surge = 0.63
			announce.emit("Жёлоб открыт. Берегись горячего стекла.")
		elif region==Region.ARCHIVE:
			announce.emit("Найди небесную сферу. Ей подчиняются мосты.")
		else:
			announce.emit("В журнале весов есть отметка о судовом сундуке.")
			game.root_run.reward(map.chapter_key() + "_customs", 3)
	else:
		if region==Region.ARCHIVE:
			announce.emit("В каталоге указан час отлива. Прочти его у купели.")
		else:
			map.first = map.first or site==Site.WEST
			map.second = map.second or site==Site.EAST
			if region==Region.KILNS:
				announce.emit("Стекло остыло. Боковые мосты открыты." if map.first and map.second else "Нужен второй ковш. Иди на другой край двора.")
			else:
				announce.emit("Путь по палубе открыт." if site==Site.WEST else "Иди к якорю. Сними с него соль перед боем.")
	complete.append(site)
	refocus()


func align(side: int) -> void:
	map.first = map.first or side==0
	map.second = map.second or side==1
	choosing = false
	orbit_pending = false
	if Site.WEST not in complete:
		complete.append(Site.WEST)
	announce.emit("Мост открыт. По пути можно найти лунную воду." if side == 0 else "Мост открыт. Найди Большой каталог.")
	refocus()


func take(game: Combat, index: int) -> void:
	if not choosing or index not in [0,1]:
		return
	if orbit_pending:
		align(index)
		return
	relics.add(region, index, map.leg == 3)
	choosing = false
	map.final_open = true
	complete.append(Site.FOCUS)
	game._heal_with_feedback(game.max_hp*0.27)
	game.root_run.reward(map.chapter_key()+"_key",7,1)
	announce.emit(["Осколок линзы найден. Подними флаг у лоцманских врат.","Линза рассеяла жар. Отопри литейные врата.","В купели видна лестница вниз. Найди Зал затмения."][region])
	refocus()


func refocus() -> void:
	map.rebuild()
	_update_guide()


func objective() -> String:
	if map.leg > 0:
		return "%d/3  ·  %s" % [map.leg, _goal_text()]
	return _goal_text()


func _goal_text() -> String:
	if map.leg == 3 and victory:
		return "Возвращение в убежище"
	if victory:
		return ["К грузовому подъёмнику","Войди в архив","Спустись на причал"][region]
	if map.sealed:
		return Map.TITLES[region]
	if focus_site in visited and focus_site not in cleared and (focus_site != Site.ARENA or map.leg in [1, 2]):
		if left[focus_site] == 0:
			return "Идёт подкрепление"
		return "Зачисти район · %d" % left[focus_site]
	if pinned >= 0:
		return map.places[pinned].title
	if map.leg == 2 and not map.final_open:
		return "Печати  %d/2" % finds
	if map.leg in [1, 2]:
		return map.places[focus_site].title
	if map.vigil:
		return map.places[Site.ARENA].title
	if map.final_open:
		return map.places[Site.WATCH].title
	if objectives.size()>1:
		return "Выбери причал" if region==Region.HARBOR else "Выбери жёлоб"
	return map.places[focus_site].title


func hint() -> String:
	if not crisis.is_empty():
		return crisis
	var close: int = nearest()
	if close >= 0 and (close in cleared or victory):
		if close == Site.ALTAR:
			return "E   ·   −18% здоровья за +25% урона на 110 с"
		if close == Site.HUNT:
			return "E   ·   Охота за 32 с   ·   +18% урона элите" if map.leg in [1, 2] else "E   ·   Охота за 32 с   ·   +18% урона боссу"
		if close == Site.SANCTUARY:
			return "E   ·   Отдых   ·   Восстановить 42% здоровья"
		return "E   ·   " + label(close as Site)
	if trial_left > 0.0 and not map.sealed:
		return "Охота · %.1f с · волна %d из 3" % [trial_left, trial_pulse + 1]
	if map.sealed:
		return ""
	if tracking and left[focus_site] > 0:
		return "Красная метка ведёт к оставшимся стражам"
	if pinned >= 0:
		return describe(pinned as Site)
	if map.leg == 2 and not map.final_open:
		return "Собери две печати из трёх   ·   M   Карта"
	if map.leg == 1:
		return "Пробейся к переходу   ·   M   Карта" if map.started else "Освободи мост   ·   M   Карта"
	if map.final_open:
		return "M   Карта   ·   Иди по золотой нити"
	if not map.started:
		return JOURNAL[region]
	if objectives.size()>1:
		if map.leg == 3 and region == Region.HARBOR:
			return "Судовой шпиль ведёт на палубу, якорный даёт путь к якорю."
		if map.leg == 3 and region == Region.KILNS:
			return "E у тигля откроет горячий жёлоб. Два ковша остудят стекло."
		return HINTS[region]
	return "Иди к цели   ·   M   Карта"
