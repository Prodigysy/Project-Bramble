extends Control

signal choice_selected(index: int)

var heading := Label.new()
var details := Label.new()
var message := Label.new()
var overlay := ColorRect.new()
var menu := VBoxContainer.new()
var title := Label.new()
var subtitle := Label.new()
var buttons: Array[Button] = []


func _ready() -> void:
	for label in [heading, details, message]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		label.add_theme_color_override("font_shadow_color", Color("#090b12"))
		label.add_theme_constant_override("shadow_offset_y", 2)
	heading.position = Vector2(32, 20)
	heading.add_theme_font_size_override("font_size", 25)
	details.position = Vector2(32, 56)
	details.add_theme_font_size_override("font_size", 18)
	message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	message.offset_top = 21
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	message.offset_right = -32
	message.add_theme_color_override("font_color", Color("#f1ca84"))

	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.025, 0.03, 0.055, 0.90)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(menu)
	menu.custom_minimum_size.x = 470
	menu.add_theme_constant_override("separation", 12)
	for label in [title, subtitle]:
		menu.add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color("#f1ca84"))
	subtitle.add_theme_font_size_override("font_size", 18)
	overlay.hide()


func show_menu(caption: String, description: String, options: Array[String]) -> void:
	for button in buttons:
		menu.remove_child(button)
		button.queue_free()
	buttons.clear()
	title.text = caption
	subtitle.text = description
	for index in options.size():
		var button := Button.new()
		button.text = options[index]
		button.custom_minimum_size.y = 56
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(_activate.bind(index))
		menu.add_child(button)
		buttons.append(button)
	overlay.show()
	if not buttons.is_empty():
		buttons[0].grab_focus()


func _activate(index: int) -> void:
	choice_selected.emit(index)
