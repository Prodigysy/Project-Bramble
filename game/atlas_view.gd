extends "res://game/sanctuary_art.gd"

const Profile = preload("res://game/root_profile.gd")
const Atlas = Profile.Atlas
const Journey = preload("res://game/biome_journey.gd")
const Trail = preload("res://game/biome_trail.gd")
const Prep = preload("res://game/biome_preparation.gd")
const Training = preload("res://game/biome_training.gd")
const Catalog = preload("res://game/wake_bestiary.gd")
const LAND: Texture2D = preload("res://art/ui/atlas-field.res")
const SITES: Texture2D = preload("res://art/ui/atlas-sites.res")
const MIST: Shader = preload("res://game/atlas_mist.gdshader")
const HOME: Vector2 = Vector2(640,376)
const POINTS: Array[Vector2] = [
	Vector2(382,340),Vector2(891,317), Vector2(304,161),Vector2(395,525),
	Vector2(775,160),Vector2(1119,324), Vector2(111,285),Vector2(146,491),
	Vector2(1096,147),Vector2(776,495),
]
const COLORS: Array[Color] = [Color("32e3df"),Color("ff832c"),Color("ce88ff")]

var atlas: Atlas
var options: PackedInt32Array
var selected: int = 0
var hovered: int = -1
var departure: Button
var callback: Callable
var hero: String
var vision: bool
var move: String
var pressure: int
var trail: Trail
var course: Journey
var markers: Array[Vector2] = []


func setup(route: Journey, caption: String, current: bool, can_switch: bool, profile: Profile, choose: Callable) -> void:
	custom_minimum_size = SHEET
	course = route
	atlas = profile.atlas
	hero = caption
	pressure = route.pressure()
	move = profile.bonds.preparation()
	vision = Profile.TreeData.EYE in profile.tree.owned
	options = atlas.available()
	callback = choose
	var field: TextureRect = TextureRect.new()
	field.show_behind_parent = true
	field.mouse_filter = MOUSE_FILTER_IGNORE
	field.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	field.size = SHEET
	field.texture = LAND
	var fog: ShaderMaterial = ShaderMaterial.new()
	fog.shader = MIST
	var known: PackedVector2Array = []
	for i: int in POINTS.size():
		if atlas.revealed(i):
			known.append(POINTS[i] - Vector2(0,30))
	fog.set_shader_parameter("count",known.size())
	known.resize(POINTS.size())
	fog.set_shader_parameter("revealed",known)
	field.material = fog
	add_child(field)
	action("×", Rect2(1212,21,46,46),choose.bind(Prep.BACK),false,29).tooltip_text = "В убежище   ·   Esc"
	if can_switch:
		action("Другой герой" if current else "К текущему билду",Rect2(23,600,190,42),choose.bind(Prep.CHANGE),false,18)
		if current:
			if route.allocated() > 0:
				action("Мастерство",Rect2(224,600,158,42),choose.bind(Training.OPEN),false,18)
			action("Завершить забег",Rect2(23,654,190,42),_finish,false,18)
	departure = action("Отправиться" if current else "Подготовить героя",Rect2(482,637,316,61),_depart,true,26)
	mouse_exited.connect(_hover.bind(-1))
	select(0)


func _finish() -> void:
	var button: Button = action("Подтвердить выход",Rect2(224,654,195,42),callback.bind(Prep.FINISH),true,17)
	button.grab_focus()
	button.focus_exited.connect(button.queue_free)


func _depart() -> void:
	callback.call(selected)


func select(index: int) -> void:
	selected = index
	var preview: Journey = Journey.new()
	preview.start(course.run_seed)
	preview.completed = course.completed
	preview.atlas = atlas
	preview.choose(index)
	if trail != null:
		trail.queue_free()
	trail = Trail.new(preview,preview.region)
	trail.hide()
	add_child(trail)
	_update_markers()
	var advice: String = [
		"Уходи от прилива. На последней карте выбери один из двух причалов.",
		"Уклоняйся от искр. Остуди стекло или рискни пройти через раскалённый жёлоб.",
		"Не стой в следах звёзд. Поверни небесную сферу, чтобы проявить мост.",
	][preview.region]
	departure.tooltip_text = advice + "\n" + ["Три карты и босс.", "Новые атаки в III фазе.", "Новые атаки со II фазы.", "Новые атаки с I фазы."][pressure] + " При гибели теряется добыча текущего биома."
	departure.grab_focus()
	queue_redraw()


func _update_markers() -> void:
	markers.clear()
	var bends: PackedVector2Array = _path(options[selected])
	for step: int in [21,37,64]:
		markers.append(bends[step])


func _get_tooltip(at_position: Vector2) -> String:
	for i: int in markers.size():
		if markers[i].distance_to(at_position) < (31.0 if i == 2 else 16.0):
			return str(i + 1)
	return ""


func _make_custom_tooltip(for_text: String) -> Object:
	return trail._make_custom_tooltip(for_text)


func _hover(index: int) -> void:
	if hovered == index:
		return
	hovered = index
	mouse_default_cursor_shape = CURSOR_ARROW if index < 0 else CURSOR_POINTING_HAND
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	var nearest: int = -1
	for i: int in options.size():
		var pt: Vector2 = POINTS[options[i]]
		if Rect2(pt-Vector2(104,111),Vector2(208,151)).has_point(event.position):
			nearest = i
			break
	_hover(nearest)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if nearest >= 0:
			select(nearest)
		elif HOME.distance_to(event.position) <= 55:
			callback.call(Prep.BACK)


func _draw() -> void:
	if atlas == null:
		return
	for i: int in POINTS.size():
		if atlas.revealed(i):
			_road(i)
	for i: int in POINTS.size():
		if atlas.revealed(i):
			_site(i)
	jewel(HOME,17,INK)
	jewel(HOME,14,GOLD)
	jewel(HOME,11,Color("552315"))
	jewel(HOME,5,PAPER)
	lettering("Убежище",HOME+Vector2(0,31),21)
	lettering("Карта биомов",Vector2(640,36),39,PAPER,400)
	rule(Vector2(640,67),157)
	lettering("Лист %d   ·   Пройдено %d / %d" % [atlas.page,_wins(),POINTS.size()],Vector2(157,43),20,GOLD,266)
	lettering(hero,Vector2(640,583),21,PAPER,420)
	lettering(move if not move.is_empty() else "Три карты   ·   Босс   ·   Возвращение",Vector2(640,611),18,GOLD,457)
	_details()
	draw_polyline(bevel(Rect2(7,7,1266,706),18),LINE,1.8,true)
	for corner: Vector2 in [Vector2(17,17),Vector2(1263,17),Vector2(17,703),Vector2(1263,703)]:
		jewel(corner,9,GOLD)
		jewel(corner,6,Color("ae2530"))


func _wins() -> int:
	var total: int = 0
	for i: int in POINTS.size():
		total += int(atlas.done(i))
	return total


func _path(id: int) -> PackedVector2Array:
	var previous: int = Atlas.PARENT[id]
	var start: Vector2 = HOME if previous < 0 else POINTS[previous]
	var end: Vector2 = POINTS[id]
	var dir: Vector2 = (end-start).normalized()
	var path: PackedVector2Array = []
	for i: int in 65:
		var t: float = i / 64.0
		path.append(start.lerp(end,t) + dir.orthogonal() * sin(t*PI) * ((-35 if id == 9 else 16) + 7 * sin(t*TAU*2 + id)))
	return path


func _road(id: int) -> void:
	var path: PackedVector2Array = _path(id)
	var focus: bool = id == options[selected]
	draw_polyline(path,Color("17100bb9"),6,true)
	if atlas.done(id):
		draw_polyline(path,GOLD,2,true)
		return
	for i: int in range(0,64,3):
		draw_line(path[i],path[i+1],PAPER if focus else GOLD,3.8 if focus else 2.5,true)
	for step: int in [21,37]:
		var at: Vector2 = path[step]
		if focus:
			glow(at,16,Color("ff9419"))
		draw_circle(at,6,GOLD,true,-1,true)
		draw_circle(at,4,INK,true,-1,true)
		draw_circle(at,2,PAPER,true,-1,true)


func _site(id: int) -> void:
	var pos: Vector2 = POINTS[id]
	var region: int = atlas.sites[id]
	var index: int = options.find(id)
	var lit: bool = index >= 0 and index in [selected,hovered]
	var dye: Color = COLORS[region]
	if lit:
		glow(pos-Vector2(0,40),86,dye)
	var variant: int = int(id in [1,3,5,6,9])
	var source: Rect2 = Rect2(region*512,variant*512,512,512)
	var radius: float = 76.0 if lit else 64.0
	draw_texture_rect_region(SITES,Rect2(pos-Vector2(radius,radius*1.41),Vector2.ONE*radius*2.0),source,Color.WHITE if not atlas.done(id) else Color("c9bcaa"))
	var text: String = atlas.title(id)
	if index >= 0:
		text = "%d  ·  %s" % [index+1,text]
	else:
		var pole: Vector2 = pos+Vector2(43,-57)
		draw_line(pole,pole+Vector2(0,37),INK,5,true)
		draw_line(pole,pole+Vector2(0,37),GOLD,2,true)
		draw_colored_polygon(PackedVector2Array([pole,pole+Vector2(29,2),pole+Vector2(22,11),pole+Vector2(29,19),pole+Vector2(0,16)]),GOLD)
	jewel(pos,16,INK)
	jewel(pos,13,PAPER if lit else GOLD)
	jewel(pos,10,INK)
	jewel(pos,8,dye if index >= 0 else GOLD)
	jewel(pos,3,PAPER)
	lettering(text,pos+Vector2(0,27),21 if lit else 19,GOLD if lit else PAPER,198)


func _details() -> void:
	var slot: int = options[selected]
	var region: int = atlas.sites[slot]
	var effect: int = atlas.traits[slot]
	panel(Rect2(927,451,334,248))
	glyph(Vector2(1094,450),24,4,0,Color.WHITE if vision else Color("928979"))
	lettering(atlas.title(slot),Vector2(1094,496),26,GOLD,303)
	lettering(Journey.Map.TITLES[region],Vector2(1094,524),20,COLORS[region])
	lettering("Босс  ·  " + Catalog.NAMES[region*3+2],Vector2(1094,553),18,PAPER,302)
	lettering("Дар  ·  " + Profile.Bonds.GIFTS[region],Vector2(1094,578),18,PAPER)
	rule(Vector2(1094,600),116)
	if vision:
		lettering(Atlas.TRAITS[effect],Vector2(1094,627),21,GOLD)
		var bonus: int = Atlas.RESIN[effect]
		lettering(Atlas.DETAILS[effect] + ("  ·  +%d смолы" % bonus if bonus else ""),Vector2(1094,659),18,PAPER,294)
	else:
		lettering("Свойство скрыто туманом",Vector2(1094,627),20,GOLD)
		lettering("Открой Предвидение у Алтаря",Vector2(1094,659),18,PAPER)
