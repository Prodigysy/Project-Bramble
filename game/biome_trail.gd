extends Control

const Layout = preload("res://game/biome_layout.gd")
const Journey = preload("res://game/biome_journey.gd")
const Map = Journey.Map
const INK: Color = Color("#110f16")
const GOLD: Color = Color("#e0bd79")
const IVORY: Color = Color("#f3e5ce")
const LABELS: Array[String] = ["Высадка", "Печати", "Босс"]

var maps: Array[Layout] = []
var tint: Color
var hovered: int = -1


func _init(route: Journey, region: int) -> void:
	custom_minimum_size = Vector2(382, 93)
	tint = Map.TINT[region]
	var preview: Journey = Journey.new()
	preview.start(route.run_seed)
	preview.token = route.token
	preview.completed = route.completed
	preview.region = region
	preview.crossroads = false
	for i: int in Journey.MAPS:
		preview.leg = i + 1
		maps.append(Layout.new(region as Map.Region, preview.map_seed(), preview.leg))
	mouse_exited.connect(_highlight.bind(-1))


func _highlight(index: int) -> void:
	if hovered != index:
		hovered = index
		queue_redraw()


func _index_at(point: Vector2) -> int:
	return clampi(int(point.x * Journey.MAPS / maxf(1, size.x)), 0, Journey.MAPS - 1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_highlight(_index_at(event.position))


func _get_tooltip(at_position: Vector2) -> String:
	return str(_index_at(at_position) + 1)


func _make_custom_tooltip(for_text: String) -> Object:
	var i: int = clampi(int(for_text) - 1, 0, Journey.MAPS - 1)
	var board: Control = Control.new()
	board.custom_minimum_size = Vector2(334, 300)
	board.draw.connect(_detail.bind(board, i))
	return board


func _detail(board: Control, i: int) -> void:
	var font: Font = board.get_theme_default_font()
	board.draw_rect(Rect2(Vector2.ZERO, board.size), INK)
	board.draw_rect(Rect2(Vector2.ONE, board.size - Vector2.ONE * 2), Color(GOLD, 0.6), false, 1)
	board.draw_string(font, Vector2(0, 27), "Карта %d   ·   %s" % [i + 1, LABELS[i]], HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 18, IVORY)
	_land(board, maps[i], board.size * 0.5, 238, true)
	var hint: String = ["Открой проход и найди выход", "Собери две печати у тайников", "Победи босса и вернись домой"][i]
	board.draw_string(font, Vector2(0, 281), hint, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 15, GOLD)


func _land(board: Control, map: Layout, center: Vector2, width: float, detail: bool) -> void:
	var ratio: float = width / map.bounds.size.x
	var transform: Transform2D = Transform2D(Vector2.RIGHT * ratio, Vector2.DOWN * ratio, center - map.bounds.get_center() * ratio)
	for district: Map.District in map.districts:
		var points: PackedVector2Array = transform * district.rim
		board.draw_colored_polygon(points, INK.lerp(tint, 0.27))
		points.append(points[0])
		board.draw_polyline(points, Color(tint, 0.82), 1.4 if detail else 0.8, true)
	for road: Map.Road in map.roads:
		board.draw_polyline(transform * road.path, GOLD, 2.2 if detail else 0.9, true)
	if detail:
		for place: Map.Plaza in map.places:
			board.draw_circle(transform * place.center, 2.5, IVORY, true, -1.0, true)
		board.draw_circle(transform * map.spawn, 5, Color("#6aedd4"), true, -1.0, true)
		if map.leg == Journey.MAPS:
			board.draw_circle(transform * map.center(Map.Site.ARENA), 6, Color("#ff7479"), true, -1.0, true)


func _draw() -> void:
	var span: float = size.x / Journey.MAPS
	var font: Font = get_theme_default_font()
	for i: int in Journey.MAPS:
		var center: Vector2 = Vector2((i + 0.5) * span, 35)
		if i > 0:
			var start: Vector2 = center - Vector2(span - 44, 0)
			var finish: Vector2 = center - Vector2(44, 0)
			draw_dashed_line(start, finish, Color(GOLD, 0.8), 1.4, 4)
			var mid: Vector2 = (start + finish) * 0.5
			draw_polyline(PackedVector2Array([mid + Vector2(-3, -4), mid + Vector2(2, 0), mid + Vector2(-3, 4)]), GOLD, 1.8, true)
		var focus: bool = i == hovered
		draw_circle(center, 35, INK, true, -1.0, true)
		draw_arc(center, 34, 0, TAU, 56, tint if focus else Color(GOLD, 0.48), 1.3, true)
		_land(self, maps[i], center, 56 if focus else 52, false)
		draw_string(font, Vector2(i * span, 89), "%d  %s" % [i + 1, LABELS[i]], HORIZONTAL_ALIGNMENT_CENTER, span, 16, tint if focus else IVORY)
