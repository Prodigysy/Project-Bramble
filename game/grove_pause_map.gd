extends Control

const GroveMap = preload("res://game/grove_map.gd")
const GroveEncounters = preload("res://game/grove_encounters.gd")
const MinimapCaption = preload("res://game/minimap_caption.gd")
const PAPER: Color = Color("#f4e8d8")
const GOLD: Color = Color("#e8c48b")
const MUTED: Color = Color("#b8b2c3")
const CLEAR: Color = Color("#75dfca")
const PORTAL: Color = Color("#c5aafa")

enum Altar { WAITING, ACTIVE, CLAIMED, CLOSED, REWARD_READY }

var player_in_grove: bool = true
var player_position: Vector2 = Vector2.ZERO
var district_remaining: Array[int] = []
var altar_state: Altar = Altar.WAITING
var altar_progress: float = 0.0
var portal_open: bool = false
var compact: bool = false
var show_location: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_state(location: Vector2, in_grove: bool, remaining: Array[int], altar: Altar, progress: float, portal: bool) -> void:
	player_position = location
	player_in_grove = in_grove
	district_remaining = remaining
	altar_state = altar
	altar_progress = progress
	portal_open = portal
	if visible:
		queue_redraw()


func _draw() -> void:
	var padding: Vector2 = Vector2(12.0, 12.0) if compact else Vector2(46.0, 52.0)
	var scale_factor: float = minf((size.x - padding.x) / GroveMap.BOUNDS.size.x, (size.y - padding.y) / GroveMap.BOUNDS.size.y)
	if scale_factor <= 0.0:
		return
	var chart: Rect2 = Rect2((size - GroveMap.BOUNDS.size * scale_factor) * 0.5, GroveMap.BOUNDS.size * scale_factor)
	if not compact and player_in_grove:
		chart.position = size * 0.5 - (player_position - GroveMap.BOUNDS.position) * scale_factor
	if compact:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#10151ee0"))
		draw_rect(chart, Color("#283833"))
		draw_rect(chart, Color("#b6cbb8"), false, 1.0)
	var channel_color: Color = Color("#5783a290") if compact else Color("#5783a23b")
	draw_rect(Rect2(_point(GroveMap.CHANNEL.position, chart, scale_factor), GroveMap.CHANNEL.size * scale_factor), channel_color)
	for bridge: Rect2 in GroveMap.BRIDGES:
		var bridge_box: Rect2 = Rect2(_point(bridge.position, chart, scale_factor), bridge.size * scale_factor)
		if compact:
			draw_rect(bridge_box, Color("#a17a558f"))
			draw_rect(bridge_box, Color("#d9ac7d"), false, 1.0)
		else:
			var middle: Vector2 = bridge_box.get_center()
			var deck: Vector2 = Vector2.RIGHT * bridge_box.size.x * 0.46
			draw_line(middle - deck, middle + deck, Color("#d9ac7da6"), 5.0, true)

	for index: int in district_remaining.size():
		var district: Dictionary = GroveMap.NESTS[index]
		var position: Vector2 = district.position
		var center: Vector2 = _point(position, chart, scale_factor)
		var progress: int = mini(district_remaining[index], 0) if portal_open else district_remaining[index]
		var accent: Color = district_color(progress)
		if not compact:
			draw_circle(center, 29.0, Color(accent, 0.055), true, -1.0, true)
		var caption: String = district.name
		if progress < 0:
			caption += " · зачищено"
		elif progress > 0:
			caption += " · в процессе"
		_marker(center, str(index + 1), accent, caption)
	var altar_color: Color = MUTED
	var altar_caption: String = "Алтарь Жатвы"
	if altar_state == Altar.ACTIVE:
		altar_color = GOLD
		altar_caption += " · %d%%" % floori(altar_progress * 100.0)
	elif altar_state == Altar.REWARD_READY:
		altar_color = CLEAR
		altar_caption += " · награда готова"
	elif altar_state == Altar.CLAIMED:
		altar_color = CLEAR
		altar_caption += " · награда получена"
	var altar_point: Vector2 = _point(GroveMap.ALTAR, chart, scale_factor)
	_marker(altar_point, "А", altar_color, altar_caption)
	if altar_state == Altar.ACTIVE and altar_progress > 0.0:
		var track_radius: float = 9.0 if compact else 15.0
		draw_arc(altar_point, track_radius, -PI / 2.0, -PI / 2.0 + TAU * altar_progress, 32, GOLD, 2.0, true)
	_marker(_point(GroveMap.PORTAL, chart, scale_factor), "П", PORTAL if portal_open else MUTED, "Портал · открыт" if portal_open else "Портал · закрыт")
	if player_in_grove:
		var player_dot: Vector2 = _point(player_position, chart, scale_factor)
		var radius: float = 3.5 if compact else 6.0
		draw_circle(player_dot, radius + 2.0, Color("#10151e"), true, -1.0, true)
		draw_circle(player_dot, radius, PAPER, true, -1.0, true)
		if compact and show_location:
			_draw_location()


func _draw_location() -> void:
	var title: String = ""
	var detail: String = ""
	if player_position.distance_squared_to(GroveMap.PORTAL) <= 144.0 * 144.0:
		title = "Вход в Чертог"
		detail = "Проход открыт" if portal_open else "Проход закрыт"
	elif player_position.distance_squared_to(GroveMap.ALTAR) <= 153.0 * 153.0:
		title = "Алтарь Жатвы"
	else:
		for index: int in district_remaining.size():
			var district: Dictionary = GroveMap.NESTS[index]
			var center: Vector2 = district.position
			var nearby: bool = player_position.distance_squared_to(center) <= 185.0 * 185.0
			var roots_active: bool = index == GroveEncounters.District.ROOTS and district_remaining[index] > 0
			if roots_active:
				for point: Vector2 in GroveEncounters.ROOT_NODES:
					if player_position.distance_squared_to(point) <= 92.0 * 92.0:
						nearby = true
			if nearby:
				title = district.name
				if roots_active:
					detail = "Узлы %d / %d" % [GroveEncounters.ROOT_NODES.size() - district_remaining[index], GroveEncounters.ROOT_NODES.size()]
				break
	MinimapCaption.draw(self, Vector2.ZERO, size.x, title, detail)


static func district_color(remaining: int) -> Color:
	if remaining < 0:
		return CLEAR
	return GOLD if remaining > 0 else MUTED


func _point(position: Vector2, chart: Rect2, scale_factor: float) -> Vector2:
	return chart.position + (position - GroveMap.BOUNDS.position) * scale_factor


func _marker(point: Vector2, symbol: String, accent: Color, caption: String) -> void:
	var radius: float = 6.5 if compact else 11.0
	draw_circle(point, radius, Color("#151822") if compact else Color("#151822d9"), true, -1.0, true)
	draw_arc(point, radius, 0.0, TAU, 24, accent, 1.5, true)
	var font: Font = ThemeDB.fallback_font
	var label_size: int = 9 if compact else 13
	var width: float = font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	draw_string(font, point + Vector2(-width * 0.5, radius * 0.35), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, accent)
	if not compact:
		var caption_size: int = 16
		var caption_width: float = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size).x
		var origin: Vector2 = point + Vector2(-caption_width * 0.5, 30.0)
		draw_string_outline(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size, 5, Color("#10151eb8"))
		draw_string(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, caption_size, accent)
