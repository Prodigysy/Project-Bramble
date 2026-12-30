extends Control

const CHANNEL: Shader = preload("res://game/run_meter.gdshader")
const GLINT: Color = Color("#f7d597")
const GOLD: Color = Color("#c59b5c")
const BRASS: Color = Color("#755039")
const INK: Color = Color("#100e16")

var tint: Color = Color("#eb385c")
var experience: bool = false
var caption: String = "":
	set(value):
		if caption != value:
			caption = value
			queue_redraw()
var target: float = 0.0
var shown: float = 0.0
var trail: float = 0.0
var trail_delay: float = 0.0
var flash: float = 0.0
var channel: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	channel.shader = CHANNEL
	channel.set_shader_parameter("tint", tint)
	channel.set_shader_parameter("experience", experience)
	channel.set_shader_parameter("span", size)
	var band: ColorRect = ColorRect.new()
	band.show_behind_parent = true
	band.mouse_filter = MOUSE_FILTER_IGNORE
	band.material = channel
	add_child(band)
	band.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(func() -> void: channel.set_shader_parameter("span", size))
	_sync()


func set_fill(fraction: float, snap: bool = false) -> void:
	fraction = clampf(fraction, 0.0, 1.0)
	if snap:
		target = fraction
		shown = target
		trail = target
		trail_delay = 0.0
		flash = 0.0
		_sync()
	elif target != fraction:
		if fraction < target:
			trail_delay = 0.28
		flash = maxf(flash, minf(1.0, absf(fraction - target) * 4.2))
		target = fraction
		set_process(true)


func _process(delta: float) -> void:
	shown = move_toward(shown, target, delta * (2.9 if experience else 5.2))
	trail_delay = maxf(0.0, trail_delay - delta)
	if shown > trail or experience:
		trail = shown
	elif trail_delay <= 0.0:
		trail = move_toward(trail, shown, delta * 1.18)
	flash = move_toward(flash, 0.0, delta * 3.1)
	_sync()


func _sync() -> void:
	if channel.shader == null:
		return
	channel.set_shader_parameter("amount", shown)
	channel.set_shader_parameter("trail", trail)
	channel.set_shader_parameter("flash", flash)
	set_process(shown != target or trail != target or flash > 0.0)


func _leaf(a: Vector2, knee: Vector2, end: Vector2, width: float, color: Color) -> void:
	var side: Vector2 = a.direction_to(end).orthogonal() * width
	var shape: PackedVector2Array = [a, knee - side, end, knee + side]
	draw_colored_polygon(shape, color)
	draw_colored_polygon(PackedVector2Array([a, knee, end, knee + side]), color.darkened(0.4))
	draw_polyline(PackedVector2Array([a, knee, end]), color.lightened(0.18), 0.71, true)


func _setting(center: Vector2) -> void:
	for side: int in [-1, 1]:
		var shoulder: Vector2 = center + Vector2(8, side * 8)
		var spike: Vector2 = center + Vector2(27, side * 11)
		draw_polyline(PackedVector2Array([center, shoulder, spike]), INK, 3.2, true)
		_leaf(center + Vector2(4, side * 3), shoulder, spike, 1.41, GLINT if side < 0 else GOLD)
		_leaf(center + Vector2(2, side * 4), shoulder + Vector2(-4, side * 1.7), center + Vector2(14, side * 13), 1.38, GOLD)
	var gem: PackedVector2Array = PackedVector2Array()
	for i: int in 8:
		gem.append(Vector2.from_angle(PI * i * 0.25) * Vector2(8.9,11.3))
	for n: int in 4:
		var ratio: float = [1.18, 1.04, 0.90, 0.74][n]
		var tone: Color = [INK, GOLD, BRASS, INK][n]
		var outline: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in gem:
			outline.append(center + p * ratio)
		draw_colored_polygon(outline, tone)
		outline.append(outline[0])
		draw_polyline(outline, tone, 0.94, true)
	var focus: Vector2 = center + Vector2(-0.88, -1.26)
	for i: int in 8:
		var face: PackedVector2Array = [focus, center + gem[i] * 0.68, center + gem[(i+1)%8] * 0.68]
		var brightness: float = [0.26, 0.13, 0.62, 0.43, 0.23, 0.90, 0.67, 0.46][i]
		draw_colored_polygon(face, tint.darkened(1.0 - brightness))
	_leaf(center - Vector2(3.82,0), focus, center + Vector2(3.82,0), 3.35, tint.lightened(0.31))
	draw_circle(center + Vector2(-1.71,-2.36),1.25,Color("#fff6e3"),true,-1.0,true)


func _draw() -> void:
	var y: float = size.y * 0.5
	if experience:
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	_setting(Vector2(8, y))
	var tip: Vector2 = Vector2(size.x - 3.0, y)
	for side: int in [-1, 1]:
		_leaf(tip + Vector2(-29, side * 9.3), tip + Vector2(-18,side * 9.6), tip + Vector2(-7,side * 5.7), 1.15, GOLD)
	_leaf(tip - Vector2(9,0),tip - Vector2(3,0),tip + Vector2(2,0),1.32,GLINT)
	draw_set_transform(Vector2.ZERO)
	if not caption.is_empty():
		var font: Font = ThemeDB.fallback_font
		var pos: Vector2 = Vector2(0, y + 4)
		draw_string_outline(font, pos, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 4, INK)
		draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color("#fff1d2"))
