extends Control

const Thorns = preload("res://game/thorn_ui.gd")
const Build = preload("res://game/class_build.gd")
const Skills = preload("res://game/run_skills.gd")
const WIDTH: float = 226.0
const HEIGHT: float = 142.0
const LINE: float = 24.0

var names: Array[String] = ["", "", "", ""]
var ranks: Array[String] = ["", "", "", ""]
var tips: Array[String] = ["", "", "", ""]
var tints: Array[Color] = [Thorns.PALE, Thorns.PALE, Thorns.PALE, Thorns.PALE]
var icons: Array[Texture2D] = [null, null]
var kinds: Array[int] = [-2, -2]
var levels: Array[int] = [-1, -1]
var totals: Array[int] = [0, 0, 0, 0]
var hovered: int = -1
var tip: PanelContainer
var title: Label
var copy: Label
var damage: Label
var fused: bool = false


func _ready() -> void:
	size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in 4:
		var region: Control = Control.new()
		region.mouse_filter = Control.MOUSE_FILTER_PASS
		region.mouse_entered.connect(_reveal.bind(index))
		region.mouse_exited.connect(_dismiss.bind(index))
		region.position = Vector2(6.0, _top(index))
		region.size = Vector2(WIDTH - 12.0, LINE)
		add_child(region)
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
	for slot: int in Skills.SLOT_COUNT:
		var index: int = slot + 2
		var kind: int = skills.slots[slot] if slot < skills.slots.size() else -1
		var rank: int = skills.ranks[kind] if kind >= 0 else 0
		if kinds[slot] == kind and levels[slot] == rank:
			continue
		kinds[slot] = kind
		levels[slot] = rank
		names[index] = Skills.NAMES[kind] if kind >= 0 else "Общий навык"
		ranks[index] = "%d/2" % rank if kind >= 0 else "—"
		tints[index] = Thorns.IVORY if kind >= 0 else Thorns.PALE
		tips[index] = Skills.description(skills.slots[slot], rank) if kind >= 0 else "Слот свободен. При повышении уровня можно выбрать общий навык."
		icons[slot] = icon.call(Skills.icon_index(skills.slots[slot])) if kind >= 0 else null
		if hovered == index:
			_reveal(index)
		queue_redraw()
	for index: int in names.size():
		var amount: int = roundi(dealt.get(names[index], 0.0))
		if amount != totals[index]:
			totals[index] = amount
			if hovered == index:
				_damage_line(index)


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
	for index: int in 4:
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
