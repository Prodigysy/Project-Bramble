extends RefCounted

enum Finish { PANEL, ROW, ACTION, PRIMARY, CARD, PORTRAIT, GLASS }

const FONT: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const IVORY: Color = Color("#f8ecd5")
const GOLD: Color = Color("#e6bc7e")
const PALE: Color = Color("#cbbfb2")
const BRASS: Color = Color("#99724e")
const JADE: Color = Color("#87ddc8")
const ROSE: Color = Color("#f39597")

static var heading: FontVariation


class Inlay extends Control:
	var finish: Finish
	var accent: Color
	var padding: Vector2
	var button: Button
	var light: float = 0.0
	var selected: bool = false

	func _ready() -> void:
		set_process(false)
		if button != null:
			button.mouse_entered.connect(_hover)
			button.mouse_exited.connect(_refresh)
			button.focus_entered.connect(_refresh)
			button.focus_exited.connect(_refresh)
			button.button_down.connect(_refresh)
			button.button_up.connect(_refresh)

	func _hover() -> void:
		if not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus()
		_refresh()

	func _refresh() -> void:
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		var target: float = 1.0 if button.has_focus() or button.is_hovered() else 0.0
		light = move_toward(light, target, delta * 7.5)
		queue_redraw()
		if light == target:
			set_process(false)

	static func gem(canvas: CanvasItem, at: Vector2, width: float, height: float, color: Color) -> void:
		canvas.draw_colored_polygon(PackedVector2Array([
			at + Vector2.UP * height, at + Vector2.RIGHT * width,
			at + Vector2.DOWN * height, at + Vector2.LEFT * width,
		]), color)

	static func sprig(canvas: CanvasItem, origin: Vector2, side: float, length: float, tint: Color) -> void:
		var axis: Vector2 = Vector2.RIGHT * side
		var tip: Vector2 = origin + axis * length
		canvas.draw_line(origin, tip, Color(tint, tint.a * 0.65), 1.0, true)
		for index: int in 3:
			var base: Vector2 = origin + axis * (length * (0.12 + index * 0.19))
			var up: Vector2 = Vector2.UP if index % 2 == 0 else Vector2.DOWN
			var reach: float = minf(1.0, length / 58.0) * (9.0 - index * 1.7)
			canvas.draw_colored_polygon(PackedVector2Array([
				base, base + axis * reach * 0.9 + up * reach * 0.28,
				base + axis * reach * 1.48 + up * reach, base + axis * reach * 0.34 + up * reach * 0.32,
			]), tint)
		gem(canvas, tip, 2.8, 2.8, tint)

	static func path(box: Rect2, cut: float) -> PackedVector2Array:
		var lo: Vector2 = box.position
		var hi: Vector2 = box.end
		return PackedVector2Array([
			Vector2(lo.x + cut, lo.y), Vector2(hi.x - cut, lo.y),
			Vector2(hi.x, lo.y + cut), Vector2(hi.x, hi.y - cut),
			Vector2(hi.x - cut, hi.y), Vector2(lo.x + cut, hi.y),
			Vector2(lo.x, hi.y - cut), Vector2(lo.x, lo.y + cut),
		])

	func _draw() -> void:
		var box: Rect2 = Rect2(-padding, size + padding * 2.0).grow(-0.75)
		if box.size.x < 12.0 or box.size.y < 12.0:
			return
		var framed: bool = finish in [Finish.PANEL, Finish.CARD, Finish.PORTRAIT]
		var live: float = maxf(light, 0.72 if selected else 0.0)
		var down: bool = button != null and button.button_pressed
		var cut: float = minf(13.0 if framed else 7.0, minf(box.size.x, box.size.y) * 0.16)
		var rim: Color = Color("#815b43").lerp(accent, live * 0.90)
		var top: Color = Color("#2a1c20")
		var base: Color = Color("#100f14")
		match finish:
			Finish.PRIMARY:
				top = Color("#6a2330")
				base = Color("#36121c")
				rim = Color("#bb7254").lerp(accent, live)
			Finish.CARD:
				top = Color("#231a22").lerp(accent, 0.065)
				base = Color("#121118")
			Finish.PANEL:
				rim = Color("#a27c54")
				top = Color("#241b1e", 0.99)
				base = Color("#100f14", 0.98)
			Finish.ROW:
				top = Color("#231d23")
				rim = Color("#64473b").lerp(accent, live)
			Finish.GLASS:
				top = Color("#16151be8")
				base = Color("#0c0c13dc")
			Finish.PORTRAIT:
				top = Color("#201c22")
		var shape: PackedVector2Array = path(box, cut)
		if framed or finish == Finish.PRIMARY:
			draw_colored_polygon(path(Rect2(box.position + Vector2(0, 3), box.size).grow(2), cut + 1.0), Color("#05040982"))
		top = top.lerp(accent, live * 0.12).darkened(0.18 if down else 0.0)
		base = base.lerp(accent, live * 0.045)
		draw_polygon(shape, PackedColorArray([top, top, top, base, base, base, base, top]))
		shape.append(shape[0])
		draw_polyline(shape, Color("#0c080afa"), 2.8, true)
		draw_polyline(shape, rim, 1.0 + live * 0.6, true)
		var c: Vector2 = box.get_center()
		if framed or finish == Finish.PRIMARY or live > 0.0:
			var inset: PackedVector2Array = path(box.grow(-3.3), maxf(2.0, cut - 1.6))
			inset.append(inset[0])
			draw_polyline(inset, Color(rim, 0.31 + live * 0.19), 0.85, true)
		if framed:
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p: Vector2 = c + corner * box.size * 0.5
				var x: Vector2 = Vector2(-corner.x, 0)
				var y: Vector2 = Vector2(0, -corner.y)
				var trim: Color = rim.lerp(GOLD, 0.5)
				var length: float = minf(43.0, box.size.y * 0.30)
				draw_polyline(PackedVector2Array([p + x * length + y * 3, p + x * 17 + y * 6, p + x * 6 + y * 17, p + x * 3 + y * length]), trim, 1.15, true)
				gem(self, p + (x + y) * 8.5, 2.8, 2.8, trim)
		if finish in [Finish.PRIMARY, Finish.ACTION] and box.size.x > 98.0:
			for sign_x: float in [-1.0, 1.0]:
				var pin: Vector2 = c + Vector2.RIGHT * sign_x * (box.size.x * 0.5 - 16.0 - live * 2.0)
				gem(self, pin, 3.2, 4.8, rim)
				gem(self, pin, 1.2, 2.4, IVORY if live > 0.5 else base)
		if framed or finish == Finish.PRIMARY:
			var pin: Vector2 = c - Vector2.DOWN * (box.size.y * 0.5 - 3.4)
			var span: float = minf(46.0, box.size.x * 0.21)
			draw_line(pin - Vector2.RIGHT * span, pin + Vector2.RIGHT * span, Color(rim, 0.8), 1.1, true)
			gem(self, pin, 5.2, 4.0, rim)
			gem(self, pin, 2.3, 2.1, GOLD.lightened(0.28))


static func display_font() -> Font:
	if heading == null:
		heading = FontVariation.new()
		heading.base_font = FONT
		heading.variation_opentype = {"wght": 620.0}
	return heading


static func panel(minimum: Vector2, padding: Vector2 = Vector2(24, 20), finish: Finish = Finish.PANEL) -> PanelContainer:
	var node: PanelContainer = PanelContainer.new()
	node.custom_minimum_size = minimum
	var space: StyleBoxEmpty = StyleBoxEmpty.new()
	space.content_margin_left = padding.x
	space.content_margin_right = padding.x
	space.content_margin_top = padding.y
	space.content_margin_bottom = padding.y
	node.add_theme_stylebox_override("panel", space)
	var skin: Inlay = Inlay.new()
	skin.padding = padding
	skin.finish = finish
	skin.accent = GOLD
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(skin)
	return node


static func dress(button: Button, finish: Finish = Finish.ACTION, accent: Color = GOLD, selected: bool = false) -> Inlay:
	var blank: StyleBoxEmpty = StyleBoxEmpty.new()
	if finish in [Finish.PRIMARY, Finish.ACTION]:
		blank.content_margin_left = 32
		blank.content_margin_right = 32
		blank.content_margin_top = 4
		blank.content_margin_bottom = 4
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, blank)
	button.add_theme_font_override("font", display_font())
	button.add_theme_font_size_override("font_size", 22 if finish == Finish.PRIMARY else 20)
	button.add_theme_color_override("font_color", IVORY)
	button.add_theme_color_override("font_hover_color", Color("#fff1c8"))
	button.add_theme_color_override("font_focus_color", Color("#fff1c8"))
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_outline_color", Color("#100b0b"))
	button.add_theme_constant_override("outline_size", 3)
	var skin: Inlay = Inlay.new()
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin.show_behind_parent = true
	skin.button = button
	skin.finish = finish
	skin.accent = accent
	skin.selected = selected
	button.add_child(skin)
	skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return skin


static func label(parent: Control, copy: String, pixels: int, color: Color = IVORY, strong: bool = false, centered: bool = false) -> Label:
	var node: Label = Label.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", display_font() if strong else FONT)
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_size_override("font_size", pixels)
	node.add_theme_constant_override("line_spacing", -2)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.text = copy
	parent.add_child(node)
	return node


static func row(parent: Control, gap: int = 12) -> HBoxContainer:
	var node: HBoxContainer = HBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func column(parent: Control, gap: int = 6) -> VBoxContainer:
	var node: VBoxContainer = VBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func rule(parent: Control, tint: Color = BRASS) -> void:
	var mark: Control = Control.new()
	mark.custom_minimum_size.y = 10.0
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(mark)
	mark.draw.connect(func() -> void:
		var at: Vector2 = mark.size * 0.5
		mark.draw_line(Vector2(0, at.y), Vector2(mark.size.x, at.y), Color(tint, 0.61))
		Inlay.gem(mark, at, 4.2, 3.2, tint)
	)


static func cover(child: Control, padding: Vector2) -> void:
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	child.offset_left = padding.x
	child.offset_top = padding.y
	child.offset_right = -padding.x
	child.offset_bottom = -padding.y


static func title_trim(node: Label) -> void:
	var font: Font = node.get_theme_font("font")
	var pixels: int = node.get_theme_font_size("font_size")
	var width: float = font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, pixels).x
	var span: float = minf(96.0, (node.size.x - width) * 0.5 - 28.0)
	if span >= 32.0:
		for side: float in [-1.0, 1.0]:
			var edge: Vector2 = node.size * 0.5 + Vector2(side * (width * 0.5 + 21.0), 3.0)
			Inlay.gem(node, edge, 3.3, 5.0, GOLD)
			Inlay.sprig(node, edge, side, span, BRASS)


static func scroll_style(scroll: ScrollContainer) -> void:
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color("#100e1499")
	track.set_content_margin_all(4.0)
	bar.add_theme_stylebox_override("scroll", track)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb: StyleBoxFlat = StyleBoxFlat.new()
		thumb.bg_color = BRASS if state == "grabber" else GOLD
		thumb.set_border_width_all(1)
		thumb.border_color = Color("#2e1b14")
		thumb.set_corner_radius_all(2)
		bar.add_theme_stylebox_override(state, thumb)
