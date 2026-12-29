extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Preview = preload("res://game/waterworks_preview.gd")
const Route = preload("res://game/waterworks_route.gd")
const Foe = preload("res://game/waterworks_foe.gd")
const Warden = preload("res://game/waterworks_warden.gd")

const LEVEL_SCENE: PackedScene = preload("res://game/waterworks_preview.tscn")
const SCALE: float = Preview.WORLD_SCALE
const ENEMY_KINDS: Array[Combat.Foe] = [Combat.Foe.ROGACH, Combat.Foe.SHOOTER, Combat.Foe.GUARDIAN, Combat.Foe.CRAWLER]

var level: Preview
var targets: Dictionary[Combat.Enemy, Foe] = {}
var warden_target: Combat.Enemy
var animating: bool = true
var framing: float = 0.0
var lead: Vector3 = Vector3.ZERO
var extra_span: float = 0.0


func enter(game: Combat) -> void:
	level = LEVEL_SCENE.instantiate() as Preview
	level.embedded = true
	game.add_child(level)
	level.attach_map(game.hud)
	game.player = _plane(level.walker.position)
	level.route.healing_requested.connect(game._heal_with_feedback)
	level.route.cargo_dropped.connect(_drop_cargo.bind(game))
	level.warden.damage_requested.connect(_hurt.bind(game))
	level.warden.max_hp = maxf(3200.0, 1600.0 + game.level * 170.0)
	level.warden.hp = level.warden.max_hp
	for foe: Foe in level.foes:
		foe.damage_requested.connect(_hurt.bind(game))
		foe.hp *= 5.0
		var radius: float = 32.0 if foe.kind == Foe.Kind.MATRIARCH else 24.0
		var target: Combat.Enemy = Combat.Enemy.new(ENEMY_KINDS[foe.kind], _plane(foe.position), foe.hp, radius, 0.0)
		game.enemies.append(target)
		targets[target] = foe


func move_player(origin: Vector2, target: Vector2, delta: float) -> Vector2:
	if delta <= 0.0:
		return origin
	level.walker.velocity = _point(target - origin) / delta
	level.walker.move_and_slide()
	return _plane(level.walker.position)


func advance(game: Combat, delta: float) -> void:
	level.notice_left = maxf(0.0, level.notice_left - delta)
	level.advance_landmarks(delta)
	var at: Vector3 = level.walker.position
	if warden_target == null and level.route.ferry_hooks == 2 and at.x >= 99.0:
		level.warden.start()
		warden_target = Combat.Enemy.new(Combat.Foe.GOLEM, _plane(level.warden.position), level.warden.max_hp, 48.0, 0.0)
		game.enemies.append(warden_target)
	level.warden.advance(delta, at)
	_frame_arena(at, delta)
	if warden_target != null:
		warden_target.pos = _plane(level.warden.position)
	for target: Combat.Enemy in targets:
		var foe: Foe = targets[target]
		if foe.state == Foe.State.DEAD:
			continue
		target.flash = maxf(0.0, target.flash - delta)
		target.slow_time = maxf(0.0, target.slow_time - delta)
		target.frost_slow = maxf(0.0, target.frost_slow - delta)
		var pace: float = 1.0 - game.combat_stats.slow / 100.0 if target.slow_time > 0.0 else 1.0
		if target.frost_slow > 0.0:
			pace = minf(pace, 0.55)
		var shoal: Vector3 = level.route.shoal_target() if foe == level.shoal_guard else Vector3.INF
		foe.advance(delta, at, shoal, pace)
		target.pos = _plane(foe.position)
	level.update_map()


func _frame_arena(at: Vector3, delta: float) -> void:
	var active: bool = warden_target != null and warden_target.hp > 0.0
	framing = move_toward(framing, 1.0 if active else 0.0, delta * 1.6)
	var span: Vector3 = level.warden.position - at
	var extent: float = clampf((absf(span.z) * 0.766 + 2.8) / 0.58, 14.8, 21.6)
	var ahead: Vector3 = Vector3(clampf(span.x * 0.43, -5.2, 5.2), 0.0, clampf(span.z * 0.51 - 1.85, -extent * 0.36, 4.0))
	var weight: float = 1.0 - exp(-delta * 7.0)
	lead = lead.lerp(ahead * framing, weight)
	extra_span = lerpf(extra_span, (extent - 14.4 / Combat.GROVE_ZOOM) * framing, weight)


func warden_state() -> String:
	match level.warden.state:
		Warden.State.RECOVERY:
			return "Уязвим · %.1f с" % maxf(0.0, level.warden.remaining)
		Warden.State.WARNING, Warden.State.FLOOD:
			return "Сброс воды"
		Warden.State.SWEEP, Warden.State.SWEEP_WARNING:
			return "Атака"
	return "Под защитой"


func _route_experience() -> int:
	var route: Route = level.route
	var amount: int = 22 if route.training_open else 0
	if route.chosen_route != Route.Route.UNDECIDED:
		amount += 20
	if route.bells_complete or route.eel_progress == 3:
		amount += 30
	return amount + route.ferry_hooks * 24


func interact(game: Combat) -> void:
	var before: int = _route_experience()
	level._interact()
	game._gain_experience(maxi(0, _route_experience() - before))
	level.update_map()
	for target: Combat.Enemy in targets:
		if targets[target].state == Foe.State.DEAD and target.hp > 0.0:
			target.hp = 0.0
			game.enemies.erase(target)


func set_animating(value: bool) -> void:
	if value == animating:
		return
	animating = value
	for foe: Foe in level.foes:
		if foe.crawler != null:
			foe.crawler.animator.speed_scale = 1.0 if value else 0.0


func damage_factor(target: Combat.Enemy, at: Vector2) -> float:
	var bonus: float = 1.15 if level.route.resin else 1.0
	if target == warden_target:
		return bonus * level.warden.damage_factor(_point(at))
	var foe: Foe = targets.get(target)
	return bonus * foe.damage_factor(_point(at)) if foe != null else bonus


func sync_health(target: Combat.Enemy) -> void:
	if target == warden_target:
		level.warden.set_health(target.hp)
		return
	var foe: Foe = targets.get(target)
	if foe != null:
		foe.set_health(target.hp)


func push(target: Combat.Enemy, motion: Vector2) -> void:
	var foe: Foe = targets.get(target)
	if foe != null and foe.kind != Foe.Kind.MATRIARCH and foe.state != Foe.State.DEAD:
		foe.move_and_collide(_point(motion))
		target.pos = _plane(foe.position)


func reward(game: Combat, target: Combat.Enemy) -> void:
	if target == warden_target:
		game.root_run.reward("warden", 16, 2)
		game._gain_experience(60)
		return
	var foe: Foe = targets.get(target)
	if foe == null:
		return
	if foe.kind == Foe.Kind.MATRIARCH:
		game.root_run.reward("matriarch", 8, 1)
		game.seal_position = target.pos
		game.seal_available = not game.mutated
		game._add_gem(target.pos, 60)
	else:
		game._add_gem(target.pos, 14)


func notice() -> String:
	return level.notice if level.notice_left > 0.0 else ""


func _hurt(amount: float, flood: bool, game: Combat) -> void:
	if not game._can_take_damage():
		return
	if flood and level.route.ward:
		level.route.ward = false
		level._announce("Речной оберег поглотил волну.")
		return
	game._hurt(amount, "Сброс Смотрителя" if flood else "Удар в Водоводах")


func _drop_cargo(at: Vector3, game: Combat) -> void:
	var center: Vector2 = _plane(at)
	for index: int in range(game.enemies.size() - 1, -1, -1):
		var target: Combat.Enemy = game.enemies[index]
		if target != warden_target and target.pos.distance_squared_to(center) <= 165.0 * 165.0:
			game._damage_enemy(index, 190.0, "Груз Смолы", false)


func _plane(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z) / SCALE


func _point(point: Vector2) -> Vector3:
	return Vector3(point.x * SCALE, 0.0, point.y * SCALE)
