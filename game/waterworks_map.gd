extends Control

const MinimapCaption = preload("res://game/minimap_caption.gd")
const CHART: Shader = preload("res://game/waterworks_chart.gdshader")
const TITLE_FONT: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const CHART_MARGIN: float = 8.0
const COMPACT_ZOOM: float = 3.35
const INK: Color = Color("#141a20")
const TEXT: Color = Color("#f2e5d0")
const OBJECTIVE: Color = Color("#f1c887")
const PLAYER: Color = Color("#b6efe2")
const BLOCKED: Color = Color("#dc9687")
const LANDMARKS: Array[String] = [
	"Вход", "Грузовые дворы", "Звонница", "Пойма", "Заводь", "Насосная", "Гнездо", "Паром", "Смотритель", "Спуск",
]
const POSITIONS: Array[Vector2] = [
	Vector2(5, 24.7), Vector2(22, 14), Vector2(21, 5), Vector2(18, 30), Vector2(38, 33),
	Vector2(39, 19), Vector2(42, 8), Vector2(47.5, 22), Vector2(56, 20), Vector2(56, 9),
]
const DISTRICTS: Dictionary[String, Rect2] = {
	"Вход из Рощи": Rect2(2, 17, 4, 10),
	"Разводной шлюз": Rect2(6, 15, 5, 7),
	"Звонница мерщиков": Rect2(12, 3, 18, 7),
	"Грузовые дворы": Rect2(11, 10, 19, 10),
	"Сухая пойма": Rect2(8, 22, 23, 13),
	"Угриная заводь": Rect2(31, 26, 13, 9),
	"Гнездо Матриарха": Rect2(37, 6, 9, 9),
	"Паром": Rect2(44.5, 20, 4.5, 4),
	"Двор насосной": Rect2(32, 14, 14, 12),
	"Арена Смотрителя": Rect2(49, 10, 14, 22),
	"Спуск в Колыбель": Rect2(53, 7, 6, 3),
}

var options: Dictionary[Vector2, String] = {}
var grid_size: Vector2i
var player_cell: Vector2
var objective_cell: Vector2 = Vector2(-1, -1)
var barriers: Array[Rect2] = []
var channels: Array[Rect2] = []
var expanded: bool = false
var chart: TextureRect = TextureRect.new()
var chart_material: ShaderMaterial = ShaderMaterial.new()
var map_frame: Rect2
var zoom: float


func _ready() -> void:
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chart.show_behind_parent = true
	chart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chart_material.shader = CHART
	chart_material.set_shader_parameter("margin_px", CHART_MARGIN)
	chart.material = chart_material
	add_child(chart)
	resized.connect(_layout)


func setup(grid: PackedByteArray, size_in_cells: Vector2i, grooves: Array[Rect2] = []) -> void:
	grid_size = size_in_cells
	channels = grooves
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(grid.size() * 3)
	for index: int in grid.size():
		var surface: int = grid[index]
		mask[index * 3] = 255 if surface != 0 else 0
		mask[index * 3 + 1] = 255 if surface == 2 else 0
		mask[index * 3 + 2] = 255 if surface == 3 else 0
	var source: Image = Image.create_from_data(grid_size.x, grid_size.y, false, Image.FORMAT_RGB8, mask)
	chart.texture = ImageTexture.create_from_image(source)
	chart_material.set_shader_parameter("terrain_mask", chart.texture)
	chart_material.set_shader_parameter("map_dimensions", Vector2(grid_size))
	_layout()


func track(at: Vector2, objective: Vector2) -> void:
	if not at.is_equal_approx(player_cell) or objective != objective_cell:
		player_cell = at
		objective_cell = objective
		queue_redraw()


func toggle() -> void:
	expanded = not expanded
	_layout()


func show_barriers(areas_in_cells: Array[Rect2]) -> void:
	barriers = areas_in_cells
	queue_redraw()


func _layout() -> void:
	if grid_size == Vector2i.ZERO or size.x <= 0.0 or size.y <= 0.0:
		return
	zoom = minf(size.x * 0.79 / grid_size.x, size.y * 0.74 / grid_size.y) if expanded else COMPACT_ZOOM
	var map_size: Vector2 = Vector2(grid_size) * zoom
	map_frame.size = map_size
	chart.size = map_size + Vector2.ONE * (2.0 * CHART_MARGIN)
	chart_material.set_shader_parameter("chart_size", chart.size)
	chart_material.set_shader_parameter("expanded", expanded)
	_position_chart()
	z_index = 1 if expanded else 0
	queue_redraw()


func _position_chart() -> void:
	map_frame.position = (size - map_frame.size) * 0.5 + Vector2.DOWN * 23.0 if expanded else Vector2(26.0, size.y - map_frame.size.y - 39.0)
	chart.position = map_frame.position - Vector2.ONE * CHART_MARGIN


func _draw() -> void:
	if zoom <= 0.0:
		return
	var origin: Vector2 = map_frame.position
	var chart_rect: Rect2 = map_frame.grow(CHART_MARGIN)
	for channel: Rect2 in channels:
		var start: Vector2 = origin + Vector2(channel.get_center().x, channel.position.y) * zoom
		var end: Vector2 = start + Vector2.DOWN * channel.size.y * zoom
		draw_line(start, end, Color("#26252640") if expanded else Color("#26252690"), maxf(0.8, channel.size.x * zoom), true)
		draw_line(start, end, Color("#8ab4aa91"), 0.9 if expanded else 0.65, true)
	for passage: Rect2 in barriers:
		var center: Vector2 = origin + passage.get_center() * zoom
		var vertical: bool = passage.size.y > passage.size.x
		var span: Vector2 = Vector2.DOWN * passage.size.y if vertical else Vector2.RIGHT * passage.size.x
		_draw_gate(center, span * zoom, 2.6 if expanded else 1.6)
	var font: Font = ThemeDB.fallback_font
	if expanded:
		var title_at: Vector2 = Vector2(22.0, size.y - 49.0)
		draw_string_outline(TITLE_FONT, title_at, "Корневые водоводы", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, INK)
		draw_string(TITLE_FONT, title_at, "Корневые водоводы", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, TEXT)
		for index: int in LANDMARKS.size():
			var at: Vector2 = origin + POSITIONS[index] * zoom
			var caption: String = LANDMARKS[index]
			var horizontal: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5
			var baseline: Vector2 = at - Vector2(horizontal, 10.0)
			draw_circle(at, 3.2, INK, true, -1.0, true)
			draw_circle(at, 1.65, OBJECTIVE.darkened(0.15), true, -1.0, true)
			draw_string_outline(font, baseline, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, INK)
			draw_string(font, baseline, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT)
	else:
		for district: String in DISTRICTS:
			if DISTRICTS[district].has_point(player_cell):
				MinimapCaption.draw(self, chart_rect.position - Vector2(0.0, 4.0), chart_rect.size.x, district)
				break
	for cell: Vector2 in options:
		var spot: Vector2 = origin + cell * zoom
		var r: float = 4.0 if expanded else 2.1
		draw_circle(spot, r + 1.5, INK, true, -1.0, true)
		draw_arc(spot, r, 0, TAU, 16, PLAYER, 1.7, true)
		if expanded:
			var note: String = options[cell]
			var pos: Vector2 = spot + Vector2(-font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, 21)
			draw_string_outline(font, pos, note, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, INK)
			draw_string(font, pos, note, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PLAYER)
	var marker_radius: float = 6.0 if expanded else 3.4
	var marker: Vector2 = origin + player_cell * zoom
	if objective_cell.x >= 0.0:
		var target: Vector2 = origin + objective_cell * zoom
		if target.distance_to(marker) <= marker_radius + 1.6:
			draw_arc(marker, marker_radius + 4.2, 0.0, TAU, 28, INK, 3.2, true)
			draw_arc(marker, marker_radius + 4.2, 0.0, TAU, 28, OBJECTIVE, 1.4, true)
		else:
			_draw_objective(target, marker_radius + 0.8)
	draw_circle(marker, marker_radius + 2.0, INK, true, -1.0, true)
	draw_circle(marker, marker_radius, PLAYER, true, -1.0, true)
	draw_circle(marker, marker_radius * 0.46, Color("#385454"), true, -1.0, true)
	var footer: Vector2 = Vector2(22.0, size.y - 25.0) if expanded else Vector2(chart_rect.position.x + 4.0, chart_rect.end.y + 16.0)
	var controls: String = "[M] Закрыть карту" if expanded else "[M] Карта Водоводов"
	draw_string_outline(font, footer, controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, INK)
	draw_string(font, footer, controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
	if expanded and not barriers.is_empty():
		var legend: String = "Закрытый проход"
		var width: float = font.get_string_size(legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var line: Vector2 = Vector2(size.x - width - 22.0, footer.y)
		_draw_gate(line - Vector2(13.0, 5.0), Vector2(10.0, 0.0), 2.3)
		draw_string(font, line, legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)


func _draw_gate(center: Vector2, span: Vector2, width: float) -> void:
	var half: Vector2 = span * 0.5
	draw_line(center - half, center + half, INK, width + 2.0, true)
	draw_line(center - half, center + half, BLOCKED, width, true)


func _draw_objective(center: Vector2, radius: float) -> void:
	var diamond: PackedVector2Array = PackedVector2Array([
		center + Vector2.UP * radius, center + Vector2.RIGHT * radius,
		center + Vector2.DOWN * radius, center + Vector2.LEFT * radius,
	])
	draw_colored_polygon(diamond, OBJECTIVE)
	diamond.append(diamond[0])
	draw_polyline(diamond, INK, 1.8, true)
