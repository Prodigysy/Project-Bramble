extends Control
const GOLD: Color = Color("#d5aa64")
const INK: Color = Color("#100e16")
var tint: Color = Color("#eb385c")
var experience: bool = false
var caption: String = ""
var target: float = 0.0
var shown: float = 0.0
var trail: float = 0.0
var trail_delay: float = 0.0

func set_fill(fraction: float, snap: bool = false) -> void:
	fraction = clampf(fraction, 0.0, 1.0)
	if fraction < target:
		trail_delay = 0.30
	target = fraction
	if snap:
		shown = target
		trail = target
		trail_delay = 0.0
		queue_redraw()

func _process(delta: float) -> void:
	if shown == target and trail == target:
		return
	shown = move_toward(shown, target, delta * 2.8)
	trail_delay = maxf(0.0, trail_delay - delta)
	if shown > trail:
		trail = shown
	elif trail_delay <= 0.0:
		trail = move_toward(trail, shown, delta * 0.75)
	queue_redraw()

func _frame(x: float, y: float, half: float, reach: float, tone: Color) -> void:
	var shape: PackedVector2Array = PackedVector2Array([
		Vector2(x, y), Vector2(x + half, y - half), Vector2(reach - half, y - half),
		Vector2(reach, y), Vector2(reach - half, y + half), Vector2(x + half, y + half)])
	draw_colored_polygon(shape, tone)
	shape.append(shape[0])
	draw_polyline(shape, tone, 1.0, true)


func _draw() -> void:
	var y: float = size.y * 0.5
	var end: float = size.x - 6.0
	var left: float = 6.0
	var half: float = 6.0
	_frame(0.0, y + 1.0, 10.0, size.x, INK)
	_frame(1.0, y, 9.0, size.x - 1.0, GOLD.darkened(0.28))
	_frame(3.0, y, 7.5, size.x - 3.0, Color("#241d27"))
	draw_line(Vector2(12, y - 9), Vector2(size.x - 12, y - 9), GOLD, 1.0, true)
	var length: float = end - left
	if trail > shown:
		draw_rect(Rect2(left + half, y - half, (length - half * 2.0) * trail, half * 2.0), Color("#eaa971"))
	var edge: float = left + length * shown
	if shown > 0.0:
		for i: int in 12:
			var h: float = i - 5.5
			var x: float = left + absf(h)
			var width: float = minf(edge, end - absf(h)) - x
			if width <= 0.0:
				continue
			var shade: Color = tint.darkened(0.08 + 0.42 * i / 11.0)
			if i in [1, 2]:
				shade = tint.lightened(0.40 if i == 1 else 0.15)
			draw_rect(Rect2(x, y + h - 0.5, width, 1.0), shade)
		if shown < 0.99:
			var span: float = minf(half, minf(edge - left, end - edge))
			draw_line(Vector2(edge, y - span), Vector2(edge, y + span), tint.lightened(0.7), 1.6, true)
	for i: int in range(1, 5):
		var x: float = left + length * i / 5.0
		draw_line(Vector2(x, y - half), Vector2(x, y + half), Color("#150f244d"), 1.0)
		for sign_y: float in [-1, 1]:
			var pos: Vector2 = Vector2(x, y + sign_y * 8.0)
			draw_colored_polygon(PackedVector2Array([pos + Vector2.LEFT * 2, pos + Vector2.RIGHT * 2, pos + Vector2.UP * sign_y * 4]), GOLD)
	var center: Vector2 = Vector2(size.x - 4.0 if experience else 4.0, y)
	for i: int in 4:
		var radius: float = [14.0, 12.5, 10.5, 8.0][i]
		var tone: Color = [INK, GOLD, Color("#39262a"), tint.darkened(0.39)][i]
		draw_colored_polygon(PackedVector2Array([center + Vector2.UP * radius, center + Vector2.RIGHT * radius, center + Vector2.DOWN * radius, center + Vector2.LEFT * radius]), tone)
	draw_circle(center, 4.6, tint, true, -1.0, true)
	draw_circle(center + Vector2(-1, -1), 2.1, tint.lightened(0.65), true, -1.0, true)
	if not caption.is_empty():
		var font: Font = ThemeDB.fallback_font
		var pos: Vector2 = Vector2(0, y + 4)
		draw_string_outline(font, pos, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 4, INK)
		draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color("#fff1d2"))
