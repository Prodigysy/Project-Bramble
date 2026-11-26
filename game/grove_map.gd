extends Node2D

const BOUNDS := Rect2(32, 94, 2464, 1386)
const SPAWN := Vector2(1264, 770)
const ALTAR := Vector2(1010, 740)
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


func _draw() -> void:
	draw_rect(BOUNDS, Color("#1b282b"))
	var roots := Vector2(430, 550)
	draw_circle(roots, 236, Color("#263535"), true, -1.0, true)
	draw_arc(roots, 236, 0, TAU, 60, Color("#3a4a45"), 2.0, true)
	for angle in [-2.86, -1.55, 0.91, 2.15]:
		var outward := Vector2.from_angle(angle)
		var fork := roots + outward * 179.0
		draw_line(roots + outward * 146.0, fork, Color("#55483c"), 11.0, true)
		for side in [-1.0, 1.0]:
			var tip := fork + outward.rotated(side * 0.34) * 46.0
			draw_line(fork, tip, Color("#55483c"), 7.0, true)
	var greenhouse := Rect2(1060, 205, 750, 380)
	draw_rect(greenhouse, Color("#292b36"))
	for x in range(1085, 1810, 75):
		draw_line(Vector2(x, 205), Vector2(x, 585), Color("#343744"), 1.0)
	for y in range(230, 585, 60):
		draw_line(Vector2(1060, y), Vector2(1810, y), Color("#343744"), 1.0)
	draw_rect(greenhouse, Color("#4c5050"), false, 3.0)
	draw_rect(Rect2(1060, 239, 750, 312), Color("#393e46"), false, 2.0)
	for bed in [Rect2(1133, 276, 205, 48), Rect2(1578, 272, 165, 49), Rect2(1133, 474, 185, 48), Rect2(1595, 477, 140, 48)]:
		draw_rect(bed, Color("#3a3e42"))
		draw_rect(bed, Color("#535650"), false, 2.0)
		for x in range(int(bed.position.x) + 22, int(bed.end.x) - 10, 34):
			var sprout := Vector2(x, bed.get_center().y)
			draw_line(sprout - Vector2(6, 5), sprout, Color("#596757"), 4.0, true)
			draw_line(sprout, sprout + Vector2(9, -9), Color("#596757"), 4.0, true)

	draw_rect(CHANNEL, Color("#253d48"))
	for x in [718.0, 756.0, 799.0, 827.0]:
		draw_line(Vector2(x, CHANNEL.position.y), Vector2(x, CHANNEL.end.y), Color("#314b55"), 2.0)
	for bridge in BRIDGES:
		draw_rect(bridge, Color("#464044"))
		for y in range(int(bridge.position.y) + 10, int(bridge.end.y), 13):
			draw_line(Vector2(bridge.position.x, y), Vector2(bridge.end.x, y), Color("#5a504c"), 2.0)
		draw_rect(bridge, Color("#6c5c54"), false, 2.0)

	var garden := Vector2(2130, 1150)
	draw_circle(garden, 330, Color("#2c2939"), true, -1.0, true)
	for radius in [144.0, 243.0, 328.0]:
		draw_arc(garden, radius, 0, TAU, 80, Color("#443849"), 2.0, true)
	for index in 9:
		var direction := Vector2.from_angle(TAU * index / 9)
		var point := garden + direction * 286.0
		draw_circle(point, 22.0, Color("#40334b"), true, -1.0, true)
		draw_circle(point + direction.orthogonal() * 22, 12.0, Color("#4d3e56"), true, -1.0, true)

	var path := Color("#333e3d")
	draw_polyline(PackedVector2Array([SPAWN, ALTAR, Vector2(902, 544), Vector2(849, 534)]), path, 48.0, true)
	draw_line(Vector2(672, 534), Vector2(552, 552), path, 42.0, true)
	draw_polyline(PackedVector2Array([SPAWN, Vector2(1530, 801), PORTAL, Vector2(2195, 955)]), path, 45.0, true)
	draw_line(Vector2(1480, 585), Vector2(1530, 801), path, 43.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1859
	for index in 230:
		var point := Vector2(rng.randf_range(55, 2470), rng.randf_range(116, 1455))
		if CHANNEL.has_point(point) or greenhouse.has_point(point):
			continue
		draw_line(point, point + Vector2(rng.randf_range(-3, 14), rng.randf_range(-6, 6)), Color("#354643"), 2.0, true)
	draw_rect(BOUNDS, Color("#5a685f"), false, 3.0)
