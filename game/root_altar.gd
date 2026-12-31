extends Control

signal closed
signal evidence_requested

const Profile = preload("res://game/root_profile.gd")
const Sigils = preload("res://game/root_sigils.gd")
const FONT: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const SHEET: Vector2 = Vector2(1280.0, 720.0)
const PAPER: Color = Color("#f0e2c6")
const GOLD: Color = Color("#e5b878")
const RULE: Color = Color("#73543c")
const MINT: Color = Color("#92dab9")
const MUTED: Color = Color("#b2aba2")
const ROSE: Color = Color("#ed9292")

var profile: Profile
var selected: int = 0
var sheet: Control = Control.new()
var cards: Array[Button] = []
var purchase: Button
var description: Label
var feedback: Label
var evidence: Button
var back: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.size = SHEET
	add_child(sheet)
	sheet.draw.connect(_draw_panel)
	resized.connect(_fit)
	_fit()
	for i: int in Profile.NAMES.size():
		var card: Button = Button.new()
		card.position = Vector2(99.0 + (i % 3) * 226.0, 161.0 + floorf(float(i) / 3.0) * 105.0)
		card.size = Vector2(216.0, 95.0)
		card.flat = true
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		card.draw.connect(_draw_card.bind(card, i))
		card.pressed.connect(_select.bind(i))
		card.focus_entered.connect(_select.bind(i))
		card.mouse_entered.connect(card.queue_redraw)
		card.mouse_exited.connect(card.queue_redraw)
		sheet.add_child(card)
		cards.append(card)
	description = _label(Rect2(809, 320, 355, 78), 18, PAPER)
	feedback = _label(Rect2(805, 524, 363, 42), 16, MUTED)
	purchase = _button("Улучшить", Rect2(825, 474, 323, 47), true)
	purchase.pressed.connect(_buy)
	evidence = _button("Улики", Rect2(800, 604, 150, 48))
	evidence.pressed.connect(evidence_requested.emit)
	back = _button("В Убежище", Rect2(964, 604, 205, 48))
	back.pressed.connect(closed.emit)


func open(state: Profile) -> void:
	profile = state
	show()
	_select(selected)
	cards[selected].grab_focus()


func _fit() -> void:
	var ratio: float = minf(size.x / SHEET.x, size.y / SHEET.y)
	sheet.scale = Vector2.ONE * ratio
	sheet.position = (size - SHEET * ratio) * 0.5


func _button(title: String, bounds: Rect2, primary: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = title
	button.position = bounds.position
	button.size = bounds.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_disabled_color", MUTED)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("#275142") if primary else Color("#211b1d")
		style.border_color = MINT if primary else RULE
		if state == "disabled":
			style.bg_color = Color("#1b1d20")
			style.border_color = Color("#484442")
		elif state == "focus":
			style.draw_center = false
			style.border_color = PAPER
		elif state != "normal":
			style.bg_color = style.bg_color.lightened(0.10)
			style.border_color = GOLD
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override(state, style)
	sheet.add_child(button)
	return button


func _label(bounds: Rect2, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sheet.add_child(label)
	return label


func _select(kind: int) -> void:
	if profile == null:
		return
	selected = kind
	description.text = Profile.DESCRIPTIONS[kind]
	var rank: int = profile.ranks[kind]
	var cost: Vector2i = profile.price(kind)
	purchase.disabled = not profile.available(kind)
	purchase.text = "Улучшить до ранга %d" % (rank + 1)
	if profile.locked:
		purchase.text = "Покупки недоступны"
		feedback.text = profile.problem
	elif rank >= Profile.MAX_RANK[kind]:
		purchase.text = "Максимальный ранг"
		feedback.text = "Все ранги открыты"
	elif purchase.disabled:
		var needed: PackedStringArray = []
		if cost.x > profile.resin:
			needed.append("смола ×%d" % (cost.x - profile.resin))
		if cost.y > profile.hearts:
			needed.append("сердца ×%d" % (cost.y - profile.hearts))
		feedback.text = "Не хватает · " + "   ".join(needed)
	else:
		feedback.text = "Останется · смола %d   сердца %d" % [profile.resin - cost.x, profile.hearts - cost.y]
	sheet.queue_redraw()
	for card: Button in cards:
		card.queue_redraw()


func _buy() -> void:
	if not profile.available(selected):
		return
	if not profile.buy(selected):
		feedback.text = profile.problem
		return
	_select(selected)
	cards[selected].grab_focus()
	feedback.text = "Ранг %d открыт · смола %d   сердца %d" % [profile.ranks[selected], profile.resin, profile.hearts]


func _draw_panel() -> void:
	if profile == null:
		return
	sheet.draw_rect(Rect2(Vector2.ZERO, SHEET), Color("#050a10b2"))
	sheet.draw_rect(Rect2(70, 38, 1140, 643), Color("#101619fa"))
	sheet.draw_rect(Rect2(70, 38, 1140, 643), RULE, false, 2.0)
	sheet.draw_rect(Rect2(77, 45, 1126, 629), Color(RULE, 0.75), false, 1.0)
	for y: float in [144.0, 587.0]:
		sheet.draw_line(Vector2(100, y), Vector2(1180, y), RULE, 1.0)
		_diamond(sheet, Vector2(640, y), 5.0, GOLD)
	for x: float in [77.0, 1203.0]:
		for y: float in [45.0, 674.0]:
			var corner: Vector2 = Vector2(x, y)
			var inward: Vector2 = Vector2(1.0 if x < 640.0 else -1.0, 1.0 if y < 360.0 else -1.0)
			sheet.draw_polyline(PackedVector2Array([corner + Vector2(42,0) * inward, corner + Vector2(15,4) * inward, corner + Vector2(4,15) * inward, corner + Vector2(0,42) * inward]), GOLD, 1.5, true)
			_diamond(sheet, corner, 6.0, GOLD)
	sheet.draw_string(FONT, Vector2(104, 100), "Алтарь Корней", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 41, PAPER)
	sheet.draw_string(FONT, Vector2(105, 126), "Улучшения действуют со следующего выхода", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, MUTED)
	_wallet(Vector2(743, 96), Sigils.RESIN, "Янтарная смола", profile.resin, GOLD)
	_wallet(Vector2(987, 96), Sigils.HEART, "Сердца Древа", profile.hearts, ROSE)
	sheet.draw_string(FONT, Vector2(105, 622), "Смола — за первых пять рогачей и лоз, испытания и боссов.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, PAPER)
	sheet.draw_string(FONT, Vector2(105, 646), "Сердца Древа — за мини-боссов и боссов. При поражении добыча остаётся.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, MUTED)
	var rank: int = profile.ranks[selected]
	var limit: int = Profile.MAX_RANK[selected]
	var center: Vector2 = Vector2(986, 225)
	sheet.draw_rect(Rect2(788, 161, 397, 410), Color("#182426"))
	sheet.draw_rect(Rect2(788, 161, 397, 410), RULE, false, 1.0)
	for i: int in 10:
		sheet.draw_circle(center, 52.0 - 4.0 * i, Color(GOLD, 0.014), true, -1.0, true)
	sheet.draw_circle(center, 42.0, RULE, false, 1.5, true)
	for i: int in 4:
		_diamond(sheet, center + Vector2.from_angle(PI * 0.5 * i) * 42.0, 4.0, GOLD)
	Sigils.draw(sheet, selected, center, 1.66, GOLD)
	_line(Profile.NAMES[selected], 294, 27, PAPER)
	_line("Ранг %d из %d" % [rank, limit], 316, 16, GOLD)
	var amount: String = Profile.value_text(selected, rank)
	if rank < limit:
		var cost: Vector2i = profile.price(selected)
		amount += "   →   " + Profile.value_text(selected, rank + 1)
		_line("Смола %d   ·   Сердца %d" % [cost.x, cost.y], 455, 19, GOLD)
	_line(amount, 419, 19, MINT)


func _line(value: String, y: float, font_size: int, color: Color) -> void:
	sheet.draw_string(FONT, Vector2(795, y), value, HORIZONTAL_ALIGNMENT_CENTER, 382.0, font_size, color)


func _wallet(point: Vector2, symbol: int, name_text: String, amount: int, color: Color) -> void:
	Sigils.draw(sheet, symbol, point, 1.12, color)
	sheet.draw_string(FONT, point + Vector2(32,-5), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, MUTED)
	sheet.draw_string(FONT, point + Vector2(32,23), str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 26, color)


func _draw_card(card: Button, kind: int) -> void:
	if profile == null:
		return
	var current: bool = kind == selected
	var rank: int = profile.ranks[kind]
	var edge: Color = GOLD if current else (MINT if rank > 0 else RULE)
	var tint: Color = Color("#33302a") if current else Color("#192023")
	var fill: Color = tint.lightened(0.07) if card.is_hovered() else tint
	var bounds: Rect2 = Rect2(Vector2.ZERO, card.size)
	card.draw_rect(bounds, fill)
	card.draw_rect(bounds, edge, false, 2.0 if current else 1.0)
	if current:
		card.draw_rect(bounds.grow(-5.0), Color(GOLD,0.42), false, 1.0)
	var center: Vector2 = Vector2(36, 46)
	card.draw_circle(center, 23.0, Color("#10171c"), true, -1.0, true)
	card.draw_circle(center, 23.0, edge, false, 1.0, true)
	Sigils.draw(card, kind, center, 1.0, GOLD if rank == 0 else MINT)
	card.draw_string(FONT, Vector2(69, 41), Profile.NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, 142.0, 18, PAPER)
	for i: int in Profile.MAX_RANK[kind]:
		var spot: Vector2 = Vector2(76.0 + i * 18.0, 62.0)
		_diamond(card, spot, 5.5, MINT if i < rank else RULE)
		if i >= rank:
			_diamond(card, spot, 3.5, fill)
	if profile.available(kind):
		_diamond(card, Vector2(193, 64), 7.0, MINT)
		_diamond(card, Vector2(193, 64), 4.0, fill)
		_diamond(card, Vector2(193, 64), 2.0, MINT)


static func _diamond(canvas: Control, center: Vector2, radius: float, tint: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([center + Vector2.LEFT * radius, center + Vector2.UP * radius, center + Vector2.RIGHT * radius, center + Vector2.DOWN * radius]), tint)
