extends RefCounted

const WIDTH: float = 416.0
const INK: Color = Color("#181322")
const GOLD: Color = Color("#e0ad65")
const JADE: Color = Color("#69e4b7")


static func draw(canvas: Node2D, origin: Vector2, health: float, thresholds: Array[float], shield: float, heal: float, healers: int) -> void:
	var center: Vector2 = origin + Vector2.DOWN * 5.0
	var end: Vector2 = center + Vector2.RIGHT * WIDTH
	var tint: Color = Color("#ce274e").lerp(JADE, heal)
	if shield > 0.0:
		tint = Color("#9760da")
	var fill: float = WIDTH * clampf(health, 0.0, 1.0)
	canvas.draw_rect(Rect2(origin - Vector2(2.0, 2.0), Vector2(WIDTH + 4.0, 14.0)), INK)
	canvas.draw_rect(Rect2(origin - Vector2.ONE, Vector2(WIDTH + 2.0, 12.0)), GOLD, false, 1.0)
	if fill > 0.0:
		canvas.draw_rect(Rect2(origin, Vector2(fill, 10.0)), tint.darkened(0.39))
		canvas.draw_rect(Rect2(origin, Vector2(fill, 7.0)), tint)
		canvas.draw_rect(Rect2(origin, Vector2(fill, 1.6)), tint.lightened(0.47))
		canvas.draw_line(origin + Vector2(fill, 0.0), origin + Vector2(fill, 10.0), Color("#ffecd3"), 1.5)
	for fraction: float in thresholds:
		var mark: Vector2 = center.lerp(end, fraction)
		canvas.draw_line(mark - Vector2.DOWN * 5.0, mark + Vector2.DOWN * 5.0, INK, 2.0)
		_gem(canvas, mark, 4.5, GOLD if health > fraction else Color("#675670"))
	_gem(canvas, center, 8.5, tint.lightened(0.24))
	_gem(canvas, end, 8.5, tint.lightened(0.24))
	if shield > 0.0:
		var mid: Vector2 = center.lerp(end, 0.5) + Vector2.DOWN * 10.0
		var half: Vector2 = Vector2.RIGHT * WIDTH * 0.5 * shield
		canvas.draw_line(mid - half, mid + half, Color("#dfc5ff"), 2.5, true)
	if healers > 0:
		for i: int in 4:
			var offset: float = 20.0 if i < 2 else 33.0
			var point: Vector2 = center - Vector2.RIGHT * offset if i % 2 == 0 else end + Vector2.RIGHT * offset
			_gem(canvas, point, 5.8, JADE if i < healers else INK)


static func _gem(canvas: Node2D, point: Vector2, size: float, tint: Color) -> void:
	var shape: PackedVector2Array = PackedVector2Array([point + Vector2.LEFT * size, point + Vector2.UP * size, point + Vector2.RIGHT * size, point + Vector2.DOWN * size])
	canvas.draw_colored_polygon(shape, INK)
	shape.append(shape[0])
	canvas.draw_polyline(shape, GOLD, 1.3, true)
	canvas.draw_circle(point, size * 0.43, tint, true, -1.0, true)
