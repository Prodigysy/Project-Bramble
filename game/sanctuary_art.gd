extends Control

const FONT: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const INK: Color = Color("090e10")
const GOLD: Color = Color("edc27a")
const PAPER: Color = Color("fff0d4")
const LINE: Color = Color("987042")
const SEA: Color = Color("83ddcd")
const RED: Color = Color("fd9494")
const SHEET: Vector2 = Vector2(1280,720)
const GLYPHS: Texture2D = preload("res://art/ui/roots-glyphs.res")


func lettering(title: String, at: Vector2, height: int, dye: Color = PAPER, width: float = 300.0) -> void:
	var px: int = height
	while px > 12 and FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	var origin: Vector2 = at + Vector2(-width * 0.5, (FONT.get_ascent(px) - FONT.get_descent(px)) * 0.5)
	draw_string_outline(FONT, origin, title, HORIZONTAL_ALIGNMENT_CENTER, width, px, 5, Color("08070af5"))
	draw_string(FONT, origin, title, HORIZONTAL_ALIGNMENT_CENTER, width, px, dye)


func rule(at: Vector2, half: float) -> void:
	for side: float in [-1.0,1.0]:
		var end: Vector2 = at + Vector2(half * side,0)
		draw_line(at, end, LINE, 1, true)
		jewel(end, 2.8, GOLD)
	jewel(at, 5, GOLD)


func jewel(at: Vector2, radius: float, dye: Color) -> void:
	var h: Vector2 = Vector2(radius,0)
	var v: Vector2 = Vector2(0,radius)
	draw_colored_polygon(PackedVector2Array([at-h,at-v,at+h,at+v]), dye)


func glow(at: Vector2, radius: float, dye: Color) -> void:
	for i: int in 32:
		draw_circle(at,radius * (1.0 - i * 0.028),Color(dye,0.004 + i * 0.002))


func panel(box: Rect2, dye: Color = Color("0a1416f7")) -> void:
	var corners: PackedVector2Array = bevel(box,14)
	draw_colored_polygon(corners, dye)
	draw_polyline(corners, LINE, 2, true)
	draw_polyline(bevel(box.grow(-4),12), Color("a0784377"),1,true)
	for pt: Vector2 in [box.position+Vector2(12,12),box.end-Vector2(12,12),box.position+Vector2(12,box.size.y-12),box.end-Vector2(12,box.size.y-12)]:
		jewel(pt,3,GOLD)


func bevel(box: Rect2, cut: float) -> PackedVector2Array:
	var a: Vector2 = box.position
	var b: Vector2 = box.end
	return PackedVector2Array([a+Vector2(cut,0), Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut),a+Vector2(cut,0)])


func glyph(at: Vector2, radius: float, row: int, column: int, tint: Color = Color.WHITE) -> void:
	var points: PackedVector2Array = []
	var uv: PackedVector2Array = []
	for i: int in 48:
		var ray: Vector2 = Vector2.from_angle(TAU * i / 48.0)
		points.append(at + radius * ray)
		uv.append((Vector2(column+0.5,row+0.5) + ray * 0.486) / 5.0)
	draw_colored_polygon(points,tint,uv,GLYPHS)
	draw_circle(at,radius,LINE,false,2,true)
	draw_circle(at,radius-2,GOLD,false,0.85,true)


func action(label: String, box: Rect2, callback: Callable, primary: bool = false, font_size: int = 20) -> Button:
	var button: Button = Button.new()
	button.name = "Action"
	button.position = box.position
	button.size = box.size
	button.text = label
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size",font_size)
	for style: String in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		button.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	for key: String in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		button.add_theme_color_override(key,PAPER)
	button.pressed.connect(callback)
	add_child(button)
	var surface: Control = Control.new()
	surface.mouse_filter = MOUSE_FILTER_IGNORE
	surface.show_behind_parent = true
	button.add_child(surface)
	surface.draw.connect(_surface.bind(button,surface,primary))
	for event: Signal in [button.mouse_entered,button.mouse_exited,button.focus_entered,button.focus_exited,button.button_down,button.button_up,button.resized]:
		event.connect(surface.queue_redraw)
	return button


func _surface(button: Button, surface: Control, primary: bool) -> void:
	var hot: bool = (button.has_focus() or button.is_hovered()) and not button.disabled
	var dye: Color = Color("761624") if primary else Color("152125")
	if button.disabled:
		dye = Color("282528")
	elif hot:
		dye = dye.lightened(0.08)
	var shape: Rect2 = Rect2(Vector2.ZERO,button.size)
	var cut: float = minf(18,shape.size.y * 0.43)
	surface.draw_colored_polygon(bevel(shape,cut),INK)
	surface.draw_colored_polygon(bevel(shape.grow(-4),cut-2),dye)
	if primary and not button.disabled:
		for i: int in 10:
			surface.draw_polyline(bevel(shape.grow(-5-i),cut-3-i),Color(0.06,0.01,0.01,0.52-i*0.05),1.6,true)
		for edge: float in [10.0,shape.size.x-10.0]:
			var center: Vector2 = Vector2(edge,shape.size.y*0.5)
			surface.draw_colored_polygon(PackedVector2Array([center+Vector2.UP*6,center+Vector2.RIGHT*3,center+Vector2.DOWN*6,center+Vector2.LEFT*3]),GOLD)
	surface.draw_polyline(bevel(shape,cut),GOLD if hot or primary else LINE,2,true)
	surface.draw_polyline(bevel(shape.grow(-4),cut-2),PAPER if hot else LINE,1,true)
