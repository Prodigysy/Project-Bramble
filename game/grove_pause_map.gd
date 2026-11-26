extends Control

const GroveMap = preload("res://game/grove_map.gd")
const PAPER: Color = Color("#f4e8d8")
const GOLD: Color = Color("#e8c48b")
const MUTED: Color = Color("#b8b2c3")
const CLEAR: Color = Color("#75dfca")
const PORTAL: Color = Color("#c5aafa")

enum Altar { WAITING, ACTIVE, CLAIMED, CLOSED }

var player_in_grove: bool = true
var player_position: Vector2 = Vector2.ZERO
var district_remaining: Array[int] = []
var altar_state: Altar = Altar.WAITING
var portal_open: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(580.0, 348.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var scale_factor: float = minf((size.x - 32.0) / GroveMap.BOUNDS.size.x, (size.y - 36.0) / GroveMap.BOUNDS.size.y)
	var chart: Rect2 = Rect2((size - GroveMap.BOUNDS.size * scale_factor) * 0.5, GroveMap.BOUNDS.size * scale_factor)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#10151e"))
	draw_rect(chart, Color("#283833"))
	draw_rect(Rect2(_point(GroveMap.CHANNEL.position, chart, scale_factor), GroveMap.CHANNEL.size * scale_factor), Color("#335265"))
	for bridge: Rect2 in GroveMap.BRIDGES:
		var bridge_box: Rect2 = Rect2(_point(bridge.position, chart, scale_factor), bridge.size * scale_factor)
		draw_rect(bridge_box, Color("#674e3e"))
		draw_rect(bridge_box, Color("#a17a55"), false, 1.0)
	draw_rect(chart, Color("#73817a"), false, 1.0)

	for index: int in district_remaining.size():
		var district: Dictionary = GroveMap.NESTS[index]
		var position: Vector2 = district.position
		var center: Vector2 = _point(position, chart, scale_factor)
		var progress: int = mini(district_remaining[index], 0) if portal_open else district_remaining[index]
		var accent: Color = district_color(progress)
		draw_circle(center, 29.0, Color(accent, 0.13), true, -1.0, true)
		_marker(center, str(index + 1), accent)
	var altar_color: Color = MUTED
	if altar_state == Altar.ACTIVE:
		altar_color = GOLD
	elif altar_state == Altar.CLAIMED:
		altar_color = CLEAR
	_marker(_point(GroveMap.ALTAR, chart, scale_factor), "А", altar_color)
	_marker(_point(GroveMap.PORTAL, chart, scale_factor), "П", PORTAL if portal_open else MUTED)
	if player_in_grove:
		var player_dot: Vector2 = _point(player_position, chart, scale_factor)
		draw_circle(player_dot, 10.0, Color("#10151e"), true, -1.0, true)
		draw_circle(player_dot, 6.0, PAPER, true, -1.0, true)


static func district_color(remaining: int) -> Color:
	if remaining < 0:
		return CLEAR
	return GOLD if remaining > 0 else MUTED


func _point(position: Vector2, chart: Rect2, scale_factor: float) -> Vector2:
	return chart.position + (position - GroveMap.BOUNDS.position) * scale_factor


func _marker(point: Vector2, caption: String, accent: Color) -> void:
	draw_circle(point, 13.0, Color("#151822"), true, -1.0, true)
	draw_arc(point, 13.0, 0.0, TAU, 28, accent, 2.0, true)
	var font: Font = ThemeDB.fallback_font
	var label_size: int = 14
	var width: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	draw_string(font, point + Vector2(-width * 0.5, 5.0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, accent)
