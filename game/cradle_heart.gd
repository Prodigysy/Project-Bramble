extends RefCounted

signal wave_requested
signal message(text: String)

const Combat = preload("res://game/bramble.gd")
const Unit = preload("res://game/cradle_unit.gd")
const Map = preload("res://game/cradle_map.gd")
const Hazards = preload("res://game/cradle_hazards.gd")
const World = preload("res://game/cradle_world.gd")
const Kind = Unit.Kind
const HEART_MARKS: Array[float] = [0.68, 0.34]
const LUNGE_WARNING: float = 0.94
const OPEN_TIME: float = 10.0

var body: Unit
var link: Unit
var area: World
var path: Map
var strength: float
var phase: int = 0
var socket: int = -1
var exposure: float = 0.0
var warmup: float = 0.0
var recharge: float = 0.0
var attacks: int = 0
var warning: float = 0.0
var lunge: float = 0.0
var rush_end: Vector2
var struck: bool = false
var direction: Vector2
var dying: float = 0.0


func _init(world: World, map: Map, power: float) -> void:
	area = world
	path = map
	strength = power
	body = Unit.new(Kind.HEART, Map.HEART, area, power)
	body.model.shielded = true


func active() -> bool:
	return phase > 0 and body.target.hp > 0.0


func awaken(game: Combat) -> void:
	path.sealed = true
	phase = 1
	warmup = 1.15
	recharge = 1.26
	_feed(game)
	message.emit("Золотая жила ведёт к узлу. Разорви связь, чтобы снять щит.")


func limit(damage: float) -> float:
	if phase < 1 or link != null:
		return 0.0
	if phase == 3:
		return minf(damage, body.target.hp)
	return clampf(damage, 0.0, maxf(0.0, body.target.hp - body.target.max_hp * HEART_MARKS[phase - 1]))


func _feed(game: Combat) -> void:
	game.enemies.erase(body.target)
	body.model.shielded = true
	socket = (socket + 1) % Map.SOCKETS.size()
	link = Unit.new(Kind.KNOT, Map.SOCKETS[socket], area, strength * (1.14 if phase == 2 else 1.0))
	game.enemies.append(link.target)
	exposure = 0.0
	recharge = maxf(recharge, 1.03)


func _expose(game: Combat, hazards: Hazards) -> void:
	link.model.queue_free()
	link = null
	body.model.shielded = false
	exposure = OPEN_TIME
	game.enemies.append(body.target)
	hazards.crown = Hazards.Crown.new(game.player, phase, 1.0 if socket % 2 == 0 else -1.0)
	recharge = maxf(recharge, 1.95)
	message.emit("Лепестки раскрылись. Бей по Сердцу!")


func _next(game: Combat, hazards: Hazards) -> void:
	phase += 1
	body.model.strike = 0.0
	warmup = 1.29
	attacks = 0
	recharge = 1.49
	warning = 0.0
	hazards.clear()
	if phase == 2:
		_feed(game)
		wave_requested.emit()
		message.emit("Пробуждаются венценосцы. Не задерживайся в зелёных лужах.")
	else:
		exposure = 0.0
		body.model.raised = true
		body.model.shielded = false
		message.emit("Сердце вырвало корни. Уходи в сторону от разбега!")


func advance(game: Combat, hazards: Hazards, delta: float) -> void:
	if phase == 0:
		body.update_pose(delta, game.player)
		return
	if body.target.hp <= 0.0:
		dying = minf(1.0, dying + delta / 2.26)
		body.dying = dying
		body.update_pose(delta, game.player)
		return
	body.age_status(delta)
	var fraction: float = body.target.hp / body.target.max_hp
	if phase < 3 and fraction <= HEART_MARKS[phase - 1] + 0.00001:
		_next(game, hazards)
	if link != null:
		if link.target.hp <= 0.0:
			_expose(game, hazards)
		else:
			link.age_status(delta)
			link.update_pose(delta, game.player)
	elif phase < 3:
		exposure = maxf(0.0, exposure - delta)
		if exposure == 0.0:
			_feed(game)
			message.emit("Щит вернулся. Найди новый светящийся узел.")
	warmup = maxf(0.0, warmup - delta)
	if warmup <= 0.0:
		recharge = maxf(0.0, recharge - delta)
		if phase == 3:
			_chase(game, hazards, delta)
		else:
			_rooted(game, hazards)
	body.update_pose(delta, game.player)


func _rooted(game: Combat, hazards: Hazards) -> void:
	body.model.direction = Map.HEART.direction_to(game.player)
	body.model.attack = &"Strike" if attacks % 2 == 0 else &"Rend"
	body.model.strike = clampf((0.79 - recharge) / 0.79, 0.0, 1.0)
	if recharge > 0.0:
		return
	if attacks % 2 == 0:
		var rot: float = (game.player - Map.HEART).angle()
		var count: int = 11 if phase == 1 else 15
		game._enemy_burst(Map.HEART, rot, count, TAU / count, 196.0, 14.0, "Шипы Сердца")
		if phase == 2:
			var flank: Vector2 = body.model.direction.orthogonal()
			for k: int in [-1, 1]:
				hazards.bloom(Map.HEART + flank * 165.0 * k, 95.0, 1.16, 17.0, "Перекрёстные шипы")
	else:
		var point: Vector2 = game.player
		if phase == 1:
			hazards.bloom(point, 97.0, 1.09, 19.0, "Разлом Сердца")
			var far: Vector2 = point + body.model.direction.orthogonal() * 135.0
			if far.distance_to(Map.HEART) < 481.0:
				hazards.bloom(far, 74.0, 1.38, 17.0, "Разлом Сердца")
		else:
			hazards.bloom(point, 101.0, 1.14, 11.0, "Едкая кровь Сердца", true)
			var dir: Vector2 = body.model.direction.rotated(1.8 if attacks % 4 == 1 else -1.8)
			hazards.bloom(Map.HEART + dir * 198.0, 113.0, 1.39, 11.0, "Едкая кровь Сердца", true)
	attacks += 1
	recharge = 2.54 if phase == 1 else 2.26


func _chase(game: Combat, hazards: Hazards, delta: float) -> void:
	var pos: Vector2 = body.target.pos
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - delta)
		body.target.pos = pos.move_toward(rush_end, 712.0 * delta)
		if not struck and game._hit_segment(game.player, pos, body.target.pos, 71.0):
			game._hurt(23.0, "Натиск Сердца")
			struck = true
		body.model.stride = 1.0
		body.model.strike = 0.0
		if body.target.pos.distance_squared_to(rush_end) < 1.0 or lunge <= 0.0:
			lunge = 0.0
			recharge = 1.92
			hazards.bloom(body.target.pos, 133.0, 0.96, 20.0, "Топот Сердца")
			attacks += 1
			if attacks % 2 == 1:
				hazards.crown = Hazards.Crown.new(game.player, phase, -1.0 if attacks % 4 == 1 else 1.0)
			else:
				game._enemy_burst(body.target.pos, direction.angle(), 9, TAU / 9.0, 168.0, 12.0, "Шипы Сердца")
		return
	if warning > 0.0:
		warning = maxf(0.0, warning - delta)
		body.model.stride = 0.0
		body.model.attack = &"Lunge"
		body.model.strike = 1.0 - warning / LUNGE_WARNING
		if warning == 0.0:
			lunge = 0.82
			struck = false
		return
	direction = pos.direction_to(game.player)
	body.model.direction = direction
	if recharge <= 0.0:
		rush_end = path.walk(pos, pos + direction * clampf(pos.distance_to(game.player) + 99.0, 197.0, 468.0), 71.0)
		if pos.distance_to(rush_end) > 103.0:
			warning = LUNGE_WARNING
		else:
			hazards.bloom(pos, 166.0, 1.05, 22.0, "Топот Сердца")
			recharge = 2.07
		return
	body.model.stride = 0.0
	if pos.distance_to(game.player) > 94.0 and recharge < 1.61:
		body.target.pos = path.walk(pos, pos + direction * body.pace(game) * delta, 71.0)
		body.model.stride = 1.0


func caption() -> String:
	if link != null:
		return "Щит · узел %d" % (socket + 1)
	if phase < 3:
		return "Уязвимо · %.1f с" % exposure
	return "Натиск" if lunge > 0.0 or warning > 0.0 else "Без корней"
