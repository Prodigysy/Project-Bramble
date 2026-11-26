extends Node2D

const BOUNDS := Rect2(32, 94, 2464, 1386)
const SPAWN := Vector2(1264, 770)
const ALTAR := Vector2(1010, 740)
const PORTAL := Vector2(2070, 850)
const ROOT_ENTRANCE := Vector2(623, 534)
const GREENHOUSE_ENTRANCE := Vector2(1480, 585)
const GARDEN_ENTRANCE := Vector2(2195, 955)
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
	for bank_x in [CHANNEL.position.x, CHANNEL.end.x - 17.0]:
		draw_rect(Rect2(bank_x, CHANNEL.position.y, 17.0, CHANNEL.size.y), Color("#36545c"))
	for shore_x in [CHANNEL.position.x, CHANNEL.end.x]:
		draw_line(Vector2(shore_x, CHANNEL.position.y), Vector2(shore_x, CHANNEL.end.y), Color("#55747a"), 2.0, true)
	for x in [718.0, 756.0, 799.0, 827.0]:
		draw_line(Vector2(x, CHANNEL.position.y), Vector2(x, CHANNEL.end.y), Color("#314b55"), 2.0)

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
	draw_polyline(PackedVector2Array([SPAWN, Vector2(1530, 801), PORTAL, GARDEN_ENTRANCE]), path, 45.0, true)
	draw_line(GREENHOUSE_ENTRANCE, Vector2(1530, 801), path, 43.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1859
	for index in 230:
		var point := Vector2(rng.randf_range(55, 2470), rng.randf_range(116, 1455))
		if CHANNEL.has_point(point) or greenhouse.has_point(point):
			continue
		draw_line(point, point + Vector2(rng.randf_range(-3, 14), rng.randf_range(-6, 6)), Color("#354643"), 2.0, true)
	for bridge in BRIDGES:
		_draw_bridge(bridge)
	_draw_root_entrance(ROOT_ENTRANCE)
	_draw_greenhouse_entrance(GREENHOUSE_ENTRANCE)
	_draw_garden_entrance(GARDEN_ENTRANCE)
	draw_rect(BOUNDS, Color("#5a685f"), false, 3.0)


func _draw_bridge(bridge: Rect2) -> void:
	var center_y := bridge.get_center().y
	for end_x in [bridge.position.x - 32.0, bridge.end.x]:
		var approach := Rect2(end_x, center_y - 27.0, 32.0, 54.0)
		draw_rect(approach, Color("#4c4e46"))
		draw_rect(approach, Color("#686858"), false, 2.0)
		for y in range(int(approach.position.y) + 18, int(approach.end.y), 18):
			draw_line(Vector2(approach.position.x, y), Vector2(approach.end.x, y), Color("#373f3c"), 2.0)

	draw_rect(bridge, Color("#705a48"))
	for x in range(int(bridge.position.x) + 15, int(bridge.end.x) - 5, 15):
		draw_line(Vector2(x, bridge.position.y), Vector2(x, bridge.end.y), Color("#4d4138"), 2.0)
		draw_line(Vector2(x + 2, bridge.position.y), Vector2(x + 2, bridge.end.y), Color("#806a53"), 1.0)
	draw_rect(bridge, Color("#aa8f6c"), false, 3.0)
	for end_x in [bridge.position.x, bridge.end.x - 7.0]:
		draw_rect(Rect2(end_x, bridge.position.y, 7.0, bridge.size.y), Color("#9b805e"))


func _draw_root_entrance(entrance: Vector2) -> void:
	var bark := Color("#5c5043")
	var ridge := Color("#8b755a")
	var water := Color("#38535a")
	for side in [-1.0, 1.0]:
		var base := entrance + Vector2(24, side * 63)
		var bend := entrance + Vector2(-6, side * 57)
		var fork := entrance + Vector2(-23, side * 42)
		var tip := entrance + Vector2(-58, side * 35)
		draw_line(base + Vector2(8, 12), tip + Vector2(-10, 12), water, 28.0, true)
		draw_polyline(PackedVector2Array([base, bend, fork, tip]), Color("#302d2e"), 20.0, true)
		draw_polyline(PackedVector2Array([base, bend, fork, tip]), bark, 13.0, true)
		draw_polyline(PackedVector2Array([base + Vector2(0, -4), bend + Vector2(0, -4), fork]), ridge, 4.0, true)
		draw_line(fork, fork + Vector2(-31, side * 27), bark, 9.0, true)
		draw_line(bend, bend + Vector2(-18, side * 29), bark, 7.0, true)
		draw_line(tip + Vector2(-8, 13), tip + Vector2(13, 13), Color("#53717a"), 2.0, true)


func _draw_greenhouse_entrance(entrance: Vector2) -> void:
	var iron := Color("#302b31")
	var brass := Color("#947955")
	var glass := Color("#597d77")
	for side in [-1.0, 1.0]:
		var foot := entrance + Vector2(side * 57, 0)
		var shoulder := foot + Vector2(0, -42)
		var rib := entrance + Vector2(side * 36, -62)
		var break_point := entrance + Vector2(side * 15, -70 if side < 0.0 else -62)
		draw_rect(Rect2(foot + Vector2(-13, -3), Vector2(26, 12)), Color("#464149"))
		draw_polyline(PackedVector2Array([foot, shoulder, rib, break_point]), iron, 15.0, true)
		draw_polyline(PackedVector2Array([foot, shoulder, rib, break_point]), brass, 6.0, true)
		draw_colored_polygon(PackedVector2Array([shoulder + Vector2(-side * 4, 4), rib, rib + Vector2(-side * 12, 16)]), glass)
		draw_line(shoulder + Vector2(-8, 7), shoulder + Vector2(8, 7), iron, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		entrance + Vector2(25, -23), entrance + Vector2(42, -15), entrance + Vector2(30, -9),
	]), glass)


func _draw_garden_entrance(entrance: Vector2) -> void:
	_draw_mushroom(entrance + Vector2(-52, 21), 19.0)
	_draw_mushroom(entrance + Vector2(-77, 27), 11.0)
	_draw_mushroom(entrance + Vector2(-34, 30), 8.0)
	_draw_mushroom(entrance + Vector2(55, 24), 25.0)
	_draw_mushroom(entrance + Vector2(82, 32), 13.0)
	_draw_mushroom(entrance + Vector2(34, 43), 10.0)


func _draw_mushroom(base: Vector2, radius: float) -> void:
	var cap := base - Vector2(0, radius * 0.76)
	draw_circle(base, radius * 0.66, Color("#242332"), true, -1.0, true)
	draw_line(base, cap, Color("#a18b82"), radius * 0.48, true)
	var outline := PackedVector2Array()
	for index in 13:
		var angle := PI + PI * float(index) / 12.0
		var point := Vector2.from_angle(angle) * Vector2(radius, radius * 0.72)
		outline.append(cap + point)
	draw_colored_polygon(outline, Color("#876d91"))
	draw_polyline(outline, Color("#45384f"), 3.0, true)
	draw_arc(cap, radius * 0.68, PI * 1.13, PI * 1.63, 12, Color("#b29cab"), 2.0, true)
	draw_line(cap - Vector2(radius, 0), cap + Vector2(radius, 0), Color("#57465e"), 3.0, true)
