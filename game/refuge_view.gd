extends Control

signal depart_requested
signal biome_requested
signal back_requested

const RefugeDancers = preload("res://game/refuge_dancers.gd")
const RefugeRoom = preload("res://game/refuge_room.gd")
const Guide = preload("res://game/refuge_guide.gd")
const RefugeRecords = preload("res://game/refuge_records.gd")
const RefugeProgress = preload("res://game/refuge_progress.gd")
const RootProfile = preload("res://game/root_profile.gd")
const RootAltar = preload("res://game/root_altar.gd")
const Heroes = preload("res://game/heroes.gd")
const SERIF: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const PAPER: Color = Color("#f3e8d5")
const GOLD: Color = Color("#ddba80")
const INK: Color = Color("#171a1eea")
const RENDER_SIZE: Vector2i = Vector2i(1920, 1080)
const DANCER_LINES: Array[String] = [
	"Перед выходом я считаю удары сердца. В Роще считай шаги до моста. Когда станет тесно, будешь знать, куда отступить.",
	"Слышишь, как меняется звук у воды? Когда пойдёшь к Алтарю Жатвы, оставь себе свободную тропу для отхода.",
	"Я устала от тишины после забегов. Заведи пластинку. Если соберёшься в Рощу, проверь карту у двери.",
]
const RESIDENT_LINES: Dictionary[Heroes.Kind, String] = {
	Heroes.Kind.LON: "Рысь учуяла след у канала. Та же горечь, что стояла в зале. Пока она рядом, можешь положиться на её защиту. Пошлёшь по следу — береги спину.",
	Heroes.Kind.SWORDSMAN: "Помню, как держал дверь, пока выходили люди. Доски трещали. Теперь считаю удары до пяти. На пятом делаю шаг вперёд и даю ярости волю.",
	Heroes.Kind.ASSASSIN: "Этот узел на сорванной пломбе… Его вяжут левой рукой. Я тоже так умею. В бою следи за одной целью. Третий удар найдёт слабое место.",
	Heroes.Kind.VESPER: "На карте я отмечаю места, где можно обойти толпу. Дротики работают лучше, когда между тобой и врагом есть место.",
	Heroes.Kind.GARRUK: "Дай поправить лезвие. В бою береги таран, пока враг не подойдёт достаточно близко для первого удара.",
	Heroes.Kind.MIRA: "Здесь я сверяю состав колб. Если враги сбились в кучу, сначала разлей кислоту, а потом подрывай лужи рывком.",
}

var canvas: Control = Control.new()
var picture: TextureRect = TextureRect.new()
var render_room: SubViewport = SubViewport.new()
var room: RefugeRoom = RefugeRoom.new()
var actions: Control = Control.new()
var guide: Guide = Guide.new()
var interaction: Button
var biome_button: Button
var details: ColorRect = ColorRect.new()
var detail_frame: PanelContainer = PanelContainer.new()
var root_profile: RootProfile
var root_altar: RootAltar
var detail_section: Label = Label.new()
var detail_title: Label = Label.new()
var detail_text: Label = Label.new()
var detail_back: Button
var record_toggle: Button
var record_import: Button
var detail_actions: VBoxContainer = VBoxContainer.new()
var records: RefugeRecords = RefugeRecords.new()
var record_picker: FileDialog = FileDialog.new()
var shard_found: bool
var amulet_trace: bool
var reagent: bool = false
var ending: String = ""
var main_view: Viewport
var main_3d_was_disabled: bool = false


func _ready() -> void:
	var layout: AspectRatioContainer = AspectRatioContainer.new()
	layout.ratio = 16.0 / 9.0
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(canvas)
	render_room.own_world_3d = true
	_sync_render_size()
	render_room.msaa_3d = Viewport.MSAA_2X
	render_room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(render_room)
	render_room.add_child(room)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_STOP
	picture.texture = render_room.get_texture()
	picture.gui_input.connect(_pick_world_point)
	canvas.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide.attach(room, actions, picture)

	var title: Label = Label.new()
	title.text = "Убежище"
	title.add_theme_font_override("font", SERIF)
	title.add_theme_font_size_override("font_size", 39)
	title.add_theme_color_override("font_color", PAPER)
	title.add_theme_color_override("font_outline_color", Color("#15171c"))
	title.add_theme_constant_override("outline_size", 7)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(title)
	_place(title, Rect2(0.032, 0.021, 0.31, 0.085))
	var altar: Button = _button("К Алтарю Корней", 19)
	altar.tooltip_text = "Подойти к алтарю, чтобы потратить янтарную смолу и Сердца Древа."
	altar.pressed.connect(_walk_to.bind(RefugeRoom.Station.ALTAR))
	actions.add_child(altar)
	_place(altar, Rect2(0.792, 0.035, 0.175, 0.056))

	biome_button = _button("Поход в биомы", 19)
	biome_button.tooltip_text = "Подготовить героя 20-го уровня и выбрать биом."
	biome_button.pressed.connect(biome_requested.emit)
	biome_button.hide()
	actions.add_child(biome_button)
	_place(biome_button, Rect2(0.792, 0.104, 0.175, 0.056))

	var prompt: CenterContainer = CenterContainer.new()
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(prompt)
	_place(prompt, Rect2(0.35, 0.919, 0.30, 0.054))
	interaction = _button("", 16, Vector2(10.0, 4.0))
	interaction.pressed.connect(_interact)
	interaction.hide()
	prompt.add_child(interaction)
	add_child(records)
	record_picker.title = "Добавить пластинку"
	record_picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	record_picker.access = FileDialog.ACCESS_FILESYSTEM
	record_picker.filters = PackedStringArray(["*.ogg, *.mp3, *.wav ; Музыка"])
	record_picker.file_selected.connect(_add_record)
	add_child(record_picker)
	var controls: Label = Label.new()
	controls.text = "WASD или ЛКМ · E — взаимодействие"
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", PAPER)
	controls.add_theme_color_override("font_outline_color", Color("#15171c"))
	controls.add_theme_constant_override("outline_size", 5)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(controls)
	_place(controls, Rect2(0.032, 0.931, 0.44, 0.046))
	var back: Button = _button("Главное меню", 19)
	back.pressed.connect(back_requested.emit)
	actions.add_child(back)
	_place(back, Rect2(0.809, 0.918, 0.158, 0.056))
	_build_details()
	visibility_changed.connect(_sync_room_visibility)
	_sync_room_visibility()


func _sync_room_visibility() -> void:
	var open: bool = is_visible_in_tree()
	if open:
		_sync_render_size()
		if main_view == null:
			main_view = get_viewport()
			main_3d_was_disabled = main_view.disable_3d
			main_view.disable_3d = true
	else:
		_restore_main_view()
	render_room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if open else SubViewport.UPDATE_DISABLED
	room.process_mode = Node.PROCESS_MODE_INHERIT if open else Node.PROCESS_MODE_DISABLED
	records.set_active(open)


func _exit_tree() -> void:
	_restore_main_view()


func _restore_main_view() -> void:
	if is_instance_valid(main_view):
		main_view.disable_3d = main_3d_was_disabled
	main_view = null


func _sync_render_size() -> void:
	render_room.size = RENDER_SIZE


func open_room(hero: Heroes.Kind, found: bool, traced: bool, arriving: bool, available: Array[Heroes.Kind] = RefugeProgress.STARTING_ROSTER) -> void:
	shard_found = found
	amulet_trace = traced
	details.hide()
	actions.show()
	show()
	guide.clear()
	room.visit(hero, found, traced, arriving, available)
	_refresh_prompt()


func _physics_process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if records.is_playing() and room.furnishings.record != null:
		room.furnishings.record.rotate_y(delta * TAU * 0.55)
	if details.visible:
		return
	var axis: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	room.step(axis, delta)
	_refresh_prompt()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or details.visible or room.station == RefugeRoom.Station.NONE:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		get_viewport().set_input_as_handled()
		_interact()


func _pick_world_point(event: InputEvent) -> void:
	if details.visible:
		return
	if event is InputEventMouseMotion:
		guide.focus_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		guide.go_to(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		guide.go_to(event.position)


func _refresh_prompt() -> void:
	var here: RefugeRoom.Station = room.station
	var nearby: bool = here != RefugeRoom.Station.NONE
	interaction.visible = nearby
	if not nearby:
		return
	var caption: String = room.caption(here)
	if here == RefugeRoom.Station.BENCH and shard_found:
		caption += " · улика"
	var prompt: String = "E  ·  " + caption
	if interaction.text != prompt:
		interaction.text = prompt


func _interact() -> void:
	room.reset_route()
	if RefugeRoom.RESIDENT_STATIONS.has(room.station):
		_show_resident(RefugeRoom.RESIDENT_STATIONS[room.station])
		return
	match room.station:
		RefugeRoom.Station.MAP:
			_show_map()
		RefugeRoom.Station.DOOR:
			depart_requested.emit()
		RefugeRoom.Station.BENCH:
			_show_bench()
		RefugeRoom.Station.ALTAR:
			_show_altar()
		RefugeRoom.Station.DANCERS:
			_show_cast()
		RefugeRoom.Station.DANCER_WINDOW, RefugeRoom.Station.DANCER_BENCH:
			_show_dancer(room.dancer_at(room.station))
		RefugeRoom.Station.RECORDS:
			_show_records()


func close_details() -> bool:
	if not details.visible:
		return false
	details.hide()
	actions.show()
	_refresh_prompt()
	if interaction.visible:
		interaction.grab_focus()
	return true


func _build_details() -> void:
	canvas.add_child(details)
	details.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame_style: StyleBoxFlat = _plate(Color("#1a2024"), GOLD.darkened(0.34), 1)
	frame_style.shadow_color = Color("#08090ab6")
	frame_style.shadow_size = 16
	frame_style.shadow_offset = Vector2(0, 7)
	detail_frame.add_theme_stylebox_override("panel", frame_style)
	details.add_child(detail_frame)
	detail_frame.draw.connect(_draw_detail_trim)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	detail_frame.add_child(stack)
	detail_section.add_theme_font_override("font", SERIF)
	detail_section.add_theme_font_size_override("font_size", 17)
	detail_section.add_theme_color_override("font_color", Color("#b09a78"))
	stack.add_child(detail_section)
	detail_title.add_theme_font_override("font", SERIF)
	detail_title.add_theme_font_size_override("font_size", 34)
	detail_title.add_theme_color_override("font_color", GOLD)
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(detail_title)
	var divider: HSeparator = HSeparator.new()
	var rule: StyleBoxLine = StyleBoxLine.new()
	rule.color = Color("#6a553e")
	rule.thickness = 1
	divider.add_theme_stylebox_override("separator", rule)
	stack.add_child(divider)
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_text.add_theme_font_size_override("font_size", 18)
	detail_text.add_theme_color_override("font_color", PAPER)
	stack.add_child(detail_text)
	detail_actions.add_theme_constant_override("separation", 9)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	stack.add_child(scroll)
	detail_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(detail_actions)
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	stack.add_child(footer)
	detail_back = _button("Закрыть   Esc", 19)
	detail_back.custom_minimum_size = Vector2(118.0, 40.0)
	detail_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	detail_back.pressed.connect(close_details)
	footer.add_child(detail_back)
	record_toggle = _button("Пауза", 17)
	record_toggle.pressed.connect(_toggle_record)
	footer.add_child(record_toggle)
	record_import = _button("Свой файл…", 17)
	record_import.pressed.connect(record_picker.popup_centered_ratio.bind(0.65))
	footer.add_child(record_import)
	details.hide()


func _draw_detail_trim() -> void:
	var accent: Color = Color("#b69466")
	var width: float = detail_frame.size.x
	var top: PackedVector2Array = PackedVector2Array([
		Vector2(width - 87, 13), Vector2(width - 57, 13), Vector2(width - 47, 21),
		Vector2(width - 37, 13), Vector2(width - 15, 13), Vector2(width - 15, 46),
	])
	detail_frame.draw_polyline(top, accent, 1.0, true)
	detail_frame.draw_circle(Vector2(width - 47, 21), 2.4, accent)


func _show_bench() -> void:
	var text: String = "В зажиме пусто. Осколок с показа мог уцелеть у Алтаря Жатвы в Роще."
	if shard_found:
		text = "Осколок точно вошёл в зажим. Эта колба проявляла демонов, чтобы их можно было ранить обычной сталью."
		if amulet_trace:
			text += "\n\nПосле победы над Сильварией искра ушла из амулета. На стекле проступил тот же знак."
	if reagent:
		text = "Мира восстановила реактив. Сквозь стекло видна золотая нить, которая связывала амулет с Шадоу."
	if not ending.is_empty():
		text += "\n\n" + _story_result()
	_show_details("Лаборатория", "Верстак Миры", text, false)
	_detail_row("Осколок колбы", "В зажиме на верстаке" if shard_found else "Награда за захват Алтаря Жатвы")
	_detail_row("След амулета", "Узор проступил на стекле" if amulet_trace else "Появится после победы над Сильварией")
	_detail_action("Сверить ход расследования", _show_evidence)


func _show_altar() -> void:
	if root_profile == null:
		_show_evidence()
		return
	if root_altar == null:
		root_altar = RootAltar.new()
		root_altar.closed.connect(close_details)
		root_altar.evidence_requested.connect(_show_evidence)
		details.add_child(root_altar)
	detail_frame.hide()
	actions.hide()
	details.color = Color.TRANSPARENT
	details.show()
	root_altar.open(root_profile)


func _story_result() -> String:
	if ending == "command":
		return "Сердце умолкло. Отряд ждёт твоих приказов. Мира следит за Шадоу."
	if ending == "refuse":
		return "Сердце умолкло. Ты отказался от власти. Теперь отряд принимает решения вместе."
	return "Останови Сердце Терновника и выясни, куда ведёт нить."


func _show_evidence() -> void:
	var task: String = "Ищи реактив Миры за северным шлюзом Водоводов." if amulet_trace else (
		"Победи Сильварию, чтобы сравнить её амулет с осколком." if shard_found else "Захвати Алтарь Жатвы в Роще и забери его награду.")
	if reagent:
		task = _story_result()
	_show_details("Следы из забегов", "Алтарь Корней", task, false)
	_detail_row("Тихая роща", "Осколок найден" if shard_found else "Осколок ещё предстоит найти")
	_detail_row("Чертог Сильварии", "След амулета найден" if amulet_trace else "След амулета ещё предстоит найти")
	_detail_row("Водоводы", "Реактив Миры найден" if reagent else "Пройди шлюз Смотрителя")
	_detail_row("Колыбель семени", "Сердце повержено" if not ending.is_empty() else "Разорви питающие связи")
	_detail_action("К верстаку Миры", _walk_to.bind(RefugeRoom.Station.BENCH))


func _show_map() -> void:
	_show_details("Маршрут забега", "Карта Рощи", "Через Чертог Сильварии и Водоводы к Сердцу Терновника.", false)
	_detail_row("Алтарь Жатвы", "Удерживай круг захвата. Награда восстановит здоровье или усилит урон.")
	_detail_row("Чертог Сильварии", "Портал открывается после последнего натиска. Победа открывает дорогу в Водоводы.")
	_detail_row("Корневые водоводы", "Победи Смотрителя и забери реактив за шлюзом.")
	_detail_row("Колыбель семени", "Разбей наросты в обоих крыльях, чтобы открыть мост.")
	if biome_button.visible:
		_detail_action("Подготовиться к биомам", biome_requested.emit)
	_detail_action("Выбрать героя и выйти", depart_requested.emit)


func _show_resident(kind: Heroes.Kind) -> void:
	var profile: Heroes.Profile = Heroes.profile(kind)
	_show_details(profile.role, profile.name, RESIDENT_LINES[kind], false)
	_detail_row(profile.attack, profile.attack_description)
	_detail_row(profile.skill, profile.skill_description)
	_detail_row("Печать Возвышения", profile.seal)


func _show_cast() -> void:
	_show_details("Танцевальный зал", "Танцовщицы", "Пригласи одну из них выступить или поговори с ней у сцены.", true)
	for index: int in RefugeDancers.TITLES.size():
		if room.dancers.models.has(index):
			var state: String = "на сцене" if room.dancers.dancer_index == index else "отдыхает"
			_detail_action("%s  ·  %s" % [RefugeDancers.TITLES[index], state], _show_dancer.bind(index))


func _show_dancer(index: int) -> void:
	if index < 0 or index >= RefugeDancers.TITLES.size():
		return
	var performing: bool = room.dancers.dancer_index == index
	_show_details("На сцене" if performing else "У сцены", RefugeDancers.TITLES[index], DANCER_LINES[index], true)
	if not performing:
		_detail_action("Пригласить выступить", _perform.bind(index))
	_detail_action("Выбрать танцовщицу", _show_cast)
	_detail_action("Поставить пластинку", _walk_to.bind(RefugeRoom.Station.RECORDS))


func _perform(index: int) -> void:
	if room.dancers.select_dancer(index):
		_show_dancer(index)


func _show_records() -> void:
	var state: String = "Сейчас играет" if records.is_playing() else "На паузе"
	var track: String = records.record_name(records.chosen)
	var description: String = "Нет пластинок" if track.is_empty() else "%s · %s" % [state, track]
	_show_details("Танцевальный зал", "Граммофон", description, true)
	_place(detail_frame, Rect2(0.041, 0.175, 0.32, 0.73))
	record_toggle.text = "Пауза" if records.is_playing() else "Играть"
	record_toggle.visible = not records.paths.is_empty()
	record_import.show()
	for index: int in records.paths.size():
		var title: String = records.record_name(index)
		if index == records.chosen:
			title = "♪   " + title
		_detail_action(title, _choose_record.bind(index))
	if not records.status.is_empty():
		_detail_row("Пластинка", records.status)


func _choose_record(index: int) -> void:
	records.select_record(index)
	_show_records()


func _toggle_record() -> void:
	records.toggle_playback()
	_show_records()


func _add_record(path: String) -> void:
	records.add_record(path)
	_show_records()


func _walk_to(spot: RefugeRoom.Station) -> void:
	close_details()
	room.request_route(room.marker(spot))


func _show_details(section: String, heading: String, description: String, keep_stage_visible: bool) -> void:
	if root_altar != null:
		root_altar.hide()
	detail_frame.show()
	record_toggle.hide()
	record_import.hide()
	for control: Node in detail_actions.get_children():
		detail_actions.remove_child(control)
		control.queue_free()
	detail_section.text = section
	detail_title.text = heading
	detail_text.text = description
	details.color = Color("#0d111729")
	var right_side: bool = not keep_stage_visible and room.marker(room.station).x < float(render_room.size.x) * 0.55
	_place(detail_frame, Rect2(0.638 if right_side else 0.041, 0.208, 0.32, 0.66))
	actions.hide()
	details.show()
	detail_back.grab_focus()


func _detail_action(title: String, callback: Callable) -> void:
	var button: Button = _button(title, 19)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.pressed.connect(callback)
	detail_actions.add_child(button)


func _detail_row(title: String, description: String) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _plate(Color("#20272a"), Color("#5a4b3b"), 1))
	detail_actions.add_child(panel)
	var stack: VBoxContainer = VBoxContainer.new()
	panel.add_child(stack)
	var label: Label = Label.new()
	label.text = title
	label.add_theme_font_override("font", SERIF)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", GOLD)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(label)
	var body: Label = Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", PAPER)
	stack.add_child(body)


func _place(control: Control, bounds: Rect2) -> void:
	control.set_anchor_and_offset(SIDE_RIGHT, bounds.end.x, 0.0, false)
	control.set_anchor_and_offset(SIDE_BOTTOM, bounds.end.y, 0.0, false)
	control.set_anchor_and_offset(SIDE_LEFT, bounds.position.x, 0.0, false)
	control.set_anchor_and_offset(SIDE_TOP, bounds.position.y, 0.0, false)


func _button(caption: String, font_size: int, padding: Vector2 = Vector2(18.0, 10.0)) -> Button:
	var button: Button = Button.new()
	button.text = caption
	_style_button(button, font_size, padding)
	return button


func _style_button(button: Button, font_size: int, padding: Vector2) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", SERIF)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", PAPER)
	button.add_theme_color_override("font_focus_color", PAPER)
	button.add_theme_stylebox_override("normal", _plate(INK, GOLD.darkened(0.53), 1, padding))
	button.add_theme_stylebox_override("hover", _plate(Color("#2f302b"), GOLD, 1, padding))
	button.add_theme_stylebox_override("pressed", _plate(Color("#232725"), GOLD, 1, padding))
	var focus: StyleBoxFlat = _plate(Color.TRANSPARENT, GOLD, 2, padding)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)


func _plate(tone: Color, edge: Color, stroke: int, padding: Vector2 = Vector2(18.0, 10.0)) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = tone
	box.border_color = edge
	box.set_corner_radius_all(4)
	box.set_border_width_all(stroke)
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box
