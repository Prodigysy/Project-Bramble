extends Control

signal depart_requested
signal back_requested

const RefugeDancers = preload("res://game/refuge_dancers.gd")
const RefugeRoom = preload("res://game/refuge_room.gd")
const Heroes = preload("res://game/heroes.gd")
const SERIF: Font = preload("res://art/ui/glossary/Alegreya.ttf")
const PAPER: Color = Color("#f3e8d5")
const GOLD: Color = Color("#ddba80")
const INK: Color = Color("#171a1eea")

var canvas: Control = Control.new()
var picture: TextureRect = TextureRect.new()
var render_room: SubViewport = SubViewport.new()
var room: RefugeRoom = RefugeRoom.new()
var actions: Control = Control.new()
var interaction: Button
var dancer_choice: OptionButton = OptionButton.new()
var details: ColorRect = ColorRect.new()
var detail_frame: PanelContainer = PanelContainer.new()
var detail_title: Label = Label.new()
var detail_text: Label = Label.new()
var detail_back: Button
var shard_found: bool
var amulet_trace: bool


func _ready() -> void:
	var layout: AspectRatioContainer = AspectRatioContainer.new()
	layout.ratio = 16.0 / 9.0
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(canvas)
	render_room.own_world_3d = true
	render_room.size = Vector2i(1280, 720)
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

	interaction = _button("", 19)
	interaction.pressed.connect(_interact)
	interaction.hide()
	actions.add_child(interaction)
	_style_button(dancer_choice, 19)
	dancer_choice.accessibility_name = "Танцовщицы Убежища"
	dancer_choice.tooltip_text = "Выбрать танцовщицу"
	for caption: String in RefugeDancers.TITLES:
		dancer_choice.add_item(caption)
	dancer_choice.item_selected.connect(_select_dancer)
	var controls: Label = Label.new()
	controls.text = "WASD / стрелки · E — взаимодействие"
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
	render_room.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if open else SubViewport.UPDATE_DISABLED
	room.process_mode = Node.PROCESS_MODE_INHERIT if open else Node.PROCESS_MODE_DISABLED


func open_room(hero: Heroes.Kind, found: bool, traced: bool, arriving: bool) -> void:
	shard_found = found
	amulet_trace = traced
	details.hide()
	actions.show()
	show()
	room.visit(hero, found, traced, arriving)
	_refresh_prompt()


func _physics_process(delta: float) -> void:
	if not is_visible_in_tree() or details.visible:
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		room.request_route(event.position / picture.size * Vector2(render_room.size))
	elif event is InputEventScreenTouch and event.pressed:
		room.request_route(event.position / picture.size * Vector2(render_room.size))


func _refresh_prompt() -> void:
	var here: RefugeRoom.Station = room.station
	var nearby: bool = here != RefugeRoom.Station.NONE
	interaction.visible = nearby
	if not nearby:
		return
	var caption: String = RefugeRoom.CAPTIONS[here]
	if here == RefugeRoom.Station.BENCH and shard_found:
		caption += " · улика"
	interaction.text = "E   " + caption
	interaction.size = interaction.get_combined_minimum_size()
	var anchor: Vector2 = room.marker(here) / Vector2(render_room.size) * canvas.size
	interaction.position = (anchor - Vector2(interaction.size.x * 0.5, interaction.size.y + 13.0)).round()


func _interact() -> void:
	room.reset_route()
	match room.station:
		RefugeRoom.Station.MAP, RefugeRoom.Station.DOOR:
			depart_requested.emit()
		RefugeRoom.Station.BENCH:
			_show_bench()
		RefugeRoom.Station.ALTAR:
			_show_altar()
		RefugeRoom.Station.DANCERS:
			_show_details("Танцовщицы", "", true)


func _select_dancer(index: int) -> void:
	if room.dancers.select_dancer(index):
		dancer_choice.select(index)
	elif room.dancers.dancer_index >= 0:
		dancer_choice.select(room.dancers.dancer_index)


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
	detail_frame.add_theme_stylebox_override("panel", _plate(Color("#1b2024"), GOLD.darkened(0.38), 1))
	details.add_child(detail_frame)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 13)
	detail_frame.add_child(stack)
	detail_title.add_theme_font_override("font", SERIF)
	detail_title.add_theme_font_size_override("font_size", 34)
	detail_title.add_theme_color_override("font_color", GOLD)
	stack.add_child(detail_title)
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_text.add_theme_font_size_override("font_size", 18)
	detail_text.add_theme_color_override("font_color", PAPER)
	detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(detail_text)
	stack.add_child(dancer_choice)
	detail_back = _button("Назад", 20)
	detail_back.custom_minimum_size = Vector2(118.0, 40.0)
	detail_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	detail_back.pressed.connect(close_details)
	stack.add_child(detail_back)
	details.hide()


func _show_bench() -> void:
	var text: String = "В зажиме пусто. Осколок с показа мог уцелеть у Алтаря Жатвы в Роще."
	if shard_found:
		text = "Осколок точно вошёл в зажим. Эта колба проявляла демонов, чтобы их можно было ранить обычной сталью."
		if amulet_trace:
			text += "\n\nПосле победы над Сильварией искра ушла из амулета. На стекле проступил тот же знак."
	_show_details("Верстак Миры", text)


func _show_altar() -> void:
	_show_details("Алтарь Корней", "Здесь трофеи из забегов будут открывать постоянные улучшения героев. Алтарь пока спит.")


func _show_details(heading: String, description: String, dance: bool = false) -> void:
	detail_title.text = heading
	detail_text.text = description
	detail_text.visible = not description.is_empty()
	dancer_choice.visible = dance
	details.color = Color(0, 0, 0, 0) if dance else Color("#0d1117b8")
	_place(detail_frame, Rect2(0.05, 0.685, 0.28, 0.25) if dance else Rect2(0.27, 0.28, 0.46, 0.43))
	if dance:
		dancer_choice.select(room.dancers.dancer_index)
	actions.hide()
	details.show()
	if dance:
		dancer_choice.grab_focus()
	else:
		detail_back.grab_focus()


func _place(control: Control, bounds: Rect2) -> void:
	control.set_anchor_and_offset(SIDE_RIGHT, bounds.end.x, 0.0, false)
	control.set_anchor_and_offset(SIDE_BOTTOM, bounds.end.y, 0.0, false)
	control.set_anchor_and_offset(SIDE_LEFT, bounds.position.x, 0.0, false)
	control.set_anchor_and_offset(SIDE_TOP, bounds.position.y, 0.0, false)


func _button(caption: String, font_size: int) -> Button:
	var button: Button = Button.new()
	button.text = caption
	_style_button(button, font_size)
	return button


func _style_button(button: Button, font_size: int) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", SERIF)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", PAPER)
	button.add_theme_color_override("font_focus_color", PAPER)
	button.add_theme_stylebox_override("normal", _plate(INK, GOLD.darkened(0.53), 1))
	button.add_theme_stylebox_override("hover", _plate(Color("#2f302b"), GOLD, 1))
	button.add_theme_stylebox_override("pressed", _plate(Color("#232725"), GOLD, 1))
	var focus: StyleBoxFlat = _plate(Color.TRANSPARENT, GOLD, 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)


func _plate(tone: Color, edge: Color, stroke: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = tone
	box.border_color = edge
	box.set_corner_radius_all(4)
	box.set_border_width_all(stroke)
	box.content_margin_left = 18.0
	box.content_margin_right = 18.0
	box.content_margin_top = 10.0
	box.content_margin_bottom = 10.0
	return box
