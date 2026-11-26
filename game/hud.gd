extends Control

signal choice_selected(index: int)

const Heroes = preload("res://game/heroes.gd")
const GOLD := Color("#e8c48b")
const PAPER := Color("#f4e8d8")
const MUTED := Color("#b8b2c3")
const HEALTH := Color("#dc617b")
const EXPERIENCE := Color("#75dfca")

class Meter extends Control:
	var tint: Color
	var target := 0.0
	var shown := 0.0
	var trail := 0.0
	var trail_delay := 0.0

	func set_fill(fraction: float, snap: bool = false) -> void:
		fraction = clampf(fraction, 0.0, 1.0)
		if fraction < target:
			trail_delay = 0.30
		target = fraction
		if snap:
			shown = target
			trail = target
			trail_delay = 0.0
			queue_redraw()

	func _process(delta: float) -> void:
		if shown == target and trail == target:
			return
		shown = move_toward(shown, target, delta * 2.8)
		trail_delay = maxf(0.0, trail_delay - delta)
		if shown > trail:
			trail = shown
		elif trail_delay <= 0.0:
			trail = move_toward(trail, shown, delta * 0.75)
		queue_redraw()

	func _draw() -> void:
		var track := Rect2(Vector2.ZERO, size)
		draw_rect(track, Color("#0e111b"))
		draw_rect(track.grow(1.0), Color("#514455"), false, 1.0)
		if trail > shown:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * trail, size.y)), tint.darkened(0.54))
		if shown > 0.0:
			var span := size.x * shown
			draw_rect(Rect2(Vector2.ZERO, Vector2(span, size.y)), tint.darkened(0.28))
			draw_rect(Rect2(Vector2.ZERO, Vector2(span, 3)), tint)
			draw_line(Vector2(span, 0), Vector2(span, size.y), tint.lightened(0.33), 2.0)
		for index in range(1, 4):
			var x := size.x * index / 4.0
			draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(0.05, 0.05, 0.08, 0.40))


var status := Control.new()
var hero_name := Label.new()
var health_text := Label.new()
var xp_text := Label.new()
var level_text := Label.new()
var skill_text := Label.new()
var build_text := Label.new()
var objective_text := Label.new()
var time_text := Label.new()
var message := Label.new()
var health_bar := Meter.new()
var xp_bar := Meter.new()
var last_level := 0
var overlay := ColorRect.new()
var menu := VBoxContainer.new()
var title := Label.new()
var subtitle := Label.new()
var options_row := HBoxContainer.new()
var results_panel := PanelContainer.new()
var results_grid := GridContainer.new()
var buttons: Array[Button] = []


func _ready() -> void:
	add_child(status)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := ColorRect.new()
	background.color = Color("#151621")
	background.size = Vector2(1280, 92)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(background)
	var edge := ColorRect.new()
	edge.color = GOLD.darkened(0.52)
	edge.position.y = 91
	edge.size = Vector2(1280, 1)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(edge)
	_place_label(hero_name, Rect2(34, 9, 155, 26), 19, PAPER)
	_place_label(health_text, Rect2(184, 11, 146, 25), 16, HEALTH, HORIZONTAL_ALIGNMENT_RIGHT)
	_place_meter(health_bar, Vector2(34, 39), HEALTH)
	_place_label(skill_text, Rect2(34, 54, 335, 27), 15, GOLD)
	_place_label(objective_text, Rect2(354, 7, 572, 22), 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(time_text, Rect2(354, 25, 572, 39), 27, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(message, Rect2(354, 60, 572, 26), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(level_text, Rect2(950, 9, 125, 26), 19, PAPER)
	_place_label(xp_text, Rect2(1071, 11, 175, 25), 16, EXPERIENCE, HORIZONTAL_ALIGNMENT_RIGHT)
	_place_meter(xp_bar, Vector2(950, 39), EXPERIENCE)
	_place_label(build_text, Rect2(920, 54, 326, 27), 15, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	status.hide()

	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.036, 0.038, 0.063, 0.94)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(menu)
	menu.custom_minimum_size.x = 496
	menu.add_theme_constant_override("separation", 14)
	for label in [title, subtitle]:
		menu.add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 43)
	title.add_theme_color_override("font_color", GOLD)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", MUTED)
	menu.add_child(options_row)
	options_row.alignment = BoxContainer.ALIGNMENT_CENTER
	options_row.add_theme_constant_override("separation", 16)
	menu.add_child(results_panel)
	results_panel.add_theme_stylebox_override("panel", _button_style(Color("#191b29"), GOLD.darkened(0.58), 1))
	results_panel.add_child(results_grid)
	results_grid.columns = 2
	results_grid.add_theme_constant_override("h_separation", 38)
	results_grid.add_theme_constant_override("v_separation", 16)
	results_panel.hide()
	overlay.hide()


func update_player(data: Heroes.Profile, health: float, max_health: float, level: int, xp: int, xp_goal: int, dash_cooldown: float, snap: bool, active_skill: String) -> void:
	status.show()
	hero_name.text = data.name
	hero_name.add_theme_color_override("font_color", data.color)
	health_text.text = "%d / %d HP" % [ceili(health), ceili(max_health)]
	health_bar.set_fill(health / max_health, snap)
	level_text.text = "Уровень %d" % level
	xp_text.text = "Максимум" if xp_goal == 0 else "%d / %d XP" % [mini(xp, xp_goal), xp_goal]
	xp_bar.set_fill(1.0 if xp_goal == 0 else float(xp) / xp_goal, snap or level != last_level)
	last_level = level
	var skill_status := "готов" if dash_cooldown <= 0.0 else "%.1f с" % dash_cooldown
	skill_text.text = "Пробел   %s  ·  %s" % [active_skill, skill_status]
	skill_text.add_theme_color_override("font_color", GOLD if dash_cooldown <= 0.0 else MUTED)


func update_run(seconds: int, objective: String, notice: String, build: String) -> void:
	time_text.text = _format_time(seconds)
	objective_text.text = objective
	message.text = notice
	build_text.text = build


func show_hero_selection(heroes: Array[Heroes.Profile]) -> void:
	_clear_options()
	title.text = "Project Bramble"
	subtitle.text = "Выбери героя"
	options_row.show()
	for index in heroes.size():
		var data: Heroes.Profile = heroes[index]
		var button := _new_button(index, "", data.color)
		button.custom_minimum_size = Vector2(340, 424)
		options_row.add_child(button)
		var card := VBoxContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_constant_override("separation", 6)
		button.add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.offset_left = 22
		card.offset_right = -22
		card.offset_top = 19
		card.offset_bottom = -19
		_add_hero_header(card, data)
		_card_label(card, "Автоатака   ·   " + data.attack, 16, PAPER, true)
		_card_label(card, data.attack_description, 15, MUTED, true).custom_minimum_size.y = 68
		_card_label(card, "Пробел   ·   %s   ·   %s с" % [data.skill, data.cooldown], 16, PAPER, true)
		_card_label(card, data.skill_description, 15, MUTED, true).custom_minimum_size.y = 68
		_card_label(card, "Печать Возвышения", 16, data.color)
		_card_label(card, data.seal, 15, MUTED, true)
	_open_options()


func _add_hero_header(card: VBoxContainer, data: Heroes.Profile) -> void:
	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 104
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(header)

	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(identity)
	_card_label(identity, data.name, 30, data.color)
	_card_label(identity, "%s   ·   %d HP" % [data.role, data.health], 16, MUTED)

	var texture: Texture2D = data.preview
	if texture != null:
		var preview := TextureRect.new()
		preview.texture = texture
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size.x = 116
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(preview)


func show_results(won: bool, reason: String, hero: String, specialization: String, elapsed: int, reached: String) -> void:
	_clear_options()
	options_row.hide()
	title.text = "Победа" if won else "Поражение"
	title.add_theme_color_override("font_color", GOLD if won else HEALTH)
	subtitle.text = reason
	for child in results_grid.get_children():
		results_grid.remove_child(child)
		child.queue_free()
	_result_stat("Герой", hero)
	_result_stat("Специализация", specialization)
	_result_stat("Время забега", _format_time(elapsed))
	_result_stat("Сильвария", reached)
	results_panel.show()
	menu.add_child(_new_button(0, "Сыграть снова", GOLD))
	_open_options()


func _result_stat(caption: String, value: String) -> void:
	var stat := VBoxContainer.new()
	stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat.add_theme_constant_override("separation", 2)
	results_grid.add_child(stat)
	_card_label(stat, caption, 15, MUTED)
	_card_label(stat, value, 21, PAPER)


func _format_time(seconds: int) -> String:
	return "%02d:%02d" % [int(seconds / 60.0), seconds % 60]


func show_menu(caption: String, description: String, options: Array[String], icons: Array[int] = []) -> void:
	_clear_options()
	title.text = caption
	subtitle.text = description
	options_row.hide()
	for index in options.size():
		var button: Button = _new_button(index, options[index], GOLD)
		if index < icons.size() and icons[index] >= 0:
			var atlas: Texture2D = preload("res://art/skill-icons-atlas.png")
			var tile: Vector2i = atlas.get_size() / 4
			var icon: AtlasTexture = AtlasTexture.new()
			icon.atlas = atlas
			icon.region = Rect2(Vector2i(icons[index] % 4, floori(icons[index] / 4.0)) * tile, tile)
			icon.filter_clip = true
			button.icon = icon
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 52)
			button.add_theme_constant_override("h_separation", 14)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.custom_minimum_size.y = 76
		menu.add_child(button)
	_open_options()


func _place_label(label: Label, area: Rect2, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = alignment
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	status.add_child(label)


func _place_meter(meter: Meter, origin: Vector2, color: Color) -> void:
	meter.tint = color
	meter.position = origin
	meter.size = Vector2(296, 13)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(meter)


func _card_label(parent: VBoxContainer, value: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _clear_options() -> void:
	results_panel.hide()
	title.add_theme_color_override("font_color", GOLD)
	for button in buttons:
		button.get_parent().remove_child(button)
		button.queue_free()
	buttons.clear()


func _new_button(index: int, caption: String, accent: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 58
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _button_style(Color("#191b29"), accent.darkened(0.58), 1))
	button.add_theme_stylebox_override("hover", _button_style(Color("#252637"), accent, 2))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#13141e"), accent, 2))
	var focus := _button_style(Color.TRANSPARENT, accent, 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(choice_selected.emit.bind(index))
	buttons.append(button)
	return button


func _button_style(background: Color, border: Color, width: int) -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = background
	frame.border_color = border
	frame.set_border_width_all(width)
	frame.set_corner_radius_all(8)
	frame.content_margin_top = 9
	frame.content_margin_bottom = 9
	frame.content_margin_left = 24
	frame.content_margin_right = 24
	return frame


func _open_options() -> void:
	overlay.show()
	if not buttons.is_empty():
		buttons[0].grab_focus()
