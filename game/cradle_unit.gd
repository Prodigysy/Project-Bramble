extends RefCounted

const Combat = preload("res://game/bramble.gd")
const Actor = preload("res://game/cradle_actor.gd")
const World = preload("res://game/cradle_world.gd")
const Map = preload("res://game/cradle_map.gd")
const Hazards = preload("res://game/cradle_hazards.gd")
const Kind = Actor.Kind
const NAMES: Array[String] = ["Зубок", "Пыльнокрыл", "Садовник", "Питающий узел", "Нарост", "Сердце Терновника"]
const HP: Array[float] = [112.0, 134.0, 365.0, 196.0, 663.0, 9600.0]
const PACE: Array[float] = [127.0, 91.0, 75.0, 0.0, 0.0, 89.0]
const RADII: Array[float] = [19.0, 23.0, 32.0, 25.0, 53.0, 74.0]
const TYPES: Array[Combat.Foe] = [
	Combat.Foe.ROGACH, Combat.Foe.SHOOTER, Combat.Foe.GOLEM, Combat.Foe.GOLEM, Combat.Foe.GOLEM, Combat.Foe.GOLEM
]
const LENGTHS: Array[float] = [0.51, 0.72, 0.96, 0.0, 0.0, 0.0]

var kind: Kind
var target: Combat.Enemy
var model: Actor
var wing: int = -1
var elite: bool
var cooldown: float
var windup: float = 0.0
var rushing: float = 0.0
var rush_hit: bool = false
var end: Vector2
var side: float
var dying: float = 0.0
var fading: bool = false


func _init(type: Kind, point: Vector2, area: World, strength: float, enraged: bool = false) -> void:
	kind = type
	elite = enraged
	var life: float = HP[type] * strength * (1.36 if enraged else 1.0)
	target = Combat.Enemy.new(TYPES[type], point, life, RADII[type], PACE[type])
	model = Actor.new()
	area.add_child(model)
	model.position = Map.world(point)
	model.make(type, area.finish, elite)
	cooldown = 0.73 + fmod(point.x + point.y, 13.0) * 0.087
	side = 1.0 if int(point.x + point.y) % 4 < 2 else -1.0


func age_status(delta: float) -> void:
	target.flash = maxf(0.0, target.flash - delta)
	target.slow_time = maxf(0.0, target.slow_time - delta)
	target.frost_slow = maxf(0.0, target.frost_slow - delta)


func update_pose(delta: float, player: Vector2) -> void:
	model.material.set_shader_parameter("hero", Map.world(player, 0.89))
	model.position = Map.world(target.pos)
	model.pose(delta, clampf(target.flash / Combat.ENEMY_HIT_TIME, 0.0, 1.0), dying)


func pace(game: Combat) -> float:
	var ability: float = 1.0 - game.combat_stats.slow / 100.0 if target.slow_time > 0.0 else 1.0
	if target.frost_slow > 0.0:
		ability = minf(ability, 0.55)
	return target.speed * maxf(0.0, ability) * (1.12 if elite else 1.0)


func advance(game: Combat, map: Map, hazards: Hazards, delta: float) -> void:
	age_status(delta)
	if kind >= Kind.KNOT:
		return
	var diff: Vector2 = game.player - target.pos
	var distance: float = diff.length()
	var direction: Vector2 = diff.normalized()
	cooldown = maxf(0.0, cooldown - delta)
	if rushing > 0.0:
		var old: Vector2 = target.pos
		rushing = maxf(0.0, rushing - delta)
		target.pos = map.walk(old, old.move_toward(end, 538.0 * delta), 18.0)
		if not rush_hit and game._hit_segment(game.player, old, target.pos, 34.0):
			game._hurt(15.0 if elite else 12.0, "Бросок Зубка")
			rush_hit = true
		model.stride = 1.0
		model.strike = 0.12
		if target.pos.distance_to(end) < 1.0 or target.pos == old:
			rushing = 0.0
		return
	if windup > 0.0:
		windup = maxf(0.0, windup - delta)
		model.strike = 1.0 - windup / LENGTHS[kind]
		model.stride = 0.0
		if windup <= 0.0:
			_release(game)
		return
	model.strike = move_toward(model.strike, 0.0, delta * 9.0)
	model.direction = direction
	var heading: Vector2 = target.pos.direction_to(map.toward(target.pos, game.player))
	var walking: bool = true
	match kind:
		Kind.BITER:
			if distance <= 161.0 and cooldown <= 0.0:
				end = map.walk(target.pos, target.pos + direction * clampf(distance + 51.0, 79.0, 201.0), 18.0)
				if target.pos.distance_to(end) > 4.0:
					windup = LENGTHS[kind]
			elif distance <= 78.0:
				heading = direction.orthogonal() * side
		Kind.MOTH:
			if distance < 346.0 and cooldown <= 0.0:
				end = target.pos + direction * 364.0
				windup = LENGTHS[kind]
			elif distance < 317.0:
				heading = direction.orthogonal() * side * 0.64 + direction * clampf((distance - 237.0) * 0.017, -1.0, 1.0)
		Kind.GARDENER:
			if distance < 169.0 and cooldown <= 0.0:
				windup = LENGTHS[kind]
				end = game.player
				hazards.bloom(end, 97.0, windup, 20.0, "Когти Садовника")
				if elite:
					hazards.bloom(end + direction * 104.0, 83.0, windup + 0.38, 17.0, "Второй удар Садовника")
			elif distance < 69.0:
				walking = false
	if windup > 0.0 or not walking:
		model.stride = 0.0
		return
	var old_pos: Vector2 = target.pos
	var steering: Vector2 = heading + _avoid(game)
	target.pos = map.walk(target.pos, target.pos + steering.limit_length(1.0) * pace(game) * delta, 18.0)
	if old_pos == target.pos and kind == Kind.MOTH:
		side *= -1.0
	model.stride = move_toward(model.stride, 1.0 if old_pos != target.pos else 0.0, delta * 6.0)


func _avoid(game: Combat) -> Vector2:
	var result: Vector2 = Vector2.ZERO
	for other: Combat.Enemy in game.enemies:
		if other == target:
			continue
		var diff: Vector2 = target.pos - other.pos
		var minimum: float = other.radius + target.radius + 6.0
		if diff.length_squared() < minimum * minimum:
			result += diff.normalized() * (1.0 - diff.length() / minimum) * 2.2
	return result


func _release(game: Combat) -> void:
	match kind:
		Kind.BITER:
			rushing = 0.42
			rush_hit = false
			cooldown = 1.73
			side *= -1.0
		Kind.MOTH:
			game._enemy_burst(target.pos, (end - target.pos).angle(), 5 if elite else 3, 0.18, 242.0, 11.0, "Пыльца Пыльнокрыла")
			cooldown = 2.31
			side *= -1.0
		Kind.GARDENER:
			cooldown = 2.26


func telegraph(canvas: Node2D, project: Callable) -> void:
	if windup <= 0.0:
		return
	if kind == Kind.BITER:
		Hazards.lane(canvas, project, target.pos, end, 34.0, 1.0 - windup / LENGTHS[kind])
	elif kind == Kind.MOTH:
		var from: Vector2 = project.call(target.pos)
		var count: int = 2 if elite else 1
		for i: int in range(-count, count + 1):
			var dir: Vector2 = target.pos.direction_to(end).rotated(i * 0.18)
			var to: Vector2 = project.call(target.pos + dir * 153.0)
			canvas.draw_dashed_line(from,to,Color("#ffc997bd"),1.8,5.0)
