extends RefCounted

const Thorns = preload("res://game/thorn_ui.gd")


static func draw(canvas: Control, anchor: Vector2, width: float, title: String, detail: String = "") -> void:
	if title.is_empty():
		return
	var height: float = 28.0 if detail.is_empty() else 46.0
	var top: Vector2 = anchor - Vector2(0, height)
	var path: PackedVector2Array = Thorns.Inlay.path(Rect2(top, Vector2(width, height)), 7.0)
	canvas.draw_colored_polygon(path, Color("#120f16df"))
	path.append(path[0])
	canvas.draw_polyline(path, Color(Thorns.BRASS, 0.9), 1.0, true)
	var font: Font = Thorns.display_font()
	var pixels: int = 17
	while pixels > 13 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width - 18:
		pixels -= 1
	canvas.draw_string(font, top + Vector2(9, 19), title, HORIZONTAL_ALIGNMENT_CENTER, width - 18, pixels, Thorns.IVORY)
	if not detail.is_empty():
		canvas.draw_string(Thorns.FONT, top + Vector2(9, 36), detail, HORIZONTAL_ALIGNMENT_CENTER, width - 18, 15, Thorns.GOLD)
