extends RefCounted

enum Kind { GLAIVE, DART, CRITICAL_DART, ACID_SPLASH, ACID_TICK, BREAKTHROUGH }

const LIFETIMES: Array[float] = [0.23, 0.18, 0.28, 0.38, 0.22, 0.38]
const MAX_IMPACTS: int = 56
const ACID_RIPPLE_LIMIT: int = 24
const COPPER: Color = Color("#df904e")
const GOLD: Color = Color("#efc879")
const GOLD_LIGHT: Color = Color("#ffe6b3")
const CRIT_GOLD: Color = Color("#f5c242")
const VIOLET: Color = Color("#8777c3")
const ACID: Color = Color("#75dcc0")
const ACID_LIGHT: Color = Color("#c0f4d5")

class Impact:
	var kind: Kind
	var point: Vector2
	var direction: Vector2
	var radius: float
	var elapsed: float = 0.0

	func _init(effect: Kind, at: Vector2, facing: Vector2, size: float) -> void:
		kind = effect
		point = at
		direction = facing
		radius = size

var impacts: Array[Impact] = []


func add_impact(kind: Kind, point: Vector2, direction: Vector2 = Vector2.RIGHT, radius: float = 0.0) -> void:
	if kind == Kind.ACID_TICK and impacts.size() >= ACID_RIPPLE_LIMIT:
		return
	if impacts.size() >= MAX_IMPACTS:
		impacts.pop_front()
	impacts.append(Impact.new(kind, point, direction, radius))


func advance(delta: float) -> void:
	for index: int in range(impacts.size() - 1, -1, -1):
		var impact: Impact = impacts[index]
		impact.elapsed += delta
		if impact.elapsed >= LIFETIMES[impact.kind]:
			impacts.remove_at(index)


func clear() -> void:
	impacts.clear()


func draw_impacts(canvas: CanvasItem, ground: Callable, air: Callable) -> void:
	for impact: Impact in impacts:
		var progress: float = clampf(impact.elapsed / LIFETIMES[impact.kind], 0.0, 1.0)
		var ease: float = 1.0 - pow(1.0 - progress, 2.0)
		var fade: float = pow(1.0 - progress, 1.45)
		match impact.kind:
			Kind.GLAIVE:
				_draw_sparks(canvas, impact, ground, ease, fade, COPPER, 6, 1.65, 36.0)
			Kind.DART:
				_draw_sparks(canvas, impact, air, ease, fade, GOLD, 4, 1.15, 24.0)
			Kind.CRITICAL_DART:
				_draw_sparks(canvas, impact, air, ease, fade, CRIT_GOLD, 7, 2.15, 43.0)
				_draw_critical_flash(canvas, impact, air, ease, fade)
			Kind.ACID_SPLASH:
				_draw_splash(canvas, impact, ground, progress, ease, fade)
			Kind.ACID_TICK:
				var ripple_radius: float = lerpf(5.0, clampf(impact.radius + 7.0, 14.0, 28.0), ease)
				_draw_ripple(canvas, impact.point, ripple_radius, Color(ACID, 0.52 * fade), 1.5, ground)
			Kind.BREAKTHROUGH:
				var wave_radius: float = lerpf(18.0, impact.radius, ease)
				_draw_ripple(canvas, impact.point, wave_radius, Color(GOLD_LIGHT, fade), 3.0, ground)
				_draw_ripple(canvas, impact.point, wave_radius * 0.75, Color(COPPER, fade * 0.7), 1.5, ground)
				_draw_sparks(canvas, impact, ground, ease, fade, COPPER, 7, 1.45, impact.radius)


static func draw_dash(canvas: CanvasItem, origin: Vector2, head: Vector2, strength: float, tint: Color, broad: bool, ground: Callable) -> void:
	var travel: Vector2 = head - origin
	if travel.length_squared() < 36.0:
		return
	var across: Vector2 = travel.normalized().orthogonal()
	var tail: Vector2 = head - travel.limit_length(132.0 if broad else 105.0)
	var half_width: float = 25.0 if broad else 15.0
	var ribbon: PackedVector2Array = [
		_point(tail + across * half_width * 0.18, ground),
		_point(head + across * half_width, ground),
		_point(head - across * half_width, ground),
		_point(tail - across * half_width * 0.18, ground),
	]
	canvas.draw_polygon(ribbon, PackedColorArray([Color(tint, 0.0), Color(tint, 0.27 * strength), Color(tint, 0.27 * strength), Color(tint, 0.0)]))
	for side: float in [-0.85, 0.0, 0.85]:
		var offset: Vector2 = across * half_width * side
		var root: Vector2 = tail.lerp(head, absf(side) * 0.25)
		canvas.draw_line(_point(root + offset * 0.18, ground), _point(head + offset, ground), Color(tint, 0.58 * strength), 2.2 if broad else 1.3, true)


static func draw_glaive(canvas: CanvasItem, origin: Vector2, aim: Vector2, radius: float, half_angle: float, fraction: float, project: Callable = Callable()) -> void:
	var edge: PackedVector2Array = []
	var inside: PackedVector2Array = []
	var edge_colors: PackedColorArray = []
	var inner_colors: PackedColorArray = []
	var progress: float = 1.0 - fraction
	var center: float = aim.angle()
	var leading_edge: float = lerpf(0.45, 1.0, progress)
	var outer_radius: float = radius * lerpf(0.96, 1.0, progress)
	var opacity: float = pow(fraction, 1.3)
	for index: int in 29:
		var u: float = float(index) / 28.0
		var direction: Vector2 = Vector2.from_angle(center + lerpf(-half_angle, half_angle, u))
		var taper: float = maxf(0.08, sin(u * PI))
		var heat: float = 1.0 - smoothstep(0.0, 0.43, absf(u - leading_edge))
		var span: float = (16.0 + 13.0 * heat) * taper * lerpf(1.0, 0.6, progress)
		edge.append(_point(origin + direction * outer_radius, project))
		inside.append(_point(origin + direction * (outer_radius - span), project))
		edge_colors.append(Color(COPPER.lerp(GOLD_LIGHT, heat), opacity * taper * 0.64))
		inner_colors.append(Color(COPPER, 0.0))
	canvas.draw_polyline_colors(edge, edge_colors, 2.0, true)
	inside.reverse()
	edge.append_array(inside)
	edge_colors.append_array(inner_colors)
	canvas.draw_polygon(edge, edge_colors)


static func draw_dart(canvas: CanvasItem, position: Vector2, velocity: Vector2, age: float, critical: bool, shadow: bool, project: Callable = Callable()) -> void:
	var travel: float = minf(age * velocity.length(), 32.0 if critical else 25.0)
	if travel <= 0.01:
		return
	var head: Vector2 = _point(position, project)
	var tail: Vector2 = _point(position - velocity.normalized() * travel, project)
	var facing: Vector2 = tail.direction_to(head)
	var side: Vector2 = facing.orthogonal() * (3.2 if critical else 2.2)
	var focus: Vector2 = head - facing * minf(travel * 0.55, 9.0)
	var tone: Color = VIOLET if shadow else GOLD
	var brightness: float = 0.40 if shadow else 0.72
	canvas.draw_polygon(PackedVector2Array([tail, focus + side, head + facing * 2.0, focus - side]), PackedColorArray([
		Color(tone, 0.0), Color(tone, brightness), Color(tone, brightness), Color(tone, brightness),
	]))
	canvas.draw_line(focus, head, Color(GOLD_LIGHT if not shadow else VIOLET, brightness), 1.7, true)


func _draw_sparks(canvas: CanvasItem, impact: Impact, project: Callable, ease: float, fade: float, tone: Color, count: int, spread: float, reach: float) -> void:
	var direction: float = impact.direction.angle()
	var offset: float = sin(impact.point.x * 0.16 + impact.point.y * 0.38)
	for index: int in count:
		var t: float = float(index) / float(count - 1)
		var spark: Vector2 = Vector2.from_angle(direction + lerpf(-spread, spread, t) + offset * 0.18)
		var distance: float = reach * (0.60 + 0.40 * sin(t * PI))
		var tip: Vector2 = impact.point + spark * (3.0 + distance * ease)
		var tail: Vector2 = tip - spark * maxf(2.0, distance * 0.36 * fade)
		canvas.draw_line(_point(tail, project), _point(tip, project), Color(tone, 0.75 * fade), 1.3 + fade, true)


func _draw_critical_flash(canvas: CanvasItem, impact: Impact, project: Callable, ease: float, fade: float) -> void:
	var center: Vector2 = _point(impact.point, project)
	var facing: Vector2 = impact.direction
	if project.is_valid():
		facing = center.direction_to(_point(impact.point + facing * 12.0, project))
	var side: Vector2 = facing.orthogonal()
	var radius: float = lerpf(5.0, 15.0, ease)
	var glint: PackedVector2Array = [
		center - facing * radius, center - side * radius * 0.55,
		center + facing * radius, center + side * radius * 0.55, center - facing * radius,
	]
	canvas.draw_polyline(glint, Color(CRIT_GOLD, fade * 0.78), 1.8, true)


func _draw_splash(canvas: CanvasItem, impact: Impact, project: Callable, progress: float, ease: float, fade: float) -> void:
	var center: Vector2 = _point(impact.point, project)
	canvas.draw_circle(center, lerpf(5.0, 17.0, ease), Color(ACID_LIGHT, fade * (1.0 - ease) * 0.69), true, -1.0, true)
	for index: int in 14:
		var variation: float = float(index % 4) / 3.0
		var direction: Vector2 = Vector2.from_angle(float(index) * 2.39996)
		var offset: Vector2 = direction * impact.radius * lerpf(0.39, 0.94, variation)
		var lift: float = sin(progress * PI) * lerpf(9.0, 32.0, variation)
		var point: Vector2 = _point(impact.point + offset * ease, project) + Vector2.UP * lift
		var base: Vector2 = _point(impact.point + offset * maxf(0.0, ease - 0.11), project)
		base += Vector2.UP * lift * 0.80
		var tint: Color = ACID.lerp(ACID_LIGHT, variation)
		canvas.draw_line(base, point, Color(tint, fade * 0.52), lerpf(1.0, 3.0, variation) * sqrt(fade), true)
		canvas.draw_circle(point, lerpf(1.1, 3.2, variation) * sqrt(fade), Color(tint, fade), true, -1.0, true)


func _draw_ripple(canvas: CanvasItem, center: Vector2, radius: float, tone: Color, width: float, project: Callable) -> void:
	var rim: PackedVector2Array = []
	for index: int in 21:
		rim.append(_point(center + Vector2.from_angle(float(index) * TAU / 20.0) * radius, project))
	canvas.draw_polyline(rim, tone, width, true)


static func _point(point: Vector2, project: Callable) -> Vector2:
	if project.is_valid():
		var projected: Vector2 = project.call(point)
		return projected
	return point
