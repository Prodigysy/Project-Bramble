extends RefCounted

enum Kind { GLAIVE, DART, CRITICAL_DART, ACID_SPLASH, ACID_TICK, BREAKTHROUGH }

const LIFETIMES: Array[float] = [0.23, 0.18, 0.28, 0.38, 0.22, 0.38]
const MAX_IMPACTS: int = 56
const ACID_RIPPLE_LIMIT: int = 24
const COPPER: Color = Color("#c67546")
const STEEL: Color = Color("#bcc2c1")
const EMBER: Color = Color("#efbd87")
const CRIT_GOLD: Color = Color("#f5c242")
const ACID: Color = Color("#9ea354")
const ACID_LIGHT: Color = Color("#d4c883")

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
var circle: PackedVector2Array = []


func _init() -> void:
	for index: int in 21:
		circle.append(Vector2.from_angle(float(index) * TAU / 20.0))


func add_impact(kind: Kind, point: Vector2, direction: Vector2 = Vector2.RIGHT, radius: float = 0.0) -> void:
	if kind == Kind.ACID_TICK:
		if impacts.size() >= ACID_RIPPLE_LIMIT:
			return
		for ripple: Impact in impacts:
			if ripple.kind == kind and ripple.elapsed < 0.09 and ripple.point.distance_squared_to(point) < 15.0 * 15.0:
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


func draw_impacts(canvas: CanvasItem, projection: Transform2D, dart_height: Vector2, ground: Callable) -> void:
	for impact: Impact in impacts:
		projection.origin = ground.call(impact.point)
		if impact.kind in [Kind.DART, Kind.CRITICAL_DART]:
			projection.origin += dart_height
		var progress: float = clampf(impact.elapsed / LIFETIMES[impact.kind], 0.0, 1.0)
		var ease: float = 1.0 - pow(1.0 - progress, 2.0)
		var fade: float = pow(1.0 - progress, 1.45)
		match impact.kind:
			Kind.GLAIVE:
				_draw_sparks(canvas, impact, projection, ease, fade, COPPER, 6, 1.65, 36.0)
			Kind.DART:
				_draw_sparks(canvas, impact, projection, ease, fade, STEEL, 4, 1.15, 24.0)
			Kind.CRITICAL_DART:
				_draw_sparks(canvas, impact, projection, ease, fade, CRIT_GOLD, 7, 2.15, 43.0)
				_draw_critical_flash(canvas, impact, projection, ease, fade)
			Kind.ACID_SPLASH:
				_draw_splash(canvas, impact, projection, progress, ease, fade)
			Kind.ACID_TICK:
				var ripple_radius: float = lerpf(5.0, clampf(impact.radius + 7.0, 14.0, 28.0), ease)
				_draw_ripple(canvas, projection, ripple_radius, Color(ACID, 0.52 * fade), 1.5)
			Kind.BREAKTHROUGH:
				var wave_radius: float = lerpf(18.0, impact.radius, ease)
				_draw_ripple(canvas, projection, wave_radius, Color(EMBER, fade * 0.73), 1.9)
				_draw_sparks(canvas, impact, projection, ease, fade, COPPER, 7, 1.45, impact.radius)


static func draw_glaive(canvas: CanvasItem, origin: Vector2, aim: Vector2, radius: float, half_angle: float, fraction: float, project: Callable = Callable()) -> void:
	var edge: PackedVector2Array = []
	var inside: PackedVector2Array = []
	var edge_colors: PackedColorArray = []
	var inner_colors: PackedColorArray = []
	var progress: float = 1.0 - fraction
	var center: float = aim.angle()
	var leading_edge: float = 1.0 - smoothstep(0.04, 0.96, progress)
	var outer_radius: float = radius * lerpf(0.96, 1.0, progress)
	var opacity: float = pow(fraction, 1.3)
	for index: int in 29:
		var u: float = float(index) / 28.0
		var direction: Vector2 = Vector2.from_angle(center + lerpf(-half_angle, half_angle, u))
		var taper: float = maxf(0.08, sin(u * PI))
		var heat: float = 1.0 - smoothstep(0.0, 0.26, absf(u - leading_edge))
		var span: float = (11.0 + 12.0 * heat) * taper * lerpf(1.0, 0.6, progress)
		edge.append(_point(origin + direction * outer_radius, project))
		inside.append(_point(origin + direction * (outer_radius - span), project))
		edge_colors.append(Color(COPPER.lerp(EMBER, heat), opacity * taper * (0.50 + heat * 0.43)))
		inner_colors.append(Color(Color("#482d23"), 0.0))
	canvas.draw_polyline_colors(edge, edge_colors, 2.0, true)
	inside.reverse()
	edge.append_array(inside)
	edge_colors.append_array(inner_colors)
	canvas.draw_polygon(edge, edge_colors)


func _draw_sparks(canvas: CanvasItem, impact: Impact, project: Transform2D, ease: float, fade: float, tone: Color, count: int, spread: float, reach: float) -> void:
	var direction: float = impact.direction.angle()
	var offset: float = sin(impact.point.x * 0.16 + impact.point.y * 0.38)
	for index: int in count:
		var t: float = float(index) / float(count - 1)
		var spark: Vector2 = Vector2.from_angle(direction + lerpf(-spread, spread, t) + offset * 0.18)
		var variation: float = fposmod(index * 0.618 + offset, 1.0)
		var distance: float = reach * (0.42 + 0.58 * variation)
		var tip: Vector2 = spark * (3.0 + distance * ease)
		var tail: Vector2 = tip - spark * maxf(1.6, distance * 0.36 * fade)
		var lift: Vector2 = Vector2.UP * sin(ease * PI) * (3.0 + variation * 9.0)
		var hot: Color = EMBER if tone == COPPER else STEEL
		var tint: Color = tone.lerp(hot, (1.0 - smoothstep(0.08, 0.65, ease)) * variation)
		canvas.draw_line(project * tail + lift * 0.8, project * tip + lift, Color(tint, 0.93 * fade), 0.94 + fade, true)


func _draw_critical_flash(canvas: CanvasItem, impact: Impact, project: Transform2D, ease: float, fade: float) -> void:
	var center: Vector2 = project.origin
	var facing: Vector2 = project.basis_xform(impact.direction).normalized()
	var side: Vector2 = facing.orthogonal()
	var radius: float = lerpf(6.0, 19.0, ease)
	var cut: Vector2 = (facing + side * 0.62) * radius
	canvas.draw_line(center - cut, center + cut, Color(CRIT_GOLD, fade * 0.76), 3.8 * fade, true)
	canvas.draw_line(center - cut * 0.73, center + cut * 0.73, Color(STEEL, fade), 1.4, true)


func _draw_splash(canvas: CanvasItem, impact: Impact, project: Transform2D, progress: float, ease: float, fade: float) -> void:
	var center: Vector2 = project.origin
	canvas.draw_circle(center, lerpf(4.0, 10.0, ease), Color(ACID_LIGHT, fade * (1.0 - ease) * 0.55), true, -1.0, true)
	for index: int in 14:
		var variation: float = float(index % 4) / 3.0
		var direction: Vector2 = Vector2.from_angle(float(index) * 2.39996 + impact.point.x * 0.13)
		var offset: Vector2 = direction * impact.radius * lerpf(0.39, 0.94, variation)
		var lift: float = sin(progress * PI) * lerpf(9.0, 32.0, variation)
		var point: Vector2 = project * (offset * ease) + Vector2.UP * lift
		var base: Vector2 = project * (offset * maxf(0.0, ease - 0.11))
		base += Vector2.UP * lift * 0.80
		var tint: Color = ACID.lerp(ACID_LIGHT, variation)
		canvas.draw_line(base, point, Color(tint, fade * 0.52), lerpf(1.0, 3.0, variation) * sqrt(fade), true)
		canvas.draw_circle(point, lerpf(1.1, 3.2, variation) * sqrt(fade), Color(tint, fade), true, -1.0, true)


func _draw_ripple(canvas: CanvasItem, projection: Transform2D, radius: float, tone: Color, width: float) -> void:
	canvas.draw_polyline(projection.scaled_local(Vector2.ONE * radius) * circle, tone, width, true)


static func _point(point: Vector2, project: Callable) -> Vector2:
	if project.is_valid():
		var projected: Vector2 = project.call(point)
		return projected
	return point
