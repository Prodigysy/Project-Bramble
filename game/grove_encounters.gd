extends RefCounted

signal spawn_requested(kind: Spawn, point: Vector2, district: int, objective: bool)
signal reward_requested(point: Vector2, experience: int, healing: float)
signal notice_requested(message: String)
signal damage_requested(damage: float, source: String)

enum District { ROOTS, GREENHOUSE, GARDEN }
enum Spawn { ROOT, GUARDIAN, SHOOTER, CRAWLER }

const GroveMap = preload("res://game/grove_map.gd")
const RADIUS := 120.0
const ROOT_NODES := [Vector2(533, 514), Vector2(950, 533)]
const GARDEN_DURATION := 14.0
const PULSE_RADIUS := 65.0
const PULSE_PERIOD := 1.65
const PULSE_WARNING := 0.82
const PULSE_CLOUD_DURATION: float = 1.10
const PULSE_OFFSETS := [
	Vector2(-62, -33), Vector2(60, 32), Vector2(18, -66),
	Vector2(-23, 67), Vector2(72, -24), Vector2(-70, 22),
]

# Zero means awaiting entry, positive values count objectives, and -1 means cleared.
var remaining: Array[int] = [0, 0, 0]
var pending_roots: Array[Vector2] = []
var open := true
var garden_hold := 0.0
var pulse_timer := 0.0
var pulse_index := 0
var cloud_left: float = 0.0
var cloud_position: Vector2 = Vector2.ZERO


func advance(delta: float, player: Vector2, player_radius: float) -> void:
	if not open:
		return
	cloud_left = maxf(0.0, cloud_left - delta)
	for index in GroveMap.NESTS.size():
		if remaining[index] == 0 and player.distance_squared_to(GroveMap.NESTS[index].position) <= RADIUS * RADIUS:
			_activate(index)
	if remaining[District.GARDEN] > 0:
		_advance_garden(delta, player, player_radius)


func close() -> void:
	open = false
	cloud_left = 0.0


func report_objective_defeated(district: int, point: Vector2) -> void:
	if not open or district == District.GARDEN or remaining[district] <= 0:
		return
	if district == District.ROOTS:
		pending_roots.erase(point)
	remaining[district] -= 1
	if remaining[district] == 0:
		_complete(district, point if district == District.ROOTS else GroveMap.NESTS[district].position)


func _activate(district: District) -> void:
	var point: Vector2 = GroveMap.NESTS[district].position
	match district:
		District.ROOTS:
			remaining[district] = ROOT_NODES.size()
			for origin in ROOT_NODES:
				pending_roots.append(origin)
				spawn_requested.emit(Spawn.ROOT, origin, district, true)
				spawn_requested.emit(Spawn.CRAWLER, origin + Vector2(32, -48), district, false)
			notice_requested.emit("Затопленные корни · разбей узлы по обе стороны канала")
		District.GREENHOUSE:
			remaining[district] = 3
			spawn_requested.emit(Spawn.GUARDIAN, point + Vector2(0, -95), district, true)
			spawn_requested.emit(Spawn.SHOOTER, point + Vector2(-102, -42), district, true)
			spawn_requested.emit(Spawn.SHOOTER, point + Vector2(102, -42), district, true)
			notice_requested.emit("Разбитая оранжерея · уничтожь лозу и двух стрелков")
		District.GARDEN:
			remaining[district] = 1
			for offset in [Vector2(-145, 30), Vector2(154, -35), Vector2(25, 154)]:
				spawn_requested.emit(Spawn.CRAWLER, point + offset, district, false)
			pulse_timer = PULSE_PERIOD
			notice_requested.emit("Споровый сад · продержись в круге 14 секунд")


func _advance_garden(delta: float, player: Vector2, player_radius: float) -> void:
	var center: Vector2 = GroveMap.NESTS[District.GARDEN].position
	if player.distance_squared_to(center) <= RADIUS * RADIUS:
		garden_hold += delta
		if garden_hold >= GARDEN_DURATION:
			cloud_left = minf(cloud_left, 0.22)
			_complete(District.GARDEN, center)
			return
	pulse_timer -= delta
	if pulse_timer > 0.0:
		return
	cloud_position = center + PULSE_OFFSETS[pulse_index]
	cloud_left = PULSE_CLOUD_DURATION
	pulse_index = (pulse_index + 1) % PULSE_OFFSETS.size()
	pulse_timer += PULSE_PERIOD
	if player.distance_to(cloud_position) <= PULSE_RADIUS + player_radius:
		damage_requested.emit(19.0, "Выброс спор в саду")


func _complete(district: District, reward: Vector2) -> void:
	remaining[district] = -1
	var site: Dictionary = GroveMap.NESTS[district]
	reward_requested.emit(reward, 34, 16.0)
	notice_requested.emit("%s · испытание завершено" % site.name)
