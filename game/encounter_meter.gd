extends RefCounted

const Bar = preload("res://game/sylvaria_bar.gd")
const TYPE: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const INK: Color = Color("#100e19")
const CREAM: Color = Color("#ffe4ab")
const JADE: Color = Color("#8ee9cd")


static func draw(canvas: Node2D, title: String, health: float, marks: Array[float], state: String, vulnerable: bool = false, protection: float = 0.0) -> void:
	var origin: Vector2 = Vector2((canvas.get_viewport_rect().size.x - Bar.WIDTH) * 0.5, 108.0)
	var base: Vector2 = origin - Vector2(0.0, 8.0)
	var status: String = "%s   ·   %d%%" % [state, ceili(clampf(health, 0.0, 1.0) * 100.0)]
	var tint: Color = JADE if vulnerable else Color("#e0c3ff") if protection > 0.0 else Color("#f3ddd4")
	canvas.draw_string_outline(TYPE, base, title, HORIZONTAL_ALIGNMENT_LEFT, Bar.WIDTH, 20, 6, INK)
	canvas.draw_string(TYPE, base, title, HORIZONTAL_ALIGNMENT_LEFT, Bar.WIDTH, 20, CREAM)
	canvas.draw_string_outline(TYPE, base, status, HORIZONTAL_ALIGNMENT_RIGHT, Bar.WIDTH, 17, 5, INK)
	canvas.draw_string(TYPE, base, status, HORIZONTAL_ALIGNMENT_RIGHT, Bar.WIDTH, 17, tint)
	Bar.draw(canvas, origin, health, marks, protection, 0.0, 0)


static func bearing(canvas: Node2D, at: Vector2, tint: Color) -> void:
	var size: Vector2 = canvas.get_viewport_rect().size
	var center: Vector2 = size * 0.5
	var safe: Vector2 = Vector2(size.x * 0.5 - 40.0, size.y * 0.5 - 147.0)
	var direction: Vector2 = at - center
	var distance: float = maxf(absf(direction.x) / safe.x, absf(direction.y) / safe.y)
	if distance <= 1.0:
		return
	var point: Vector2 = center + direction / distance
	var forward: Vector2 = direction.normalized()
	var side: Vector2 = forward.orthogonal()
	var arrow: PackedVector2Array = PackedVector2Array([point + forward * 9.0, point + side * 8.0 - forward * 5.0, point - forward * 2.0, point - side * 8.0 - forward * 5.0])
	canvas.draw_circle(point, 13.0, Color(INK, 0.85), true, -1.0, true)
	canvas.draw_arc(point, 12.5, 0.0, TAU, 30, Color(tint, 0.7), 1.2, true)
	canvas.draw_colored_polygon(arrow, tint)
