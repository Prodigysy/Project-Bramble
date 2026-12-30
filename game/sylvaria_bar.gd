extends RefCounted

const WIDTH: float = 416.0
const INK: Color = Color("#100e19")
const GOLD: Color = Color("#e0ad65")
const JADE: Color = Color("#69e4b7")


static func draw(canvas: Node2D, origin: Vector2, health: float, thresholds: Array[float], shield: float, heal: float, healers: int) -> void:
	var center: Vector2 = origin + Vector2.DOWN * 5.0
	var end: Vector2 = center + Vector2.RIGHT * WIDTH
	var tint: Color = Color("#e5294c").lerp(JADE, clampf(heal, 0.0, 1.0))
	if shield > 0.0:
		tint = Color("#9760da")
	var inset: Vector2 = Vector2.RIGHT * 7.0
	var left: Vector2 = origin + inset
	var span: float = WIDTH - 14.0
	var fill: float = span * clampf(health, 0.0, 1.0)
	var frame: Rect2 = Rect2(origin - Vector2.DOWN * 2.5, Vector2(WIDTH, 15.0))
	canvas.draw_rect(frame.grow(1.4), INK)
	canvas.draw_rect(frame, Color("#af7544"), false, 1.0)
	canvas.draw_line(frame.position, frame.position + Vector2.RIGHT * WIDTH, Color("#f6d69a"), 1.0, true)
	canvas.draw_rect(Rect2(origin, Vector2(WIDTH, 10.0)), Color("#2a1e2b"))
	if fill > 0.0:
		fill = maxf(2.4, fill)
		var cap: Vector2 = left + Vector2.RIGHT * fill
		var lower: Vector2 = Vector2.DOWN * 10.0
		var rim: PackedVector2Array = [left, cap, cap + lower, left + lower]
		var dark: Color = tint.darkened(0.52)
		canvas.draw_polygon(rim, PackedColorArray([tint, tint, dark, dark]))
		canvas.draw_line(left + Vector2.DOWN * 1.3, cap + Vector2.DOWN * 1.3, tint.lightened(0.53), 1.0, true)
		canvas.draw_line(left + Vector2.DOWN * 8.0, cap + Vector2.DOWN * 8.0, Color(tint, 0.57), 1.1, true)
		if health < 1.0:
			canvas.draw_line(cap, cap + lower, Color("#ffeac9"), 1.35, true)
	for fraction: float in thresholds:
		var mark: Vector2 = center + inset + Vector2.RIGHT * span * fraction
		var tone: Color = GOLD if health > fraction else Color("#675670")
		canvas.draw_line(mark - Vector2.DOWN * 6.0, mark + Vector2.DOWN * 6.0, INK, 1.55)
		for edge: int in [-1, 1]:
			var point: Vector2 = mark + Vector2.DOWN * edge * 6.7
			canvas.draw_colored_polygon(PackedVector2Array([point - Vector2.RIGHT * 3, point + Vector2.RIGHT * 3, point - Vector2.DOWN * edge * 4.0]), tone)
	for side: int in [-1, 1]:
		var pin: Vector2 = center if side < 0 else end
		for edge: int in [-1, 1]:
			var shoulder: Vector2 = pin + Vector2(-side * 7, edge * 7)
			var crown: Vector2 = pin + Vector2(-side * 18, edge * 9)
			canvas.draw_polyline(PackedVector2Array([pin, shoulder, crown]), INK, 3.4, true)
			canvas.draw_polyline(PackedVector2Array([pin, shoulder, crown]), GOLD, 1.65, true)
		_gem(canvas, pin, 9.7, tint)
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
	var rim: PackedVector2Array = []
	for i: int in 8:
		rim.append(point + Vector2.from_angle(PI * i * 0.25) * Vector2(0.82, 1.0) * size)
	canvas.draw_colored_polygon(rim, INK)
	rim.append(rim[0])
	canvas.draw_polyline(rim, GOLD, 1.1, true)
	var focus: Vector2 = point + Vector2(-0.15, -0.12) * size
	for i: int in 4:
		var a: Vector2 = point.lerp(rim[2 * i], 0.75)
		var b: Vector2 = point.lerp(rim[2 * i + 2], 0.75)
		var color: Color = tint.darkened(0.48 - 0.16 * i) if i < 3 else tint.lightened(0.41)
		canvas.draw_colored_polygon(PackedVector2Array([focus, a, b]), color)
