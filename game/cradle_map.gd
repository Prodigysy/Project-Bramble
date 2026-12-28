extends RefCounted

enum Place { ENTRANCE, LAB, NURSERY, RELIQUARY, BRIDGE, HEART }

const SCALE: float = 0.02
const SPAWN: Vector2 = Vector2(1500, 3100)
const REAGENT: Vector2 = Vector2(1500, 2940)
const AMPOULE: Vector2 = Vector2(1500, 1820)
const NAMES: Array[String] = [
	"Внешние корни", "Лаборатория", "Инкубатор", "Реликварий", "Мост жил", "Сердцевина"
]
const CENTRES: Array[Vector2] = [
	Vector2(1500, 2990), Vector2(1500, 2050), Vector2(520, 2050),
	Vector2(2480, 2050), Vector2(1500, 1430), Vector2(1500, 690)
]
const RADII: Array[float] = [330.0, 382.0, 365.0, 365.0, 174.0, 540.0]
const ROADS: Array[Rect2] = [
	Rect2(1376, 2290, 248, 520), Rect2(770, 1935, 460, 230), Rect2(1770, 1935, 460, 230),
	Rect2(1388, 1080, 224, 730)
]
const GATES: Array[Vector2] = [Vector2(1500, 2630), Vector2(1500, 1660)]
const HEART: Vector2 = Vector2(1500, 690)
const FEEDERS: Array[Vector2] = [
	Vector2(733, 2145), Vector2(2300, 1890), Vector2(2340, 2240)
]
const BULBS: Array[Vector2] = [Vector2(385, 1990), Vector2(2600, 2050)]
const SOCKETS: Array[Vector2] = [
	Vector2(1240, 819), Vector2(1500, 400), Vector2(1760, 819)
]
const WINGS: Array[Place] = [Place.NURSERY, Place.RELIQUARY]
const EDGES: Rect2 = Rect2(100, 95, 2800, 3270)

var revealed: bool = false
var freed: Array[bool] = [false, false]
var sealed: bool = false


static func world(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x * SCALE, height, point.y * SCALE)


static func district(at: Vector2) -> Place:
	if at.y > 2490.0:
		return Place.ENTRANCE
	if at.y < 1200.0:
		return Place.HEART
	if at.y < 1660.0:
		return Place.BRIDGE
	if at.x < 1010.0:
		return Place.NURSERY
	if at.x > 1990.0:
		return Place.RELIQUARY
	return Place.LAB


static func on_floor(point: Vector2, inset: float = 0.0) -> bool:
	for i: int in CENTRES.size():
		var radius: float = RADII[i] - inset
		if point.distance_squared_to(CENTRES[i]) <= radius * radius:
			return true
	for road: Rect2 in ROADS:
		if road.grow(-inset).has_point(point):
			return true
	return false


func unlocked() -> bool:
	return freed[0] and freed[1]


func available(point: Vector2, margin: float) -> bool:
	if not revealed and point.y < GATES[0].y + margin:
		return false
	if not unlocked() and point.y < GATES[1].y + margin:
		return false
	if sealed:
		return point.distance_to(HEART) <= RADII[Place.HEART] - margin
	return on_floor(point, margin)


func walk(origin: Vector2, target: Vector2, margin: float = 14.0) -> Vector2:
	var count: int = clampi(ceili(origin.distance_to(target) / 10.0), 1, 120)
	var step: Vector2 = (target - origin) / count
	var at: Vector2 = origin
	for i: int in count:
		var next: Vector2 = at + step
		if available(next, margin):
			at = next
		elif available(Vector2(next.x, at.y), margin):
			at.x = next.x
		elif available(Vector2(at.x, next.y), margin):
			at.y = next.y
		else:
			break
	return at


func toward(origin: Vector2, player: Vector2) -> Vector2:
	if sealed or origin.distance_squared_to(player) < 120.0 * 120.0:
		return player
	var path: Vector2 = player - origin
	for i: int in range(1, 6):
		if not on_floor(origin + path * (i / 6.0), 24.0):
			if origin.x < 1140.0 or origin.x > 1860.0:
				return Vector2(clampf(player.x, origin.x - 180.0, origin.x + 180.0), 2050.0)
			if player.x < 1140.0 or player.x > 1860.0:
				return CENTRES[Place.LAB]
			return Vector2(1500.0, clampf(player.y, origin.y - 180.0, origin.y + 180.0))
	return player
