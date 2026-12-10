extends RefCounted

const TITLE_SIZE: int = 15
const DETAIL_SIZE: int = 13
const PAPER: Color = Color("#f4e8d8")
const MUTED: Color = Color("#c2b9ae")


static func draw(canvas: Control, anchor: Vector2, width: float, title: String, detail: String = "") -> void:
	if title.is_empty():
		return
	var height: float = 25.0 if detail.is_empty() else 42.0
	var top: Vector2 = anchor - Vector2(0.0, height)
	var font: Font = ThemeDB.fallback_font
	canvas.draw_rect(Rect2(top, Vector2(width, height)), Color("#10151ef0"))
	canvas.draw_line(anchor - Vector2.DOWN, anchor + Vector2(width, -1.0), Color("#bc9a6259"), 1.0)
	canvas.draw_string(font, top + Vector2(9.0, 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, PAPER)
	if not detail.is_empty():
		canvas.draw_string(font, top + Vector2(9.0, 34.0), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, DETAIL_SIZE, MUTED)
