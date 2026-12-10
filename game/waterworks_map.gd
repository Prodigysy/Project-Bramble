extends Control

const COLORS: Array[Color] = [
	Color("#182a34"), Color("#786d58"), Color("#4c6153"), Color("#a87b4c"),
]
const BORDER: Color = Color("#917b57")
const TEXT: Color = Color("#f0d7a7")
const BLOCKED: Color = Color("#d47e75")
const LANDMARKS: Array[String] = [
	"Вход", "Грузовые дворы", "Звонница", "Пойма", "Заводь", "Насосная", "Гнездо", "Паром", "Смотритель", "Спуск",
]
const POSITIONS: Array[Vector2] = [
	Vector2(5, 23), Vector2(22, 14), Vector2(21, 5), Vector2(18, 30), Vector2(38, 33),
	Vector2(39, 19), Vector2(42, 8), Vector2(47.8, 24.9), Vector2(56, 20), Vector2(56, 9),
]

var grid_size: Vector2i
var player_cell: Vector2
var objective_cell: Vector2 = Vector2(-1, -1)
var areas: Array[Rect2] = []
var colors: Array[Color] = []
var barriers: Array[Rect2] = []
var expanded: bool = false


func setup(grid: PackedByteArray, size_in_cells: Vector2i) -> void:
	grid_size = size_in_cells
	for row: int in grid_size.y:
		var start: int = 0
		while start < grid_size.x:
			var terrain: int = grid[row * grid_size.x + start]
			var finish: int = start + 1
			while finish < grid_size.x and grid[row * grid_size.x + finish] == terrain:
				finish += 1
			if terrain != 0:
				areas.append(Rect2(start, row, finish - start, 1))
				colors.append(COLORS[terrain])
			start = finish
	queue_redraw()


func track(at: Vector2, objective: Vector2) -> void:
	if not at.is_equal_approx(player_cell) or objective != objective_cell:
		player_cell = at
		objective_cell = objective
		queue_redraw()


func toggle() -> void:
	expanded = not expanded
	queue_redraw()


func show_barriers(areas_in_cells: Array[Rect2]) -> void:
	barriers = areas_in_cells
	queue_redraw()


func _draw() -> void:
	if grid_size == Vector2i.ZERO:
		return
	var zoom: float = minf(size.x * 0.79 / grid_size.x, size.y * 0.74 / grid_size.y) if expanded else 3.2
	var map_size: Vector2 = Vector2(grid_size) * zoom
	var origin: Vector2 = (size - map_size) * 0.5 if expanded else Vector2(22.0, size.y - map_size.y - 36.0)
	var frame: Rect2 = Rect2(origin, map_size)
	if expanded:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.07, 0.085, 0.83))
	draw_rect(frame.grow(6.0), Color("#181c22"))
	draw_rect(frame, COLORS[0])
	for index: int in areas.size():
		draw_rect(Rect2(origin + areas[index].position * zoom, areas[index].size * zoom), colors[index])
	for passage: Rect2 in barriers:
		var span: Vector2 = (passage.size * zoom).max(Vector2(2.2, 2.2))
		var center: Vector2 = origin + passage.get_center() * zoom
		var blocked: Rect2 = Rect2(center - span * 0.5, span)
		draw_rect(blocked.grow(0.6), Color("#3d2c2d"))
		draw_rect(blocked, BLOCKED)
	draw_rect(frame.grow(2.0), BORDER, false, 1.0, true)
	var font: Font = ThemeDB.fallback_font
	if expanded:
		for index: int in LANDMARKS.size():
			var at: Vector2 = origin + POSITIONS[index] * zoom
			var caption: String = LANDMARKS[index]
			var horizontal: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5
			var baseline: Vector2 = at - Vector2(horizontal, 9)
			draw_string_outline(font, baseline, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("#181c22"))
			draw_string(font, baseline, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT)
	var marker_radius: float = 6.0 if expanded else 3.4
	if objective_cell.x >= 0.0:
		var target: Vector2 = origin + objective_cell * zoom
		draw_circle(target, marker_radius + 1.5, Color("#17191c"), true, -1.0, true)
		draw_circle(target, marker_radius, Color("#edb967"), true, -1.0, true)
	var marker: Vector2 = origin + player_cell * zoom
	draw_circle(marker, marker_radius + 1.5, Color("#17191c"), true, -1.0, true)
	draw_circle(marker, marker_radius, Color("#91e9d8"), true, -1.0, true)
	var controls: String = "[M] Закрыть карту" if expanded else "[M] Карта Водоводов"
	draw_string_outline(font, frame.end - Vector2(map_size.x, -22.0), controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("#14161a"))
	draw_string(font, frame.end - Vector2(map_size.x, -22.0), controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
	if expanded and not barriers.is_empty():
		var legend: String = "Закрытый проход"
		var width: float = font.get_string_size(legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var line: Vector2 = frame.end + Vector2(-width, 22.0)
		draw_rect(Rect2(line - Vector2(17, 7), Vector2(11, 3)), BLOCKED)
		draw_string(font, line, legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT)
