extends Node2D

enum Stage { GROVE, PORTAL, THRONE, WON, LOST }
enum Foe { CRAWLER, SHOOTER, GOLEM, QUEEN }
enum Menu { NONE, START, UPGRADE, PAUSE, RESULT }

const CENTER := Vector2(640, 372)
const GROVE := Rect2(31, 94, 1218, 594)
const ALTAR := Vector2(380, 426)
const ALTAR_RADIUS := 70.0
const THRONE_RADIUS := 288.0
const PORTAL := Vector2(640, 210)
const SURVIVE_TIME := 205.0
const BOSS_LIMIT := 110.0
const HP_MAX := 120.0
const DASH_COOLDOWN := 5.0
const PLAYER_RADIUS := 13.0
const INK := Color("#101520")
const GOLD := Color("#efc67a")
const MINT := Color("#68e0b9")
const DANGER := Color("#ff365f")
const HUD = preload("res://game/hud.gd")

class Enemy:
	var kind: Foe
	var pos: Vector2
	var hp: float
	var max_hp: float
	var radius: float
	var speed: float
	var attack: float = 1.4
	var flash: float

	func _init(type: Foe, origin: Vector2, health: float, size: float, pace: float) -> void:
		kind = type
		pos = origin
		hp = health
		max_hp = health
		radius = size
		speed = pace


class Shot:
	var pos: Vector2
	var velocity: Vector2
	var age: float
	var life: float
	var power: float
	var hostile: bool
	var returns: bool
	var returning: bool
	var hits: Array[Enemy] = []

	func _init(origin: Vector2, motion: Vector2, ttl: float, damage: float, enemy_shot: bool) -> void:
		pos = origin
		velocity = motion
		life = ttl
		power = damage
		hostile = enemy_shot


class Gem:
	var pos: Vector2
	var value: int

	func _init(origin: Vector2, amount: int) -> void:
		pos = origin
		value = amount


@onready var hud: HUD = $Interface/HUD
var rng := RandomNumberGenerator.new()
var stage: Stage = Stage.GROVE
var menu: Menu = Menu.START
var player := CENTER
var aim := Vector2.RIGHT
var dash_direction := Vector2.RIGHT
var hp := HP_MAX
var time := 0.0
var throne_time := 0.0
var auto_aim := true
var dash_cooldown := 0.0
var dash_time := 0.0
var invulnerable := 0.0
var fire_cooldown := 0.0
var spawn_cooldown := 0.0
var xp := 0
var level := 1
var feather := 0
var amber := 0
var temper := 0
var fused := false
var mutated := false
var seal_available := false
var seal_position := Vector2.ZERO
var golem_spawned := false
var altar_done := false
var altar_charge := 0.0
var banner := ""
var banner_time := 0.0
var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
var gems: Array[Gem] = []
var queen: Enemy
var phase := 1
var phase_three_safe_until := INF
var intermission := 0.0
var spiral_time := 0.0
var spiral_angle := 0.0
var beam_cooldown := 0.0
var beam_charge := 0.0
var beam_flash := 0.0
var beam_direction := Vector2.RIGHT
var beam_length := 0.0
var pillars: Array[Vector2] = [
	CENTER + Vector2(-132, -110), CENTER + Vector2(132, -110),
	CENTER + Vector2(-132, 110), CENTER + Vector2(132, 110),
]
var pillar_hp: Array[int] = [3, 3, 3, 3]
var move_finger := -1
var touch_origin := Vector2.ZERO
var touch_axis := Vector2.ZERO
var touch_dash := false
var touch_controls := false


func _ready() -> void:
	hud.choice_selected.connect(_choose)
	hud.show_menu("Project Bramble", "Веспер · Алтарь Жатвы · Дуэль с Сильварией", ["Начать забег"])
	_refresh_hud()


func _reset() -> void:
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and menu in [Menu.NONE, Menu.PAUSE]:
		if menu == Menu.PAUSE:
			_choose(0)
		else:
			menu = Menu.PAUSE
			move_finger = -1
			touch_axis = Vector2.ZERO
			hud.show_menu("Пауза", "WASD / стрелки · Пробел / ПКМ — рывок · Tab — прицел", ["Продолжить", "Заново"])
	if menu != Menu.NONE:
		return
	if event.is_action_pressed("toggle_aim") and not event.is_echo():
		auto_aim = not auto_aim
	if event is InputEventScreenTouch:
		touch_controls = true
		if not event.pressed and event.index == move_finger:
			move_finger = -1
			touch_axis = Vector2.ZERO
		elif event.pressed and event.position.x < 640 and move_finger == -1:
			move_finger = event.index
			touch_origin = event.position
		elif event.pressed and event.position.distance_to(Vector2(1165, 613)) < 62:
			touch_dash = true
		elif event.pressed and event.position.distance_to(Vector2(1207, 137)) < 32:
			menu = Menu.PAUSE
			move_finger = -1
			touch_axis = Vector2.ZERO
			hud.show_menu("Пауза", "Левая половина — движение · Кнопка справа — рывок", ["Продолжить", "Заново"])
	elif event is InputEventScreenDrag and event.index == move_finger:
		touch_axis = ((event.position - touch_origin) / 62.0).limit_length()


func _choose(index: int) -> void:
	if menu == Menu.RESULT or (menu == Menu.PAUSE and index == 1):
		_reset()
		return
	if menu == Menu.UPGRADE:
		match index:
			0:
				if feather < 3:
					feather += 1
				else:
					temper += 1
			1:
				if amber < 3:
					amber += 1
				else:
					hp = minf(HP_MAX, hp + 60.0)
			2:
				hp = minf(HP_MAX, hp + 36.0)
		_try_fusion()
	menu = Menu.NONE
	hud.overlay.hide()


func _physics_process(delta: float) -> void:
	if menu != Menu.NONE:
		return
	if stage != Stage.THRONE:
		time += delta
	else:
		throne_time += delta
	_update_player(delta)
	if stage == Stage.GROVE:
		_update_grove(delta)
	elif stage == Stage.PORTAL and player.distance_to(PORTAL) < 39.0:
		_enter_throne()
	elif stage == Stage.THRONE:
		_update_queen(delta)
	_update_enemies(delta)
	_update_shots(delta)
	if stage == Stage.WON:
		_finish(true)
	elif hp <= 0.0 or throne_time >= BOSS_LIMIT:
		_finish(false)
	else:
		_collect(delta)
	banner_time = maxf(0.0, banner_time - delta)
	_refresh_hud()
	queue_redraw()


func _update_player(delta: float) -> void:
	var axis := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move_finger >= 0:
		axis = touch_axis
	if not auto_aim and not touch_controls:
		var mouse_direction := player.direction_to(get_global_mouse_position())
		if mouse_direction != Vector2.ZERO:
			aim = mouse_direction
	else:
		var best := INF
		for enemy in enemies:
			var distance := player.distance_squared_to(enemy.pos)
			if distance < best:
				best = distance
				aim = player.direction_to(enemy.pos)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	dash_time = maxf(0.0, dash_time - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	if (Input.is_action_just_pressed("dash") or touch_dash) and dash_cooldown <= 0.0:
		dash_direction = axis.normalized() if axis != Vector2.ZERO else aim
		dash_time = 0.23
		dash_cooldown = DASH_COOLDOWN
	touch_dash = false
	var movement := dash_direction * 780.0 if dash_time > 0.0 else axis * 252.0
	player += movement * delta
	if stage == Stage.THRONE:
		player = CENTER + (player - CENTER).limit_length(THRONE_RADIUS - PLAYER_RADIUS)
		for index in pillars.size():
			var offset := player - pillars[index]
			if pillar_hp[index] > 0 and offset.length_squared() < 36.0 * 36.0:
				var away := offset.normalized() if offset != Vector2.ZERO else Vector2.DOWN
				player = pillars[index] + away * 36.0
	else:
		player = player.clamp(GROVE.position + Vector2.ONE * PLAYER_RADIUS, GROVE.end - Vector2.ONE * PLAYER_RADIUS)
	fire_cooldown -= delta
	if fire_cooldown <= 0.0 and (not enemies.is_empty() or not auto_aim):
		fire_cooldown = 0.74 - 0.07 * mini(feather, 3)
		var count := 1 + int(feather >= 2) + int(fused)
		for index in count:
			var direction := aim.rotated((index - (count - 1) * 0.5) * 0.26)
			var power := 34.0 + 5.0 * (level - 1) + 5.0 * amber + 6.0 * temper
			if rng.randf() < 0.10 + 0.10 * amber:
				power *= 1.65
			var shot := Shot.new(player, direction * 650.0, 1.35, power, false)
			shot.returns = mutated
			shots.append(shot)


func _update_grove(delta: float) -> void:
	spawn_cooldown -= delta
	if spawn_cooldown <= 0.0:
		spawn_cooldown = maxf(0.74, 2.25 - time * 0.008) if time < 154.0 else 0.78
		if enemies.size() < 65:
			_spawn_edge()
			if time > 70.0:
				_spawn_edge()
	if time >= 26.0 and not altar_done:
		if player.distance_to(ALTAR) <= ALTAR_RADIUS:
			altar_charge += delta
		else:
			altar_charge = maxf(0.0, altar_charge - delta * 0.65)
		if altar_charge >= 9.0:
			altar_done = true
			_add_gem(ALTAR, 55)
			hp = minf(HP_MAX, hp + 24.0)
			for index in 8:
				var spot := ALTAR + Vector2.from_angle(index * TAU / 8.0) * 165.0
				_spawn(Foe.CRAWLER, spot)
			_announce("Алтарь Жатвы пробудился")
	if time >= 115.0 and not golem_spawned:
		golem_spawned = true
		var spot := Vector2(1015, 345) if player.x < CENTER.x else Vector2(265, 345)
		_spawn(Foe.GOLEM, spot)
		_announce("Шипастый голем несёт Печать")
	if time >= SURVIVE_TIME:
		stage = Stage.PORTAL
		enemies.clear()
		shots.clear()
		hp = minf(HP_MAX, hp + 60.0)
		_announce("Войди в портал в Тронный зал")
	elif time - delta < 26.0 and time >= 26.0:
		_announce("Алтарь Жатвы · удерживай круг 9 секунд")


func _spawn_edge() -> void:
	var side := rng.randi_range(0, 2)
	var spot := Vector2(GROVE.position.x + 13.0, rng.randf_range(120.0, 664.0))
	if side == 1:
		spot.x = GROVE.end.x - 13.0
	elif side == 2:
		spot = Vector2(rng.randf_range(90.0, 1190.0), GROVE.end.y - 14.0)
	if spot.distance_to(player) < 180.0:
		spot.x = 1280.0 - spot.x
		if spot.distance_to(player) < 180.0:
			spot = Vector2(spot.x, GROVE.position.y + 18.0)
	_spawn(Foe.SHOOTER if time >= 34.0 and rng.randf() < 0.25 else Foe.CRAWLER, spot)


func _spawn(kind: Foe, spot: Vector2) -> Enemy:
	var enemy: Enemy
	match kind:
		Foe.CRAWLER:
			enemy = Enemy.new(kind, spot, 27.0 + time * 0.14, 15, 82 + time * 0.12)
		Foe.SHOOTER:
			enemy = Enemy.new(kind, spot, 48.0 + time * 0.16, 19, 78)
		Foe.GOLEM:
			enemy = Enemy.new(kind, spot, 1080, 38, 67)
		_:
			enemy = Enemy.new(kind, spot, 10100, 35, 0)
	enemies.append(enemy)
	return enemy


func _update_enemies(delta: float) -> void:
	for enemy in enemies:
		enemy.flash = maxf(0.0, enemy.flash - delta)
		if enemy.kind == Foe.QUEEN:
			continue
		var direction := enemy.pos.direction_to(player)
		var distance := enemy.pos.distance_to(player)
		enemy.attack -= delta
		if enemy.kind != Foe.SHOOTER or distance > 230.0:
			enemy.pos += direction * enemy.speed * delta
		if enemy.kind == Foe.SHOOTER and distance < 440.0 and enemy.attack <= 0.0:
			_enemy_burst(enemy.pos, direction.angle(), 1, 0.0, 215.0, 11.0)
			enemy.attack = 2.3
		if enemy.kind == Foe.GOLEM and enemy.attack <= 0.0:
			_enemy_burst(enemy.pos, direction.angle(), 9, TAU / 9.0, 193.0, 14.0)
			enemy.attack = 3.25
		if distance < enemy.radius + PLAYER_RADIUS:
			_hurt(21.0 if enemy.kind == Foe.GOLEM else 9.0)


func _enemy_burst(origin: Vector2, angle: float, count: int, spread: float, speed: float, damage: float) -> void:
	for index in count:
		var direction := Vector2.from_angle(angle + (index - (count - 1) * 0.5) * spread)
		shots.append(Shot.new(origin, direction * speed, 4.3, damage, true))


func _update_shots(delta: float) -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		shot.age += delta
		if shot.age >= shot.life:
			shots.remove_at(index)
			continue
		if shot.returns and not shot.returning and shot.age >= 0.50:
			shot.returning = true
			shot.hits.clear()
			shot.power *= 0.75
		if shot.returning:
			shot.velocity = shot.pos.direction_to(player) * 760.0
			if shot.pos.distance_to(player) < 25.0:
				shots.remove_at(index)
				continue
		var previous := shot.pos
		shot.pos += shot.velocity * delta
		if shot.hostile:
			if stage == Stage.THRONE and _pillar_hit(previous, shot.pos, 23.0) >= 0:
				shots.remove_at(index)
			elif _hit_segment(player, previous, shot.pos, PLAYER_RADIUS + 4.0):
				_hurt(shot.power)
				shots.remove_at(index)
		else:
			for enemy_index in range(enemies.size() - 1, -1, -1):
				var enemy := enemies[enemy_index]
				if enemy in shot.hits or not _hit_segment(enemy.pos, previous, shot.pos, enemy.radius + 4.0):
					continue
				shot.hits.append(enemy)
				if enemy.kind == Foe.QUEEN:
					_damage_queen(shot.power)
				else:
					enemy.hp -= shot.power
					enemy.flash = 0.12
					if enemy.hp <= 0.0:
						enemies.remove_at(enemy_index)
						_reward(enemy)
				if not shot.returns:
					shots.remove_at(index)
					break
				if stage == Stage.WON:
					return


func _hit_segment(point: Vector2, start: Vector2, finish: Vector2, radius: float) -> bool:
	return point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, start, finish)) <= radius * radius


func _pillar_hit(start: Vector2, finish: Vector2, radius: float) -> int:
	var nearest := INF
	var result := -1
	for index in pillars.size():
		if pillar_hp[index] <= 0 or not _hit_segment(pillars[index], start, finish, radius):
			continue
		var distance := start.distance_squared_to(pillars[index])
		if distance < nearest:
			nearest = distance
			result = index
	return result


func _hurt(damage: float) -> void:
	if invulnerable <= 0.0 and dash_time <= 0.0:
		hp = maxf(0.0, hp - damage)
		invulnerable = 0.65


func _reward(enemy: Enemy) -> void:
	if enemy.kind == Foe.GOLEM:
		seal_position = enemy.pos
		seal_available = true
		_add_gem(enemy.pos, 60)
		_announce("Подбери Печать Возвышения")
	else:
		_add_gem(enemy.pos, 5 if enemy.kind == Foe.CRAWLER else 9)
		if rng.randf() < 0.065:
			hp = minf(HP_MAX, hp + 10.0)


func _add_gem(spot: Vector2, amount: int) -> void:
	if gems.size() < 140:
		gems.append(Gem.new(spot, amount))
	else:
		gems.back().value += amount


func _collect(delta: float) -> void:
	if seal_available and player.distance_to(seal_position) <= 36.0:
		seal_available = false
		mutated = true
		_announce("Печать: дротики возвращаются")
	for index in range(gems.size() - 1, -1, -1):
		var gem := gems[index]
		var distance := gem.pos.distance_to(player)
		if distance <= 20.0:
			xp += gem.value
			gems.remove_at(index)
		elif distance < 92.0:
			gem.pos = gem.pos.move_toward(player, 400.0 * delta)
	var required := _xp_goal()
	if xp < required or level >= 12:
		return
	xp -= required
	level += 1
	var cards: Array[String] = []
	if not fused and feather < 3:
		cards.append("Зазубренное перо · %d/3 · быстрее залпы" % (feather + 1))
	else:
		cards.append("Закалка · +6 урона дротика")
	if not fused and amber < 3:
		cards.append("Осколок янтаря · %d/3 · урон и крит" % (amber + 1))
	else:
		cards.append("Большой нектар · восстановить 60 HP")
	cards.append("Нектар · восстановить 36 HP")
	menu = Menu.UPGRADE
	move_finger = -1
	touch_axis = Vector2.ZERO
	hud.show_menu("Уровень %d" % level, "Перо и янтарь сливаются на третьем уровне", cards)


func _xp_goal() -> int:
	return 19 + level * 6


func _try_fusion() -> void:
	if feather >= 3 and amber >= 3 and not fused:
		fused = true
		_announce("Веер Тысячи Игл · дополнительный дротик")


func _enter_throne() -> void:
	stage = Stage.THRONE
	player = CENTER + Vector2(0, 207)
	queen = _spawn(Foe.QUEEN, CENTER)
	shots.clear()
	gems.clear()
	seal_available = false
	_announce("Сильвария · Королевский суд")


func _update_queen(delta: float) -> void:
	beam_flash = maxf(0.0, beam_flash - delta)
	if intermission > 0.0:
		intermission -= delta
		if intermission <= 0.0:
			_announce("Сильвария снова уязвима")
		spiral_time -= delta
		if spiral_time <= 0.0:
			spiral_angle += 0.33
			_enemy_burst(queen.pos, spiral_angle, 4, TAU / 4.0, 155.0, 12.0)
			spiral_time = 0.21
	if phase >= 2:
		_update_beam(delta)
	if intermission > 0.0:
		return
	queen.attack -= delta
	if queen.attack <= 0.0:
		var count := 7 if phase < 3 else 11
		_enemy_burst(queen.pos, queen.pos.angle_to_point(player), count, 0.14, 190.0 + phase * 18.0, 15.0)
		queen.attack = 2.8 if phase < 3 else 1.8
	if phase == 3 and throne_time >= phase_three_safe_until and player.distance_to(CENTER) > 232.0:
		_hurt(13.0)


func _damage_queen(power: float) -> void:
	if intermission > 0.0:
		return
	queen.hp -= power
	queen.flash = 0.12
	if phase == 1 and queen.hp <= queen.max_hp * 0.65:
		queen.hp = queen.max_hp * 0.65
		phase = 2
		intermission = 8.0
		beam_cooldown = 0.8
		_announce("Гибельный луч · уйди из полосы или встань за колонну")
	elif phase == 2 and queen.hp <= queen.max_hp * 0.30:
		queen.hp = queen.max_hp * 0.30
		phase = 3
		phase_three_safe_until = throne_time + 1.5
		_announce("Ярость Увядания · сместись к центру")
	elif queen.hp <= 0.0:
		queen.hp = 0.0
		stage = Stage.WON


func _update_beam(delta: float) -> void:
	if beam_charge > 0.0:
		beam_charge -= delta
		if beam_charge <= 0.0:
			var endpoint := queen.pos + beam_direction * THRONE_RADIUS
			var blocked_by := _pillar_hit(queen.pos, endpoint, 33.0)
			beam_length = THRONE_RADIUS
			if blocked_by >= 0:
				beam_length = (pillars[blocked_by] - queen.pos).dot(beam_direction)
				pillar_hp[blocked_by] -= 1
			var relative := player - queen.pos
			var along := relative.dot(beam_direction)
			if along >= 0.0 and along <= beam_length and absf(relative.cross(beam_direction)) <= 27.0 + PLAYER_RADIUS:
				_hurt(36.0)
			beam_flash = 0.23
			beam_cooldown = 2.2 if intermission > 0.0 else 5.5
	else:
		beam_cooldown -= delta
		if beam_cooldown <= 0.0:
			beam_direction = queen.pos.direction_to(player)
			if beam_direction == Vector2.ZERO:
				beam_direction = Vector2.DOWN
			beam_charge = 1.25


func _announce(content: String) -> void:
	banner = content
	banner_time = 4.2


func _refresh_hud() -> void:
	var seconds := ceili(maxf(0.0, BOSS_LIMIT - throne_time)) if stage == Stage.THRONE else int(time)
	hud.heading.text = "Веспер   %03d HP     %02d:%02d" % [ceili(hp), int(seconds / 60.0), seconds % 60]
	var dash_status := "готов" if dash_cooldown <= 0.0 else "%.1f с" % dash_cooldown
	var build := "Веер Тысячи Игл" if fused else "Перо %d/3 · Янтарь %d/3" % [feather, amber]
	hud.details.text = "Ур. %d   %s   |   Рывок %s   |   %s" % [
		level, build, dash_status, "автоприцел" if auto_aim or touch_controls else "мышь",
	]
	var objective := "Переживи волны"
	if stage == Stage.PORTAL:
		objective = "Войди в портал"
	elif stage == Stage.THRONE:
		objective = "Сильвария · фаза %d из 3" % phase
	hud.message.text = banner if banner_time > 0.0 else objective


func _finish(won: bool) -> void:
	stage = Stage.WON if won else Stage.LOST
	menu = Menu.RESULT
	var reason := "Сильвария повержена."
	if not won:
		reason = "Время дуэли истекло." if throne_time >= BOSS_LIMIT else "Терновник одолел Веспер."
	hud.show_menu("Победа" if won else "Поражение", reason, ["Сыграть снова"])


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("#0c1018"))
	if stage == Stage.THRONE or stage == Stage.WON or (stage == Stage.LOST and queen != null):
		_draw_throne()
	else:
		_draw_grove()
	for gem in gems:
		_draw_diamond(gem.pos, 8.0 if gem.value < 20 else 14.0, MINT)
	if seal_available:
		draw_arc(seal_position, 23, 0, TAU, 24, GOLD, 2.0, true)
		_draw_diamond(seal_position, 16, GOLD)
	for shot in shots:
		if not shot.hostile:
			draw_line(shot.pos, shot.pos - shot.velocity.normalized() * 19, Color("#bda470"), 3.0, true)
			_draw_diamond(shot.pos, 4.5, GOLD)
	for enemy in enemies:
		_draw_enemy(enemy)
	var body := Color("#fff7df") if invulnerable > 0.0 else GOLD
	if dash_time > 0.0:
		draw_line(player, player - dash_direction * 38.0, GOLD, 7.0, true)
	draw_circle(player + Vector2(0, 6), 19, INK, true, -1.0, true)
	draw_circle(player, PLAYER_RADIUS, body, true, -1.0, true)
	draw_line(player, player + aim * 22.0, body, 4.0, true)
	draw_circle(player, 5, Color("#63476f"), true, -1.0, true)
	for shot in shots:
		if shot.hostile:
			_draw_diamond(shot.pos, 9, INK)
			_draw_diamond(shot.pos, 7, DANGER)
			draw_circle(shot.pos, 2.6, Color.WHITE, true, -1.0, true)
	if stage == Stage.THRONE and beam_flash > 0.0:
		var endpoint := queen.pos + beam_direction * beam_length
		draw_line(queen.pos, endpoint, DANGER, 54.0, true)
		draw_line(queen.pos, endpoint, Color("#fff0f4"), 12.0, true)
	if touch_controls or OS.has_feature("mobile"):
		_draw_touch()


func _draw_grove() -> void:
	draw_rect(GROVE, Color("#1a2730"))
	for x in range(58, 1240, 55):
		draw_line(Vector2(x, 95), Vector2(x, 687), Color("#233640"))
	for y in range(112, 680, 55):
		draw_line(Vector2(32, y), Vector2(1248, y), Color("#233640"))
	draw_rect(GROVE, Color("#4a5c58"), false, 2.0)
	for x in range(75, 1230, 83):
		_draw_diamond(Vector2(x, 94), 7, Color("#5c7366"))
		_draw_diamond(Vector2(x, 688), 7, Color("#5c7366"))
	var altar_color := GOLD if time >= 26.0 and not altar_done else Color("#64726d")
	draw_circle(ALTAR, ALTAR_RADIUS, Color("#25383b"), true, -1.0, true)
	draw_arc(ALTAR, ALTAR_RADIUS, 0, TAU, 64, altar_color, 2.0, true)
	for index in 8:
		var direction := Vector2.from_angle(index * TAU / 8.0)
		draw_line(ALTAR + direction * 39.0, ALTAR + direction * 58.0, altar_color, 2.0, true)
	draw_arc(ALTAR, ALTAR_RADIUS + 5.0, -PI / 2, -PI / 2 + TAU * clampf(altar_charge / 9, 0, 1), 64, GOLD, 5.0, true)
	_draw_diamond(ALTAR, 16.0, altar_color)
	if stage == Stage.PORTAL:
		draw_circle(PORTAL, 35, Color("#553c78"), true, -1.0, true)
		draw_arc(PORTAL, 35, 0, TAU, 48, Color("#c3a4ee"), 4.0, true)
		_draw_diamond(PORTAL, 21, Color("#e6d7ff"))


func _draw_throne() -> void:
	draw_circle(CENTER, THRONE_RADIUS, Color("#252535"), true, -1.0, true)
	draw_arc(CENTER, THRONE_RADIUS, 0, TAU, 96, GOLD, 3.0, true)
	for ring in [84.0, 170.0, 232.0]:
		draw_arc(CENTER, ring, 0, TAU, 80, Color("#3f4052"), 1.0, true)
	for index in 12:
		var direction := Vector2.from_angle(index * TAU / 12.0)
		draw_line(CENTER + direction * 84.0, CENTER + direction * 281.0, Color("#3d3f54"), 1.0, true)
	if phase == 3:
		draw_arc(CENTER, 260, 0, TAU, 96, Color(0.58, 0.11, 0.24, 0.40), 54.0, true)
		draw_arc(CENTER, 232, 0, TAU, 96, DANGER, 2.0, true)
		for index in 36:
			var angle := index * TAU / 36.0
			draw_line(CENTER + Vector2.from_angle(angle) * 236.0, CENTER + Vector2.from_angle(angle + 0.09) * 280.0, DANGER, 2.0, true)
	for index in pillars.size():
		var spot := pillars[index]
		draw_circle(spot, 23, INK, true, -1.0, true)
		if pillar_hp[index] > 0:
			draw_circle(spot, 19, Color("#767681"), true, -1.0, true)
			for notch in pillar_hp[index]:
				draw_line(spot + Vector2(-9 + notch * 9, -5), spot + Vector2(-9 + notch * 9, 6), INK, 3.0, true)
	if beam_charge > 0.0:
		var edge := beam_direction.orthogonal() * 27.0
		var endpoint := queen.pos + beam_direction * THRONE_RADIUS
		draw_line(queen.pos, endpoint, Color(0.95, 0.09, 0.28, 0.18), 54.0, true)
		for direction in [-1.0, 1.0]:
			draw_line(queen.pos + edge * direction, endpoint + edge * direction, DANGER, 2.0, true)
		for index in range(1, 13):
			var spot := queen.pos + beam_direction * (index * 21.0)
			draw_line(spot - edge, spot + edge + beam_direction * 14.0, DANGER, 1.0, true)
	draw_rect(Rect2(432, 99, 416, 8), INK)
	draw_rect(Rect2(432, 99, 416 * maxf(0.0, queen.hp / queen.max_hp), 8), DANGER)


func _draw_enemy(enemy: Enemy) -> void:
	var tint := Color("#94668e")
	match enemy.kind:
		Foe.CRAWLER:
			_draw_diamond(enemy.pos, enemy.radius + 3, INK)
			_draw_diamond(enemy.pos, enemy.radius, Color.WHITE if enemy.flash > 0.0 else tint)
		Foe.SHOOTER:
			_draw_diamond(enemy.pos, enemy.radius + 4, INK)
			draw_circle(enemy.pos, 13, Color.WHITE if enemy.flash > 0.0 else Color("#ae8b76"), true, -1.0, true)
			draw_circle(enemy.pos, 5, INK, true, -1.0, true)
		_:
			tint = Color("#ca9f65") if enemy.kind == Foe.GOLEM else Color("#c680be")
			if enemy.kind == Foe.QUEEN and intermission > 0.0:
				tint = Color("#797b97")
			draw_circle(enemy.pos, enemy.radius + 5.0, INK, true, -1.0, true)
			for index in 8:
				var direction := Vector2.from_angle(index * TAU / 8.0)
				draw_line(enemy.pos, enemy.pos + direction * (enemy.radius + 7.0), tint, 7.0, true)
			_draw_diamond(enemy.pos, enemy.radius, Color.WHITE if enemy.flash > 0.0 else tint)
			_draw_diamond(enemy.pos, enemy.radius * 0.35, INK)
			if enemy.kind == Foe.GOLEM:
				var start := enemy.pos + Vector2(-28, -54)
				draw_rect(Rect2(start, Vector2(56, 5)), INK)
				draw_rect(Rect2(start, Vector2(56 * enemy.hp / enemy.max_hp, 5)), GOLD)


func _draw_diamond(origin: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(0, -radius), origin + Vector2(radius, 0),
		origin + Vector2(0, radius), origin + Vector2(-radius, 0),
	]), color)


func _draw_touch() -> void:
	if move_finger >= 0:
		draw_arc(touch_origin, 62, 0, TAU, 32, GOLD, 2.0, true)
		draw_circle(touch_origin + touch_axis * 48.0, 12, GOLD, true, -1.0, true)
	var dash_center := Vector2(1165, 613)
	var color := GOLD if dash_cooldown <= 0.0 else Color("#797b97")
	draw_circle(dash_center, 48, INK, true, -1.0, true)
	draw_arc(dash_center, 48, 0, TAU, 36, color, 2.0, true)
	draw_string(ThemeDB.fallback_font, dash_center + Vector2(-29, 7), "Рывок", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color)
	var pause_center := Vector2(1207, 137)
	draw_circle(pause_center, 25, INK, true, -1.0, true)
	for offset in [-4, 4]:
		draw_line(pause_center + Vector2(offset, -8), pause_center + Vector2(offset, 8), GOLD, 3, true)
