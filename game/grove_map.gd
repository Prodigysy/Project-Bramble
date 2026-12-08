extends RefCounted

const BOUNDS := Rect2(32, 94, 2464, 1386)
const SPAWN := Vector2(1264, 770)
const ALTAR := Vector2(1010, 740)
const ALTAR_RADIUS: float = 70.0
const ALTAR_SHOOTER_SPAWNS: Array[Vector2] = [
	ALTAR + Vector2(-52.0, -242.0),
	ALTAR + Vector2(122.0, -205.0),
]
const ALTAR_CRAWLER_SPAWNS: Array[Vector2] = [
	ALTAR + Vector2(-72.0, 165.0),
	ALTAR + Vector2(10.0, 184.0),
	ALTAR + Vector2(125.0, 148.0),
]
const PORTAL := Vector2(2070, 850)
const NESTS := [
	{"position": Vector2(430, 550), "name": "Затопленные корни"},
	{"position": Vector2(1480, 365), "name": "Разбитая оранжерея"},
	{"position": Vector2(2130, 1150), "name": "Споровый сад"},
]
const BARRELS := [
	Vector2(1120, 700), Vector2(1190, 700), Vector2(935, 795),
	Vector2(520, 465), Vector2(430, 640), Vector2(270, 575), Vector2(610, 1030),
	Vector2(1330, 410), Vector2(1525, 275), Vector2(1575, 445), Vector2(1760, 335),
	Vector2(1910, 1110), Vector2(2025, 1230), Vector2(2270, 1145), Vector2(2250, 1290),
]
const CHANNEL := Rect2(698, 94, 151, 1386)
const BRIDGES := [
	Rect2(672, 486, 203, 96),
	Rect2(672, 929, 203, 96),
]


static func river_obstacles() -> Array[Rect2]:
	var banks: Array[Rect2] = []
	var top: float = CHANNEL.position.y
	for bridge in BRIDGES:
		banks.append(Rect2(CHANNEL.position.x, top, CHANNEL.size.x, bridge.position.y - top))
		top = bridge.end.y
	banks.append(Rect2(CHANNEL.position.x, top, CHANNEL.size.x, CHANNEL.end.y - top))
	return banks


static func walking_target(start: Vector2, target: Vector2, radius: float) -> Vector2:
	var channel_center: float = CHANNEL.get_center().x
	var origin_side: float = -1.0 if start.x < channel_center else 1.0
	var exit_x: float = CHANNEL.end.x + radius + 1.0 if target.x >= channel_center else CHANNEL.position.x - radius - 1.0
	if (target.x - channel_center) * origin_side >= 0.0 and absf(start.x - channel_center) >= CHANNEL.size.x * 0.5 + radius:
		return target
	var bridge: Rect2 = BRIDGES[0]
	var best: float = INF
	for candidate in BRIDGES:
		var crossing_y: float = candidate.get_center().y
		var distance: float = absf(start.y - crossing_y) + absf(target.y - crossing_y)
		if distance < best:
			bridge = candidate
			best = distance
	var center_y: float = bridge.get_center().y
	if absf(start.y - center_y) > bridge.size.y * 0.5 - radius - 2.0:
		var entry_x: float = CHANNEL.position.x - radius - 1.0 if origin_side < 0.0 else CHANNEL.end.x + radius + 1.0
		return Vector2(entry_x, center_y)
	if CHANNEL.grow(radius).has_point(target) and absf(target.y - center_y) < bridge.size.y * 0.5:
		return target
	return Vector2(exit_x, center_y)


static func bank_spawn(point: Vector2, radius: float, banks: Array[Rect2]) -> Vector2:
	for bank: Rect2 in banks:
		if bank.grow(radius).has_point(point):
			var x: float = CHANNEL.position.x - radius if point.x < CHANNEL.get_center().x else CHANNEL.end.x + radius
			return Vector2(x, point.y)
	return point


static func can_stand(point: Vector2, radius: float, circles: Array[Vector3], walls: Array[Rect2]) -> bool:
	if not BOUNDS.grow(-radius + 0.02).has_point(point):
		return false
	for wall: Rect2 in walls:
		if wall.grow(radius - 0.02).has_point(point):
			return false
	for circle: Vector3 in circles:
		var clearance: float = radius + circle.z - 0.02
		if point.distance_squared_to(Vector2(circle.x, circle.y)) < clearance * clearance:
			return false
	return true


static func walk(start: Vector2, target: Vector2, radius: float, circles: Array[Vector3], walls: Array[Rect2]) -> Vector2:
	if start == target:
		return start
	var bounds: Rect2 = BOUNDS.grow(-radius)
	var steps: int = maxi(1, ceili(start.distance_to(target) / radius))
	var step: Vector2 = (target - start) / steps
	var point: Vector2 = start
	for index: int in steps:
		var next: Vector2 = (point + step).clamp(bounds.position, bounds.end)
		var obstructed: bool = false
		for circle: Vector3 in circles:
			var center: Vector2 = Vector2(circle.x, circle.y)
			var clearance: float = radius + circle.z
			if next.distance_squared_to(center) < clearance * clearance:
				obstructed = true
				var normal: Vector2 = center.direction_to(next)
				if normal == Vector2.ZERO:
					normal = -step.normalized()
				next = (center + normal * clearance).clamp(bounds.position, bounds.end)
		for wall: Rect2 in walls:
			var expanded: Rect2 = wall.grow(radius)
			if next.x <= expanded.position.x or next.x >= expanded.end.x or next.y <= expanded.position.y or next.y >= expanded.end.y:
				continue
			next = _stop_at_wall(point, next, expanded)
			obstructed = true
		if not obstructed or can_stand(next, radius, circles, walls):
			point = next
	return point


static func _stop_at_wall(start: Vector2, target: Vector2, wall: Rect2) -> Vector2:
	var edge: Vector2 = Vector2(
		wall.position.x if start.x <= wall.get_center().x else wall.end.x,
		wall.position.y if start.y <= wall.get_center().y else wall.end.y
	)
	var offset: Vector2 = edge - start
	var step: Vector2 = target - start
	var enter_x: float = offset.x / step.x if offset.x * (edge.x - wall.get_center().x) <= 0.0 and absf(step.x) > 0.0001 else -INF
	var enter_y: float = offset.y / step.y if offset.y * (edge.y - wall.get_center().y) <= 0.0 and absf(step.y) > 0.0001 else -INF
	if enter_x == -INF and enter_y == -INF:
		return Vector2(edge.x, target.y) if absf(offset.x) <= absf(offset.y) else Vector2(target.x, edge.y)
	return Vector2(edge.x, target.y) if enter_x >= enter_y else Vector2(target.x, edge.y)
