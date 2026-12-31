extends Control

const Map = preload("res://game/wake_map.gd")
const Portrait = preload("res://game/biome_portrait.gd")
const Catalog = Portrait.Catalog
const GOLD: Color = Color("#d6aa69")
const IVORY: Color = Color("#fff1d2")
const INK: Color = Color("#0c0b10")

var image: Texture2D
var region: int
var leg: int
var typeface: Font
var objective: String


func _init(face: Font, area: int, step: int) -> void:
	region = area
	leg = step
	typeface = face
	image = load(Portrait.ART[area]) as Texture2D
	match leg:
		1:
			objective = ["Зажги маяк на сигнальной башне.", "Разожги большие мехи, чтобы открыть мост.", "Сними лунную печать, чтобы открыть мост."][region]
		2:
			objective = "Две печати откроют врата. Третья укажет путь к казне."
		3:
			objective = "Забери реликвию. В конце пути тебя ждёт " + Catalog.NAMES[region * 3 + 2] + "."
	z_index = 250
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_STOP


func _title(words: String, y: float, height: int, tint: Color) -> void:
	var start: Vector2 = Vector2(0, y).round()
	draw_string_outline(typeface, start, words, HORIZONTAL_ALIGNMENT_CENTER, size.x, height, 4, INK)
	draw_string(typeface, start, words, HORIZONTAL_ALIGNMENT_CENTER, size.x, height, tint)


func _diamond(point: Vector2, width: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		point - Vector2(width, 0), point - Vector2(0, width),
		point + Vector2(width, 0), point + Vector2(0, width),
	]), color)


func _draw() -> void:
	var crop: Vector2 = size * minf(image.get_width() / size.x, image.get_height() / size.y)
	var origin: Vector2 = (image.get_size() - crop) * Vector2(0.5, 0.3)
	draw_texture_rect_region(image, Rect2(Vector2.ZERO, size), Rect2(origin, crop), Color(0.85, 0.83, 0.8))
	var y: float = size.y - 168.0
	draw_polygon(PackedVector2Array([Vector2(0, y - 230), Vector2(size.x, y - 230), Vector2(size.x, y), Vector2(0, y)]),
		PackedColorArray([Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.94), Color(INK, 0.94)]))
	draw_rect(Rect2(Vector2(0, y), Vector2(size.x, 168)), Color(INK, 0.94))
	var mid: Vector2 = Vector2(size.x * 0.5, y)
	for side: int in [-1, 1]:
		var dir: Vector2 = Vector2.RIGHT * side
		draw_line(mid + dir * 62, mid + dir * 202, Color(GOLD, 0.66), 1.0, true)
		_diamond(mid + dir * 202, 3.5, GOLD)
	draw_line(mid - Vector2(28, 0), mid + Vector2(28, 0), GOLD, 1.0)
	for id: int in 3:
		var point: Vector2 = mid + Vector2(28 * (id - 1), 0)
		var radius: float = 10.0 if id == leg - 1 else 6.0
		_diamond(point, radius, GOLD)
		_diamond(point, radius - 2, INK)
		if id < leg:
			_diamond(point, radius - 4, Map.TINT[region] if id == leg - 1 else GOLD)
	_title("КАРТА   %d  /  3" % leg, y + 37, 17, GOLD)
	_title(Map.TITLES[region], y + 91, 46, IVORY)
	_title(objective, y + 130, 21, Color("#dfd5c9"))


func fade() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(queue_free)
