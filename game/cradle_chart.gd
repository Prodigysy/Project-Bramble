extends Control

const Map = preload("res://game/cradle_map.gd")
const DISPLAY: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const INK: Color = Color("#120f19")
const BRASS: Color = Color("#dfb472")
const CREAM: Color = Color("#ffe4bb")
const MINT: Color = Color("#93ffdf")
const RED: Color = Color("#ee695e")

var expanded: bool = false
var route: Map
var player: Vector2
var objective: Vector2
var attacking: bool
var aid: bool
var zoom: float
var offset: Vector2


func attach(hud: Node, map: Map) -> void:
	route = map
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func toggle() -> void:
	expanded = not expanded
	queue_redraw()


func sync(at: Vector2, goal: Vector2, in_battle: bool, charge: bool) -> void:
	player = at
	objective = goal
	attacking = in_battle
	aid = charge
	queue_redraw()


func _location(at: Vector2) -> Vector2:
	return offset + (at - Map.EDGES.position) * zoom


func _label(words: String, at: Vector2, height: int, tint: Color) -> void:
	var start: Vector2 = (at - Vector2(DISPLAY.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x * 0.5, 0.0)).round()
	draw_string_outline(DISPLAY, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 5, INK)
	draw_string(DISPLAY, start, words, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func _marker(at: Vector2, tint: Color, radius: float) -> void:
	var p: Vector2 = _location(at)
	var d: Vector2 = Vector2.RIGHT * radius
	var v: Vector2 = Vector2.UP * radius
	draw_colored_polygon([p - d, p - v, p + d, p + v], tint)
	draw_polyline([p - d, p - v, p + d, p + v, p - d], INK, 1.65, true)


func _draw() -> void:
	if route == null or size.y < 240.0:
		return
	var frame: Rect2 = Rect2(18.0, size.y - 180.0, 230.0, 149.0)
	var span: Vector2 = Vector2(size.x * 0.70, size.y * 0.73) if expanded else frame.size - Vector2(8,9)
	var centre: Vector2 = size * 0.5 + Vector2.DOWN * 26.0 if expanded else frame.get_center()
	zoom = minf(span.x / Map.EDGES.size.x, span.y / Map.EDGES.size.y)
	offset = centre - Map.EDGES.size * zoom * 0.5
	if not expanded:
		draw_rect(frame, Color("#110e17b5"))
		draw_rect(frame, Color("#b6875590"), false, 1.0)
		var heading: Rect2 = Rect2(frame.position - Vector2(0, 32), Vector2(230.0,28.0))
		var a: Vector2 = heading.position
		var b: Vector2 = heading.end
		var trim: PackedVector2Array = [a + Vector2(7,0), Vector2(b.x-7,a.y), Vector2(b.x,a.y+7), b - Vector2(0,7), b - Vector2(7,0), Vector2(a.x+7,b.y), Vector2(a.x,b.y-7), a + Vector2(0,7)]
		draw_colored_polygon(trim, Color("#18131ee0"))
		trim.append(trim[0])
		draw_polyline(trim, Color("#ad7c55b3"), 1.0, true)
		_label(Map.NAMES[Map.district(player)],heading.get_center() + Vector2.DOWN * 5.0,17,CREAM)
	var rim: Color = Color("#e1c59e95") if expanded else Color("#bc9a71d0")
	var floor_color: Color = Color("#65564c55") if expanded else Color("#554541e6")
	for road: Rect2 in Map.ROADS:
		var path: Rect2 = Rect2(_location(road.position), road.size * zoom)
		draw_rect(path, floor_color)
		draw_rect(path, rim, false, 1.0, true)
	for i: int in Map.CENTRES.size():
		var at: Vector2 = _location(Map.CENTRES[i])
		var radius: float = Map.RADII[i] * zoom
		var done: bool = i in Map.WINGS and route.freed[i - Map.Place.NURSERY]
		var tint: Color = MINT if done else rim
		draw_circle(at, radius, Color("#2f676372") if done else floor_color, true, -1.0, true)
		draw_arc(at, radius, 0.0, TAU, 56, tint, 1.5 if expanded else 1.0, true)
		if expanded:
			_label(Map.NAMES[i], at - Vector2(0, radius + 5.0), 18, MINT if done else CREAM)
		if done:
			draw_polyline([at + Vector2(-5,0),at + Vector2(-1,4),at + Vector2(6,-4)],MINT,2.1,true)
	for i: int in Map.GATES.size():
		if route.revealed if i == 0 else route.unlocked():
			continue
		var at: Vector2 = _location(Map.GATES[i])
		draw_line(at - Vector2(127 * zoom,0),at + Vector2(127 * zoom,0),RED,3.0,true)
	if aid:
		_marker(Map.AMPOULE, MINT, 6.0)
	if attacking:
		_marker(Map.HEART, RED, 8.0)
	if objective.is_finite():
		_marker(objective, BRASS, 8.0 if expanded else 6.2)
	var mark: Vector2 = _location(player)
	draw_circle(mark, 6.8, INK, true, -1.0, true)
	draw_arc(mark, 5.35, 0, TAU, 32, MINT, 1.83, true)
	draw_circle(mark, 2.31, MINT, true, -1.0, true)
	_label("Колыбель семени   ·   [M] Закрыть карту" if expanded else "[M] Карта Колыбели", Vector2(centre.x, size.y - 12.0), 18 if expanded else 15, CREAM)
