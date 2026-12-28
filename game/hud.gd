extends Control

signal choice_selected(index: int)
signal audio_level_changed(channel: int, volume: float)

const Heroes = preload("res://game/heroes.gd")
const ClassBuild = preload("res://game/class_build.gd")
const Glossary = preload("res://game/glossary.gd")
const GrovePauseMap = preload("res://game/grove_pause_map.gd")
const RunSkills = preload("res://game/run_skills.gd")
const RunHistory = preload("res://game/run_history.gd")
const RefugeView = preload("res://game/refuge_view.gd")
const SKILL_ATLAS: Texture2D = preload("res://art/skill-icons-atlas.png")
const HOME_ART: String = "res://art/ui/main-menu/throne-hall-with-vines.png"
const HOME_CANDLELIGHT: Shader = preload("res://game/throne_candlelight.gdshader")
const HOME_BANNER_ART: String = "res://art/ui/main-menu/throne-banners.png"
const HOME_BANNER_WIND: Shader = preload("res://game/throne_banner.gdshader")
const HOME_CLEAN_FLOOR: String = "res://art/ui/main-menu/throne-hall-clean.png"
const HOME_VINE_WIND: Shader = preload("res://game/throne_vine.gdshader")
const SUBMENU_ART: String = "res://art/ui/main-menu/throne-hall-interior.png"
const CODEX_ART: String = "res://art/ui/glossary/codex-panel.png"
const CODEX_FONT_PATH: String = "res://art/ui/glossary/Alegreya.ttf"
const FOE_ATLAS: String = "res://art/ui/glossary/enemy-portraits.png"
const HOME_ART_SIZE: Vector2 = Vector2(1672.0, 941.0)
const HOME_EXIT: int = 4
const HOME_WATERWORKS: int = 5
const HOME_CONTINUE: int = 6
const HOME_REFUGE: int = 7
const REFUGE_DEPART: int = 0
const REFUGE_BACK: int = 1
const REROLL: int = 1001
const BANISH: int = 1002
const HOME_BANNER_RECTS: Array[Rect2] = [Rect2(212, 107, 92, 338), Rect2(1380, 107, 91, 338)]
const HOME_BANNER_REGIONS: Array[Rect2] = [Rect2(249, 14, 248, 993), Rect2(1034, 16, 252, 991)]
const HOME_BANNER_PADDING: Vector2 = Vector2(17.0, 12.0)
const HOME_VINE_RECTS: Array[Rect2] = [Rect2(0, 692, 620, 249), Rect2(1052, 692, 620, 249)]
const HOME_ACTION_RECTS: Array[Rect2] = [
	Rect2(600.0, 616.0, 472.0, 77.0),
	Rect2(658.0, 696.0, 356.0, 58.0),
	Rect2(658.0, 758.0, 356.0, 58.0),
	Rect2(658.0, 820.0, 356.0, 58.0),
]
const HOME_EXIT_RECT: Rect2 = Rect2(1538.0, 38.0, 83.0, 75.0)
const HOME_TEST_RECT: Rect2 = Rect2(1179.0, 842.0, 408.0, 64.0)
const HOME_REFUGE_RECT: Rect2 = Rect2(85.0, 842.0, 284.0, 64.0)
const THRONE_TRIM: Color = Color("#ac6971")
const THRONE_INK: Color = Color("#201619f4")
const GOLD := Color("#e8c48b")
const PAPER := Color("#f4e8d8")
const MUTED := Color("#b8b2c3")
const HEALTH := Color("#dc617b")
const EXPERIENCE := Color("#75dfca")

class Meter extends Control:
	var tint: Color
	var target := 0.0
	var shown := 0.0
	var trail := 0.0
	var trail_delay := 0.0

	func set_fill(fraction: float, snap: bool = false) -> void:
		fraction = clampf(fraction, 0.0, 1.0)
		if fraction < target:
			trail_delay = 0.30
		target = fraction
		if snap:
			shown = target
			trail = target
			trail_delay = 0.0
			queue_redraw()

	func _process(delta: float) -> void:
		if shown == target and trail == target:
			return
		shown = move_toward(shown, target, delta * 2.8)
		trail_delay = maxf(0.0, trail_delay - delta)
		if shown > trail:
			trail = shown
		elif trail_delay <= 0.0:
			trail = move_toward(trail, shown, delta * 0.75)
		queue_redraw()

	func _draw() -> void:
		var track := Rect2(Vector2.ZERO, size)
		draw_rect(track, Color("#0e111b"))
		draw_rect(track.grow(1.0), Color("#514455"), false, 1.0)
		if trail > shown:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * trail, size.y)), tint.darkened(0.54))
		if shown > 0.0:
			var span := size.x * shown
			draw_rect(Rect2(Vector2.ZERO, Vector2(span, size.y)), tint.darkened(0.28))
			draw_rect(Rect2(Vector2.ZERO, Vector2(span, 3)), tint)
			draw_line(Vector2(span, 0), Vector2(span, size.y), tint.lightened(0.33), 2.0)
		for index in range(1, 4):
			var x := size.x * index / 4.0
			draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(0.05, 0.05, 0.08, 0.40))


class BuildRow extends HBoxContainer:
	func _make_custom_tooltip(for_text: String) -> Object:
		if for_text.is_empty():
			return null
		var panel: PanelContainer = PanelContainer.new()
		var frame: StyleBoxFlat = StyleBoxFlat.new()
		frame.bg_color = Color("#171b28f7")
		frame.border_color = Color("#8a795c")
		frame.set_border_width_all(1)
		frame.set_corner_radius_all(6)
		frame.content_margin_left = 12.0
		frame.content_margin_right = 12.0
		frame.content_margin_top = 8.0
		frame.content_margin_bottom = 8.0
		panel.add_theme_stylebox_override("panel", frame)
		var description: Label = Label.new()
		description.custom_minimum_size.x = 280.0
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_font_size_override("font_size", 14)
		description.add_theme_color_override("font_color", Color("#f4e8d8"))
		description.text = for_text
		panel.add_child(description)
		return panel


static var ui_textures: Dictionary[String, Texture2D] = {}

var status := Control.new()
var hero_name := Label.new()
var health_text := Label.new()
var xp_text := Label.new()
var level_text := Label.new()
var skill_text := Label.new()
var map_hint: Label = Label.new()
var aim_text: Label = Label.new()
var build_panel: PanelContainer = PanelContainer.new()
var branch_rows: Array[BuildRow] = []
var branch_labels: Array[Label] = []
var equipped_rows: Array[BuildRow] = []
var equipped_labels: Array[Label] = []
var equipped_icons: Array[TextureRect] = []
var equipped_kinds: Array[int] = []
var objective_text := Label.new()
var time_text := Label.new()
var message := Label.new()
var health_bar := Meter.new()
var xp_bar := Meter.new()
var last_level := 0
var overlay := ColorRect.new()
var home_screen: ColorRect = ColorRect.new()
var home_actions: Control = Control.new()
var play_glow: Polygon2D = Polygon2D.new()
var submenu_art: TextureRect = TextureRect.new()
var throne_font: SystemFont = SystemFont.new()
var codex_frame: StyleBox
var codex_font: Font
var codex_heading_font: Font
var foe_atlas: Texture2D
var menu := VBoxContainer.new()
var title := Label.new()
var subtitle := Label.new()
var options_row := HBoxContainer.new()
var volume_panel: PanelContainer
var results_panel := PanelContainer.new()
var results_grid := GridContainer.new()
var details_scroll: ScrollContainer = ScrollContainer.new()
var details_list: VBoxContainer = VBoxContainer.new()
var minimap: GrovePauseMap = GrovePauseMap.new()
var map_overlay: GrovePauseMap = GrovePauseMap.new()
var buttons: Array[Button] = []
var checkpoint_caption: String = ""
var refuge_view: RefugeView


func _ready() -> void:
	add_child(status)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := ColorRect.new()
	background.color = Color("#15162133")
	background.size = Vector2(1280, 92)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(background)
	var edge := ColorRect.new()
	edge.color = Color(GOLD.darkened(0.52), 0.28)
	edge.position.y = 91
	edge.size = Vector2(1280, 1)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(edge)
	_place_label(hero_name, Rect2(34, 9, 155, 26), 19, PAPER)
	_place_label(health_text, Rect2(184, 11, 146, 25), 16, HEALTH, HORIZONTAL_ALIGNMENT_RIGHT)
	_place_meter(health_bar, Vector2(34, 39), HEALTH)
	_place_label(skill_text, Rect2(34, 54, 335, 27), 15, GOLD)
	_place_label(objective_text, Rect2(354, 7, 572, 22), 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(time_text, Rect2(354, 25, 572, 39), 27, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(message, Rect2(354, 60, 572, 26), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(level_text, Rect2(950, 9, 125, 26), 19, PAPER)
	_place_label(xp_text, Rect2(1071, 11, 175, 25), 16, EXPERIENCE, HORIZONTAL_ALIGNMENT_RIGHT)
	_place_meter(xp_bar, Vector2(950, 39), EXPERIENCE)
	_place_label(aim_text, Rect2(920, 54, 326, 27), 15, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	_setup_run_panels()
	status.hide()

	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.036, 0.038, 0.063, 0.94)
	submenu_art.texture = _load_ui_texture(SUBMENU_ART)
	submenu_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	submenu_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	submenu_art.self_modulate = Color("#61494c")
	submenu_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(submenu_art)
	submenu_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	submenu_art.hide()
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(menu)
	menu.custom_minimum_size.x = 496
	menu.add_theme_constant_override("separation", 14)
	for label in [title, subtitle]:
		menu.add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 43)
	title.add_theme_color_override("font_color", GOLD)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", MUTED)
	menu.add_child(options_row)
	options_row.alignment = BoxContainer.ALIGNMENT_CENTER
	options_row.add_theme_constant_override("separation", 16)
	menu.add_child(results_panel)
	results_panel.add_theme_stylebox_override("panel", _button_style(Color("#191b29"), GOLD.darkened(0.58), 1))
	results_panel.add_child(results_grid)
	results_grid.columns = 2
	results_grid.add_theme_constant_override("h_separation", 38)
	results_grid.add_theme_constant_override("v_separation", 16)
	results_panel.hide()
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.follow_focus = true
	details_scroll.focus_mode = Control.FOCUS_ALL
	menu.add_child(details_scroll)
	details_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_list.add_theme_constant_override("separation", 8)
	details_scroll.add_child(details_list)
	details_scroll.hide()
	_setup_home_screen()
	overlay.hide()


func _setup_run_panels() -> void:
	status.add_child(map_overlay)
	map_overlay.position = Vector2(143.0, 67.0)
	map_overlay.size = Vector2(994.0, 586.0)
	map_overlay.hide()

	minimap.compact = true
	status.add_child(minimap)
	minimap.position = Vector2(24.0, 557.0)
	minimap.size = Vector2(204.0, 118.0)
	map_overlay.visibility_changed.connect(func() -> void:
		build_panel.visible = not map_overlay.visible
		minimap.visible = not map_overlay.visible
		minimap.queue_redraw()
	)
	map_hint.text = "Карта  [M]"
	_place_label(map_hint, Rect2(24.0, 678.0, 204.0, 24.0), 15, PAPER, HORIZONTAL_ALIGNMENT_CENTER)

	build_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: StyleBoxFlat = _button_style(Color("#151822df"), Color("#8a795c"), 1)
	frame.content_margin_left = 8.0
	frame.content_margin_right = 8.0
	frame.content_margin_top = 5.0
	frame.content_margin_bottom = 5.0
	build_panel.add_theme_stylebox_override("panel", frame)
	status.add_child(build_panel)
	build_panel.position = Vector2(1052.0, 557.0)
	build_panel.custom_minimum_size = Vector2(204.0, 118.0)
	var body: VBoxContainer = VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 2)
	build_panel.add_child(body)
	_card_label(body, "Мой билд", 14, GOLD)
	for index: int in 2:
		var branch: BuildRow = BuildRow.new()
		branch.mouse_filter = Control.MOUSE_FILTER_PASS
		body.add_child(branch)
		branch_rows.append(branch)
		branch_labels.append(_card_label(branch, "", 13, MUTED))
	for slot: int in RunSkills.SLOT_COUNT:
		var row: BuildRow = BuildRow.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_theme_constant_override("separation", 5)
		body.add_child(row)
		equipped_rows.append(row)
		var slot_icon: TextureRect = TextureRect.new()
		slot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_icon.custom_minimum_size = Vector2(17.0, 17.0)
		row.add_child(slot_icon)
		equipped_icons.append(slot_icon)
		equipped_kinds.append(-1)
		var skill_label: Label = _card_label(row, "", 13, PAPER)
		skill_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skill_label.clip_text = true
		skill_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		equipped_labels.append(skill_label)


func update_class_build(build: ClassBuild) -> void:
	for index: int in branch_rows.size():
		var label: Label = branch_labels[index]
		var row: BuildRow = branch_rows[index]
		row.visible = build.fusion == ClassBuild.Fusion.NONE or index == 0
		label.text = "Ветка %d · не выбрана" % (index + 1)
		row.tooltip_text = "Первая ветка доступна на 2-м уровне" if index == 0 else "Вторая ветка доступна с 4-го уровня"
		if build.fusion != ClassBuild.Fusion.NONE and index == 0:
			label.text = ClassBuild.fusion_name(build.fusion)
			row.tooltip_text = "%s\n%s" % [label.text, ClassBuild.fusion_text(build.fusion)]
		elif index < build.selected.size():
			var branch: ClassBuild.Branch = build.selected[index]
			var rank: int = build.ranks[branch]
			label.text = "%s · %d/3" % [ClassBuild.BRANCH_NAMES[branch], rank]
			var descriptions: PackedStringArray = [label.text]
			for stage_rank: int in range(1, rank + 1):
				descriptions.append("%d. %s" % [stage_rank, ClassBuild.rank_text(branch, stage_rank)])
			row.tooltip_text = "\n".join(descriptions)


func update_build(skills: RunSkills, damage: Dictionary[String, float], uses_touch: bool) -> void:
	build_panel.position.y = 426.0 if uses_touch else 557.0
	for slot: int in RunSkills.SLOT_COUNT:
		var kind: int = int(skills.slots[slot]) if slot < skills.slots.size() else -1
		if equipped_kinds[slot] != kind:
			equipped_kinds[slot] = kind
			equipped_icons[slot].texture = _skill_icon(RunSkills.icon_index(skills.slots[slot])) if kind >= 0 else null
		if kind < 0:
			equipped_labels[slot].text = "Свободный слот"
			equipped_rows[slot].tooltip_text = ""
		else:
			var skill: String = RunSkills.NAMES[kind]
			var rank: int = skills.ranks[kind]
			equipped_labels[slot].text = "%s · %d/2" % [skill, rank]
			var dealt: int = roundi(damage.get(skill, 0.0))
			equipped_rows[slot].tooltip_text = "%s\n%s\nУрон за забег: %d" % [
				equipped_labels[slot].text, RunSkills.description(skills.slots[slot], rank), dealt,
			]


func update_grove_maps(player_position: Vector2, in_grove: bool, remaining: Array[int], altar: GrovePauseMap.Altar, altar_progress: float, portal_open: bool) -> void:
	map_hint.text = "Карта  [M]" if in_grove else "Тронный зал  ·  Карта  [M]"
	if map_overlay.visible:
		map_hint.text = "[M] Закрыть карту"
	minimap.update_state(player_position, in_grove, remaining, altar, altar_progress, portal_open)
	map_overlay.update_state(player_position, in_grove, remaining, altar, altar_progress, portal_open)


func toggle_map_overlay() -> void:
	map_overlay.visible = not map_overlay.visible
	if map_overlay.visible:
		map_overlay.queue_redraw()


func update_player(data: Heroes.Profile, health: float, max_health: float, level: int, xp: int, xp_goal: int, dash_cooldown: float, snap: bool, active_skill: String) -> void:
	status.show()
	hero_name.text = data.name
	hero_name.add_theme_color_override("font_color", data.color)
	health_text.text = "%d / %d HP" % [ceili(health), ceili(max_health)]
	health_bar.set_fill(health / max_health, snap)
	level_text.text = "Уровень %d" % level
	xp_text.text = "Максимум" if xp_goal == 0 else "%d / %d XP" % [mini(xp, xp_goal), xp_goal]
	xp_bar.set_fill(1.0 if xp_goal == 0 else float(xp) / xp_goal, snap or level != last_level)
	last_level = level
	var skill_status := "готов" if dash_cooldown <= 0.0 else "%.1f с" % dash_cooldown
	skill_text.text = "Пробел   %s  ·  %s" % [active_skill, skill_status]
	skill_text.add_theme_color_override("font_color", GOLD if dash_cooldown <= 0.0 else MUTED)


func update_run(seconds: int, objective: String, notice: String, aim_mode: String) -> void:
	time_text.text = _format_time(seconds)
	objective_text.text = objective
	message.text = notice
	aim_text.text = aim_mode


func show_home() -> void:
	_clear_options()
	menu.hide()
	home_screen.show()
	var labels: Array[String] = ["Играть"]
	var actions: Array[int] = [0]
	if not checkpoint_caption.is_empty():
		labels.append(checkpoint_caption)
		actions.append(HOME_CONTINUE)
	labels.append_array(["Глоссарий", "Настройки"])
	actions.append_array([1, 2])
	for index: int in labels.size():
		var primary: bool = index == 0
		var accent: Color = Color("#e1818c")
		var button: Button = _new_button(actions[index], labels[index], accent)
		if actions[index] == HOME_CONTINUE:
			button.tooltip_text = "Вернуться к незавершённому забегу"
		button.custom_minimum_size = Vector2.ZERO
		button.add_theme_font_size_override("font_size", 36 if primary else 24)
		button.add_theme_color_override("font_color", PAPER if primary else Color("#dcccbe"))
		button.add_theme_color_override("font_focus_color", Color("#ffdfb7"))
		button.add_theme_color_override("font_hover_color", Color("#fff5e9"))
		button.add_theme_color_override("font_pressed_color", Color("#e9b8b5"))
		button.add_theme_color_override("font_outline_color", Color("#150e12"))
		button.add_theme_constant_override("outline_size", 2)
		var empty: StyleBoxEmpty = StyleBoxEmpty.new()
		button.add_theme_stylebox_override("normal", empty)
		if primary:
			button.add_theme_stylebox_override("hover", empty)
			button.add_theme_stylebox_override("pressed", empty)
			button.add_theme_stylebox_override("focus", empty)
			button.mouse_entered.connect(play_glow.show)
			button.mouse_exited.connect(play_glow.hide)
		else:
			var hover: StyleBoxFlat = StyleBoxFlat.new()
			hover.bg_color = Color("#a74b571f")
			hover.set_corner_radius_all(6)
			button.add_theme_stylebox_override("hover", hover)
			var pressed: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
			pressed.bg_color = Color("#180a0d66")
			button.add_theme_stylebox_override("pressed", pressed)
			var focus: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
			focus.draw_center = false
			focus.border_color = Color(accent, 0.72)
			focus.set_border_width(SIDE_BOTTOM, 1)
			button.add_theme_stylebox_override("focus", focus)
		home_actions.add_child(button)
		_anchor_home_art(button, HOME_ACTION_RECTS[index])
	var close: Button = _home_corner_button(HOME_EXIT, "×", HOME_EXIT_RECT, 34)
	close.tooltip_text = "Выйти из игры"
	close.accessibility_name = "Выйти из игры"
	close.draw.connect(func() -> void:
		for side: float in [0.18, 0.82]:
			var point: Vector2 = close.size * Vector2(side, 0.5)
			var diamond: PackedVector2Array = [point + Vector2.UP * 3, point + Vector2.RIGHT * 3, point + Vector2.DOWN * 3, point + Vector2.LEFT * 3]
			close.draw_colored_polygon(diamond, Color("#b37d66"))
	)
	_home_corner_button(HOME_REFUGE, "Убежище", HOME_REFUGE_RECT, 22)
	_home_corner_button(HOME_WATERWORKS, "Водоводы · тест карты", HOME_TEST_RECT, 22)
	_open_options()


func show_refuge(hero: Heroes.Kind, shard_found: bool, amulet_trace: bool, arriving: bool, available: Array[Heroes.Kind]) -> void:
	_clear_options()
	menu.hide()
	if refuge_view == null:
		refuge_view = RefugeView.new()
		refuge_view.depart_requested.connect(choice_selected.emit.bind(REFUGE_DEPART))
		refuge_view.back_requested.connect(choice_selected.emit.bind(REFUGE_BACK))
		overlay.add_child(refuge_view)
		refuge_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.show()
	refuge_view.open_room(hero, shard_found, amulet_trace, arriving, available)


func _home_corner_button(action: int, caption: String, bounds: Rect2, font_size: int) -> Button:
	var button: Button = _new_button(action, caption, THRONE_TRIM)
	button.custom_minimum_size = Vector2.ZERO
	button.add_theme_font_override("font", throne_font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_color_override("font_hover_color", PAPER)
	button.add_theme_color_override("font_focus_color", PAPER)
	var normal: StyleBoxFlat = _throne_frame(Color("#29191ee8"), Color("#846052"), 1)
	var hover: StyleBoxFlat = _throne_frame(Color("#58303a"), Color("#c99072"), 1)
	var pressed: StyleBoxFlat = _throne_frame(Color("#1b0e12"), Color("#9f735f"), 1)
	var focus: StyleBoxFlat = _throne_frame(Color.TRANSPARENT, GOLD, 2)
	focus.draw_center = false
	for frame: StyleBoxFlat in [normal, hover, pressed, focus]:
		frame.content_margin_top = 0.0
		frame.content_margin_bottom = 0.0
		frame.content_margin_left = 0.0
		frame.content_margin_right = 0.0
		frame.set_corner_radius_all(2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	home_actions.add_child(button)
	_anchor_home_art(button, bounds)
	return button


func _setup_home_screen() -> void:
	overlay.add_child(home_screen)
	home_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_screen.color = Color("#130e12")
	home_screen.accessibility_name = "Project Bramble"
	var layout: AspectRatioContainer = AspectRatioContainer.new()
	layout.ratio = HOME_ART_SIZE.aspect()
	home_screen.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_child(home_actions)
	home_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_actions.clip_contents = true
	var texture: Texture2D = _load_ui_texture(HOME_ART)
	if texture != null:
		var image: TextureRect = TextureRect.new()
		image.texture = texture
		var candlelight: ShaderMaterial = ShaderMaterial.new()
		candlelight.shader = HOME_CANDLELIGHT
		image.material = candlelight
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		home_actions.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_add_home_vines(texture)
		_add_home_banners()
		play_glow.texture = texture
		play_glow.polygon = PackedVector2Array([
			Vector2(600, 654), Vector2(637, 649), Vector2(650, 633), Vector2(657, 616),
			Vector2(1015, 616), Vector2(1022, 633), Vector2(1035, 649), Vector2(1072, 654),
			Vector2(1035, 659), Vector2(1022, 676), Vector2(1015, 693), Vector2(657, 693),
			Vector2(650, 676), Vector2(637, 659),
		])
		play_glow.color = Color(1.0, 0.72, 0.76, 0.75)
		var glow_material: CanvasItemMaterial = CanvasItemMaterial.new()
		glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		play_glow.material = glow_material
	else:
		var heading: Label = Label.new()
		heading.text = "Project Bramble"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size", 54)
		heading.add_theme_color_override("font_color", GOLD)
		home_actions.add_child(heading)
		heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		heading.anchor_bottom = 0.4

	home_actions.add_child(play_glow)
	play_glow.hide()
	home_actions.resized.connect(_resize_play_glow)
	_resize_play_glow()
	throne_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	var home_theme: Theme = Theme.new()
	home_theme.default_font = throne_font
	home_actions.theme = home_theme
	home_screen.hide()


func _anchor_home_art(control: Control, bounds: Rect2) -> void:
	control.set_anchor_and_offset(SIDE_RIGHT, bounds.end.x / HOME_ART_SIZE.x, 0.0, false)
	control.set_anchor_and_offset(SIDE_BOTTOM, bounds.end.y / HOME_ART_SIZE.y, 0.0, false)
	control.set_anchor_and_offset(SIDE_LEFT, bounds.position.x / HOME_ART_SIZE.x, 0.0, false)
	control.set_anchor_and_offset(SIDE_TOP, bounds.position.y / HOME_ART_SIZE.y, 0.0, false)


func _add_home_banners() -> void:
	var atlas: Texture2D = _load_ui_texture(HOME_BANNER_ART)
	if atlas == null:
		return
	var atlas_size: Vector2 = atlas.get_size()
	for index: int in HOME_BANNER_RECTS.size():
		var target: Rect2 = HOME_BANNER_RECTS[index]
		var bounds: Rect2 = Rect2(target.position - HOME_BANNER_PADDING, target.size + HOME_BANNER_PADDING * 2.0)
		var region: Rect2 = HOME_BANNER_REGIONS[index]
		var start: Vector2 = region.position / atlas_size
		var extent: Vector2 = region.size / atlas_size
		var wind: ShaderMaterial = ShaderMaterial.new()
		wind.shader = HOME_BANNER_WIND
		wind.set_shader_parameter("layer_atlas", atlas)
		wind.set_shader_parameter("atlas_region", Vector4(start.x, start.y, extent.x, extent.y))
		wind.set_shader_parameter("padding", HOME_BANNER_PADDING / bounds.size)
		wind.set_shader_parameter("phase_offset", float(index) * 2.1)
		var layer: ColorRect = ColorRect.new()
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.material = wind
		home_actions.add_child(layer)
		_anchor_home_art(layer, bounds)


func _add_home_vines(artwork: Texture2D) -> void:
	var clean_floor: Texture2D = _load_ui_texture(HOME_CLEAN_FLOOR)
	if clean_floor == null:
		return
	for bounds: Rect2 in HOME_VINE_RECTS:
		for foreground: bool in [false, true]:
			var material: ShaderMaterial = ShaderMaterial.new()
			material.shader = HOME_VINE_WIND
			material.set_shader_parameter("original_art", artwork)
			material.set_shader_parameter("clean_floor", clean_floor)
			material.set_shader_parameter("patch_rect", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
			material.set_shader_parameter("foreground", foreground)
			var layer: ColorRect = ColorRect.new()
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.material = material
			home_actions.add_child(layer)
			_anchor_home_art(layer, bounds)


func _resize_play_glow() -> void:
	if home_actions.size.x > 0.0 and home_actions.size.y > 0.0:
		play_glow.scale = home_actions.size / HOME_ART_SIZE


func _show_throne_submenu() -> void:
	submenu_art.show()
	title.add_theme_font_override("font", throne_font)
	title.add_theme_color_override("font_color", PAPER)
	title.add_theme_color_override("font_outline_color", Color("#190e12"))
	title.add_theme_constant_override("outline_size", 5)


func show_glossary(section: int, queen_health: float) -> void:
	_clear_options()
	_show_throne_submenu()
	if codex_frame == null:
		_setup_codex_art()
	title.text = "Глоссарий"
	title.add_theme_font_override("font", codex_heading_font)
	title.add_theme_font_size_override("font_size", 46)
	subtitle.hide()
	options_row.show()
	for index: int in Glossary.SECTIONS.size():
		var accent: Color = GOLD if index == section else MUTED
		var tab: Button = _new_button(index, Glossary.SECTIONS[index], accent)
		tab.add_theme_font_override("font", codex_heading_font)
		tab.add_theme_font_size_override("font_size", 20)
		if index == section:
			tab.add_theme_stylebox_override("normal", _throne_frame(Color("#50272ff7"), THRONE_TRIM, 1))
		options_row.add_child(tab)
	var entries: Array[Glossary.Entry] = Glossary.entries(section, queen_health)
	details_scroll.custom_minimum_size = Vector2(886, 420)
	var group: String = ""
	for entry: Glossary.Entry in entries:
		if entry.group != group:
			group = entry.group
			var heading: Label = _card_label(details_list, group, 22, GOLD)
			heading.add_theme_font_override("font", codex_heading_font)
		var hero_action: int = -1
		if entry.portrait != null:
			hero_action = Glossary.SECTIONS.size() + 1 + Heroes.profiles.find(entry.portrait)
		_add_detail_card(entry, hero_action)
	details_scroll.show()
	var back: Button = _new_button(Glossary.SECTIONS.size(), "Назад", GOLD)
	back.add_theme_font_override("font", codex_heading_font)
	back.add_theme_font_size_override("font_size", 20)
	menu.add_child(back)
	_open_options()
	buttons[section].grab_focus()


func show_hero_branches(kind: Heroes.Kind) -> void:
	_clear_options()
	_show_throne_submenu()
	var data: Heroes.Profile = Heroes.profile(kind)
	title.text = data.name + " · Ветки и мутации"
	title.add_theme_font_override("font", codex_heading_font)
	subtitle.text = "На 2-м уровне выпадает одна случайная ветка. Нажми две ветки, чтобы посмотреть мутацию."
	options_row.hide()
	details_scroll.custom_minimum_size = Vector2(886.0, 448.0)
	var entries: Array[ClassBuild.Branch] = ClassBuild.branches(kind)
	var choices: HBoxContainer = HBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	details_list.add_child(choices)
	var links: Control = Control.new()
	links.custom_minimum_size.y = 31.0
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details_list.add_child(links)
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", codex_frame)
	details_list.add_child(frame)
	var preview: VBoxContainer = VBoxContainer.new()
	frame.add_child(preview)
	var selected: Array[int] = [0]
	var nodes: Array[Button] = []
	links.draw.connect(_draw_branch_links.bind(links, selected, nodes, data.color))
	for index: int in entries.size():
		var branch: Button = _codex_button(ClassBuild.BRANCH_NAMES[entries[index]], data.color)
		branch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		branch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		branch.custom_minimum_size.y = 46.0
		choices.add_child(branch)
		nodes.append(branch)
		branch.pressed.connect(_pick_codex_branch.bind(index, selected, entries, nodes, links, preview, data.color))
	_card_label(details_list, "Все 10 мутаций", 23, GOLD).add_theme_font_override("font", codex_heading_font)
	var recipes: GridContainer = GridContainer.new()
	recipes.columns = 2
	recipes.add_theme_constant_override("h_separation", 8)
	recipes.add_theme_constant_override("v_separation", 6)
	details_list.add_child(recipes)
	for pair: Vector2i in ClassBuild.PAIRS:
		var id: ClassBuild.Fusion = ClassBuild.recipe(entries[pair.x], entries[pair.y])
		var recipe: Button = _codex_button(ClassBuild.fusion_name(id), data.color)
		recipe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		recipe.tooltip_text = "%s + %s\n%s" % [ClassBuild.BRANCH_NAMES[entries[pair.x]], ClassBuild.BRANCH_NAMES[entries[pair.y]], ClassBuild.fusion_text(id)]
		recipe.pressed.connect(_pick_codex_recipe.bind(pair, selected, entries, nodes, links, preview, data.color))
		recipes.add_child(recipe)
	_refresh_codex_build(selected, entries, nodes, links, preview, data.color)
	details_scroll.show()
	var back: Button = _new_button(0, "К персонажам", GOLD)
	menu.add_child(back)
	_open_options()
	nodes[0].grab_focus()


func _codex_button(caption: String, accent: Color) -> Button:
	var button: Button = Button.new()
	button.text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 35.0
	button.add_theme_font_override("font", codex_heading_font)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_stylebox_override("normal", _throne_frame(THRONE_INK, accent.darkened(0.62), 1))
	button.add_theme_stylebox_override("hover", _throne_frame(Color("#49262e"), accent, 1))
	var focus: StyleBoxFlat = _throne_frame(Color.TRANSPARENT, accent, 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	return button


func _pick_codex_branch(index: int, selected: Array[int], entries: Array[ClassBuild.Branch], nodes: Array[Button], links: Control, preview: VBoxContainer, accent: Color) -> void:
	if index in selected:
		selected.erase(index)
	else:
		if selected.size() == 2:
			selected.pop_back()
		selected.append(index)
	_refresh_codex_build(selected, entries, nodes, links, preview, accent)


func _pick_codex_recipe(pair: Vector2i, selected: Array[int], entries: Array[ClassBuild.Branch], nodes: Array[Button], links: Control, preview: VBoxContainer, accent: Color) -> void:
	selected.assign([pair.x, pair.y])
	_refresh_codex_build(selected, entries, nodes, links, preview, accent)
	details_scroll.scroll_vertical = 0
	nodes[pair.x].grab_focus()


func _refresh_codex_build(selected: Array[int], entries: Array[ClassBuild.Branch], nodes: Array[Button], links: Control, preview: VBoxContainer, accent: Color) -> void:
	for index: int in nodes.size():
		var background: Color = Color("#4a282b") if index in selected else THRONE_INK
		var edge: Color = accent if index in selected else accent.darkened(0.62)
		nodes[index].add_theme_stylebox_override("normal", _throne_frame(background, edge, 1))
	links.queue_redraw()
	for child: Node in preview.get_children():
		preview.remove_child(child)
		child.queue_free()
	var heading: String = "Мутация"
	var description: String = "Выбери две ветки. Когда обе достигнут 3-го ранга, их заменит мутация."
	if selected.size() == 2:
		var id: ClassBuild.Fusion = ClassBuild.recipe(entries[selected[0]], entries[selected[1]])
		heading = ClassBuild.fusion_name(id)
		description = ClassBuild.fusion_text(id)
	_card_label(preview, heading, 28, accent).add_theme_font_override("font", codex_heading_font)
	_card_label(preview, description, 20, PAPER, true).add_theme_font_override("font", codex_font)
	if selected.is_empty():
		return
	preview.add_child(HSeparator.new())
	var ranks: HBoxContainer = HBoxContainer.new()
	ranks.add_theme_constant_override("separation", 18)
	preview.add_child(ranks)
	for index: int in selected:
		var branch: ClassBuild.Branch = entries[index]
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_stretch_ratio = 1.0
		ranks.add_child(column)
		_card_label(column, ClassBuild.BRANCH_NAMES[branch], 22, accent).add_theme_font_override("font", codex_heading_font)
		for rank: int in range(1, ClassBuild.MAX_RANK + 1):
			_card_label(column, "%d  ·  %s" % [rank, ClassBuild.rank_text(branch, rank)], 18, PAPER, true).add_theme_font_override("font", codex_font)


func _draw_branch_links(links: Control, selected: Array[int], nodes: Array[Button], accent: Color) -> void:
	var center: float = links.size.x * 0.5
	for index: int in nodes.size():
		var x: float = nodes[index].position.x + nodes[index].size.x * 0.5
		var color: Color = Color(accent, 0.90 if index in selected else 0.20)
		var end: float = links.size.y - 3.0
		links.draw_polyline(PackedVector2Array([Vector2(x, 0.0), Vector2(x, 5.0), Vector2(center, end)]), color, 2.0, true)
	links.draw_circle(Vector2(center, links.size.y - 3.0), 4.0, accent, true, -1.0, true)


func _setup_codex_art() -> void:
	if ResourceLoader.exists(CODEX_FONT_PATH, "FontFile"):
		codex_font = load(CODEX_FONT_PATH) as Font
	if codex_font == null:
		var file_font: FontFile = FontFile.new()
		if FileAccess.file_exists(CODEX_FONT_PATH) and file_font.load_dynamic_font(CODEX_FONT_PATH) == OK:
			codex_font = file_font
		else:
			codex_font = throne_font
	var headings: FontVariation = FontVariation.new()
	headings.base_font = codex_font
	headings.variation_opentype = {"wght": 650.0}
	codex_heading_font = headings
	foe_atlas = _load_ui_texture(FOE_ATLAS)
	var surface: Texture2D = _load_ui_texture(CODEX_ART)
	if surface == null:
		codex_frame = _throne_frame(THRONE_INK, THRONE_TRIM.darkened(0.45), 1)
		return
	var frame: StyleBoxTexture = StyleBoxTexture.new()
	frame.texture = surface
	frame.texture_margin_left = 44.0
	frame.texture_margin_right = 44.0
	frame.texture_margin_top = 24.0
	frame.texture_margin_bottom = 24.0
	frame.content_margin_left = 20.0
	frame.content_margin_right = 20.0
	frame.content_margin_top = 14.0
	frame.content_margin_bottom = 14.0
	codex_frame = frame


func _foe_portrait(portrait: Glossary.FoePortrait) -> AtlasTexture:
	if foe_atlas == null:
		return null
	var cell: Vector2 = foe_atlas.get_size() / Vector2(4.0, 2.0)
	var tile: AtlasTexture = AtlasTexture.new()
	tile.atlas = foe_atlas
	tile.region = Rect2(Vector2(int(portrait) % 4, floori(float(portrait) / 4.0)) * cell, cell).grow(-5.0)
	tile.filter_clip = true
	return tile


func _add_detail_card(entry: Glossary.Entry, hero_action: int) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", codex_frame)
	details_list.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var texture: Texture2D
	var icon_size: float = 52.0
	if entry.portrait != null:
		texture = _hero_portrait(entry.portrait, true)
		icon_size = 86.0
	elif entry.foe_portrait != Glossary.FoePortrait.NONE:
		texture = _foe_portrait(entry.foe_portrait)
		icon_size = 104.0 if entry.foe_portrait >= Glossary.FoePortrait.GOLEM else 86.0
	elif entry.icon >= 0:
		texture = _skill_icon(entry.icon)
	if texture != null:
		var icon_frame: PanelContainer = PanelContainer.new()
		var rim: StyleBoxFlat = _throne_frame(Color("#1b0e12"), Color("#a66d4c"), 1)
		rim.content_margin_left = 2.0
		rim.content_margin_right = 2.0
		rim.content_margin_top = 2.0
		rim.content_margin_bottom = 2.0
		icon_frame.add_theme_stylebox_override("panel", rim)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(icon_frame)
		var preview: TextureRect = TextureRect.new()
		preview.texture = texture
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size = Vector2.ONE * icon_size
		icon_frame.add_child(preview)
	var labels: VBoxContainer = VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(labels)
	labels.add_theme_constant_override("separation", 5)
	var heading: Label = _card_label(labels, entry.title, 24, Color("#f9dfb9"))
	heading.add_theme_font_override("font", codex_heading_font)
	var body: Label = _card_label(labels, entry.description, 18, Color("#deccc1"), true)
	body.add_theme_font_override("font", codex_font)
	body.add_theme_constant_override("line_spacing", 3)
	if hero_action >= 0:
		var open: Button = _codex_button("Ветки и мутации  ›", GOLD)
		open.size_flags_horizontal = Control.SIZE_SHRINK_END
		open.pressed.connect(choice_selected.emit.bind(hero_action))
		labels.add_child(open)
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.gui_input.connect(_on_hero_card_input.bind(hero_action))
		for child: Node in panel.find_children("*", "Control", true, false):
			if child != open:
				var control: Control = child as Control
				control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_hero_card_input(event: InputEvent, hero_action: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		get_viewport().set_input_as_handled()
		choice_selected.emit(hero_action)


func show_hero_selection(heroes: Array[Heroes.Profile]) -> void:
	_clear_options()
	_show_throne_submenu()
	title.text = "Выбор героя"
	subtitle.hide()
	options_row.show()
	for index: int in heroes.size():
		var data: Heroes.Profile = heroes[index]
		var button: Button = _new_button(index, "", data.color)
		button.custom_minimum_size = Vector2(364.0, 564.0)
		button.accessibility_name = data.name
		options_row.add_child(button)
		var card: VBoxContainer = VBoxContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_constant_override("separation", 7)
		button.add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.offset_left = 14.0
		card.offset_right = -14.0
		card.offset_top = 14.0
		card.offset_bottom = -12.0
		_add_hero_header(card, data)
		_add_hero_ability(card, "Автоатака · " + data.attack, data.attack_description)
		var cooldown: String = str(data.cooldown).replace(".", ",")
		_add_hero_ability(card, "Пробел · %s · %s с" % [data.skill, cooldown], data.skill_description)
		_card_label(card, "Ветки прокачки", 15, data.color)
		var branches: HBoxContainer = HBoxContainer.new()
		branches.mouse_filter = Control.MOUSE_FILTER_IGNORE
		branches.add_theme_constant_override("separation", 8)
		card.add_child(branches)
		_add_hero_branch(branches, "Пять веток", "На забег выбираются две", data.color)
		_add_hero_branch(branches, "Мутация", "Две ветки на 3-м ранге сливаются", data.color)
		_card_label(card, "Печать Возвышения", 15, data.color)
		_card_label(card, data.seal, 14, MUTED, true)
		var choose: Label = _card_label(card, "Выбрать", 16, data.color)
		choose.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choose.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		choose.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var back: Button = _new_button(heroes.size(), "Назад", GOLD)
	back.custom_minimum_size = Vector2(160.0, 42.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.add_child(back)
	_open_options()


func _add_hero_header(card: VBoxContainer, data: Heroes.Profile) -> void:
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = _hero_portrait(data)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.custom_minimum_size.y = 172.0
	portrait.clip_contents = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(portrait)

	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.TRANSPARENT)
	fade.set_color(1, Color("#11121bf7"))
	var shade: GradientTexture2D = GradientTexture2D.new()
	shade.gradient = fade
	shade.width = 2
	shade.height = 128
	shade.fill_from = Vector2(0.0, 0.27)
	shade.fill_to = Vector2(0.0, 1.0)
	var veil: TextureRect = TextureRect.new()
	veil.texture = shade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var identity: VBoxContainer = VBoxContainer.new()
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	identity.add_theme_constant_override("separation", 0)
	portrait.add_child(identity)
	identity.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	identity.offset_left = 12.0
	identity.offset_right = -12.0
	identity.offset_top = -64.0
	identity.offset_bottom = -8.0
	_card_label(identity, data.name, 29, data.color)
	_card_label(identity, "%s · %d HP" % [data.role, data.health], 15, PAPER)


func _hero_portrait(data: Heroes.Profile, square: bool = false) -> AtlasTexture:
	var texture: Texture2D = _load_ui_texture(data.portrait_path)
	if texture == null:
		return null
	var portrait: AtlasTexture = AtlasTexture.new()
	portrait.atlas = texture
	var region: Rect2 = data.portrait_region
	if square:
		var side: float = minf(region.size.x, region.size.y)
		region = Rect2(region.get_center() - Vector2.ONE * (side / 2.0), Vector2.ONE * side)
	portrait.region = region
	portrait.filter_clip = true
	return portrait


func _load_ui_texture(path: String) -> Texture2D:
	var texture: Texture2D = ui_textures.get(path)
	if texture != null:
		return texture
	if ResourceLoader.exists(path, "Texture2D"):
		texture = load(path) as Texture2D
	if texture == null:
		var bitmap: Image = Image.load_from_file(path)
		if bitmap == null or bitmap.is_empty():
			return null
		texture = ImageTexture.create_from_image(bitmap)
	ui_textures[path] = texture
	return texture


func _add_hero_ability(card: VBoxContainer, caption: String, description: String) -> void:
	var ability: VBoxContainer = VBoxContainer.new()
	ability.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ability.add_theme_constant_override("separation", 2)
	card.add_child(ability)
	_card_label(ability, caption, 16, PAPER, true)
	_card_label(ability, description, 14, MUTED, true).custom_minimum_size.y = 42.0


func _add_hero_branch(branches: HBoxContainer, caption: String, description: String, accent: Color) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 72.0
	var frame: StyleBoxFlat = _throne_frame(Color("#311c21"), THRONE_TRIM.lerp(accent, 0.22).darkened(0.40), 1)
	frame.content_margin_left = 9.0
	frame.content_margin_right = 9.0
	frame.content_margin_top = 5.0
	frame.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", frame)
	branches.add_child(panel)
	var labels: VBoxContainer = VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_theme_constant_override("separation", 2)
	panel.add_child(labels)
	_card_label(labels, caption, 14, PAPER, true)
	_card_label(labels, description, 13, MUTED, true)


func show_history(runs: Array[RunHistory.Record]) -> void:
	var options: Array[String] = []
	for run: RunHistory.Record in runs:
		var date: String = run.date.left(16)
		options.append("%s · %s · %s\n%s" % [run.hero, "Победа" if run.won else "Поражение", _format_time(run.elapsed), date])
	options.append("Назад")
	var message_text: String = "Здесь появятся завершённые забеги." if runs.is_empty() else "Выбери забег, чтобы открыть билд и урон"
	show_menu("История забегов", message_text, options, [], true)


func show_results(run: RunHistory.Record, from_history: bool = false) -> void:
	_clear_options()
	if from_history:
		_show_throne_submenu()
		results_panel.add_theme_stylebox_override("panel", _throne_frame(THRONE_INK, THRONE_TRIM, 1))
	else:
		results_panel.add_theme_stylebox_override("panel", _button_style(Color("#191b29"), GOLD.darkened(0.58), 1))
	options_row.hide()
	title.text = "Победа" if run.won else "Поражение"
	title.add_theme_color_override("font_color", GOLD if run.won else HEALTH)
	subtitle.text = run.reason
	if run.reward != Vector2i.ZERO:
		subtitle.text += "    ·    Смола +%d    Сердца +%d" % [run.reward.x, run.reward.y]
	if run.reward_pending:
		subtitle.text += "    ·    Часть награды не сохранена"
	for child in results_grid.get_children():
		results_grid.remove_child(child)
		child.queue_free()
	_result_stat("Герой", run.hero)
	_result_stat("Специализация", run.specialization)
	_result_stat("Время забега", _format_time(run.elapsed))
	_result_stat("Этап", run.reached)
	results_panel.show()
	_add_damage_rows(run.damage)
	_card_label(details_list, "Билд на конец забега", 20, GOLD)
	for line: String in run.build:
		_card_label(details_list, line, 16, PAPER, true)
	details_scroll.custom_minimum_size = Vector2(600, 200)
	details_scroll.show()
	if from_history:
		menu.add_child(_new_button(0, "Назад к забегам", GOLD))
	else:
		menu.add_child(_new_button(0, "Сыграть снова", GOLD))
		menu.add_child(_new_button(1, "Главное меню", GOLD))
		menu.add_child(_new_button(2, "В Убежище", GOLD))
	_open_options()


func _add_damage_rows(damage: Dictionary[String, float]) -> void:
	_card_label(details_list, "Урон по навыкам", 20, GOLD)
	_card_label(details_list, "Фактически снятое HP врагов", 15, MUTED)
	var names: Array[String] = []
	names.assign(damage.keys())
	names.sort_custom(func(left: String, right: String) -> bool: return damage[left] > damage[right])
	if names.is_empty():
		_card_label(details_list, "В этом забеге урона по врагам не было.", 17, MUTED)
	for skill: String in names:
		var row: HBoxContainer = HBoxContainer.new()
		details_list.add_child(row)
		var label: Label = _card_label(row, skill, 17, PAPER, true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_card_label(row, str(roundi(damage[skill])), 17, PAPER)


func _result_stat(caption: String, value: String) -> void:
	var stat := VBoxContainer.new()
	stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat.add_theme_constant_override("separation", 2)
	results_grid.add_child(stat)
	_card_label(stat, caption, 15, MUTED)
	_card_label(stat, value, 21, PAPER)


func _format_time(seconds: int) -> String:
	return "%02d:%02d" % [int(seconds / 60.0), seconds % 60]


func show_menu(caption: String, description: String, options: Array[String], icons: Array[int] = [], throne_theme: bool = false) -> void:
	_clear_options()
	if throne_theme:
		_show_throne_submenu()
	title.text = caption
	subtitle.text = description
	options_row.hide()
	for index in options.size():
		var button: Button = _new_button(index, options[index], GOLD)
		if index < icons.size() and (icons[index] >= 0 or "\n" in options[index]):
			if icons[index] >= 0:
				button.icon = _skill_icon(icons[index])
				button.expand_icon = true
				button.add_theme_constant_override("icon_max_width", 52)
				button.add_theme_constant_override("h_separation", 14)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.custom_minimum_size.y = 76.0 if icons[index] >= 0 else 108.0
		menu.add_child(button)
	_open_options()


func show_branch_choices(level: int, hint: String, cards: Array[String], accent: Color) -> void:
	_clear_options()
	title.text = "Уровень %d" % level
	subtitle.text = hint
	options_row.hide()
	details_scroll.custom_minimum_size = Vector2(886.0, 437.0)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	details_list.add_child(grid)
	for index: int in cards.size():
		var button: Button = _new_button(index, cards[index], accent)
		button.custom_minimum_size = Vector2(418.0, 131.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(button)
	details_scroll.show()
	_open_options()


func show_settings(window_mode: String, aim_mode: String, levels: PackedFloat32Array, from_pause: bool) -> void:
	var aim_label: String = "Прицел · " if from_pause else "Прицел в начале забега · "
	show_menu("Настройки", "WASD / стрелки — движение · Пробел / ПКМ — навык · Tab — прицел", [
		"Режим экрана · " + window_mode, aim_label + aim_mode, "Назад",
	], [], true)
	volume_panel = PanelContainer.new()
	volume_panel.add_theme_stylebox_override("panel", _throne_frame(THRONE_INK, THRONE_TRIM.darkened(0.25), 1))
	menu.add_child(volume_panel)
	menu.move_child(volume_panel, buttons[2].get_index())
	var controls: VBoxContainer = VBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	volume_panel.add_child(controls)
	var heading: Label = _card_label(controls, "Звук", 22, PAPER)
	heading.add_theme_font_override("font", throne_font)
	var captions: Array[String] = ["Общая громкость", "Музыка"]
	for channel: int in captions.size():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		controls.add_child(row)
		_card_label(row, captions[channel], 16, PAPER).custom_minimum_size.x = 152.0
		var slider: HSlider = HSlider.new()
		slider.accessibility_name = captions[channel]
		slider.custom_minimum_size = Vector2(160.0, 26.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = roundf(levels[channel] * 100.0)
		var track: StyleBoxFlat = _throne_frame(Color("#281a1b"), THRONE_TRIM.darkened(0.42), 1)
		track.set_content_margin_all(4.0)
		slider.add_theme_stylebox_override("slider", track)
		var fill: StyleBoxFlat = track.duplicate() as StyleBoxFlat
		fill.bg_color = Color("#714139")
		fill.border_color = Color("#bd8d64")
		slider.add_theme_stylebox_override("grabber_area", fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", fill)
		row.add_child(slider)
		var amount: Label = _card_label(row, "%d%%" % roundi(slider.value), 15, GOLD)
		amount.custom_minimum_size.x = 48.0
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slider.value_changed.connect(_on_audio_slider_changed.bind(channel, amount))


func _on_audio_slider_changed(value: float, channel: int, amount: Label) -> void:
	amount.text = "%d%%" % roundi(value)
	audio_level_changed.emit(channel, value / 100.0)


func _skill_icon(index: int) -> AtlasTexture:
	var tile: Vector2i = SKILL_ATLAS.get_size() / 4
	var icon: AtlasTexture = AtlasTexture.new()
	icon.atlas = SKILL_ATLAS
	icon.region = Rect2(Vector2i(index % 4, floori(index / 4.0)) * tile, tile)
	icon.filter_clip = true
	return icon


func _place_label(label: Label, area: Rect2, font_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = alignment
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#0b0d15e6"))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", font_size)
	status.add_child(label)


func _place_meter(meter: Meter, origin: Vector2, color: Color) -> void:
	meter.tint = color
	meter.position = origin
	meter.size = Vector2(296, 13)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(meter)


func _card_label(parent: BoxContainer, value: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _clear_options() -> void:
	home_screen.hide()
	if refuge_view != null:
		refuge_view.hide()
	play_glow.hide()
	submenu_art.hide()
	menu.show()
	results_panel.hide()
	map_overlay.hide()
	details_scroll.hide()
	if volume_panel != null:
		menu.remove_child(volume_panel)
		volume_panel.queue_free()
		volume_panel = null
	details_scroll.scroll_vertical = 0
	overlay.color.a = 0.94
	subtitle.show()
	title.remove_theme_font_override("font")
	title.remove_theme_color_override("font_outline_color")
	title.remove_theme_constant_override("outline_size")
	title.add_theme_font_size_override("font_size", 43)
	title.add_theme_color_override("font_color", GOLD)
	for button in buttons:
		button.get_parent().remove_child(button)
		button.queue_free()
	buttons.clear()
	for child: Node in details_list.get_children():
		details_list.remove_child(child)
		child.queue_free()


func show_skill_draft(caption: String, hint: String, cards: Array[String], icons: Array[int], hero: Heroes.Profile, branch: ClassBuild.Branch = ClassBuild.Branch.NONE) -> void:
	_clear_options()
	var serif: Font = preload(CODEX_FONT_PATH)
	title.text = caption
	title.add_theme_font_override("font", serif)
	subtitle.text = hint
	options_row.hide()
	for i: int in cards.size():
		if i >= icons.size():
			var back: Button = _new_button(i, cards[i], GOLD)
			back.add_theme_font_override("font", serif)
			back.custom_minimum_size.y = 43.0
			menu.add_child(back)
			continue
		var is_branch: bool = i == 0 and branch != ClassBuild.Branch.NONE
		var accent: Color = hero.color if is_branch else GOLD
		var button: Button = _new_button(i, "", accent)
		button.custom_minimum_size = Vector2(820.0, 98.0)
		button.add_theme_stylebox_override("normal", _throne_frame(Color("#14191dfc"), accent.darkened(0.52), 1))
		button.add_theme_stylebox_override("hover", _throne_frame(Color("#29252afa"), accent.darkened(0.12), 1))
		button.add_theme_stylebox_override("pressed", _throne_frame(Color("#37242a"), accent, 1))
		menu.add_child(button)
		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
		row.offset_top = 3.0
		row.offset_bottom = -3.0
		row.add_theme_constant_override("separation", 18)
		if is_branch or icons[i] >= 0:
			var icon: TextureRect = TextureRect.new()
			icon.texture = _hero_portrait(hero, true) if is_branch else _skill_icon(icons[i])
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.custom_minimum_size = Vector2(58.0, 58.0)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(icon)
		var copy: VBoxContainer = VBoxContainer.new()
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		copy.add_theme_constant_override("separation", 1)
		row.add_child(copy)
		var lines: PackedStringArray = cards[i].split("\n", false, 1)
		_card_label(copy, lines[0], 21, accent).add_theme_font_override("font", serif)
		if lines.size() == 2:
			_card_label(copy, lines[1], 17, PAPER, true).add_theme_font_override("font", serif)
	_open_options()


func show_card_actions(rerolls: int, banishes: int) -> void:
	if rerolls <= 0 and banishes <= 0:
		return
	options_row.show()
	for action: int in [REROLL, BANISH]:
		var uses: int = rerolls if action == REROLL else banishes
		if uses <= 0:
			continue
		var caption: String = ("Перебросить · %d" if action == REROLL else "Изгнать карту · %d") % uses
		var button: Button = _new_button(action, caption, GOLD if action == REROLL else HEALTH)
		button.tooltip_text = "Сменить общие навыки. Классовая ветка сохранится." if action == REROLL else "Убрать общий навык из колоды до конца забега и получить другую карту."
		button.custom_minimum_size = Vector2(220.0, 40.0)
		button.add_theme_font_size_override("font_size", 16)
		options_row.add_child(button)


func _new_button(index: int, caption: String, accent: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 58
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_font_size_override("font_size", 18)
	var focus: StyleBoxFlat
	if submenu_art.visible:
		var edge: Color = THRONE_TRIM.lerp(accent, 0.20)
		button.add_theme_font_override("font", throne_font)
		button.add_theme_stylebox_override("normal", _throne_frame(THRONE_INK, edge.darkened(0.32), 1))
		button.add_theme_stylebox_override("hover", _throne_frame(Color("#49262ef5"), edge.lightened(0.18), 1))
		button.add_theme_stylebox_override("pressed", _throne_frame(Color("#2b1218"), edge, 1))
		focus = _throne_frame(Color.TRANSPARENT, edge.lightened(0.32), 2)
	else:
		button.add_theme_stylebox_override("normal", _button_style(Color("#191b29"), accent.darkened(0.58), 1))
		button.add_theme_stylebox_override("hover", _button_style(Color("#252637"), accent, 2))
		button.add_theme_stylebox_override("pressed", _button_style(Color("#13141e"), accent, 2))
		focus = _button_style(Color.TRANSPARENT, accent, 2)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(choice_selected.emit.bind(index))
	buttons.append(button)
	return button


func _throne_frame(background: Color, border: Color, width: int) -> StyleBoxFlat:
	var frame: StyleBoxFlat = _button_style(background, border, width)
	frame.set_corner_radius_all(3)
	return frame


func _button_style(background: Color, border: Color, width: int) -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = background
	frame.border_color = border
	frame.set_border_width_all(width)
	frame.set_corner_radius_all(8)
	frame.content_margin_top = 9
	frame.content_margin_bottom = 9
	frame.content_margin_left = 24
	frame.content_margin_right = 24
	return frame


func _open_options() -> void:
	overlay.show()
	if not buttons.is_empty():
		buttons[0].grab_focus()
