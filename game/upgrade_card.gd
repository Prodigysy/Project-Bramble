extends Control

const Thorns = preload("res://game/thorn_ui.gd")
const Sigils = preload("res://game/root_sigils.gd")
const Build = preload("res://game/class_build.gd")
const Skills = preload("res://game/run_skills.gd")
const Profile = preload("res://game/root_profile.gd")
var accent: Color = Thorns.GOLD
var rank: int = 0
var maximum: int = 0
var order: int = 0
var sigil: int = -1
var paired: bool = false
var focus: float = 0.0
var button: Button


func setup(source: Button, index: int, width: float, height: float, tint: Color, category: String) -> void:
	button = source
	order = index + 1
	accent = tint
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.custom_minimum_size = Vector2(width, height)
	Thorns.dress(button, Thorns.Finish.CARD, accent)
	button.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.focus_entered.connect(set_process.bind(true))
	button.focus_exited.connect(set_process.bind(true))
	set_process(false)
	var tag: Label = _copy(category, 21, 28, 16, accent, true)
	tag.uppercase = true
	tag.add_theme_constant_override("outline_size", 3)
	tag.add_theme_color_override("font_outline_color", Color("#160d13"))
	button.accessibility_name = category


func common(kind: Skills.Kind, tier: int, icon: Texture2D) -> void:
	rank = tier
	maximum = Skills.Growth.MAX_RANK
	var image: TextureRect = TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = icon
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(image)
	image.set_anchors_preset(Control.PRESET_CENTER_TOP)
	image.offset_left = -37.0
	image.offset_right = 37.0
	image.offset_top = 65.0
	image.offset_bottom = 139.0
	summary(Skills.NAMES[kind], Skills.description(kind, tier))


func branch(id: Build.Branch, tier: int, mutation: Build.Fusion, badge: Control, preview: bool = false) -> void:
	rank = tier
	maximum = Build.MAX_RANK
	paired = mutation != Build.Fusion.NONE
	add_child(badge)
	badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	badge.offset_left = -29.0
	badge.offset_right = 29.0
	badge.offset_top = 73.0
	badge.offset_bottom = 131.0
	badge.pivot_offset = Vector2(29, 29)
	badge.scale = Vector2.ONE * 1.48
	summary(Build.BRANCH_NAMES[id], Build.rank_text(id, 1 if preview else rank))
	if preview:
		var details: PackedStringArray = PackedStringArray()
		for step: int in range(1, tier + 1):
			details.append("%d. %s" % [step, Build.rank_text(id, step)])
		button.tooltip_text = "\n".join(details)
		button.accessibility_description = button.tooltip_text
	if paired:
		var recipe: String = Build.fusion_name(mutation)
		var effect: String = Build.fusion_text(mutation)
		_copy("МУТАЦИЯ", 315, 24, 15, Thorns.GOLD, true)
		_copy(recipe, 340, 37, 20, Thorns.IVORY, true)
		_copy(effect, 380, 95, 16, Thorns.PALE)
		button.accessibility_description += " Мутация «%s». %s" % [recipe, effect]


func mastery(heading: String, change: String, trait_name: String, effect: String, tier: int, symbol: int) -> void:
	sigil = symbol
	maximum = 3
	rank = tier
	_copy(heading, 151, 29, 22, Thorns.IVORY, true)
	_copy(change, 179, 25, 17, accent, true)
	_copy(trait_name, 219, 32, 18, Thorns.IVORY if tier > 0 else Thorns.GOLD, true)
	_copy(effect, 251, 91, 17, Thorns.PALE)
	button.accessibility_name += ". " + heading
	button.accessibility_description = "%s. %s. %s" % [change, trait_name, effect]


func reward(heading: String, description: String, symbol: int) -> void:
	sigil = symbol
	summary(heading, description)


func summary(heading: String, description: String) -> void:
	var compact: bool = button.custom_minimum_size.x < 250.0
	_copy(heading, 153, 55, 20 if compact else 23, Thorns.IVORY, true)
	_copy(description, 218, 92 if paired else 122, 17 if paired or compact else 18, Thorns.PALE)
	button.accessibility_name += ". " + heading
	if maximum > 0:
		button.accessibility_name += ". Ранг %d из %d" % [rank, maximum]
	button.accessibility_description = description


func _copy(value: String, top: float, height: float, pixels: int, tint: Color, strong: bool = false) -> Label:
	var label: Label = Thorns.label(self, value, pixels, tint, strong, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_left = 17.0
	label.offset_right = -17.0
	label.offset_top = top
	label.offset_bottom = top + height
	label.add_theme_constant_override("line_spacing", -3)
	var font: Font = label.get_theme_font("font")
	var width: float = button.custom_minimum_size.x - 34.0
	while pixels > 15:
		var measured: float = font.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_CENTER, width, pixels).y
		var lines: int = maxi(1, roundi(measured / font.get_height(pixels)))
		if measured - 3.0 * (lines - 1) <= height:
			break
		pixels -= 1
	label.add_theme_font_size_override("font_size", pixels)
	label.set_meta("available_height", height)
	return label


func _process(delta: float) -> void:
	var target: float = 1.0 if button.has_focus() else 0.0
	focus = move_toward(focus, target, delta * 6.5)
	queue_redraw()
	if focus == target:
		set_process(false)


func _draw() -> void:
	var middle: float = size.x * 0.5
	var at: Vector2 = Vector2(middle, 102.0)
	var rim: Color = accent.darkened(0.35 - focus * 0.27)
	for i: int in 10:
		draw_circle(at, 52.0 + i * 4.0, Color(accent, (0.008 + focus * 0.006) * (1.0 - i * 0.095)))
	draw_circle(at, 48.0, Color("#0e0e14"), true, -1.0, true)
	draw_circle(at, 48.0, rim, false, 1.2, true)
	for i: int in 4:
		var start: float = PI * i * 0.5
		draw_arc(at, 51.0, start + 0.10, start + PI * 0.5 - 0.10, 20, Color(rim, 0.67), 0.8, true)
		Thorns.Inlay.gem(self, at + Vector2.from_angle(start) * 50.0, 3.2, 3.2, accent)
	for side: float in [-1.0, 1.0]:
		Thorns.Inlay.sprig(self, at + Vector2.RIGHT * side * 54.0, side, minf(middle - 80.0, 45.0), Color(rim, 0.85))
	if sigil >= 0:
		Sigils.draw(self, sigil, at, 1.95, accent)
		draw_set_transform(Vector2.ZERO)
	var count: int = maxi(1, maximum)
	for i: int in count:
		var x: float = middle + (i - (count - 1) * 0.5) * 16.0
		Thorns.Inlay.gem(self, Vector2(x, 210), 5.0, 5.0, rim)
		Thorns.Inlay.gem(self, Vector2(x, 210), 3.4, 3.4, accent if i < rank or maximum == 0 else Color("#21161b"))
	if paired:
		for side: float in [-1.0, 1.0]:
			var edge: Vector2 = Vector2(middle + 54.0 * side, 328.0)
			draw_line(edge, Vector2(middle + (middle - 25.0) * side, 328.0), Thorns.BRASS, 0.9, true)
	var key: Vector2 = Vector2(middle, size.y - 27.0)
	Thorns.Inlay.gem(self, key, 17, 15, rim)
	Thorns.Inlay.gem(self, key, 15, 13, Color("#191219"))
	draw_string(Thorns.display_font(), key + Vector2(-12, 5), str(order), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, accent)
