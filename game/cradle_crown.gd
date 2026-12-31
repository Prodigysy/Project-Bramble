extends RefCounted

const Map = preload("res://game/cradle_map.gd")
const Combat = preload("res://game/bramble.gd")
const FIRST: float = 102.0
const EDGE: float = 544.0
const HALF_WIDTH: float = 16.0
const SECTIONS: int = 56
const COAL: Color = Color("#250f21")
const THORN: Color = Color("#ff694d")
const BONE: Color = Color("#ffe4a8")
const PASSAGE: Color = Color("#87efda")

var age: float = 0.0
var delay: float
var speed: float
var direction: float
var opening: float
var damage: float
var crossed: bool = false


func _init(target: Vector2, phase: int, side: float) -> void:
	delay = 1.28 if phase == 1 else 1.06
	speed = 184.0 + 26.0 * phase
	opening = deg_to_rad(38.0 if phase == 1 else 31.0)
	direction = (target - Map.HEART).angle() + side * (0.94 if phase == 1 else 1.07)
	damage = 18.0 + phase * 3.0


func radius() -> float:
	return FIRST + maxf(age - delay, 0.0) * speed


func safe(at: Vector2) -> bool:
	return absf(angle_difference(direction, (at - Map.HEART).angle())) <= opening


func advance(game: Combat, dt: float) -> bool:
	var start: float = radius()
	age += dt
	var finish: float = radius()
	if age >= delay and not crossed:
		var distance: float = game.player.distance_to(Map.HEART)
		if distance >= start - HALF_WIDTH and distance <= finish + HALF_WIDTH and not safe(game.player):
			crossed = true
			game._hurt(damage, "Терновый венец")
	return finish > EDGE + HALF_WIDTH


func draw(canvas: Node2D, project: Callable) -> void:
	var r: float = radius()
	var windup: float = clampf(age / delay, 0.0, 1.0)
	var fade: float = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(EDGE - 12.0, EDGE + HALF_WIDTH, r))
	var width: float = HALF_WIDTH * (0.32 + windup * 0.68)
	var inner: PackedVector2Array = PackedVector2Array()
	var outer: PackedVector2Array = PackedVector2Array()
	var color: Color = Color(THORN, fade * (0.58 + 0.42 * windup))
	var base: Color = Color(COAL, fade * 0.95)
	var interval: float = (TAU - 2.0 * opening) / SECTIONS
	for i: int in range(SECTIONS + 1):
		var angle: float = direction + opening + interval * i
		var axis: Vector2 = Vector2.from_angle(angle)
		inner.append(project.call(Map.HEART + axis * (r - width)))
		outer.append(project.call(Map.HEART + axis * (r + width)))
		if i == 0:
			continue
		var j: int = i - 1
		canvas.draw_colored_polygon([inner[j], inner[i], outer[i], outer[j]], Color(THORN, fade * (0.12 + 0.29 * windup)))
		if i % 2 == 0:
			var tip: Vector2 = project.call(Map.HEART + Vector2.from_angle(angle - interval * 0.5) * (r + width + 14.0 * windup))
			canvas.draw_colored_polygon([inner[j], tip, inner[i]], Color(BONE, fade * (0.45 + windup * 0.41)))
	canvas.draw_polyline(inner, base, 4.0, true)
	canvas.draw_polyline(outer, base, 4.0, true)
	canvas.draw_polyline(inner, color, 1.4, true)
	canvas.draw_polyline(outer, color, 2.1, true)
	var glow: Color = Color(PASSAGE, fade)
	for side: int in [-1, 1]:
		var edge: Vector2 = Vector2.from_angle(direction + side * opening)
		var a: Vector2 = project.call(Map.HEART + edge * (r - width))
		var b: Vector2 = project.call(Map.HEART + edge * maxf(r + 51.0, 320.0))
		canvas.draw_line(a, b, Color(PASSAGE, fade * 0.57), 1.6, true)
		canvas.draw_circle(a, 5.3, base, true, -1.0, true)
		canvas.draw_circle(a, 3.4, glow, true, -1.0, true)
	var ahead: Vector2 = Vector2.from_angle(direction)
	for i: int in 2:
		var head: Vector2 = Map.HEART + ahead * (r + 34.0 + 29.0 * i)
		var wing: Vector2 = ahead.orthogonal() * 14.0
		var arrow: PackedVector2Array = PackedVector2Array([project.call(head - wing), project.call(head + ahead * 15.0), project.call(head + wing)])
		canvas.draw_polyline(arrow, base, 5.0, true)
		canvas.draw_polyline(arrow, glow, 2.4, true)
