extends Control

const Thorns = preload("res://game/thorn_ui.gd")
const Build = preload("res://game/class_build.gd")
const Skills = preload("res://game/run_skills.gd")
const WIDTH: float = 226.0
const HEIGHT: float = 142.0
const LINE: float = 24.0

var names: Array[String] = ["", "", "", "", "", ""]
var ranks: Array[String] = ["", "", "", "", "", ""]
var tips: Array[String] = ["", "", "", "", "", ""]
var tints: Array[Color] = [Thorns.PALE, Thorns.PALE, Thorns.PALE, Thorns.PALE, Thorns.PALE, Thorns.PALE]
var icons: Array[Texture2D] = [null, null, null, null]
var kinds: Array[int] = [-2, -2, -2, -2]
var levels: Array[int] = [-1, -1, -1, -1]
var totals: Array[int] = [0, 0, 0, 0, 0, 0]
var capacity: int = 0
var regions: Array[Control] = []
var hovered: int = -1
var tip: PanelContainer
var title: Label
var copy: Label
var damage: Label
var fused: bool = false


func _ready() -> void:
	size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in names.size():
		var region: Control = Control.new()
		region.mouse_filter = Control.MOUSE_FILTER_PASS
		region.mouse_entered.connect(_reveal.bind(index))
		region.mouse_exited.connect(_dismiss.bind(index))
		regions.append(region)
		add_child(region)
	_arrange(Skills.Growth.slots(1))
	tip = Thorns.panel(Vector2(338, 0), Vector2(19, 14))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)
	var column: VBoxContainer = Thorns.column(tip, 4)
	title = Thorns.label(column, "", 20, Thorns.GOLD, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy = Thorns.label(column, "", 16)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	damage = Thorns.label(column, "", 16, Thorns.JADE, true)
	for line: Label in [title, copy]:
		line.size.x = tip.custom_minimum_size.x - 38.0
	tip.minimum_size_changed.connect(tip.reset_size)
	tip.resized.connect(_tip_location)
	tip.hide()
	visibility_changed.connect(_close_tip)


func _arrange(slots: int) -> void:
	capacity = slots
	for index: int in regions.size():
		var region: Control = regions[index]
		region.visible = index < 2 + capacity
		if index < 2 or capacity == 2:
			region.position = Vector2(6.0, _top(index))
			region.size = Vector2(WIDTH - 12.0, LINE)
		else:
			var width: float = (WIDTH - 16.0) / capacity
			region.position = Vector2(8.0 + width * (index - 2), 86.0)
			region.size = Vector2(width, 52.0)
	if hovered >= 2:
		_close_tip()
	queue_redraw()


func _top(index: int) -> float:
	return 33.0 + index * LINE + (4.0 if index > 1 else 0.0)


func _tip_location() -> void:
	tip.position = Vector2(WIDTH - tip.size.x, maxf(-tip.size.y - 9.0, 8.0 - global_position.y))


func _damage_line(index: int) -> void:
	damage.visible = totals[index] > 0
	if damage.visible:
		damage.text = "Урон за забег   %d" % totals[index]


func _reveal(index: int) -> void:
	if not is_visible_in_tree() or tips[index].is_empty():
		return
	hovered = index
	title.text = names[index] + ("    " + ranks[index] if not ranks[index].is_empty() else "")
	title.add_theme_color_override("font_color", tints[index])
	copy.text = tips[index]
	_damage_line(index)
	tip.reset_size()
	tip.show()
	_tip_location()
	queue_redraw()


func _dismiss(index: int) -> void:
	if hovered == index:
		_close_tip()


func _close_tip() -> void:
	hovered = -1
	tip.hide()
	queue_redraw()


func set_branches(build: Build) -> void:
	fused = build.fusion != Build.Fusion.NONE
	for index: int in 2:
		tints[index] = Thorns.PALE
		names[index] = "Ветка %d" % (index + 1)
		ranks[index] = "—"
		tips[index] = "На втором уровне среди трёх карт появится случайная ветка героя." if index == 0 else "Выбери ещё одну ветку. Когда обе достигнут третьего ранга, откроется мутация."
		if index < build.selected.size():
			var branch: Build.Branch = build.selected[index]
			var tier: int = build.ranks[branch]
			names[index] = Build.BRANCH_NAMES[branch]
			ranks[index] = "%d/3" % tier
			tints[index] = Thorns.GOLD
			var lines: PackedStringArray = []
			for step: int in range(1, tier + 1):
				lines.append("%d. %s" % [step, Build.rank_text(branch, step)])
			tips[index] = "\n".join(lines)
	if fused:
		names[0] = Build.fusion_name(build.fusion)
		ranks[0] = ""
		tips[0] = Build.fusion_text(build.fusion)
		names[1] = "Обе ветки"
		ranks[1] = "3/3"
		tints[1] = Thorns.PALE
		var text: PackedStringArray = []
		for branch: Build.Branch in build.selected:
			text.append(Build.BRANCH_NAMES[branch])
			for step: int in range(1, Build.MAX_RANK + 1):
				text.append("• " + Build.rank_text(branch, step))
		tips[1] = "\n".join(text)
	if hovered in [0, 1]:
		_reveal(hovered)
	queue_redraw()


func set_slots(skills: Skills, dealt: Dictionary[String, float], icon: Callable) -> void:
	var layout_changed: bool = skills.capacity != capacity
	if layout_changed:
		_arrange(skills.capacity)
	for slot: int in Skills.SLOT_COUNT:
		var index: int = slot + 2
		var kind: int = skills.slots[slot] if slot < skills.slots.size() else -1
		var rank: int = skills.ranks[kind] if kind >= 0 else 0
		if not layout_changed and kinds[slot] == kind and levels[slot] == rank:
			continue
		kinds[slot] = kind
		levels[slot] = rank
		names[index] = Skills.NAMES[kind] if kind >= 0 else "Общий навык"
		ranks[index] = "%d/%d" % [rank, Skills.Growth.MAX_RANK] if kind >= 0 else "—"
		tints[index] = Thorns.IVORY if kind >= 0 else Thorns.PALE
		if rank == Skills.Growth.MAX_RANK:
			tints[index] = Thorns.GOLD
		tips[index] = Skills.description(skills.slots[slot], rank) if kind >= 0 else "Слот свободен. При повышении уровня можно выбрать общий навык."
		if rank == skills.rank_limit and rank < Skills.Growth.MAX_RANK:
			tips[index] += "\nПробуждение с %d-го уровня." % (Skills.Growth.GROVE_LIMIT + 1)
		icons[slot] = icon.call(Skills.icon_index(skills.slots[slot], rank)) if kind >= 0 else null
		if hovered == index:
			_reveal(index)
		queue_redraw()
	for index: int in names.size():
		var amount: int = roundi(dealt.get(names[index], 0.0))
		if amount != totals[index]:
			totals[index] = amount
			if hovered == index:
				_damage_line(index)


func _draw_skill(index: int) -> void:
	var slot: int = index - 2
	var bounds: Rect2 = regions[index].get_rect()
	var center: Vector2 = bounds.get_center().round() - Vector2(0, 5)
	var tint: Color = Thorns.GOLD if levels[slot] == Skills.Growth.MAX_RANK else Thorns.JADE
	if hovered == index:
		draw_rect(bounds.grow(-1), Color(tint, 0.13))
	var frame: Rect2 = Rect2(center - Vector2.ONE * 17.0, Vector2.ONE * 34.0)
	draw_rect(frame, Color("#0c0a10"))
	if icons[slot] != null:
		draw_texture_rect(icons[slot], frame.grow(-1.0), false)
	else:
		draw_line(center - Vector2(5, 0), center + Vector2(5, 0), Thorns.PALE, 1.0)
		draw_line(center - Vector2(0, 5), center + Vector2(0, 5), Thorns.PALE, 1.0)
	draw_rect(frame, Color(tint, 1.0 if hovered == index else 0.65), false, 1.0)
	for pip: int in Skills.Growth.MAX_RANK:
		var point: Vector2 = center + Vector2((pip - 1) * 10, 23)
		Thorns.Inlay.gem(self, point, 3.2, 3.4, tint if pip < levels[slot] else Color("#4c4146"))


func _draw() -> void:
	var shape: PackedVector2Array = Thorns.Inlay.path(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), 9.0)
	draw_colored_polygon(shape, Color("#110e15dc"))
	shape.append(shape[0])
	draw_polyline(shape, Color("#a17e58"), 1.0, true)
	var font: Font = Thorns.display_font()
	draw_string(font, Vector2(14, 23), "Мой билд", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Thorns.IVORY)
	Thorns.Inlay.sprig(self, Vector2(WIDTH - 17, 18), -1.0, 48, Thorns.BRASS)
	for height: float in [31.0, 83.0]:
		draw_line(Vector2(13, height), Vector2(WIDTH - 13, height), Color("#815941b3"))
	for index: int in 2 + capacity:
		if index >= 2 and capacity > 2:
			_draw_skill(index)
			continue
		var y: float = _top(index)
		if hovered == index:
			draw_rect(Rect2(7, y, WIDTH - 14, LINE), Color(tints[index], 0.11))
		var at: Vector2 = Vector2(21.0, y + 12.0)
		if index > 1 and icons[index - 2] != null:
			draw_texture_rect(icons[index - 2], Rect2(at - Vector2.ONE * 10, Vector2.ONE * 20), false)
		elif index < 2:
			Thorns.Inlay.gem(self, at, 6, 8, tints[index])
			Thorns.Inlay.gem(self, at, 4.5, 6.5, Color("#191219"))
			if ranks[index] != "—":
				Thorns.Inlay.gem(self, at, 2.5, 4.0, tints[index])
		else:
			draw_circle(at, 5.3, Color(Thorns.PALE, 0.6), false, 1.0, true)
		var room: float = WIDTH - 48.0 if ranks[index].is_empty() else WIDTH - 80.0
		var pixels: int = 16
		while pixels > 13 and font.get_string_size(names[index], HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > room:
			pixels -= 1
		draw_string(font, Vector2(36, y + 17), names[index], HORIZONTAL_ALIGNMENT_LEFT, room, pixels, tints[index])
		draw_string(font, Vector2(WIDTH - 49, y + 17), ranks[index], HORIZONTAL_ALIGNMENT_RIGHT, 35, 15, Thorns.GOLD if index < 2 else Thorns.JADE)
