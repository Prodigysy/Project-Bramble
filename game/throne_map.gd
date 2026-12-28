extends RefCounted

const Thorns = preload("res://game/thorn_ui.gd")
const INK: Color = Color("#171219")
const RUBY: Color = Color("#ee6574")
const PORTAL: Color = Color("#ccafff")
const PLAYER: Color = Color("#edffff")

var project: Callable
var center: Vector2
var radius: float
var pillars: Array[Vector2]
var durability: Array[int]
var healers: PackedVector2Array = []
var target: Vector2
var cleared: bool


func set_arena(origin: Vector2, extent: float, columns: Array[Vector2], health: Array[int], point: Vector2, exit_open: bool) -> void:
	center = origin
	radius = extent
	pillars = columns
	durability = health
	target = point
	cleared = exit_open
	healers.clear()


func draw(canvas: Control, compact: bool, player: Vector2) -> void:
	if radius <= 0.0:
		return
	var anchor: Vector2 = Vector2(53, 59) if compact else canvas.size * 0.5
	var reach: float = 43.0 if compact else canvas.size.y * 0.39
	var extent: Vector2 = Vector2.ONE * reach
	if not compact and project.is_valid():
		var origin: Vector2 = project.call(center)
		var corner: Vector2 = project.call(center + Vector2.ONE * radius)
		anchor = origin - canvas.global_position
		extent = (corner - origin).abs()
		reach = maxf(1.0, extent.x)
	var zoom: Vector2 = extent / radius
	var key: Vector2 = Vector2(108, 38) if compact else Vector2(-85, 254)
	var frame: Rect2 = Rect2(Vector2(0, 3), canvas.size - Vector2(0, 6)) if compact else Rect2(key - Vector2(26, 34), Vector2(196, 159))
	var border: PackedVector2Array = Thorns.Inlay.path(frame, 10.0)
	canvas.draw_colored_polygon(border, Color("#140f15df") if compact else Color("#140f15ae"))
	border.append(border[0])
	canvas.draw_polyline(border, Color(Thorns.BRASS, 0.94), 1.0, true)
	canvas.draw_set_transform(anchor, 0.0, Vector2(1.0, extent.y / reach))
	canvas.draw_circle(Vector2.ZERO, reach, Color("#381d2a99") if compact else Color("#381d2a16"), true, -1.0, true)
	canvas.draw_arc(Vector2.ZERO, reach, 0.0, TAU, 96, Color(Thorns.GOLD, 0.75), 1.6, true)
	canvas.draw_arc(Vector2.ZERO, reach * 0.91, 0.0, TAU, 96, Color(Thorns.GOLD, 0.34), 1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	for corner: int in 8:
		var angle: float = TAU * float(corner) / 8.0
		Thorns.Inlay.gem(canvas, anchor + Vector2.from_angle(angle) * extent, 2.2, 3.2, Thorns.GOLD)
	var cover: int = 0
	for index: int in pillars.size():
		if durability[index] <= 0:
			continue
		cover += 1
		var point: Vector2 = anchor + (pillars[index] - center) * zoom
		var width: float = 3.0 if compact else 10.0
		canvas.draw_circle(point, width + 1.0, INK, true, -1.0, true)
		canvas.draw_arc(point, width, 0.0, TAU, 16, Thorns.GOLD, 1.5, true)
		if not compact:
			for mark: int in durability[index]:
				var offset: float = (float(mark) - (durability[index] - 1) * 0.5) * 4.0
				canvas.draw_line(point + Vector2(offset, -3), point + Vector2(offset, 3), Thorns.GOLD, 2.0)
	for healer: Vector2 in healers:
		_cross(canvas, anchor + (healer - center) * zoom, 3.0 if compact else 7.0)
	var goal: Vector2 = anchor + (target - center).limit_length(radius) * zoom
	var tint: Color = PORTAL if cleared else RUBY
	var marker: float = 4.5 if compact else 10.0
	Thorns.Inlay.gem(canvas, goal, marker + 2.0, marker + 2.0, INK)
	Thorns.Inlay.gem(canvas, goal, marker, marker, tint)
	if cleared:
		Thorns.Inlay.gem(canvas, goal, marker * 0.6, marker * 0.6, INK)
	var here: Vector2 = anchor + (player - center) * zoom
	var dot: float = 3.0 if compact else 15.0
	if compact:
		canvas.draw_circle(here, dot, PLAYER, true, -1.0, true)
	canvas.draw_arc(here, dot + 1.0, 0.0, TAU, 40, INK, 2.0, true)
	canvas.draw_arc(here, dot + 2.0, 0.0, TAU, 40, Thorns.JADE, 1.1 if compact else 2.0, true)
	var font: Font = Thorns.display_font()
	var size: int = 16 if compact else 20
	var step: float = 21.0 if compact else 26.0
	canvas.draw_string(font, key, "Тронный зал", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Thorns.GOLD)
	canvas.draw_line(key + Vector2(0, 6), key + Vector2(81 if compact else 140, 6), Thorns.BRASS)
	key.y += step + 3.0
	if not compact:
		Thorns.Inlay.gem(canvas, key + Vector2(4, -6), 5.0, 5.0, tint)
		canvas.draw_string(font, key + Vector2(19, 0), "Портал" if cleared else "Сильвария", HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)
		key.y += step
	if cleared:
		canvas.draw_string(font, key, "Водоводы", HORIZONTAL_ALIGNMENT_LEFT, -1, size, PORTAL)
		canvas.draw_string(font, key + Vector2(0, step), "на юге", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Thorns.IVORY)
	else:
		canvas.draw_arc(key + Vector2(4, -5), 3.6, 0.0, TAU, 16, Thorns.GOLD, 1.5, true)
		canvas.draw_string(font, key + Vector2(15, 0), "Колонны %d" % cover, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Thorns.IVORY)
		key.y += step
		_cross(canvas, key + Vector2(4, -5), 4.0)
		canvas.draw_string(font, key + Vector2(15, 0), "Лекари %d" % healers.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Thorns.JADE)


func _cross(canvas: Control, point: Vector2, width: float) -> void:
	canvas.draw_circle(point, width + 1.0, INK, true, -1.0, true)
	for axis: Vector2 in [Vector2.RIGHT, Vector2.UP]:
		canvas.draw_line(point - width * axis, point + width * axis, Thorns.JADE, maxf(2.0, width * 0.58), true)
