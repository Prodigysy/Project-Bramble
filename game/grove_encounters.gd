extends Node2D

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
const PULSE_FLASH := 0.22
const PULSE_OFFSETS := [
	Vector2(-62, -33), Vector2(60, 32), Vector2(18, -66),
	Vector2(-23, 67), Vector2(72, -24), Vector2(-70, 22),
]
const ACTIVE := Color("#d1a4c5")
const CLEAR := Color("#68e0b9")
const DANGER := Color("#ff365f")

# Zero means awaiting entry, positive values count objectives, and -1 means cleared.
var remaining: Array[int] = [0, 0, 0]
var pending_roots: Array[Vector2] = []
var open := true
var garden_hold := 0.0
var pulse_timer := 0.0
var pulse_index := 0
var flash_left := 0.0
var flash_position := Vector2.ZERO


func advance(delta: float, player: Vector2, player_radius: float) -> void:
	if not open:
		return
	for index in GroveMap.NESTS.size():
		if remaining[index] == 0 and player.distance_squared_to(GroveMap.NESTS[index].position) <= RADIUS * RADIUS:
			_activate(index)
	if remaining[District.GARDEN] > 0:
		_advance_garden(delta, player, player_radius)
	queue_redraw()


func close() -> void:
	open = false
	queue_redraw()


func report_objective_defeated(district: int, point: Vector2) -> void:
	if not open or district == District.GARDEN or remaining[district] <= 0:
		return
	if district == District.ROOTS:
		pending_roots.erase(point)
	remaining[district] -= 1
	if remaining[district] == 0:
		_complete(district, point if district == District.ROOTS else GroveMap.NESTS[district].position)
	queue_redraw()


func nearest_landmark(player: Vector2) -> Dictionary:
	var best := INF
	var result: Dictionary = {}
	for index in GroveMap.NESTS.size():
		if remaining[index] < 0:
			continue
		var district: Dictionary = GroveMap.NESTS[index]
		if index == District.ROOTS and not pending_roots.is_empty():
			for root in pending_roots:
				var root_distance := player.distance_squared_to(root)
				if root_distance < best:
					best = root_distance
					result = {"position": root, "name": "Корневой узел"}
			continue
		var distance := player.distance_squared_to(district.position)
		if distance < best:
			best = distance
			result = district
	return result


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
			flash_left = 0.0
			_complete(District.GARDEN, center)
			return
	flash_left = maxf(0.0, flash_left - delta)
	pulse_timer -= delta
	if pulse_timer > 0.0:
		return
	flash_position = center + PULSE_OFFSETS[pulse_index]
	flash_left = PULSE_FLASH
	pulse_index = (pulse_index + 1) % PULSE_OFFSETS.size()
	pulse_timer += PULSE_PERIOD
	if player.distance_to(flash_position) <= PULSE_RADIUS + player_radius:
		damage_requested.emit(19.0, "Выброс спор в саду")


func _complete(district: District, reward: Vector2) -> void:
	remaining[district] = -1
	var site: Dictionary = GroveMap.NESTS[district]
	reward_requested.emit(reward, 34, 16.0)
	notice_requested.emit("%s · испытание завершено" % site.name)


func _draw() -> void:
	for index in GroveMap.NESTS.size():
		var site: Dictionary = GroveMap.NESTS[index]
		var point: Vector2 = site.position
		var cleared := remaining[index] < 0
		var accent := CLEAR if cleared else ACTIVE
		draw_circle(point, 35, Color("#2d2533"), true, -1.0, true)
		draw_arc(point, 36, 0, TAU, 32, accent, 2.0, true)
		if open and not cleared:
			draw_arc(point, RADIUS, 0, TAU, 56, Color(accent, 0.60), 2.0, true)
		var label: String = site.name
		if cleared:
			label += " · зачищено"
		elif open and remaining[index] > 0:
			match index:
				District.ROOTS:
					label += " · узлов: %d" % remaining[index]
				District.GREENHOUSE:
					label += " · врагов: %d" % remaining[index]
				District.GARDEN:
					label += " · %.1f / 14 с" % garden_hold
					draw_arc(point, RADIUS - 7, -PI / 2, -PI / 2 + TAU * garden_hold / GARDEN_DURATION, 56, CLEAR, 4.0, true)
		_draw_label(point - Vector2(0, 48), label, accent)
	if open and pending_roots.size() == ROOT_NODES.size():
		draw_dashed_line(ROOT_NODES[0], ROOT_NODES[1], Color(ACTIVE, 0.40), 2.0, 12.0, true, true)
	if open and remaining[District.GARDEN] > 0:
		_draw_spores()


func _draw_spores() -> void:
	if pulse_timer <= PULSE_WARNING:
		var point: Vector2 = GroveMap.NESTS[District.GARDEN].position + PULSE_OFFSETS[pulse_index]
		var fraction := 1.0 - pulse_timer / PULSE_WARNING
		draw_circle(point, PULSE_RADIUS, Color(DANGER, 0.09 + fraction * 0.20), true, -1, true)
		draw_arc(point, PULSE_RADIUS, 0, TAU, 32, DANGER, 2.0, true)
		draw_arc(point, PULSE_RADIUS - 5, -PI / 2, -PI / 2 + TAU * fraction, 32, DANGER, 4.0, true)
		for stripe in [-30.0, 0.0, 30.0]:
			draw_line(point + Vector2(stripe - 12, 16), point + Vector2(stripe + 12, -16), Color(DANGER, 0.6), 2.0, true)
	if flash_left > 0.0:
		draw_arc(flash_position, PULSE_RADIUS, 0, TAU, 36, Color(DANGER, flash_left / PULSE_FLASH), 7.0, true)


func _draw_label(point: Vector2, value: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var start := point - Vector2(width / 2.0, 0)
	draw_rect(Rect2(start - Vector2(6, 16), Vector2(width + 12, 23)), Color(0.06, 0.08, 0.13, 0.9))
	draw_string(font, start, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
