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


static func movement_factor(point: Vector2) -> float:
	if not CHANNEL.has_point(point):
		return 1.0
	for bridge in BRIDGES:
		if bridge.has_point(point):
			return 1.0
	return 0.82
