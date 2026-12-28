extends RefCounted

enum Zone { NONE, BUD, CROWN }

const BUD_RADIUS: float = 62.0
const INNER_RADIUS: float = 70.0
const OUTER_RADIUS: float = 124.0
const BUD_DELAY: float = 1.15
const CROWN_DELAY: float = 0.90
const IMPACT_TIME: float = 0.24
const RED: Color = Color("#f24755")
const AMBER: Color = Color("#ffcd84")
const RIM: Color = Color("#270e23")

var zone: Zone = Zone.NONE
var impact: Zone = Zone.NONE
var center: Vector2 = Vector2.ZERO
var remaining: float = 0.0
var flash: float = 0.0
var chained: bool = false


func clear() -> void:
	zone = Zone.NONE
	impact = Zone.NONE
	remaining = 0.0
	flash = 0.0
	chained = false


func plant(point: Vector2, with_crown: bool) -> void:
	clear()
	center = point
	zone = Zone.BUD
	remaining = BUD_DELAY
	chained = with_crown


func advance(delta: float, player: Vector2) -> float:
	flash = maxf(0.0, flash - delta)
	if zone == Zone.NONE:
		return 0.0
	remaining = maxf(0.0, remaining - delta)
	if remaining > 0.00001:
		return 0.0
	impact = zone
	flash = IMPACT_TIME
	var distance: float = center.distance_to(player)
	if zone == Zone.BUD and chained:
		zone = Zone.CROWN
		remaining = CROWN_DELAY
	else:
		zone = Zone.NONE
		remaining = 0.0
	if impact == Zone.BUD:
		return 18.0 if distance <= BUD_RADIUS else 0.0
	return 22.0 if distance >= INNER_RADIUS and distance <= OUTER_RADIUS else 0.0


func draw(canvas: Node2D, project: Callable) -> void:
	if zone == Zone.NONE and flash <= 0.0:
		return
	var origin: Vector2 = project.call(center)
	var right: Vector2 = project.call(center + Vector2.RIGHT * 100.0)
	var down: Vector2 = project.call(center + Vector2.DOWN * 100.0)
	canvas.draw_set_transform_matrix(Transform2D((right - origin) / 100.0, (down - origin) / 100.0, origin))
	if zone != Zone.NONE:
		_draw_warning(canvas)
	if flash > 0.0:
		_draw_impact(canvas)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_warning(canvas: Node2D) -> void:
	var crown: bool = zone == Zone.CROWN
	var radius: float = OUTER_RADIUS if crown else BUD_RADIUS
	var progress: float = 1.0 - remaining / (CROWN_DELAY if crown else BUD_DELAY)
	var heat: float = smoothstep(0.48, 1.0, progress)
	var tint: Color = RED.lerp(AMBER, heat * 0.48)
	var fill: Color = Color(RED, 0.18 + 0.16 * heat)
	if crown:
		canvas.draw_arc(Vector2.ZERO, (radius + INNER_RADIUS) * 0.5, 0.0, TAU, 97, fill, radius - INNER_RADIUS, true)
		canvas.draw_circle(Vector2.ZERO, INNER_RADIUS, RIM, false, 5.0, true)
		canvas.draw_circle(Vector2.ZERO, INNER_RADIUS, Color("#ffe4ac"), false, 2.0, true)
	else:
		canvas.draw_circle(Vector2.ZERO, radius, fill, true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, radius, RIM, false, 6.0, true)
	canvas.draw_circle(Vector2.ZERO, radius, tint, false, 2.4, true)
	var count: int = 16 if crown else 8
	var reach: float = lerpf(14.0, 40.0 if crown else 48.0, smoothstep(0.0, 1.0, progress))
	for i: int in count:
		var ray: Vector2 = Vector2.from_angle(TAU * float(i) / float(count))
		var tangent: Vector2 = ray.orthogonal()
		var base: Vector2 = ray * (radius - 4.0)
		var tip: Vector2 = base - ray * reach
		var joint: Vector2 = base.lerp(tip, 0.47) + tangent * 5.0
		canvas.draw_colored_polygon(PackedVector2Array([base - tangent * 9.0, joint - tangent * 5.0, tip, joint + tangent * 3.0, base + tangent * 9.0]), Color(RIM, 0.64))
		canvas.draw_polyline(PackedVector2Array([base - tangent * 8.0, joint, tip]), Color(tint, 0.92), 2.0, true)
		canvas.draw_line(joint, joint - ray * 7.0 + tangent * 9.0, tint, 1.6, true)
	var span: float = PI * progress
	if span > 0.001:
		canvas.draw_arc(Vector2.ZERO, radius - 4.0, -PI * 0.5 - span, -PI * 0.5 + span, 81, Color("#fff1b6"), 2.6, true)
	for direction: float in [-1.0, 1.0]:
		var head: Vector2 = Vector2.from_angle(-PI * 0.5 + direction * span) * (radius - 4.0)
		canvas.draw_circle(head, 6.0, Color(AMBER, 0.32), true, -1.0, true)
		canvas.draw_circle(head, 2.8, Color.WHITE, true, -1.0, true)


func _draw_impact(canvas: Node2D) -> void:
	var power: float = flash / IMPACT_TIME
	var crown: bool = impact == Zone.CROWN
	var radius: float = OUTER_RADIUS if crown else BUD_RADIUS
	var inner: float = INNER_RADIUS if crown else 4.0
	var count: int = 24 if crown else 14
	canvas.draw_circle(Vector2.ZERO, radius + (1.0 - power) * 14.0, Color(AMBER, power), false, 3.5 * power + 0.5, true)
	for i: int in count:
		var ray: Vector2 = Vector2.from_angle(TAU * float(i) / float(count))
		var rim: Vector2 = ray * (radius + (1.0 - power) * 9.0)
		var root: Vector2 = ray * lerpf(radius - 6.0, inner, power)
		var side: Vector2 = ray.orthogonal() * (9.0 if i % 2 == 0 else -6.0)
		canvas.draw_colored_polygon(PackedVector2Array([rim, root + side, root - side]), Color(RED, 0.84 * power))
		canvas.draw_line(root, rim, Color(AMBER, power), 2.0, true)
