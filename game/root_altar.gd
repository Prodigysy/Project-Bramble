extends Control

signal closed
signal evidence_requested

const Profile = preload("res://game/root_profile.gd")
const TreeData = Profile.TreeData
const Art = preload("res://game/sanctuary_art.gd")
const BOARD: Texture2D = preload("res://art/ui/roots-board.res")
const CENTER: Vector2 = Vector2(432,350)
const ENDS: Array[Vector2] = [Vector2(70,103),Vector2(796,103),Vector2(66,583),Vector2(798,586),Vector2(866,346)]
const LABELS: Array[Vector2] = [Vector2(187,79),Vector2(678,77),Vector2(209,604),Vector2(679,614),Vector2(812,249)]
const Heroes = TreeData.Heroes

var profile: Profile
var selected: int = TreeData.EYE
var sheet: Art = Art.new()
var points: Array[Vector2] = []
var hovered: int = -1
var purchase: Button
var reset: Button
var description: Label
var feedback: Label
var confirming: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.size = Art.SHEET
	add_child(sheet)
	sheet.draw.connect(_board)
	sheet.gui_input.connect(_pick)
	sheet.mouse_exited.connect(_hover.bind(-1))
	resized.connect(_fit)
	_fit()
	for branch: int in ENDS.size():
		_grow(branch)
	purchase = sheet.action("Открыть", Rect2(963,548,286,56),_buy,true,25)
	reset = sheet.action("Сбросить", Rect2(30,651,152,45),_reset)
	reset.tooltip_text = "Снять все активные узлы этого героя. Открытые узлы останутся доступны бесплатно."
	sheet.action("‹",Rect2(564,651,45,45),_switch.bind(-1),false,29)
	sheet.action("›",Rect2(854,651,45,45),_switch.bind(1),false,29)
	sheet.action("Улики",Rect2(955,643,121,45),evidence_requested.emit)
	sheet.action("Закрыть  Esc",Rect2(1086,643,172,45),closed.emit)
	description = _label(Rect2(967,332,278,108),19)
	feedback = _label(Rect2(956,477,298,67),17)


func _label(bounds: Rect2, px: int) -> Label:
	var info: Label = Label.new()
	info.mouse_filter = MOUSE_FILTER_IGNORE
	info.position = bounds.position
	info.size = bounds.size
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_theme_font_override("font",Art.FONT)
	info.add_theme_font_size_override("font_size",px)
	info.add_theme_color_override("font_color",Art.PAPER)
	sheet.add_child(info)
	return info


func _grow(branch: int) -> void:
	if branch == 1 or branch == 3:
		var arm: Array[Vector2] = [
			Vector2(479,295),Vector2(493,276),Vector2(503,254),
			Vector2(502,231),Vector2(511,208),Vector2(534,181),Vector2(562,159),Vector2(585,152),
			Vector2(607,144),Vector2(628,137),Vector2(658,120),Vector2(692,110),Vector2(716,108),
			Vector2(526,254),Vector2(548,251),Vector2(582,240),Vector2(615,229),Vector2(637,223),
			Vector2(659,218),Vector2(678,207),Vector2(708,190),Vector2(736,170),Vector2(750,151),
		]
		for pt: Vector2 in arm:
			points.append(pt if branch == 1 else Vector2(pt.x,700-pt.y))
		points.append(ENDS[branch])
		return
	var tip: Vector2 = ENDS[branch]
	var axis: Vector2 = (tip-CENTER).normalized()
	var start: Vector2 = CENTER + axis * 117
	for step: int in 3:
		points.append(CENTER + axis * (71+step*23) + axis.orthogonal() * sin(step * 1.65) * 5)
	for side: float in [-1.0,1.0]:
		for step: int in 10:
			var f: float = [0.048,0.12,0.225,0.332,0.403,0.474,0.545,0.65,0.755,0.823][step]
			var bend: float = sin(f * PI) * (57.0 + 8.0 * sin(f * TAU + branch)) + 11.0
			if branch == 4:
				bend = 14.0 + 29.0 * sin(f * PI)
			points.append(start.lerp(tip,f) + axis.orthogonal() * (side * bend + 6.0 * sin(f * TAU)))
	points.append(tip)


func open(state: Profile) -> void:
	profile = state
	show()
	_select(selected)
	if profile.refund != Vector2i.ZERO:
		feedback.text = "Возврат старых рангов\nСмола +%d   ·   Сердца +%d" % [profile.refund.x,profile.refund.y]


func _fit() -> void:
	var ratio: float = minf(size.x / Art.SHEET.x, size.y / Art.SHEET.y)
	sheet.scale = Vector2.ONE * ratio
	sheet.position = (size - Art.SHEET * ratio) * 0.5
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Art.INK)


func _radius(id: int) -> float:
	return 40.0 if id % 24 == 23 else (21.0 if id % 24 in TreeData.STONES else 8.0)


func _pick(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	var best: int = -1
	var closest: float = INF
	for id: int in points.size():
		var dist: float = points[id].distance_to(event.position)
		if dist <= _radius(id) + 7 and dist < closest:
			closest = dist
			best = id
	_hover(best)
	if best >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(best)


func _hover(id: int) -> void:
	if hovered == id:
		return
	hovered = id
	sheet.mouse_default_cursor_shape = CURSOR_POINTING_HAND if id >= 0 else CURSOR_ARROW
	sheet.queue_redraw()


func _switch(delta: int) -> void:
	profile.tree.hero = posmod(profile.tree.hero + delta, Heroes.Kind.size())
	_select(selected)


func _reset() -> void:
	if not confirming:
		confirming = true
		reset.text = "Подтвердить"
		feedback.text = "Снять узлы героя?\nПовторная активация бесплатна."
	else:
		profile.change_node(-1)
		_select(selected)


func _buy() -> void:
	if not purchase.disabled and not confirming:
		profile.change_node(selected)
	_select(selected)


func _select(id: int) -> void:
	selected = id
	confirming = false
	reset.text = "Сбросить"
	var tree: TreeData = profile.tree
	var active: PackedInt32Array = tree.builds[tree.hero]
	var reason: String = tree.reason(id)
	var cost: Vector2i = TreeData.price(id)
	var owned: bool = id in tree.owned
	var enough: bool = owned or (profile.resin >= cost.x and profile.hearts >= cost.y)
	var branch: int = floori(id / 24.0)
	description.text = TreeData.EFFECTS[branch][TreeData.PATTERN[id % 24]]
	reset.disabled = active.is_empty() or profile.locked
	purchase.disabled = profile.locked or not reason.is_empty() or not enough
	purchase.text = "Открыть" if not owned else ("Отключить" if id in active else "Активировать")
	if id == TreeData.EYE and owned:
		purchase.text = "Открыто"
	if not profile.problem.is_empty():
		reason = profile.problem
	elif reason.is_empty():
		reason = "Бесплатно" if owned else ("Навсегда для всех героев" if enough else "Не хватает ресурсов")
	feedback.text = reason
	feedback.add_theme_color_override("font_color",Art.RED if not enough or profile.locked else Art.SEA)
	for button: Button in [purchase,reset]:
		button.get_child(0).queue_redraw()
	sheet.queue_redraw()


func _board() -> void:
	if profile == null:
		return
	var tree: TreeData = profile.tree
	var active: PackedInt32Array = tree.builds[tree.hero]
	sheet.draw_texture_rect(BOARD,Rect2(-119,-4,1152,720),false,Color("d4c6b8"))
	sheet.draw_rect(Rect2(918,0,362,720),Art.INK)
	sheet.panel(Rect2(6,6,913,708),Color("0c0a0955"))
	sheet.lettering("Алтарь корней",Vector2(460,34),43,Art.GOLD,425)
	sheet.rule(Vector2(460,64),178)
	for id: int in points.size():
		var parent: int = TreeData.parent(id)
		_link(id,parent,active)
		if id % 24 == 23:
			_link(id,id-11,active)
	sheet.glow(CENTER,82,Color("e58729"))
	sheet.glyph(CENTER,56,2,4)
	for id: int in points.size():
		_node(id,active)
	for row: int in ENDS.size():
		sheet.lettering(TreeData.BRANCHES[row],LABELS[row],26,Art.PAPER,143)
	sheet.lettering("Активно   %d / %d" % [active.size(), TreeData.LIMIT],Vector2(370,673),23,Art.GOLD)
	sheet.lettering(Heroes.profile(tree.hero as Heroes.Kind).name,Vector2(732,672),25,Art.PAPER,225)
	_details()
	if hovered >= 0:
		var branch: int = floori(hovered / 24.0)
		var effect: int = TreeData.PATTERN[hovered % 24]
		var point: Vector2 = points[hovered] + Vector2(0, -_radius(hovered)-29)
		point = point.clamp(Vector2(131,31),Vector2(787,628))
		sheet.panel(Rect2(point-Vector2(117,21),Vector2(234,42)))
		sheet.lettering(TreeData.NAMES[branch][effect],point,18,Art.PAPER,199)


func _link(id: int, parent: int, active: PackedInt32Array) -> void:
	var a: Vector2 = points[parent] if parent >= 0 else CENTER
	var b: Vector2 = points[id]
	var dye: Color = TreeData.COLORS[floori(id/24.0)]
	var lit: bool = (id in active or (id == TreeData.EYE and id in profile.tree.owned)) and (parent < 0 or parent in active)
	sheet.draw_line(a,b,Color("241711"),12,true)
	sheet.draw_line(a,b,dye.darkened(0.42) if lit else Color("75563b"),7,true)
	sheet.draw_line(a,b,dye.lightened(0.5) if lit else Color("38231a"),3,true)


func _node(id: int, active: PackedInt32Array) -> void:
	var pos: Vector2 = points[id]
	var radius: float = _radius(id)
	var row: int = floori(id/24.0)
	var dye: Color = TreeData.COLORS[row]
	var col: int = TreeData.STONES.find(id % 24)
	var lit: bool = id in active or (id == TreeData.EYE and id in profile.tree.owned)
	var focus: bool = id == selected or id == hovered
	var ready_now: bool = TreeData.connected(id,active)
	if lit or focus or ready_now:
		sheet.glow(pos,radius+17,dye)
	sheet.draw_circle(pos,radius+2,Art.INK)
	if col >= 0:
		sheet.glyph(pos,radius,row,col,Color.WHITE if focus or lit or ready_now else Color("c4b8aa"))
		if col == 0:
			for i: int in 8:
				sheet.jewel(pos+Vector2.from_angle(i*PI/4)*46,5,Art.GOLD)
	else:
		sheet.draw_circle(pos,radius,dye if lit else Color("171516"))
		sheet.jewel(pos,4.0,Art.PAPER if lit else (dye if ready_now else Art.LINE))
	var rim: Color = dye if lit else (Art.SEA if id in profile.tree.owned else (Art.GOLD if ready_now else Art.LINE))
	sheet.draw_circle(pos,radius+0.6,rim,false,2,true)
	if focus:
		sheet.draw_circle(pos,radius+4,Art.PAPER,false,2,true)


func _details() -> void:
	var row: int = floori(selected/24.0)
	var kind: int = TreeData.PATTERN[selected % 24]
	var col: int = maxi(0,TreeData.STONES.find(selected % 24))
	var at: Vector2 = Vector2(1106,178)
	var price: Vector2i = TreeData.price(selected)
	sheet.panel(Rect2(927,7,346,706))
	sheet.lettering("Смола  %d" % profile.resin,Vector2(1016,42),22,Art.GOLD,147)
	sheet.lettering("Сердца  %d" % profile.hearts,Vector2(1186,42),22,Art.RED,145)
	sheet.rule(Vector2(1106,69),139)
	sheet.glow(at,130,TreeData.COLORS[row])
	sheet.glyph(at,87,row,col)
	sheet.lettering(TreeData.NAMES[row][kind],Vector2(1106,299),31,Art.GOLD,280)
	sheet.rule(Vector2(1106,327),122)
	if selected in profile.tree.owned:
		sheet.lettering("Узел открыт",Vector2(1106,466),22,Art.SEA)
	else:
		sheet.lettering("Смола  %d   ·   Сердца  %d" % [price.x,price.y],Vector2(1106,466),21,Art.GOLD)
	sheet.rule(Vector2(1106,623),135)
