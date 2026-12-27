extends RefCounted

enum Rank { TICK, DIRECT, CRITICAL, PLAYER }

const LIMIT: int = 12
const DURATION: Array[float] = [0.52, 0.53, 0.71, 0.66]
const SIZE: Array[int] = [16, 18, 28, 21]
const INK: Color = Color("#171016")
const TINT: Array[Color] = [Color("#d5cbc0"), Color("#fff9eb"), Color("#f5c242"), Color("#ff9677")]

class DamageNumber:
	var target: int
	var origin: Vector3
	var amount: float
	var rank: Rank
	var age: float = 0.0
	var side: float = 0.0
	var offset: Vector2 = Vector2.INF
	var text: String

	func total(value: float) -> void:
		amount += value
		text = str(roundi(amount)) if amount >= 1.0 else "<1"
		if rank == Rank.PLAYER:
			text = "−" + text


var active: Array[DamageNumber] = []
var occupied: Array[Rect2] = []


func clear() -> void:
	active.clear()
	occupied.clear()


func advance(delta: float) -> void:
	for i: int in range(active.size() - 1, -1, -1):
		var number: DamageNumber = active[i]
		number.age += delta
		if number.age >= DURATION[number.rank]:
			active.remove_at(i)


func add(target: int, origin: Vector3, amount: float, rank: Rank) -> void:
	var oldest: int = 0
	for i: int in active.size():
		var current: DamageNumber = active[i]
		if current.rank == rank and current.target == target and current.age < (0.32 if rank == Rank.TICK else 0.10):
			current.total(amount)
			return
		if current.rank < active[oldest].rank:
			oldest = i
	if active.size() >= LIMIT:
		if active[oldest].rank > rank:
			return
		active.remove_at(oldest)
	var number: DamageNumber = DamageNumber.new()
	number.target = target
	number.origin = origin
	number.rank = rank
	number.total(amount)
	active.append(number)


func draw(canvas: Node2D, camera: Camera3D, player_screen: Vector2, minimap: Rect2, build: Rect2) -> void:
	if active.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var bounds: Rect2 = canvas.get_viewport_rect().grow_individual(0.0, -88.0, 0.0, 0.0)
	occupied.clear()
	occupied.append(Rect2(player_screen - Vector2(26.0, 62.0), Vector2(52.0, 75.0)))
	occupied.append(minimap.grow_individual(5.0, 5.0, 5.0, 30.0))
	occupied.append(build.grow(5.0))
	for rank: int in range(Rank.PLAYER, -1, -1):
		for number: DamageNumber in active:
			if number.rank != rank:
				continue
			var point: Vector2 = camera.unproject_position(number.origin)
			if not bounds.grow(40.0).has_point(point):
				continue
			var age: float = number.age / DURATION[rank]
			var rise: float = 1.0 - (1.0 - age) * (1.0 - age)
			if number.side == 0.0:
				number.side = -1.0 if point.x < player_screen.x or rank == Rank.PLAYER else 1.0
			point += Vector2(number.side * (6.0 + 13.0 * rise), -4.0 - (38.0 if rank == Rank.CRITICAL else 27.0) * rise)
			var size: int = SIZE[rank]
			var critical: bool = rank == Rank.CRITICAL
			var width: float = font.get_string_size(number.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
			var box: Vector2 = Vector2(width + (25.0 if critical else 7.0), size + 3.0)
			if not number.offset.is_finite() or not _free(Rect2(point + number.offset - box * 0.5, box).grow(-2.0), bounds):
				number.offset = _place(point, box, number.side, bounds)
			if not number.offset.is_finite():
				continue
			var center: Vector2 = point + number.offset
			occupied.append(Rect2(center - box * 0.5, box))
			var alpha: float = 1.0 - smoothstep(0.52, 1.0, age)
			var color: Color = Color(TINT[rank], alpha)
			var baseline: Vector2 = (center + Vector2(-width * 0.5 + (8.0 if critical else 0.0), size * 0.35)).round()
			if critical:
				_star(canvas, center - Vector2(width * 0.5 + 2.0, 0.0), color, age)
			canvas.draw_string_outline(font, baseline, number.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 4, Color(INK, 0.90 * alpha))
			canvas.draw_string(font, baseline, number.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _place(point: Vector2, box: Vector2, side: float, bounds: Rect2) -> Vector2:
	for offset: Vector2 in [Vector2.ZERO, Vector2(side * 32.0, -13.0), Vector2(0.0, -box.y - 3.0), Vector2(-side * 34.0, -16.0), Vector2(side * 53.0, 8.0)]:
		if _free(Rect2(point + offset - box * 0.5, box), bounds):
			return offset
	return Vector2.INF


func _free(rect: Rect2, bounds: Rect2) -> bool:
	if not bounds.encloses(rect):
		return false
	for obstacle: Rect2 in occupied:
		if obstacle.intersects(rect):
			return false
	return true


func _star(canvas: Node2D, center: Vector2, color: Color, age: float) -> void:
	var points: PackedVector2Array = []
	var size: float = 8.0 + 3.0 * (1.0 - smoothstep(0.0, 0.29, age))
	for i: int in 8:
		var ray: Vector2 = Vector2.from_angle(PI * 0.25 * i + 0.13)
		points.append(center + ray * Vector2(0.75, 1.19) * (size if i % 2 == 0 else size * 0.27))
	canvas.draw_colored_polygon(points, color)
	canvas.draw_circle(center, 1.75, Color(1.0, 0.96, 0.83, color.a), true, -1.0, true)
