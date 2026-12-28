extends Control

const Build = preload("res://game/class_build.gd")
const Branch = Build.Branch
const PALE: Color = Color("#ffeece")
const BRONZE: Color = Color("#ad8252")

var glyph: Build.Branch
var accent: Color
var lit: bool = false
var heat: float = 0.0


func setup(button: Button, branch: Build.Branch, color: Color) -> void:
	glyph = branch
	accent = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(57.0, 58.0)
	button.mouse_entered.connect(_light.bind(true))
	button.mouse_exited.connect(_light.bind(false))
	button.focus_entered.connect(_light.bind(true))
	button.focus_exited.connect(_light.bind(false))
	set_process(false)


func _light(value: bool) -> void:
	lit = value
	set_process(true)


func _process(delta: float) -> void:
	var target: float = 1.0 if lit else 0.0
	heat = move_toward(heat, target, delta * 4.7)
	queue_redraw()
	if heat == target:
		set_process(false)


func _draw() -> void:
	var center: Vector2 = size * 0.5
	draw_set_transform(center)
	var glow: Color = accent.lerp(PALE, heat * 0.36)
	draw_circle(Vector2.ZERO, 23.8, Color("#0e1016"), true, -1.0, true)
	draw_circle(Vector2.ZERO, 22.1, Color(accent, 0.06 + heat * 0.12), true, -1.0, true)
	draw_circle(Vector2.ZERO, 22.8, Color(BRONZE, 0.53 + heat * 0.40), false, 1.15, true)
	for i: int in 4:
		var angle: float = i * PI * 0.5
		draw_arc(Vector2.ZERO, 25.3, angle + 0.21, angle + 1.35, 18, Color(BRONZE, 0.50 + heat * 0.4), 1.0, true)
		_diamond(Vector2.from_angle(angle) * 24.7, 2.4 + heat, angle, glow)
	draw_set_transform(center, 0.0, Vector2.ONE * (0.97 + heat * 0.08))
	match glyph:
		Branch.FEATHER:
			for i: int in [-1, 0, 1]:
				var angle: float = i * 0.63
				var tip: Vector2 = Vector2(0, 10) + Vector2.UP.rotated(angle) * (23 if i == 0 else 20)
				_stroke([Vector2(0, 11), tip], glow)
				_diamond(tip, 4.7, angle + PI * 0.5, glow)
		Branch.AMBER:
			_diamond(Vector2.ZERO, 13.5, PI * 0.5, glow)
			_diamond(Vector2.ZERO, 7.5, PI * 0.5, PALE)
			for side: int in [-1, 1]:
				_stroke([Vector2(5 * side, 7), Vector2(14 * side, 0), Vector2(5 * side, -7)], glow)
		Branch.SHADOW:
			for side: int in [-1, 1]:
				_stroke([Vector2(0, -13), Vector2(side * 9, -6), Vector2(side * 13, 9), Vector2(side * 6, 4), Vector2(0, 12)], glow)
				_stroke([Vector2(side * 7, -3), Vector2(side * 2, 0)], PALE)
		Branch.RICOCHET:
			_stroke([Vector2(-13, 7), Vector2(-4, -10), Vector2(3, 10), Vector2(13, -7)], glow)
			_stroke([Vector2(5, -4), Vector2(13, -7), Vector2(14, 1)], PALE)
			_diamond(Vector2(-4, -10), 4, PI * 0.5, PALE)
			_diamond(Vector2(3, 10), 4, PI * 0.5, PALE)
		Branch.PINS:
			for i: int in [-1, 0, 1]:
				var root: Vector2 = Vector2(i * 7, 8)
				var point: Vector2 = root + Vector2(i * 3, -17 + absi(i) * 4)
				_stroke([root, point], glow)
				_diamond(point, 5, PI * 0.5 + i * 0.23, PALE)
			draw_arc(Vector2(0, 3), 10.0, 0.2, 2.94, 21, glow, 1.45, true)
		Branch.HOOK:
			_stroke([Vector2(-11, 12), Vector2(9, -9), Vector2(-2, -11), Vector2(-9, -5)], PALE)
			_stroke([Vector2(-11, 8), Vector2(-3, -1), Vector2(6, -2), Vector2(12, -9), Vector2(10, -13)], glow)
		Branch.SWORDS:
			for i: int in 3:
				var angle: float = i * TAU / 3.0
				draw_set_transform(center, angle + heat * 0.4)
				_stroke([Vector2(-12, 0), Vector2(-7, -8), Vector2(4, -12), Vector2(-4, -6), Vector2(-5, 0)], glow)
			_diamond(Vector2.ZERO, 4.0, 0, PALE)
		Branch.RAM:
			for i: int in [-1, 0, 1]:
				var x: float = i * 8.0
				_stroke([Vector2(x - 5, -8), Vector2(x + 5, 0), Vector2(x - 5, 8)], glow if i != 1 else PALE)
		Branch.RIFT:
			_stroke([Vector2(2, -14), Vector2(-6, 0), Vector2(2, -1), Vector2(-1, 13), Vector2(8, -4), Vector2(1, -3), Vector2(2, -14)], glow)
			_stroke([Vector2(-5, -3), Vector2(-13, -7)], PALE)
			_stroke([Vector2(4, 4), Vector2(12, 8)], PALE)
		Branch.STANCE:
			for side: int in [-1, 1]:
				_stroke([Vector2(0, -12), Vector2(side * 11, -7), Vector2(side * 9, 5), Vector2(0, 14)], glow)
			_diamond(Vector2.ZERO, 8, PI * 0.5, PALE)
		Branch.MYCELIUM:
			_stroke([Vector2(-12, 1), Vector2(-9, -7), Vector2(0, -12), Vector2(9, -7), Vector2(12, 1), Vector2(-12, 1)], glow)
			for i: int in [-1, 1]:
				_stroke([Vector2(i * 4, 1), Vector2(i * 2, 9), Vector2(i * 8, 12)], PALE)
				_diamond(Vector2(i * 4, -4), 2.6, PI * 0.5, PALE)
		Branch.STRIP:
			for i: int in [-1, 0, 1]:
				var line: PackedVector2Array = []
				for j: int in 13:
					line.append(Vector2(j * 2 - 12, i * 6 + sin(j * 0.53 + heat) * 2.8))
				_stroke(line, glow if i != 0 else PALE)
		Branch.RETORT:
			for side: int in [-1, 1]:
				_stroke([Vector2(0, -12), Vector2(side * 6, -12), Vector2(side * 3, -9), Vector2(side * 3, -4), Vector2(side * 10, 4), Vector2(side * 7, 11), Vector2(0, 11)], glow)
			_stroke([Vector2(-8, 3), Vector2(-4, 2), Vector2(3, 5), Vector2(8, 3)], PALE)
		Branch.PLAGUE:
			for i: int in 6:
				var axis: Vector2 = Vector2.from_angle(TAU * i / 6.0 + heat * 0.32)
				_stroke([axis * 3.0, axis * 10.0], glow)
				draw_circle(axis * 11.0, 2.7, glow, false, 1.46, true)
			draw_circle(Vector2.ZERO, 4.2, PALE, false, 1.5, true)
		Branch.SLUDGE:
			_stroke([Vector2(0, -14), Vector2(-9, 1), Vector2(-8, 7), Vector2(0, 12), Vector2(8, 7), Vector2(9, 1), Vector2(0, -14)], glow)
			_stroke([Vector2(-5, 1), Vector2(-4, 5), Vector2(0, 7)], PALE)
		Branch.BRIAR:
			_stroke([Vector2(-9, 12), Vector2(-6, 3), Vector2(2, 0), Vector2(5, -8), Vector2(11, -12)], glow)
			_stroke([Vector2(-6, 3), Vector2(-11, -5), Vector2(-3, 2)], PALE)
			_stroke([Vector2(2, 0), Vector2(10, -1), Vector2(3, -4)], glow)
			_diamond(Vector2(-2, -8), 4.3, PI * 0.3, PALE)
		Branch.FANG:
			_stroke([Vector2(-12, -6), Vector2(0, -10), Vector2(12, -6)], PALE)
			for side: int in [-1, 1]:
				_stroke([Vector2(10 * side, -6), Vector2(9 * side, 4), Vector2(3 * side, 12), Vector2(5 * side, 1), Vector2(3 * side, -9)], glow)
		Branch.BARK:
			for side: int in [-1, 1]:
				_stroke([Vector2(0, -13), Vector2(11 * side, -7), Vector2(9 * side, 5), Vector2(0, 13)], glow)
				_stroke([Vector2(6 * side, -5), Vector2(4 * side, 1), Vector2(0, 5)], PALE)
			_stroke([Vector2(0, -7), Vector2(0, 10)], glow)
		Branch.TRACK:
			for i: int in 4:
				var angle: float = -2.58 + i * 0.67
				_diamond(Vector2.from_angle(angle) * 11.6 + Vector2(0, 3), 3.8, angle, PALE)
			_stroke([Vector2.ZERO, Vector2(7, 7), Vector2(6, 11), Vector2(0, 9), Vector2(-6, 11), Vector2(-7, 7), Vector2.ZERO], glow)
		Branch.THICKET:
			for side: int in [-1, 1]:
				_stroke([Vector2(0, 12), Vector2(7 * side, 3), Vector2(8 * side, -9)], glow)
				_stroke([Vector2(13 * side, -2), Vector2(7 * side, 3), Vector2(4 * side, -2)], glow)
			_diamond(Vector2(0, -6), 7.0, PI * 0.5, PALE)
			_stroke([Vector2(0, 1), Vector2(0, 10)], PALE)
		Branch.TEMPER:
			_stroke([Vector2(-3, 5), Vector2(-3, -7), Vector2(0, -14), Vector2(3, -7), Vector2(3, 5)], PALE)
			_stroke([Vector2(-9, 2), Vector2(-6, 5), Vector2(6, 5), Vector2(9, 2)], glow)
			_stroke([Vector2(0, 6), Vector2(0, 13)], glow)
			_diamond(Vector2(9, -6), 3.7, PI * 0.5, glow)
		Branch.ARC:
			draw_arc(Vector2(0, 4), 14.0, -2.96, -0.18, 30, glow, 1.65, true)
			draw_arc(Vector2(0, 4), 10.0, -2.4, -0.5, 25, PALE, 1.25, true)
			_stroke([Vector2(-6, 11), Vector2(11, -4), Vector2(-1, 10)], glow)
		Branch.FURY:
			_stroke([Vector2(0, 13), Vector2(-9, 7), Vector2(-10, -4), Vector2(-5, 0), Vector2(0, -14), Vector2(5, -4), Vector2(9, -7), Vector2(10, 5), Vector2(0, 13)], glow)
			_diamond(Vector2(0, 5), 6.0, PI * 0.5, PALE)
		Branch.PARRY:
			_stroke([Vector2(-10, -10), Vector2(10, -10), Vector2(9, 3), Vector2(0, 13), Vector2(-9, 3), Vector2(-10, -10)], glow)
			_diamond(Vector2(0, -1), 7.7, PI * 0.5, PALE)
		Branch.CADENCE:
			for i: int in [-1, 0, 1]:
				_stroke([Vector2(i * 7 - 5, -10), Vector2(i * 7 + 3, 0), Vector2(i * 7 - 5, 10)], PALE if i == 1 else glow)
		Branch.PRECISION:
			for i: int in 4:
				var angle: float = PI * 0.5 * i
				draw_arc(Vector2.ZERO, 9.5, angle + 0.25, angle + 1.32, 12, glow, 1.6, true)
				_stroke([Vector2.from_angle(angle) * 13.0, Vector2.from_angle(angle) * 7.0], glow)
			_diamond(Vector2.ZERO, 4.4, PI * 0.5, PALE)
		Branch.CROSSCUT:
			for side: int in [-1, 1]:
				_stroke([Vector2(-10 * side, 11), Vector2(11 * side, -12), Vector2(8 * side, -4), Vector2(-5 * side, 6)], PALE if side == 1 else glow)
				_stroke([Vector2(10 * side, 2), Vector2(2 * side, 10)], glow)
		Branch.VENOM:
			_stroke([Vector2(-9, 1), Vector2(-9, 10), Vector2(3, 10), Vector2(3, 1), Vector2(-9, 1), Vector2(-6, 5), Vector2(-3, 2), Vector2(0, 6), Vector2(3, 1)], glow)
			_diamond(Vector2(-3, -6), 6.0, -1.32, PALE)
			_diamond(Vector2(9, 5), 4.0, PI * 0.5, glow)
		Branch.VOW:
			_stroke([Vector2(0, 12), Vector2(-11, 0), Vector2(-11, -6), Vector2(-6, -10), Vector2(0, -4), Vector2(6, -10), Vector2(11, -6), Vector2(11, 0), Vector2(0, 12)], glow)
			_stroke([Vector2(-4, 1), Vector2(4, 1)], PALE)
			_stroke([Vector2(0, -3), Vector2(0, 5)], PALE)
		Branch.VEIL:
			_stroke([Vector2(-12, 1), Vector2(-5, -10), Vector2(0, -12), Vector2(5, -10), Vector2(12, 1), Vector2(0, 12), Vector2(-12, 1)], glow)
			for side: int in [-1, 1]:
				_stroke([Vector2(side * 12, 1), Vector2(side * 7, -3), Vector2(0, 1), Vector2(side * 5, 3)], PALE)
	draw_set_transform(Vector2.ZERO)


func _stroke(line: PackedVector2Array, tint: Color) -> void:
	draw_polyline(line, Color(tint, 0.14), 3.5, true)
	draw_polyline(line, tint, 1.46, true)


func _diamond(origin: Vector2, width: float, angle: float, tint: Color) -> void:
	var tip: Vector2 = Vector2.from_angle(angle) * width
	var axis: Vector2 = tip.orthogonal() * 0.48
	_stroke([origin + tip, origin + axis, origin - tip, origin - axis, origin + tip], tint)
