extends RefCounted

const SkillCues = preload("res://game/skill_cues.gd")
const HIT_FLASH: float = 0.24
const MAX_FIELDS: int = 32
const MAX_ANCHORS: int = 4


class Anchor:
	var point: Vector2
	var end: Vector2
	var remaining: float
	var strength: float

	func _init(origin: Vector2, finish: Vector2, duration: float, scale: float) -> void:
		point = origin
		end = finish
		remaining = duration
		strength = scale


class Field:
	var start: Vector2
	var end: Vector2
	var radius: float
	var inner_radius: float = 0.0
	var damage: float
	var source: String
	var delay: float
	var push: float
	var slow: float
	var residue: bool = false
	var flash: float = -1.0

	func _init(origin: Vector2, finish: Vector2, width: float, power: float, skill: String, wait: float, force: float, slow_time: float) -> void:
		start = origin
		end = finish
		radius = width
		damage = power
		source = skill
		delay = wait
		push = force
		slow = slow_time


var cues: SkillCues = SkillCues.new()
var anchors: Array[Anchor] = []
var fields: Array[Field] = []
var charge: float = 0.0
var reaper_left: float = 0.0
var orbit_center: Vector2
var dash_origin: Vector2
var dash_charged: bool = false
var dash_tracked: bool = false
var shadow_ready: bool = false
var shadow_left: float = 0.0
var shots_land: int = 0


func place(origin: Vector2, finish: Vector2, duration: float, strength: float = 1.0) -> void:
	if anchors.size() >= MAX_ANCHORS:
		anchors.pop_front()
	anchors.append(Anchor.new(origin, finish, duration, strength))


func arm(origin: Vector2, finish: Vector2, radius: float, damage: float, source: String, delay: float = 0.0, push: float = 0.0, slow: float = 0.0) -> Field:
	var field: Field = Field.new(origin, finish, radius, damage, source, delay, push, slow)
	if fields.size() >= MAX_FIELDS:
		fields.pop_front()
	fields.append(field)
	return field


func advance(delta: float) -> Array[Field]:
	cues.advance(delta)
	var triggered: Array[Field] = []
	reaper_left = maxf(0.0, reaper_left - delta)
	shadow_left = maxf(0.0, shadow_left - delta)
	if shadow_left <= 0.0:
		shadow_ready = false
	for index: int in range(anchors.size() - 1, -1, -1):
		anchors[index].remaining -= delta
		if anchors[index].remaining <= 0.0:
			anchors.remove_at(index)
	for field: Field in fields:
		if field.flash >= 0.0:
			field.flash = maxf(0.0, field.flash - delta)
		else:
			field.delay -= delta
			if field.delay <= 0.0:
				field.flash = HIT_FLASH
				triggered.append(field)
	for index: int in range(fields.size() - 1, -1, -1):
		if fields[index].flash == 0.0:
			fields.remove_at(index)
	return triggered


func draw(canvas: CanvasItem, project: Callable, accent: Color) -> void:
	for anchor: Anchor in anchors:
		var start: Vector2 = project.call(anchor.point)
		var end: Vector2 = project.call(anchor.end)
		var ink: Color = Color(accent, minf(0.85, anchor.remaining))
		if not start.is_equal_approx(end):
			canvas.draw_line(start, end, ink, 2.0, true)
		canvas.draw_circle(start, 5.0, ink, false, 2.0, true)
		canvas.draw_line(start + Vector2(0.0, -9.0), start + Vector2(0.0, 4.0), ink, 2.0, true)
	for field: Field in fields:
		var progress: float = clampf(1.0 - field.flash / HIT_FLASH, 0.0, 1.0)
		var alpha: float = 0.35 if field.flash < 0.0 else lerpf(0.95, 0.0, progress)
		var ink: Color = Color(accent, alpha)
		if field.start.is_equal_approx(field.end):
			var radius: float = field.radius * (0.65 + 0.35 * progress)
			var ring: PackedVector2Array = []
			for step: int in 25:
				ring.append(project.call(field.start + Vector2.from_angle(TAU * step / 24.0) * radius))
			canvas.draw_polyline(ring, ink, 2.5, true)
		else:
			var start: Vector2 = project.call(field.start)
			var end: Vector2 = project.call(field.end)
			canvas.draw_line(start, end, Color(ink, alpha * 0.24), clampf(field.radius * 0.45, 5.0, 26.0), true)
			canvas.draw_line(start, end, ink, 2.5, true)
