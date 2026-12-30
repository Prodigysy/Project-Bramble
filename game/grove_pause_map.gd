extends Control

const ThroneMap = preload("res://game/throne_map.gd")
const GroveMap = preload("res://game/grove_map.gd")
const GroveEncounters = preload("res://game/grove_encounters.gd")
const MinimapCaption = preload("res://game/minimap_caption.gd")
const PAPER: Color = Color("#f2e5d0")
const INK: Color = Color("#141a20")
const TITLE: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const GOLD: Color = Color("#e8c48b")
const MUTED: Color = Color("#b8b2c3")
const CLEAR: Color = Color("#75dfca")
const PORTAL: Color = Color("#c5aafa")

enum Altar { WAITING, ACTIVE, CLAIMED, CLOSED, REWARD_READY }

var throne: ThroneMap
var player_in_grove: bool = true
var player_position: Vector2 = Vector2.ZERO
var district_remaining: Array[int] = []
var altar_state: Altar = Altar.WAITING
var altar_progress: float = 0.0
var portal_open: bool = false
var compact: bool = false
var terrain: TextureRect = TextureRect.new()
var cursor: Node2D = Node2D.new()
var location_title: String = ""
var location_detail: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = preload("res://game/grove_chart.gdshader")
	surface.set_shader_parameter("dimensions", GroveMap.BOUNDS.size)
	surface.set_shader_parameter("channel", Vector2(GroveMap.CHANNEL.get_center().x - GroveMap.BOUNDS.position.x, GroveMap.CHANNEL.size.x * 0.5))
	surface.set_shader_parameter("compact", compact)
	terrain.material = surface
	terrain.texture = preload("res://art/environment/grove/terrain/trail-mask.png")
	terrain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain.show_behind_parent = true
	add_child(terrain)
	add_child(cursor)
	cursor.draw.connect(_draw_cursor)
	resized.connect(_layout)
	visibility_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var padding: Vector2 = Vector2(12, 12) if compact else Vector2(46, 52)
	var fit: float = minf((size.x - padding.x) / GroveMap.BOUNDS.size.x, (size.y - padding.y) / GroveMap.BOUNDS.size.y)
	terrain.size = GroveMap.BOUNDS.size * maxf(0.0, fit)
	terrain.position = (size - terrain.size) * 0.5
	if not compact and player_in_grove:
		terrain.position = size * 0.5 - (player_position - GroveMap.BOUNDS.position) * fit
	cursor.position = _point(player_position, terrain.get_rect(), fit)


func update_state(location: Vector2, in_grove: bool, remaining: Array[int], altar: Altar, progress: float, portal: bool) -> void:
	terrain.visible = in_grove
	if not in_grove:
		cursor.hide()
		player_in_grove = false
		player_position = location
		if visible:
			queue_redraw()
		return
	var moved: bool = location != player_position
	var changed: bool = in_grove != player_in_grove or remaining != district_remaining or altar != altar_state or progress != altar_progress or portal != portal_open
	if not moved and not changed:
		return
	player_position = location
	player_in_grove = in_grove
	if remaining != district_remaining:
		district_remaining.assign(remaining)
	altar_state = altar
	altar_progress = progress
	portal_open = portal
	cursor.visible = in_grove
	if compact:
		var chart: Rect2 = terrain.get_rect()
		cursor.position = _point(player_position, chart, chart.size.x / GroveMap.BOUNDS.size.x)
		_update_location()
		if changed:
			queue_redraw()
	elif visible:
		_layout()
		queue_redraw()


func _draw_cursor() -> void:
	var radius: float = 3.5 if compact else 6.0
	cursor.draw_circle(Vector2.ZERO, radius + 2.0, Color("#10151e"), true, -1.0, true)
	cursor.draw_circle(Vector2.ZERO, radius, Color("#b6efe2"), true, -1.0, true)
	cursor.draw_circle(Vector2.ZERO, radius * 0.46, Color("#385454"), true, -1.0, true)


func _draw() -> void:
	if not player_in_grove:
		if throne != null:
			throne.draw(self, compact, player_position)
		return
	var chart: Rect2 = terrain.get_rect()
	var scale_factor: float = chart.size.x / GroveMap.BOUNDS.size.x
	if scale_factor <= 0.0:
		return
	for bridge: Rect2 in GroveMap.BRIDGES:
		var deck: Rect2 = Rect2(_point(bridge.position, chart, scale_factor), bridge.size * scale_factor)
		deck = deck.grow_individual(0.0, -deck.size.y * 0.22, 0.0, -deck.size.y * 0.22)
		draw_rect(deck, Color("#50392fc5"))
		draw_rect(deck, GOLD, false, 1.0, true)
		if not compact:
			for i: int in range(1, 12):
				var top: Vector2 = deck.position + Vector2.RIGHT * (deck.size.x * i / 12.0)
				draw_line(top, top + Vector2.DOWN * deck.size.y, Color("#dfbc8494"), 1.5, true)

	if not compact:
		_draw_landmarks(chart, scale_factor)
	for index: int in district_remaining.size():
		var district: Dictionary = GroveMap.NESTS[index]
		var position: Vector2 = district.position
		var center: Vector2 = _point(position, chart, scale_factor)
		var progress: int = mini(district_remaining[index], 0) if portal_open else district_remaining[index]
		var accent: Color = district_color(progress)
		var caption: String = district.name
		if progress > 0:
			caption += " · " + str(progress) if index != GroveEncounters.District.GARDEN else " · захват"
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
	if compact and player_in_grove:
		MinimapCaption.draw(self, Vector2.ZERO, size.x, location_title, location_detail)


func _draw_landmarks(chart: Rect2, zoom: float) -> void:
	var glass: Vector2 = _point(GroveMap.NESTS[GroveEncounters.District.GREENHOUSE].position, chart, zoom)
	var wall: PackedVector2Array = []
	for corner: Vector2 in [Vector2(-55, 119), Vector2(-178, 119), Vector2(-178, -125), Vector2(-125, -171), Vector2(125, -171), Vector2(178, -125), Vector2(178, 119), Vector2(55, 119)]:
		wall.append(glass + corner * zoom)
	draw_colored_polygon(wall, Color("#73847442"))
	draw_polyline(wall, Color("#1b2526a8"), 4.5, true)
	draw_polyline(wall, Color("#d7c6a9c2"), 1.5, true)
	for corner: Vector2 in wall:
		draw_circle(corner, 2.4, GOLD, true, -1.0, true)
	var garden: Vector2 = _point(GroveMap.NESTS[GroveEncounters.District.GARDEN].position, chart, zoom)
	for i: int in range(1, 10):
		var angle: float = -PI * 0.5 + float(i) * TAU / 10.0
		draw_arc(garden, zoom * 164.0, angle - 0.23, angle + 0.23, 10, Color("#d6afdbc0"), 1.6, true)
		draw_circle(garden + Vector2.from_angle(angle) * zoom * 164.0, 3.0, Color("#d6afdbc0"), true, -1.0, true)
	var shrine: Vector2 = _point(GroveMap.ALTAR, chart, zoom)
	for ring: float in [86.0, 100.0]:
		draw_arc(shrine, ring * zoom, 0.0, TAU, 48, Color("#f1c887a1"), 1.2, true)


func _update_location() -> void:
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
	if title != location_title or detail != location_detail:
		location_title = title
		location_detail = detail
		queue_redraw()


static func district_color(remaining: int) -> Color:
	if remaining < 0:
		return CLEAR
	return GOLD if remaining > 0 else MUTED


func _point(position: Vector2, chart: Rect2, scale_factor: float) -> Vector2:
	return chart.position + (position - GroveMap.BOUNDS.position) * scale_factor


func _marker(point: Vector2, symbol: String, accent: Color, caption: String) -> void:
	var bounds: Rect2 = Rect2(-position + Vector2(26.0, 134.0), size + position * 2.0 - Vector2(52.0, 190.0))
	if not compact:
		var pinned: Vector2 = point.clamp(bounds.position, bounds.end)
		if pinned != point:
			var arrow: Vector2 = point.direction_to(pinned) * 5.0
			draw_colored_polygon([pinned - arrow * 3.8, pinned - arrow * 2.4 + arrow.orthogonal(), pinned - arrow * 2.4 - arrow.orthogonal()], accent)
			point = pinned
	var r: float = 6.2 if compact else 10.0
	var color: Color = GOLD if accent == MUTED and symbol != "П" else accent
	var diamond: PackedVector2Array = [point + Vector2.UP * r, point + Vector2.RIGHT * r, point + Vector2.DOWN * r, point + Vector2.LEFT * r, point + Vector2.UP * r]
	draw_colored_polygon(diamond.slice(0, 4), INK)
	draw_polyline(diamond, color, 1.3, true)
	if accent == CLEAR:
		draw_polyline([point + Vector2(-0.49, 0.0) * r, point + Vector2(-0.1, 0.38) * r, point + Vector2(0.46, -0.37) * r], color, 1.5, true)
	elif symbol == "П":
		draw_arc(point, r * 0.46, 0.0, TAU, 16, color, 1.5, true)
	elif symbol == "А":
		draw_arc(point - Vector2.UP * 0.1, r * 0.49, 0.0, PI, 12, color, 1.5, true)
		draw_circle(point + Vector2.UP * r * 0.25, r * 0.20, color)
	else:
		var font: Font = ThemeDB.fallback_font
		var text_size: int = 9 if compact else 12
		var width: float = font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		draw_string(font, point + Vector2(-width * 0.5, text_size * 0.34), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)
	if not compact:
		var extent: float = TITLE.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var origin: Vector2 = point + Vector2(-extent * 0.5, -17.0)
		if absf(point.x - size.x * 0.5) < extent * 0.5 + 14.0 and absf(point.y - size.y * 0.5 - 22.0) < 21.0:
			origin.y = point.y + 32.0
		origin.x = clampf(origin.x, bounds.position.x, bounds.end.x - extent)
		draw_string_outline(TITLE, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, INK)
		draw_string(TITLE, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CLEAR if accent == CLEAR else PAPER)
