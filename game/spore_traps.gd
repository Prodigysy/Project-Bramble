extends RefCounted

enum State { IDLE, FUSE, CLOUD, SPENT }

const OFFSETS: Array[Vector2] = [Vector2(-248, -117), Vector2(-155, -96), Vector2(-56, -168)]
const TRIGGER_RADIUS: float = 32.0
const CLOUD_RADIUS: float = 44.0
const FUSE_DURATION: float = 0.45
const CLOUD_DURATION: float = 5.0
const DAMAGE_INTERVAL: float = 0.9
const DAMAGE: float = 8.0
const WARNING: Color = Color("#edb26f")
const POISON: Color = Color("#b3bd69")

class Trap:
	var position: Vector2
	var state: State = State.IDLE
	var remaining: float = 0.0

	func _init(at: Vector2) -> void:
		position = at

var traps: Array[Trap] = []
var damage_left: float = 0.0


func _init(garden_center: Vector2) -> void:
	for offset: Vector2 in OFFSETS:
		traps.append(Trap.new(garden_center + offset))


func advance(delta: float, player: Vector2, active: bool, can_hurt: bool) -> bool:
	damage_left = maxf(0.0, damage_left - delta)
	var in_cloud: bool = false
	for trap: Trap in traps:
		var distance_squared: float = player.distance_squared_to(trap.position)
		match trap.state:
			State.IDLE:
				if active and distance_squared <= TRIGGER_RADIUS * TRIGGER_RADIUS:
					trap.state = State.FUSE
					trap.remaining = FUSE_DURATION
			State.FUSE:
				trap.remaining -= delta
				if trap.remaining <= 0.0:
					trap.state = State.CLOUD
					trap.remaining = CLOUD_DURATION
			State.CLOUD:
				trap.remaining -= delta
				if trap.remaining <= 0.0:
					trap.state = State.SPENT
		if active and trap.state == State.CLOUD and distance_squared <= CLOUD_RADIUS * CLOUD_RADIUS:
			in_cloud = true
	if not in_cloud or not can_hurt or damage_left > 0.0:
		return false
	damage_left = DAMAGE_INTERVAL
	return true


func draw(canvas: CanvasItem, project: Callable) -> void:
	var visible_area: Rect2 = canvas.get_viewport_rect().grow(96.0)
	for trap: Trap in traps:
		if trap.state == State.SPENT:
			continue
		var point: Vector2 = project.call(trap.position)
		if not visible_area.has_point(point):
			continue
		if trap.state == State.CLOUD:
			_draw_cloud(canvas, trap, point, project)
		else:
			_draw_mushroom(canvas, trap, point, project)


func _draw_mushroom(canvas: CanvasItem, trap: Trap, point: Vector2, project: Callable) -> void:
	var pulse: float = 0.0
	if trap.state == State.FUSE:
		pulse = 1.0 - trap.remaining / FUSE_DURATION
		_draw_ground(canvas, trap.position, project, WARNING, 0.08 + pulse * 0.12, 0.63 + pulse * 0.25)
	var cap: Vector2 = point + Vector2.UP * (6.0 + 2.0 * pulse)
	canvas.draw_circle(point, 8.0, Color("#241b25"), true, -1.0, true)
	canvas.draw_circle(cap, 7.5 + pulse * 2.0, Color("#6c3b50").lerp(WARNING, pulse * 0.55), true, -1.0, true)
	canvas.draw_line(cap + Vector2(-4.0, -2.0), cap + Vector2(-1.0, 1.0), WARNING, 1.4, true)
	canvas.draw_line(cap + Vector2(-1.0, 1.0), cap + Vector2(4.0, -3.0), WARNING, 1.4, true)


func _draw_cloud(canvas: CanvasItem, trap: Trap, point: Vector2, project: Callable) -> void:
	var age: float = CLOUD_DURATION - trap.remaining
	var fade: float = minf(1.0, trap.remaining / 0.72)
	var burst: float = maxf(0.0, 1.0 - age / 0.30)
	_draw_ground(canvas, trap.position, project, POISON, (0.17 + burst * 0.16) * fade, 0.76 * fade)
	var edge: Vector2 = project.call(trap.position + Vector2.RIGHT * CLOUD_RADIUS)
	var width: float = point.distance_to(edge)
	for index: int in 7:
		var angle: float = float(index) * TAU / 7.0
		var swirl: Vector2 = Vector2.from_angle(angle + age * 0.7) * width * Vector2(0.48, 0.26)
		var lift: float = 8.0 + 4.0 * sin(age * 2.3 + angle)
		var puff: float = width * (0.24 + burst * 0.09)
		canvas.draw_circle(point + swirl + Vector2.UP * lift, puff, Color(POISON, 0.19 * fade), true, -1.0, true)
		if burst > 0.0:
			var fragment: Vector2 = point + swirl * (1.8 - burst) + Vector2.UP * (lift + 7.0 * burst)
			canvas.draw_circle(fragment, 1.0 + burst * 1.4, Color(WARNING, burst), true, -1.0, true)


func _draw_ground(canvas: CanvasItem, center: Vector2, project: Callable, tone: Color, opacity: float, rim_opacity: float) -> void:
	var outline: PackedVector2Array = []
	for index: int in 24:
		var offset: Vector2 = Vector2.from_angle(float(index) * TAU / 24.0) * CLOUD_RADIUS
		var vertex: Vector2 = project.call(center + offset)
		outline.append(vertex)
	canvas.draw_colored_polygon(outline, Color(tone, opacity))
	outline.append(outline[0])
	canvas.draw_polyline(outline, Color(tone, rim_opacity), 1.6, true)
