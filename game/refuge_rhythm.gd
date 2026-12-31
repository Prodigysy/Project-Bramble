extends Control

signal finished(hits: int, perfect: int)
signal cancelled

const Lessons = preload("res://game/refuge_lessons.gd")
const FONT: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const INK: Color = Color("#110e18")
const PAPER: Color = Color("#fff3da")
const GOLD: Color = Color("#e3bb7b")
const SOFT: Color = Color("#ad9d92")
const VIEW: Vector2 = Vector2(1280.0, 720.0)
const CENTER: Vector2 = Vector2(640.0, 543.0)
const TRAVEL: float = 1.65

var schedule: PackedFloat32Array
var marks: PackedInt32Array
var dancer: int = -1
var lesson: int = 0
var cursor: int = 0
var hits: int = 0
var perfect: int = 0
var seconds: float = 0.0
var window: float = 0.0
var flash: float = 0.0
var verdict: String = ""
var running: bool = false
var tone: Color


func start(index: int, rank: int) -> void:
	dancer = index
	lesson = rank
	schedule = Lessons.figure(index, rank)
	marks.resize(schedule.size())
	marks.fill(0)
	hits = 0
	perfect = 0
	seconds = 0
	flash = 0
	cursor = 0
	window = 0.215 - lesson * 0.018
	tone = Lessons.TONES[index]
	verdict = ""
	running = true
	show()
	queue_redraw()


func stop() -> void:
	running = false
	hide()


func _input(event: InputEvent) -> void:
	if not running or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		stop()
		cancelled.emit()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE):
		get_viewport().set_input_as_handled()
		tap()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		tap()


func tap() -> void:
	if not running or cursor >= schedule.size():
		return
	var offset: float = absf(schedule[cursor] - seconds)
	if offset > window + 0.12:
		return
	_mark(2 if offset <= 0.073 else (1 if offset <= window else -1))


func _mark(value: int) -> void:
	marks[cursor] = value
	cursor += 1
	flash = 1.0
	if value > 0:
		hits += 1
		if value == 2:
			perfect += 1
		verdict = "Точно" if value == 2 else "В такт"
	else:
		verdict = "Мимо"
	queue_redraw()


func _process(delta: float) -> void:
	if not running or not is_visible_in_tree():
		return
	seconds += minf(0.08, delta)
	flash = maxf(0.0, flash - delta * 2.45)
	while cursor < schedule.size() and schedule[cursor] + window < seconds:
		_mark(-1)
	if seconds > schedule[-1] + 0.79:
		stop()
		finished.emit(hits, perfect)
	queue_redraw()


func _shade(y: float, height: float, first: float, last: float) -> void:
	var shape: PackedVector2Array = PackedVector2Array([Vector2(0, y), Vector2(VIEW.x, y), Vector2(VIEW.x, y + height), Vector2(0, y + height)])
	draw_polygon(shape, PackedColorArray([Color(INK, first), Color(INK, first), Color(INK, last), Color(INK, last)]))


func _line(text: String, y: float, font_size: int, color: Color) -> void:
	draw_string_outline(FONT, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 1280, font_size, 5, Color(INK, color.a * 0.84))
	draw_string(FONT, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 1280, font_size, color)


func _diamond(at: Vector2, width: float, color: Color) -> void:
	var gem: PackedVector2Array = PackedVector2Array([at + Vector2.UP * width, at + Vector2.RIGHT * width, at + Vector2.DOWN * width, at + Vector2.LEFT * width])
	draw_colored_polygon(gem, color)
	gem.append(gem[0])
	draw_polyline(gem, Color(PAPER, 0.58), 1.0, true)


func _draw() -> void:
	if not running:
		return
	draw_set_transform(Vector2.ZERO, 0, size / VIEW)
	_shade(0, 192, 0.92, 0.0)
	_shade(380, 240, 0.0, 0.94)
	_shade(620, 100, 0.94, 1.0)
	_line("%s    ·    %s" % [Lessons.Bonds.MOVES[dancer], Lessons.GRADES[lesson - 1]], 55, 37, PAPER)
	_line("В такт   %d / %d" % [hits, Lessons.goal(lesson)], 92, 24, tone)
	draw_string(FONT, Vector2(36, 45), "Esc   Выйти", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, PAPER)
	for i: int in marks.size():
		var point: Vector2 = Vector2(640 + (float(i) - (marks.size() - 1) * 0.5) * 28, 118)
		var color: Color = tone if marks[i] > 0 else (Color("#944c51") if marks[i] < 0 else INK)
		_diamond(point, 7.0 if i == cursor else 5.2, color)
		if marks[i] == 2:
			draw_circle(point, 2, PAPER)
	var live: bool = cursor < schedule.size() and absf(schedule[cursor] - seconds) <= window
	var spark: Color = Color("#fd6a77") if verdict == "Мимо" else tone
	for sign_value: int in [-1, 1]:
		var axis: Vector2 = Vector2.RIGHT * sign_value
		draw_line(CENTER + axis * 36, CENTER + axis * 419, Color(GOLD, 0.74), 1.4, true)
		draw_line(CENTER + axis * 36 + Vector2.DOWN * 5, CENTER + axis * 378 + Vector2.DOWN * 5, Color(GOLD, 0.27), 1.0, true)
		_diamond(CENTER + axis * 422, 6, GOLD)
		for j: int in 10:
			var tick: Vector2 = CENTER + axis * (60 + j * 36)
			draw_line(tick + Vector2.UP * 4, tick + Vector2.DOWN * 4, Color(GOLD, 0.38))
		for i: int in range(cursor, schedule.size()):
			var wait: float = schedule[i] - seconds
			if wait > TRAVEL:
				break
			var age: float = clampf(wait / TRAVEL, 0, 1)
			var pos: Vector2 = CENTER + axis * (age * 410)
			var glow: float = 1.0 - age * 0.54
			draw_line(pos, pos + axis * 44, Color(tone, 0.15 * glow), 5, true)
			for k: int in 4:
				draw_circle(pos, 24 - k * 4, Color(tone, glow * 0.13), true, -1.0, true)
			_diamond(pos, 11, tone)
			_diamond(pos, 4, PAPER)
	draw_circle(CENTER, 34, Color(tone, 0.52 if live else 0.085))
	draw_arc(CENTER, 35, 0, TAU, 60, PAPER if live else GOLD, 2, true)
	draw_arc(CENTER, 29, 0, TAU, 60, Color(GOLD, 0.74), 1, true)
	draw_circle(CENTER, 7, PAPER if live else GOLD, true, -1, true)
	if flash > 0.0:
		draw_arc(CENTER, 36 + (1.0 - flash) * 47, 0.0, TAU, 60, Color(spark, flash), 2.5, true)
		_line(verdict, 478 - 12 * (1.0 - flash), 34, Color(PAPER if verdict != "Мимо" else spark, minf(1, flash * 1.9)))
	elif seconds < 1.48:
		_line("Приготовься", 478, 28, GOLD)
	_line("Пробел   или   ЛКМ", 628, 28, PAPER if live else GOLD)
	_line("Нажимай, когда оба огня сойдутся в круге", 664, 22, PAPER)
