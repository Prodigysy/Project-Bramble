extends Control

signal marked(id: int)

const Map = preload("res://game/wake_map.gd")
const Meter = preload("res://game/encounter_meter.gd")
const Site = Map.Site
const INK: Color = Color("#0c0d19")
const BRASS: Color = Color("#e6bc7e")
const MINT: Color = Color("#87f5cf")
const PARCHMENT: Color = Color("#f5e6ca")

var expanded: bool = false
var map: Map
var player: Vector2
var objectives: PackedInt32Array
var visited: PackedInt32Array
var cleared: PackedInt32Array
var threats: PackedVector2Array
var scale_map: float
var offset: Vector2
var guide: String
var route: PackedVector2Array
var boss: bool
var done: PackedInt32Array
var finds: int
var choices: Dictionary[int, String] = {}
var labels: Dictionary[int, Rect2] = {}
var hovered: int = -1
var pinned: int = -1
var tracking: bool = false


func attach(hud: Node, layout: Map) -> void:
	map = layout
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func toggle() -> void:
	expanded = not expanded
	mouse_filter = Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	labels.clear()
	_hover(-1)
	queue_redraw()


func _hit(point: Vector2) -> int:
	if not expanded or scale_map <= 0.0:
		return -1
	var closest: float = 13.0
	var selected: int = -1
	for id: int in choices:
		var distance: float = point.distance_to(_at(map.features[id]))
		if distance < closest:
			closest = distance
			selected = id
	if selected >= 0:
		return selected
	for id: int in labels:
		if choices.has(id) and labels[id].has_point(point):
			return id
	return -1


func _hover(id: int) -> void:
	if hovered == id:
		return
	hovered = id
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hovered >= 0 else CURSOR_ARROW
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not expanded:
		return
	if event is InputEventMouseMotion:
		_hover(_hit(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id: int = _hit(event.position)
		if id >= 0:
			marked.emit(id)
			accept_event()


func _at(position_on_map: Vector2) -> Vector2:
	return position_on_map*scale_map+offset


func _label(words: String, center: Vector2, height: int, tint: Color) -> void:
	var origin: Vector2 = center - Meter.TYPE.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,height)*Vector2(0.5,-0.23)
	draw_string_outline(Meter.TYPE,origin.round(),words,HORIZONTAL_ALIGNMENT_LEFT,-1,height,5,INK)
	draw_string(Meter.TYPE,origin.round(),words,HORIZONTAL_ALIGNMENT_LEFT,-1,height,tint)


func _marker(center: Vector2, color: Color, radius: float) -> void:
	var diamond: PackedVector2Array = [center-Vector2(0,radius),center+Vector2(radius,0),center+Vector2(0,radius),center-Vector2(radius,0)]
	draw_colored_polygon(diamond,color)
	diamond.append(diamond[0])
	draw_polyline(diamond,INK,1.37,true)


func _landmarks(areas: Array[Rect2]) -> void:
	labels.clear()
	var order: PackedInt32Array = objectives.duplicate()
	if pinned >= 0 and pinned not in order:
		order.insert(0, pinned)
	if expanded:
		for id: int in choices:
			areas.append(Rect2(_at(map.features[id]) - Vector2.ONE * 5.0, Vector2.ONE * 10.0))
	for index: int in map.places.size():
		if index not in order:
			order.append(index)
	for index: int in order:
		var site: Site = index as Site
		var place: Map.Plaza = map.places[index]
		var point: Vector2 = _at(map.features[site])
		var target: bool = index in objectives or index == pinned
		var active: bool = map.unlocked(site) and (not map.sealed or place.land == 4)
		var optional: bool = site in [Site.MARKET, Site.RUINS, Site.COVE, Site.REST, Site.VAULT, Site.SANCTUARY, Site.ALTAR, Site.HUNT]
		if map.leg in [1, 2] and site == Site.ARENA:
			optional = true
		var used: bool = index in done
		var big: bool = (site <= Site.ARENA or site in [Site.WATCH, Site.LOCK])
		var special: bool = active and optional and not used
		if not expanded and not target and not special:
			continue
		var tint: Color = BRASS if target else (MINT if used else PARCHMENT)
		if not active:
			tint = Color("#908da0")
		if index == pinned or index == hovered:
			tint = MINT if index == pinned else Color("#ffecad")
			draw_circle(point, 11.0 if expanded else 5.6, Color(tint, 0.16), true, -1.0, true)
			draw_arc(point, 10.8 if expanded else 5.7, 0.0, TAU, 30, tint, 1.2, true)
		if target:
			_marker(point, tint, 8.0 if expanded else 4.0)
		elif special:
			if site in [Site.REST, Site.SANCTUARY]:
				_label("+", point, 22 if expanded else 13, MINT)
			elif site in [Site.HUNT, Site.ALTAR]:
				_label("!" if site == Site.HUNT else "*", point, 24 if expanded else 12, Color("#ff926d"))
			else:
				_marker(point, Color("#dca8ff"), (6.0 if expanded else 3.2) if site == Site.VAULT else (4.8 if expanded else 2.4))
		elif site in cleared:
			draw_circle(point, 3.5, MINT)
		elif big:
			_marker(point, tint, 4)
		if not expanded or (not big and not target and not special):
			continue
		var height: int = 17 if target else (15 if big else 14)
		var title: String = place.title
		var width: float = Meter.TYPE.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x + 8.0
		for shift: float in [-16, 16, -32, 32, -48, 48]:
			var center: Vector2 = point + Vector2(0, shift)
			var box: Rect2 = Rect2(center - Vector2(width, height + 4)*0.5, Vector2(width, height+4))
			var vacant: bool = true
			for rect: Rect2 in areas:
				if rect.intersects(box):
					vacant = false
					break
			if vacant:
				_label(title, center, height, tint)
				areas.append(box)
				if choices.has(index):
					labels[index] = box
				break


func _draw() -> void:
	var bounds: Rect2 = Rect2(17, size.y-181, 177, 164)
	if expanded:
		bounds = Rect2(size.x*0.5 - 371, 97, 742, size.y-138)
		draw_rect(bounds.grow(12.0), Color(INK, 0.62))
		draw_rect(bounds.grow(12.0), Color(BRASS, 0.52), false, 1.0)
		bounds = bounds.grow_individual(-17, -40, -17, -70)
		_label(map.campaign_title(), Vector2(size.x*0.5, bounds.position.y - 30), 23, BRASS)
		var info: String = choices.get(hovered, guide)
		var action: String = "ЛКМ   Выбрать цель"
		if choices.is_empty():
			action = "Идёт бой" if boss else ""
		elif pinned >= 0 and (hovered < 0 or hovered == pinned):
			action = "ЛКМ по цели   Снять"
		_label(info, Vector2(size.x*0.5, bounds.end.y + 32), 17, PARCHMENT)
		var loot: String = "Печати" if map.leg == 2 else "Фрагменты"
		if map.leg in [1, 2]:
			loot = "Казна · " + loot.to_lower()
		_label("%s %d/3    ·    + Источник    ·    ! Охота    ·    * Алтарь    ·    %s    ·    M Закрыть" % [loot, finds, action], Vector2(size.x*0.5, bounds.end.y + 56), 15, MINT)
	else:
		draw_rect(bounds, Color(INK,0.74))
		draw_rect(bounds, Color(BRASS,0.65), false, 1.0)
		bounds = bounds.grow_individual(-5, -4, -5, -21)
		_label("M   ·   Карта", Vector2(bounds.get_center().x,bounds.end.y+9), 14, BRASS)
	scale_map = minf(bounds.size.x/map.bounds.size.x, bounds.size.y/map.bounds.size.y)
	offset = bounds.get_center() - map.bounds.get_center()*scale_map
	var accent: Color = Map.TINT[map.region]
	for road: Map.Road in map.roads:
		var points: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in road.path:
			points.append(_at(p))
		if map.opened(road.gate):
			draw_polyline(points, Color(accent,0.29), road.half*scale_map*1.91, true)
		else:
			for n: int in range(0, points.size()-1, 2):
				draw_line(points[n], points[n+1], Color(PARCHMENT,0.41), 1.21,true)
			if expanded:
				_label("×", _at(road.at(0.5)), 21, Color("#ef886d"))
	for index: int in map.districts.size():
		var land: Map.District = map.districts[index]
		var outline: PackedVector2Array = PackedVector2Array()
		for node: Vector2 in land.rim:
			outline.append(_at(node))
		var active: bool = map.active(index) and (not map.sealed or index == 4)
		draw_colored_polygon(outline, Color(accent, 0.22 if active else 0.083))
		outline.append(outline[0])
		draw_polyline(outline, Color(accent if active else Color("#877c89"),0.85), 1.45 if expanded else 0.79, true)
	if not route.is_empty() and not boss:
		var line: PackedVector2Array = [_at(player)]
		for stop: Vector2 in route:
			line.append(_at(stop))
		var ink: Color = Color("#ff826b") if tracking else (MINT if pinned >= 0 else BRASS)
		draw_polyline(line, Color(ink, 0.86), 2.1 if expanded else 1.19, true)
	var hero: Vector2 = _at(player)
	_landmarks([Rect2(hero - Vector2.ONE*6, Vector2.ONE*12)])
	for dot: Vector2 in threats:
		draw_circle(_at(dot), 2.51 if expanded else 1.65, Color("#fa6b62"), true, -1.0, true)
	draw_circle(hero, 6.0 if expanded else 4.3, INK, true, -1.0, true)
	draw_circle(hero, 4.7 if expanded else 3.0, MINT, true, -1.0, true)
