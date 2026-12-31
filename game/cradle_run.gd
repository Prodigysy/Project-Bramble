extends Node3D

const Neighbors = preload("res://game/enemy_neighbors.gd")

const Combat = preload("res://game/bramble.gd")
const Map = preload("res://game/cradle_map.gd")
const World = preload("res://game/cradle_world.gd")
const Unit = preload("res://game/cradle_unit.gd")
const Heart = preload("res://game/cradle_heart.gd")
const Hazards = preload("res://game/cradle_hazards.gd")
const Chart = preload("res://game/cradle_chart.gd")
const Meter = preload("res://game/encounter_meter.gd")
const Kind = Unit.Kind
const INTERACTION: float = 102.0

var map: Map = Map.new()
var world: World = World.new()
var navigation: Chart = Chart.new()
var hazards: Hazards
var heart: Heart
var units: Dictionary[Combat.Enemy, Unit] = {}
var neighbors: Neighbors = Neighbors.new()
var bulbs: Array[Unit] = []
var roots_left: Array[int] = [1,2]
var waves: Array[bool] = [false,false]
var fed: bool = false
var entered_lab: bool = false
var used: bool = false
var clock: float = 0.0
var strength: float = 1.0
var notice_left: float = 0.0
var message: String = ""
var lead: Vector3 = Vector3.ZERO
var extra_span: float = 0.0
var player: Vector2
var victory: bool = false
var last_objective: Vector2 = Vector2.INF


func enter(game: Combat, light: DirectionalLight3D, environment: Environment) -> void:
	game.add_child(self)
	add_child(world)
	world.assemble(light,environment)
	hazards = Hazards.new(world)
	navigation.attach(game.hud, map)
	game.player = Map.SPAWN
	player = game.player
	strength = clampf(0.30 + game.level * 0.05834, 0.36, 1.0)
	heart = Heart.new(world,map,strength)
	heart.wave_requested.connect(_reinforce.bind(game))
	heart.message.connect(announce)
	world.tick(player, clock, 0.0, map, used)
	navigation.sync(player, Map.REAGENT, false, false)


func announce(text: String) -> void:
	message = text
	notice_left = 4.25


func interact(game: Combat) -> void:
	if not map.revealed and game.player.distance_to(Map.REAGENT) <= INTERACTION:
		map.revealed = true
		game._gain_experience(24)
		game._heal_with_feedback(game.max_hp * 0.47)
		announce("Реактив Миры проявил нить. Она тянется от амулета к Шадоу.")
		_spawn(game, Kind.BITER, Vector2(1445,2484))
		_spawn(game, Kind.BITER, Vector2(1561,2407))
		_spawn(game, Kind.MOTH, Vector2(1500,2276))
	elif _aid() and game.player.distance_to(Map.AMPOULE) <= INTERACTION:
		if game.hp >= game.max_hp:
			announce("Здоровье уже полное. Настой можно оставить на обратный путь.")
			return
		used = true
		game._heal_with_feedback(game.max_hp * 0.38)
		announce("Настой Миры восстановил здоровье.")
	elif not map.unlocked() and game.player.distance_to(Map.GATES[1]) < INTERACTION:
		announce("Врата питают два нароста. Разорви связь в обоих крыльях.")


func _aid() -> bool:
	return map.freed.has(true) and not used and not map.sealed


func _spawn(game: Combat, type: Kind, point: Vector2, wing: int = -1, elite: bool = false) -> Unit:
	var unit: Unit = Unit.new(type, point, world, strength, elite)
	unit.wing = wing
	units[unit.target] = unit
	if type != Kind.CYST:
		game.enemies.append(unit.target)
	else:
		unit.model.shielded = true
		unit.cooldown = 2.69
	return unit


func _laboratory(game: Combat) -> void:
	entered_lab = true
	_spawn(game, Kind.GARDENER, Vector2(1441,2040))
	_spawn(game, Kind.BITER, Vector2(1284,1975))
	_spawn(game, Kind.MOTH, Vector2(1726,2022))
	_spawn(game, Kind.BITER, Vector2(1652,2158))
	for i: int in Map.BULBS.size():
		var bulb: Unit = _spawn(game, Kind.CYST, Map.BULBS[i], i)
		bulbs.append(bulb)
	announce("Слева Инкубатор, справа Реликварий. Начни с любого крыла.")


func _wing(game: Combat, index: int) -> void:
	waves[index] = true
	if index == 0:
		_spawn(game, Kind.KNOT, Map.FEEDERS[0], index)
		for point: Vector2 in [Vector2(661,1902),Vector2(551,2207),Vector2(729,1988)]:
			_spawn(game, Kind.BITER, point)
		_spawn(game, Kind.MOTH, Vector2(474,1866))
		_spawn(game, Kind.GARDENER, Vector2(355,2158))
		announce("Сначала разбей золотой узел. Тогда нарост раскроется.")
	else:
		_spawn(game, Kind.KNOT, Map.FEEDERS[1], index)
		_spawn(game, Kind.KNOT, Map.FEEDERS[2], index)
		_spawn(game, Kind.GARDENER, Vector2(2339,2061))
		_spawn(game, Kind.MOTH, Vector2(2524,2182))
		_spawn(game, Kind.MOTH, Vector2(2485,1918))
		_spawn(game, Kind.BITER, Vector2(2238,2013))
		_spawn(game, Kind.BITER, Vector2(2660,2157))
		announce("Реликварий питают две жилы. Уничтожь оба золотых узла.")


func _reinforce(game: Combat) -> void:
	_spawn(game, Kind.BITER, Map.HEART + Vector2(211,-197), -1, true)
	_spawn(game, Kind.MOTH, Map.HEART + Vector2(-234,-172), -1, true)


func _progress(game: Combat) -> void:
	if not map.revealed or map.sealed:
		return
	if not entered_lab and player.y < 2430.0:
		_laboratory(game)
	if not entered_lab:
		return
	for i: int in 2:
		if not waves[i] and absf(player.x - Map.CENTRES[Map.WINGS[i]].x) < 612.0:
			_wing(game,i)
		if map.freed[i] or roots_left[i] > 0:
			continue
		var bud: Unit = bulbs[i]
		if bud.model.shielded:
			bud.model.shielded = false
			game.enemies.append(bud.target)
			announce("Защита снята. Уничтожь раскрывшийся нарост.")
	if map.unlocked() and player.y < 1560.0 and not fed:
		fed = true
		_spawn(game, Kind.GARDENER, Vector2(1491,1297), -1, true)
		_spawn(game, Kind.BITER, Vector2(1446,1171))
		_spawn(game, Kind.BITER, Vector2(1553,1090))
		announce("За мостом путь назад закроется. Приготовься к бою.")
	if map.unlocked() and player.y < 1050.0:
		heart.awaken(game)
		for unit: Unit in units.values():
			if unit.target.hp > 0.0 and not map.available(unit.target.pos, 20.0):
				var side: float = unit.side
				unit.target.pos = Map.HEART + Vector2(side * 362.0, 189.0)
				unit.rushing = 0.0
				unit.windup = 0.0
				unit.cooldown = 1.39


func move_player(origin: Vector2, target: Vector2) -> Vector2:
	var where: Vector2 = map.walk(origin, target)
	if heart.active():
		var from_body: Vector2 = where - heart.body.target.pos
		if from_body.length_squared() < 67.0 * 67.0 and not from_body.is_zero_approx():
			var edge: Vector2 = heart.body.target.pos + from_body.normalized() * 67.0
			if map.available(edge, 14.0):
				where = edge
	return where


func push(target: Combat.Enemy, motion: Vector2) -> void:
	var unit: Unit = units.get(target)
	if unit != null and unit.kind < Kind.KNOT and unit.rushing <= 0.0:
		target.pos = map.walk(target.pos, target.pos + motion, 18.0)


func reward(game: Combat, target: Combat.Enemy) -> void:
	if target == heart.body.target:
		game.invulnerable = maxf(3.0, game.invulnerable)
		game.root_run.reward("heart", 28, 4)
		announce("Сердце умолкло. Амулет всё ещё горит.")
		return
	var unit: Unit = units.get(target)
	if unit == null:
		return
	unit.fading = true
	match unit.kind:
		Kind.KNOT:
			roots_left[unit.wing] -= 1
			game._gain_experience(18)
		Kind.CYST:
			map.freed[unit.wing] = true
			game._gain_experience(32)
			game.root_run.reward("cradle_wing_%d" % unit.wing, 7, 1)
			game._add_gem(target.pos, 36, 11.0)
			announce("Северные врата открыты. Иди к Мосту жил." if map.unlocked() else "Лаборатория ожила. У северных врат доступен настой.")
		_:
			game._add_gem(target.pos, 20 if unit.kind == Kind.GARDENER else 14)


func advance(game: Combat, delta: float) -> void:
	clock += delta
	player = game.player
	notice_left = maxf(0.0, notice_left - delta)
	_progress(game)
	if heart.body.target.hp <= 0.0:
		if heart.dying == 0.0:
			for remaining: Combat.Enemy in game.enemies:
				remaining.hp = 0.0
			game.enemies.clear()
			game.shots.clear()
			hazards.clear()
			for unit: Unit in units.values():
				unit.fading = true
		victory = heart.dying >= 1.0
	heart.advance(game, hazards, delta)
	neighbors.rebuild(game.enemies)
	for target: Combat.Enemy in units.keys():
		var unit: Unit = units[target]
		if unit.fading:
			unit.dying = minf(1.0, unit.dying + delta * 2.63)
			if unit.dying >= 1.0:
				unit.model.queue_free()
				units.erase(target)
				continue
		else:
			var old: Vector2 = target.pos
			unit.advance(game, map, hazards, delta, neighbors)
			if neighbors.enabled and target.pos != old:
				neighbors.moved(target, old)
			if unit.kind == Kind.CYST and waves[unit.wing] and target.pos.distance_to(player) < 461.0:
				unit.cooldown -= delta
				if unit.cooldown <= 0.0:
					unit.cooldown = 3.87
					hazards.bloom(player, 76.0, 1.23, 13.0, "Шипы нароста")
		unit.update_pose(delta, player)
	hazards.advance(game, delta)
	world.tick(player, clock, delta, map, used)
	last_objective = goal()
	navigation.sync(player, last_objective, heart.active(), _aid())
	var framing: float = 1.0 - exp(-3.2 * delta)
	var offset: Vector2 = Vector2.ZERO
	if heart.active():
		offset = (heart.body.target.pos - player) * (0.40 if heart.phase < 3 else 0.28)
		offset = offset.limit_length(166.0) - Vector2(0, 48)
	lead = lead.lerp(Map.world(offset), framing)
	extra_span = lerpf(extra_span, 3.64 if map.sealed else 0.0, framing)



func goal() -> Vector2:
	if not map.revealed:
		return Map.REAGENT
	if not entered_lab:
		return Map.CENTRES[Map.Place.LAB]
	if heart.active():
		return heart.link.target.pos if heart.link != null else heart.body.target.pos
	if map.unlocked():
		return Map.HEART
	var wing: int = 0 if player.x < 1500.0 else 1
	if map.freed[wing]:
		wing = 1 - wing
	if not waves[wing]:
		return Map.CENTRES[Map.WINGS[wing]]
	var nearest: Vector2 = Map.BULBS[wing]
	var best: float = INF
	for unit: Unit in units.values():
		if unit.wing == wing and unit.kind == Kind.KNOT and unit.target.hp > 0.0:
			var distance: float = player.distance_squared_to(unit.target.pos)
			if distance < best:
				best = distance
				nearest = unit.target.pos
	return nearest


func objective() -> String:
	if not map.revealed:
		return "Примени реактив Миры [E]" if player.distance_to(Map.REAGENT) <= INTERACTION else "Подойди к реактиву Миры"
	if not entered_lab:
		return "Пройди к лаборатории"
	if not map.unlocked():
		for i: int in 2:
			if not waves[i] or map.freed[i] or absf(player.x - Map.CENTRES[Map.WINGS[i]].x) > 592.0:
				continue
			return "Разорви питающие связи · осталось %d" % roots_left[i] if roots_left[i] > 0 else "Разбей открытый нарост"
		return "Уничтожь наросты в крыльях · %d/2" % map.freed.count(true)
	if not map.sealed:
		return "Перейди северный мост"
	if heart.body.target.hp <= 0.0:
		return "Сердце Терновника повержено"
	if heart.link != null:
		return "Разбей золотой узел"
	return "Уклоняйся от натиска" if heart.phase == 3 else "Атакуй открытое Сердце"


func notice() -> String:
	if hazards.crown != null and hazards.crown.age < hazards.crown.delay + 0.54:
		return "Терновый венец   ·   Иди в просвет или пройди сквозь волну рывком"
	if _aid() and player.distance_to(Map.AMPOULE) <= INTERACTION:
		return "Настой Миры [E] · восстановить 38% здоровья"
	if notice_left > 0.0:
		return message
	if map.freed.count(true) == 1 and absf(player.x - 1500.0) < 401.0:
		return "Остался Реликварий справа" if map.freed[0] else "Остался Инкубатор слева"
	return ""


func draw(canvas: Node2D, project: Callable) -> void:
	hazards.draw(canvas, project)
	for unit: Unit in units.values():
		if unit.fading:
			continue
		unit.telegraph(canvas, project)
		if unit.kind == Kind.KNOT and roots_left[unit.wing] > 0:
			_thread(canvas, project, unit.target.pos, Map.BULBS[unit.wing])
		if not navigation.expanded and (unit.target.hp < unit.target.max_hp or unit.kind == Kind.KNOT):
			_health(canvas, project, unit)
	if heart.active():
		if heart.warning > 0.0:
			Hazards.lane(canvas,project,heart.body.target.pos,heart.rush_end,71.0,1.0 - heart.warning / Heart.LUNGE_WARNING)
		if heart.link != null:
			_thread(canvas,project,heart.link.target.pos,heart.body.target.pos)
			if not navigation.expanded:
				_health(canvas,project,heart.link)
		if not navigation.expanded:
			var health: float = heart.body.target.hp / heart.body.target.max_hp
			Meter.draw(canvas,"Сердце Терновника",health,Heart.HEART_MARKS,heart.caption(),heart.link == null,1.0 if heart.link != null else 0.0)
	if navigation.expanded or heart.dying > 0.0:
		return
	var marker: Vector2 = project.call(last_objective if last_objective.is_finite() else Map.REAGENT)
	Meter.bearing(canvas, marker, Meter.CREAM)
	if not map.revealed:
		_prompt(canvas,project,Map.REAGENT,player.distance_to(Map.REAGENT) <= INTERACTION)
	elif _aid():
		_prompt(canvas,project,Map.AMPOULE,player.distance_to(Map.AMPOULE) <= INTERACTION)


func _health(canvas: Node2D, project: Callable, unit: Unit) -> void:
	var pos: Vector2 = project.call(unit.target.pos)
	var important: bool = unit.kind >= Kind.KNOT
	var at: Vector2 = pos - Vector2(0, 68 if important or unit.kind == Kind.GARDENER else 55)
	if at.y < (135.0 if heart.active() else 92.0):
		return
	var size: Vector2 = Vector2(63, 5) if important else Vector2(37, 3)
	var bar: Rect2 = Rect2((at - size * 0.5).round(),size)
	var tint: Color = Color("#ffbc53") if unit.kind == Kind.KNOT else Color("#dc4154")
	canvas.draw_rect(bar.grow(1.0), Meter.INK)
	bar.size.x *= clampf(unit.target.hp / unit.target.max_hp,0.0,1.0)
	canvas.draw_rect(bar,tint)
	if unit.kind == Kind.KNOT:
		_text(canvas,at - Vector2(0,7),"Узел",Meter.CREAM)


func _text(canvas: Node2D, pos: Vector2, text: String, tint: Color) -> void:
	var origin: Vector2 = pos - Vector2(55,0)
	canvas.draw_string_outline(Meter.TYPE,origin,text,HORIZONTAL_ALIGNMENT_CENTER,110,16,5,Meter.INK)
	canvas.draw_string(Meter.TYPE,origin,text,HORIZONTAL_ALIGNMENT_CENTER,110,16,tint)


func _prompt(canvas: Node2D, project: Callable, point: Vector2, nearby: bool) -> void:
	var at: Vector2 = project.call(point)
	at.y -= 69.0 + 2.71 * sin(clock * 3.56)
	if at.y < 103.0:
		return
	canvas.draw_circle(at, 13.0, Meter.INK, true, -1.0, true)
	canvas.draw_arc(at, 12.0, 0.0, TAU, 30, Meter.JADE, 1.48, true)
	_text(canvas,at + Vector2.DOWN * 5.0,"E" if nearby else "+",Meter.JADE)


func _thread(canvas: Node2D, project: Callable, start: Vector2, end: Vector2) -> void:
	var a: Vector2 = project.call(start)
	var b: Vector2 = project.call(end)
	var path: PackedVector2Array = []
	for i: int in 27:
		var t: float = i / 26.0
		var point: Vector2 = a.lerp(b, t) + Vector2.UP * (25.0 + 24.0 * sin(t * PI) + 2.0 * sin(t * 13.0 - clock * 4.0))
		path.append(point)
	canvas.draw_polyline(path,Color("#582126c2"),6.2,true)
	canvas.draw_polyline(path,Color("#fca94cbe"),3.2,true)
	canvas.draw_polyline(path,Color("#fff5b4"),1.1,true)
	for j: int in 3:
		var step: float = fmod(clock * 14.0 + j * 8.67, 26.0)
		var pulse: Vector2 = path[int(step)].lerp(path[int(step)+1], fmod(step,1.0))
		canvas.draw_circle(pulse, 6.2, Color("#ffba5157"), true, -1.0, true)
		canvas.draw_circle(pulse, 2.88, Color("#fff9ba"), true, -1.0, true)
