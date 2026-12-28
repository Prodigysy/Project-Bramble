extends HBoxContainer

const Build = preload("res://game/class_build.gd")
const Thorns = preload("res://game/thorn_ui.gd")

var branches: Array[Build.Branch]
var selected: Array[int] = [0, 1]
var cards: Array[Thorns.Inlay] = []
var recipes: Array[Thorns.Inlay] = []
var links: Control = Control.new()
var preview: VBoxContainer
var scroll: ScrollContainer = ScrollContainer.new()
var accent: Color


func setup(hero: int, tint: Color, make_badge: Callable) -> void:
	branches = Build.branches(hero)
	accent = tint
	add_theme_constant_override("separation", 20)
	var book: VBoxContainer = Thorns.column(self, 0)
	book.custom_minimum_size = Vector2(830, 498)
	var choices: HBoxContainer = Thorns.row(book, 10)
	for index: int in branches.size():
		var id: Build.Branch = branches[index]
		var button: Button = _button(choices, Build.BRANCH_NAMES[id], 108.0)
		cards.append(Thorns.dress(button, Thorns.Finish.CARD, accent))
		var badge: Control = make_badge.call(button, id, accent) as Control
		button.add_child(badge)
		badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
		badge.offset_left = -29
		badge.offset_right = 29
		badge.offset_top = 5
		badge.offset_bottom = 63
		var text: Label = Thorns.label(button, button.accessibility_name, 18, Thorns.IVORY, true, true)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		text.offset_left = 7
		text.offset_right = -7
		text.offset_top = 58
		text.offset_bottom = -5
		text.add_theme_constant_override("line_spacing", -5)
		button.pressed.connect(_pick_branch.bind(index))
	links.custom_minimum_size.y = 31.0
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(links)
	links.draw.connect(_draw_links)
	var page: PanelContainer = Thorns.panel(Vector2.ZERO, Vector2(24, 14))
	book.add_child(page)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Thorns.scroll_style(scroll)
	preview = Thorns.column(scroll, 4)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shelf: PanelContainer = Thorns.panel(Vector2(306, 498), Vector2(18, 14))
	add_child(shelf)
	var list: VBoxContainer = Thorns.column(shelf, 4)
	Thorns.label(list, "Мутации  ·  %d" % Build.PAIRS.size(), 24, Thorns.GOLD, true, true)
	Thorns.rule(list)
	for pair: Vector2i in Build.PAIRS:
		var first: Build.Branch = branches[pair.x]
		var second: Build.Branch = branches[pair.y]
		var id: Build.Fusion = Build.recipe(first, second)
		var button: Button = _button(list, Build.fusion_name(id), 35.0)
		button.text = button.accessibility_name
		button.accessibility_description = "%s и %s. %s" % [Build.BRANCH_NAMES[first], Build.BRANCH_NAMES[second], Build.fusion_text(id)]
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		recipes.append(Thorns.dress(button, Thorns.Finish.ROW, accent))
		button.add_theme_font_size_override("font_size", 18)
		button.pressed.connect(_pick_pair.bind(pair))
	_refresh()


func _button(parent: Control, heading: String, height: float) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size.y = height
	button.accessibility_name = heading
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	return button


func _pick_branch(index: int) -> void:
	if index in selected:
		selected.erase(index)
	else:
		if selected.size() == 2:
			selected.pop_back()
		selected.append(index)
	_refresh()


func _pick_pair(pair: Vector2i) -> void:
	selected.assign([pair.x, pair.y])
	_refresh()


func _highlight(skin: Thorns.Inlay, active: bool) -> void:
	skin.selected = active
	skin.button.add_theme_color_override("font_color", accent if active else Thorns.IVORY)
	skin.queue_redraw()


func _refresh() -> void:
	for index: int in cards.size():
		_highlight(cards[index], index in selected)
	for index: int in recipes.size():
		var pair: Vector2i = Build.PAIRS[index]
		_highlight(recipes[index], pair.x in selected and pair.y in selected)
	links.queue_redraw()
	for child: Node in preview.get_children():
		preview.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	var heading: String = "Выбери вторую ветку" if selected.size() == 1 else "Выбери две ветки"
	var effect: String = "Можно также выбрать любую мутацию в списке справа, чтобы увидеть нужную пару."
	if selected.size() == 2:
		var fusion: Build.Fusion = Build.recipe(branches[selected[0]], branches[selected[1]])
		heading = Build.fusion_name(fusion)
		effect = Build.fusion_text(fusion)
	Thorns.label(preview, heading, 28, accent, true, true)
	var summary: Label = Thorns.label(preview, effect, 19, Thorns.IVORY, false, true)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if selected.is_empty():
		return
	Thorns.rule(preview)
	var columns: HBoxContainer = Thorns.row(preview, 24)
	for index: int in selected:
		var id: Build.Branch = branches[index]
		var column: VBoxContainer = Thorns.column(columns, 6)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Thorns.label(column, Build.BRANCH_NAMES[id], 21, accent, true)
		for rank: int in range(1, Build.MAX_RANK + 1):
			var line: HBoxContainer = Thorns.row(column, 9)
			var number: Label = Thorns.label(line, str(rank), 17, Thorns.GOLD, true)
			number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var copy: Label = Thorns.label(line, Build.rank_text(id, rank), 17, Thorns.IVORY)
			copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _draw_links() -> void:
	var joint: Vector2 = Vector2(links.size.x * 0.5, links.size.y - 5.0)
	for index: int in cards.size():
		var card: Button = cards[index].button
		var start: Vector2 = Vector2(card.position.x + card.size.x * 0.5, 0)
		var tint: Color = Color(accent, 0.97 if index in selected else 0.19)
		var corner: Vector2 = start + Vector2.DOWN * 7.0
		links.draw_polyline(PackedVector2Array([start, corner, joint]), tint, 1.8, true)
		if index in selected:
			Thorns.Inlay.gem(links, corner, 4, 4, accent)
	Thorns.Inlay.gem(links, joint, 7, 5, Thorns.GOLD)
	Thorns.Inlay.gem(links, joint, 4, 3, Color("#311920"))
