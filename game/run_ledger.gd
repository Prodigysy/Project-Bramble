extends RefCounted

const Thorns = preload("res://game/thorn_ui.gd")
const Sigils = preload("res://game/root_sigils.gd")
const History = preload("res://game/run_history.gd")


class DamageMeter extends Control:
	var fraction: float
	var tint: Color

	func _draw() -> void:
		var width: float = size.x * fraction
		draw_rect(Rect2(0, 0, size.x, 5), Color("#483137"))
		if width > 0.0:
			draw_rect(Rect2(0, 0, width, 5), tint.darkened(0.35))
			draw_rect(Rect2(0, 0, width, 2.5), tint)
			draw_rect(Rect2(maxf(0.0, width - 2), 0, 2, 5), tint.lightened(0.38))


static func duration(seconds: int) -> String:
	return "%02d:%02d" % [int(seconds / 60.0), seconds % 60]


static func number(value: float) -> String:
	var raw: String = str(roundi(value))
	var pos: int = raw.length() - 3
	while pos > 0:
		raw = raw.insert(pos, " ")
		pos -= 3
	return raw


static func portrait(parent: Control, texture: Texture2D, pixels: int) -> void:
	if texture == null:
		return
	var frame: PanelContainer = PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(pixels, pixels)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var edge: StyleBoxFlat = StyleBoxFlat.new()
	edge.bg_color = Color("#18141b")
	edge.border_color = Thorns.BRASS
	edge.set_border_width_all(1)
	edge.set_content_margin_all(3.0)
	frame.add_theme_stylebox_override("panel", edge)
	parent.add_child(frame)
	var face: TextureRect = TextureRect.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture = texture
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.clip_contents = true
	frame.add_child(face)


static func hero(parent: Control, texture: Texture2D, name: String, specialty: String, meta: String) -> void:
	var head: HBoxContainer = Thorns.row(parent, 15)
	portrait(head, texture, 90)
	var info: VBoxContainer = Thorns.column(head, 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Thorns.label(info, name, 29, Thorns.IVORY, true)
	var summary: Label = Thorns.label(info, specialty, 18, Thorns.GOLD)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Thorns.label(info, meta, 16, Thorns.PALE)


static func rewards(parent: Control, amount: Vector2i, banked: bool) -> void:
	var row: HBoxContainer = Thorns.row(parent, 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in 2:
		var pair: HBoxContainer = Thorns.row(row, 6)
		var token: Control = Control.new()
		token.mouse_filter = Control.MOUSE_FILTER_IGNORE
		token.custom_minimum_size = Vector2(26.0, 32.0)
		pair.add_child(token)
		var tint: Color = Thorns.GOLD if i == 0 else Thorns.ROSE
		var mark: int = Sigils.RESIN if i == 0 else Sigils.HEART
		token.draw.connect(func() -> void: Sigils.draw(token, mark, token.size * 0.5, 0.78, tint))
		Thorns.label(pair, "Смола" if i == 0 else "Сердца", 17, Thorns.PALE)
		Thorns.label(pair, ("+" if banked else "") + str(amount[i]), 21, tint, true)


static func _scroll(parent: Control) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.follow_focus = true
	Thorns.scroll_style(scroll)
	parent.add_child(scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 9)
	scroll.add_child(margin)
	return Thorns.column(margin, 6)


static func build(parent: Control, lines: PackedStringArray) -> void:
	var list: VBoxContainer = _scroll(parent)
	if lines.is_empty():
		Thorns.label(list, "Навыки ещё не выбраны", 17, Thorns.PALE)
	for entry: String in lines:
		var parts: PackedStringArray = entry.split("\n", false, 1)
		if parts.is_empty():
			continue
		var item: HBoxContainer = Thorns.row(list, 8)
		var pin: Control = Control.new()
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin.custom_minimum_size.x = 9.0
		item.add_child(pin)
		pin.draw.connect(func() -> void: Thorns.Inlay.gem(pin, Vector2(4, 12), 3.2, 4.2, Thorns.BRASS))
		var content: VBoxContainer = Thorns.column(item, 2)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line: Label = Thorns.label(content, parts[0], 17, Thorns.GOLD if parts.size() > 1 else Thorns.IVORY)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if parts.size() > 1:
			var note: Label = Thorns.label(content, parts[1], 16, Thorns.PALE)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func results(parent: Control, run: History.Record, face: Texture2D) -> void:
	var columns: HBoxContainer = Thorns.row(parent, 18)
	var hero_panel: PanelContainer = Thorns.panel(Vector2(448, 460))
	columns.add_child(hero_panel)
	var card: VBoxContainer = Thorns.column(hero_panel, 7)
	hero(card, face, run.hero, run.specialization, run.reached + "   ·   " + duration(run.elapsed))
	Thorns.rule(card)
	rewards(card, run.reward, true)
	if run.reward_pending:
		Thorns.label(card, "Часть награды не сохранена", 16, Thorns.ROSE, false, true)
	Thorns.rule(card)
	Thorns.label(card, "Билд в конце забега", 21, Thorns.GOLD, true)
	build(card, run.build)
	var report: PanelContainer = Thorns.panel(Vector2(553, 460))
	columns.add_child(report)
	var stats: VBoxContainer = Thorns.column(report, 8)
	var names: Array[String] = []
	var sum: float = 0.0
	for key: String in run.damage:
		if run.damage[key] > 0.0:
			sum += run.damage[key]
			names.append(key)
	names.sort_custom(func(a: String, b: String) -> bool: return run.damage[a] > run.damage[b])
	var header: HBoxContainer = Thorns.row(stats)
	Thorns.label(header, "Урон по навыкам", 24, Thorns.IVORY, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Thorns.label(header, number(sum), 25, Thorns.GOLD, true)
	Thorns.rule(stats)
	var items: VBoxContainer = _scroll(stats)
	if names.is_empty():
		Thorns.label(items, "Враги не получили урона", 18, Thorns.PALE, false, true)
	for i: int in names.size():
		var key: String = names[i]
		var power: float = run.damage[key]
		var tint: Color = Thorns.GOLD if i == 0 else (Thorns.JADE if i == 1 else Color("#b78974"))
		var group: VBoxContainer = Thorns.column(items, 3)
		var row: HBoxContainer = Thorns.row(group, 10)
		var skill: Label = Thorns.label(row, key, 18, Thorns.IVORY, i == 0)
		skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Thorns.label(row, number(power), 18, Thorns.IVORY, true)
		var rate: Label = Thorns.label(row, "%.1f%%" % (100.0 * power / sum), 16, tint.lightened(0.18))
		rate.text = rate.text.replace(".", ",")
		rate.custom_minimum_size.x = 60.0
		rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var bar: DamageMeter = DamageMeter.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size.y = 7
		bar.fraction = power / sum
		bar.tint = tint
		group.add_child(bar)
	Thorns.label(stats, "Доля от фактически нанесённого урона", 15, Thorns.PALE)


static func history_entry(button: Button, run: History.Record, face: Texture2D) -> void:
	var verdict: String = "Победа" if run.won else "Поражение"
	var tint: Color = Thorns.JADE if run.won else Thorns.ROSE
	var date: String = run.date.left(16)
	if date.length() >= 16 and date[4] == "-" and date[7] == "-":
		date = "%s.%s.%s   %s" % [date.substr(8, 2), date.substr(5, 2), date.left(4), date.right(5)]
	button.accessibility_name = "%s. %s. %s. %s. %s" % [run.hero, verdict, run.reached, duration(run.elapsed), date]
	button.custom_minimum_size = Vector2(930, 83)
	Thorns.dress(button, Thorns.Finish.ROW, Thorns.GOLD)
	var row: HBoxContainer = Thorns.row(button, 17)
	Thorns.cover(row, Vector2(18, 8))
	portrait(row, face, 61)
	var identity: VBoxContainer = Thorns.column(row, 0)
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Thorns.label(identity, run.hero, 23, Thorns.IVORY, true)
	var detail: Label = Thorns.label(identity, run.specialization, 16, Thorns.PALE)
	detail.clip_text = true
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Thorns.label(row, verdict, 20, tint, true).custom_minimum_size.x = 125
	var stage: VBoxContainer = Thorns.column(row, 0)
	stage.custom_minimum_size.x = 202
	stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Thorns.label(stage, run.reached, 18)
	Thorns.label(stage, date, 15, Thorns.PALE)
	Thorns.label(row, duration(run.elapsed), 21, Thorns.GOLD, true).custom_minimum_size.x = 64
	Thorns.label(row, "›", 30, Thorns.GOLD, true)
