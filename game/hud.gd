extends Control

signal choice_selected(index: int)
signal audio_level_changed(channel: int, volume: float)

const Heroes = preload("res://game/heroes.gd")
const WakeRelics = preload("res://game/wake_relics.gd")
const Thorns = preload("res://game/thorn_ui.gd")
const RecordBook = preload("res://game/run_ledger.gd")
const Finish = Thorns.Finish
const BranchCodex = preload("res://game/branch_codex.gd")
const UpgradeCard = preload("res://game/upgrade_card.gd")
const ClassBuild = preload("res://game/class_build.gd")
const SkillBadge = preload("res://game/skill_badge.gd")
const Glossary = preload("res://game/glossary.gd")
const ThroneMap = preload("res://game/throne_map.gd")
const GrovePauseMap = preload("res://game/grove_pause_map.gd")
const RunSkills = preload("res://game/run_skills.gd")
const RunHistory = preload("res://game/run_history.gd")
const RefugeView = preload("res://game/refuge_view.gd")
const SKILL_ATLAS: Texture2D = preload("res://art/skill-icons-atlas.png")
const AWAKENED_ATLAS: Texture2D = preload("res://art/ui/awakened-skills.png")
const HOME_ART: String = "res://art/ui/main-menu/throne-hall-with-vines.png"
const HOME_CANDLELIGHT: Shader = preload("res://game/throne_candlelight.gdshader")
const HOME_BANNER_ART: String = "res://art/ui/main-menu/throne-banners.png"
const HOME_BANNER_WIND: Shader = preload("res://game/throne_banner.gdshader")
const HOME_CLEAN_FLOOR: String = "res://art/ui/main-menu/throne-hall-clean.png"
const HOME_VINE_WIND: Shader = preload("res://game/throne_vine.gdshader")
const SUBMENU_ART: String = "res://art/ui/main-menu/throne-hall-interior.png"
const CODEX_ART: String = "res://art/ui/glossary/codex-panel.png"
const FOE_ATLAS: String = "res://art/ui/glossary/enemy-portraits.png"
const DEPTHS_ATLAS: String = "res://art/ui/glossary/depths-portraits.png"
const HOME_ART_SIZE: Vector2 = Vector2(1672.0, 941.0)
const HOME_EXIT: int = 4
const HOME_CONTINUE: int = 6
const HOME_REFUGE: int = 7
const HOME_HISTORY: int = 3
const REFUGE_DEPART: int = 0
const REFUGE_BACK: int = 1
const REFUGE_BIOMES: int = 2
const REROLL: int = 1001
const BANISH: int = 1002
const MASTERY_BACK: int = 1003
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
const HOME_REFUGE_RECT: Rect2 = Rect2(82, 842, 328, 64)
const HOME_HISTORY_RECT: Rect2 = Rect2(1262, 842, 328, 64)
const THRONE_TRIM: Color = Color("#ac6971")
const THRONE_INK: Color = Color("#201619f4")
const GOLD := Color("#e8c48b")
const PAPER := Color("#f4e8d8")
const MUTED := Color("#b8b2c3")
const HEALTH := Color("#dc617b")
const EXPERIENCE := Color("#75dfca")

const Meter = preload("res://game/run_meter.gd")


const BuildSummary = preload("res://game/build_summary.gd")
const RunCrest = preload("res://game/run_crest.gd")

static var ui_textures: Dictionary[String, Texture2D] = {}

var status := Control.new()
var hero_name := Label.new()
var health_text := Label.new()
var xp_text := Label.new()
var level_text := Label.new()
var skill_text := Label.new()
var map_hint: Label = Label.new()
var waterworks_button: Button = Button.new()
var expedition_button: Button = Button.new()
var waterworks_available: bool = false
var aim_text: Label = Label.new()
var build_panel: BuildSummary = BuildSummary.new()
var crest: RunCrest = RunCrest.new()
var dash_ready: bool = true
var objective_text := Label.new()
var time_text := Label.new()
var message := Label.new()
var study_text: Label = Label.new()
var health_bar := Meter.new()
var xp_bar := Meter.new()
var last_level := 0
var refining: bool = false
var previous_resin: int = -1
var overlay := ColorRect.new()
var home_screen: ColorRect = ColorRect.new()
var home_actions: Control = Control.new()
var play_glow: Polygon2D = Polygon2D.new()
var submenu_art: TextureRect = TextureRect.new()
var throne_font: SystemFont = SystemFont.new()
var codex_return: int = -1
var codex_frame: StyleBox
var foe_atlas: Texture2D
var depths_atlas: Texture2D
var menu := VBoxContainer.new()
var title := Label.new()
var subtitle := Label.new()
var options_row := HBoxContainer.new()
var sheet: VBoxContainer
var draft_count: int = 0
var details_scroll: ScrollContainer = ScrollContainer.new()
var details_list: VBoxContainer = VBoxContainer.new()
var throne: ThroneMap = ThroneMap.new()
var minimap: GrovePauseMap = GrovePauseMap.new()
var map_overlay: GrovePauseMap = GrovePauseMap.new()
var buttons: Array[Button] = []
var checkpoint_caption: String = ""
var refuge_view: RefugeView


func _ready() -> void:
	add_child(status)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(crest)
	_place_label(hero_name, Rect2(105, 5, 147, 30), 23, PAPER)
	_place_label(health_text, Rect2(237, 9, 124, 26), 16, Color("#ff97a8"), HORIZONTAL_ALIGNMENT_RIGHT)
	_place_meter(health_bar, Vector2(95, 32), HEALTH)
	_place_label(skill_text, Rect2(105, 57, 300, 24), 15, GOLD)
	_place_label(objective_text, Rect2(366, 3, 548, 25), 18, Thorns.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(time_text, Rect2(515, 24, 250, 36), 27, Thorns.IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(message, Rect2(355, 59, 570, 26), 15, Thorns.IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_place_label(study_text, Rect2(367, 84, 546, 24), 15, Thorns.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	study_text.hide()
	_place_label(level_text, Rect2(919, 5, 118, 30), 22, Thorns.IVORY)
	level_text.text = "Опыт"
	_place_label(xp_text, Rect2(1037, 9, 138, 26), 16, EXPERIENCE, HORIZONTAL_ALIGNMENT_RIGHT)
	_place_meter(xp_bar, Vector2(917, 32), EXPERIENCE)
	_place_label(aim_text, Rect2(948, 57, 227, 24), 15, Thorns.PALE, HORIZONTAL_ALIGNMENT_RIGHT)
	for heading: Label in [hero_name, objective_text, level_text]:
		heading.add_theme_font_override("font", Thorns.display_font())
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
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.follow_focus = true
	details_scroll.focus_mode = Control.FOCUS_ALL
	menu.add_child(details_scroll)
	details_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_list.add_theme_constant_override("separation", 8)
	details_scroll.add_child(details_list)
	details_scroll.hide()
	title.draw.connect(Thorns.title_trim.bind(title))
	subtitle.add_theme_font_override("font", Thorns.FONT)
	subtitle.add_theme_font_size_override("font_size", 19)
	subtitle.add_theme_color_override("font_color", Thorns.PALE)
	subtitle.add_theme_color_override("font_outline_color", Color("#0a090ce8"))
	subtitle.add_theme_constant_override("outline_size", 4)
	Thorns.scroll_style(details_scroll)
	_setup_home_screen()
	overlay.hide()


func _setup_run_panels() -> void:
	minimap.throne = throne
	map_overlay.throne = throne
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
		minimap.visible = not map_overlay.visible and map_hint.visible
		_update_map_controls()
		minimap.queue_redraw()
	)
	map_hint.text = "Карта  [M]"
	_place_label(map_hint, Rect2(24.0, 678.0, 204.0, 24.0), 15, PAPER, HORIZONTAL_ALIGNMENT_CENTER)

	waterworks_button.text = "В Водоводы   [F9]"
	waterworks_button.tooltip_text = "Переход без сохранения. Герой и навыки останутся.\nВернуться в рощу в этом забеге нельзя."
	waterworks_button.position = Vector2(24, 625)
	expedition_button.text = "Проба биомов   [F10]"
	expedition_button.tooltip_text = "Войти в биом с готовым билдом 20-го уровня.\nПробный переход не меняет сохранение."
	expedition_button.position = Vector2(24, 570)
	for travel: Button in [waterworks_button, expedition_button]:
		travel.size = Vector2(204, 46)
		travel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		travel.focus_mode = Control.FOCUS_NONE
		var tint: Color = Thorns.JADE if travel == waterworks_button else GOLD
		Thorns.dress(travel, Finish.ACTION, tint)
		travel.add_theme_font_size_override("font_size", 17)
		travel.add_theme_color_override("font_color", tint)
		travel.hide()
		status.add_child(travel)

	build_panel.position = Vector2(1030.0, 550.0)
	status.add_child(build_panel)


func update_class_build(build: ClassBuild) -> void:
	build_panel.set_branches(build)


func update_build(skills: RunSkills, damage: Dictionary[String, float], uses_touch: bool) -> void:
	build_panel.position.y = 412.0 if uses_touch else 550.0
	build_panel.set_slots(skills, damage, _skill_icon)


func update_grove_maps(player_position: Vector2, in_grove: bool, remaining: Array[int], altar: GrovePauseMap.Altar, altar_progress: float, portal_open: bool) -> void:
	if not map_hint.visible:
		map_hint.show()
		minimap.visible = not map_overlay.visible
	minimap.update_state(player_position, in_grove, remaining, altar, altar_progress, portal_open)
	map_overlay.update_state(player_position, in_grove, remaining, altar, altar_progress, portal_open)


func set_waterworks_available(available: bool) -> void:
	if waterworks_available != available:
		waterworks_available = available
		_update_map_controls()


func _update_map_controls() -> void:
	waterworks_button.visible = waterworks_available and map_overlay.visible
	expedition_button.visible = waterworks_button.visible and expedition_button.pressed.has_connections()
	if map_overlay.visible:
		map_hint.text = "Закрыть  [M]  ·  [Esc]"
	elif waterworks_available:
		map_hint.text = "Карта и переходы  [M]"
	else:
		map_hint.text = "Карта  [M]"


func toggle_map_overlay() -> void:
	map_overlay.visible = not map_overlay.visible
	if map_overlay.visible:
		map_overlay.queue_redraw()


func update_player(data: Heroes.Profile, health: float, max_health: float, level: int, xp: int, xp_goal: int, dash_cooldown: float, snap: bool, active_skill: String, cooldown: float, surplus: int = -1) -> void:
	status.visible = not overlay.visible
	if hero_name.text != data.name:
		hero_name.text = data.name
		hero_name.add_theme_color_override("font_color", data.color)
		crest.portrait = _hero_portrait(data, true)
		crest.accent = data.color
		crest.queue_redraw()
	var low: bool = health <= max_health * 0.25
	if crest.low != low:
		health_text.add_theme_color_override("font_color", Color("#ff5974") if low else Color("#ff97a8"))
	crest.set_state(level, low, dash_cooldown, cooldown)
	health_text.text = "%d / %d HP" % [ceili(health), ceili(max_health)]
	health_bar.set_fill(health / max_health, snap)
	var resin: int = -1
	if surplus >= 0:
		var cost: int = RunSkills.Growth.resin_cost(level)
		resin = floori(float(surplus) / cost)
		if resin < RunSkills.Growth.resin_limit(level):
			xp = surplus % cost
			xp_goal = cost
	refining = surplus >= 0 and xp_goal > 0
	if resin != previous_resin:
		level_text.text = "Смола +%d" % resin if resin > 0 else ("Смола" if resin == 0 else "Опыт")
		xp_text.add_theme_color_override("font_color", Thorns.GOLD if resin >= 0 else EXPERIENCE)
		xp_bar.tint = Color("#e89a38") if resin >= 0 else Color("#35cfae")
		xp_bar.channel.set_shader_parameter("tint", xp_bar.tint)
		xp_bar.queue_redraw()
	if xp_goal > 0:
		xp_text.text = "%d / %d XP" % [mini(xp, xp_goal), xp_goal]
	elif level == RunSkills.Growth.GROVE_LIMIT:
		xp_text.text = "До Водоводов"
	elif level == RunSkills.Growth.WATERWORKS_LIMIT:
		xp_text.text = "До Колыбели"
	else:
		xp_text.text = "Лимит карты" if resin >= 0 else "Максимум"
	xp_bar.set_fill(1.0 if xp_goal == 0 else float(xp) / xp_goal, snap or level != last_level or previous_resin != resin)
	previous_resin = resin
	last_level = level
	var skill_status: String = "готово" if dash_cooldown <= 0.0 else ("%.1f с" % maxf(0.1, dash_cooldown)).replace(".", ",")
	skill_text.text = "Пробел   %s  ·  %s" % [active_skill, skill_status]
	if dash_ready != (dash_cooldown <= 0.0):
		dash_ready = dash_cooldown <= 0.0
		skill_text.add_theme_color_override("font_color", GOLD if dash_ready else Thorns.PALE)


func show_study(text: String, passed: bool, urgent: bool) -> void:
	study_text.show()
	if study_text.text != text:
		study_text.text = text
		study_text.add_theme_color_override("font_color", Thorns.JADE if passed else (Thorns.ROSE if urgent else Thorns.GOLD))


func show_study_summary(text: String, passed: bool) -> void:
	Thorns.label(sheet, "Задание Миры   ·   " + text, 18, Thorns.JADE if passed else Thorns.GOLD, true, true)


func update_run(seconds: int, objective: String, notice: String, aim_mode: String, danger: bool = false, urgent: bool = false) -> void:
	time_text.text = _format_time(seconds)
	if crest.urgent != urgent:
		crest.urgent = urgent
		crest.queue_redraw()
		time_text.add_theme_color_override("font_color", Thorns.ROSE if urgent else Thorns.IVORY)
	if objective_text.text != objective:
		_fit_line(objective_text, objective, 18)
	if message.text != notice or danger != (crest.warning_width > 0.0):
		var width: float = _fit_line(message, notice, 15)
		crest.alert(width if danger else 0.0)
		message.add_theme_color_override("font_color", Color("#ffcfbe") if danger else Thorns.IVORY)
	aim_text.text = "Tab   ·   " + aim_mode


func _fit_line(label: Label, text: String, pixels: int) -> float:
	var font: Font = label.get_theme_font("font")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	while pixels > 12 and width > label.size.x - 2.0:
		pixels -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	label.add_theme_font_size_override("font_size", pixels)
	label.text = text
	return minf(width, label.size.x)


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
	_home_corner_button(HOME_HISTORY, "История забегов", HOME_HISTORY_RECT, 22)
	_open_options()


func show_refuge(hero: Heroes.Kind, shard_found: bool, amulet_trace: bool, arriving: bool, available: Array[Heroes.Kind]) -> void:
	_clear_options()
	menu.hide()
	if refuge_view == null:
		refuge_view = RefugeView.new()
		refuge_view.depart_requested.connect(choice_selected.emit.bind(REFUGE_DEPART))
		refuge_view.biome_requested.connect(choice_selected.emit.bind(REFUGE_BIOMES))
		refuge_view.back_requested.connect(choice_selected.emit.bind(REFUGE_BACK))
		overlay.add_child(refuge_view)
		refuge_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.show()
	refuge_view.open_room(hero, shard_found, amulet_trace, arriving, available)


func _home_corner_button(action: int, caption: String, bounds: Rect2, font_size: int) -> Button:
	var button: Button = _new_button(action, caption, THRONE_TRIM)
	Thorns.dress(button, Finish.ROW if action == HOME_EXIT else Finish.ACTION)
	button.custom_minimum_size = Vector2.ZERO
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Thorns.GOLD)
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
	_page("Глоссарий", "", true)
	if codex_frame == null:
		_setup_codex_art()
	options_row.show()
	for index: int in Glossary.SECTIONS.size():
		var tab: Button = _new_button(index, Glossary.SECTIONS[index], GOLD)
		Thorns.dress(tab, Finish.PRIMARY if index == section else Finish.ROW, Thorns.GOLD, index == section)
		tab.custom_minimum_size = Vector2(192, 46)
		options_row.add_child(tab)
	var entries: Array[Glossary.Entry] = Glossary.entries(section, queen_health)
	details_scroll.custom_minimum_size = Vector2(1024, 444)
	var group: String = ""
	var restore: Button
	for entry: Glossary.Entry in entries:
		if entry.group != group:
			group = entry.group
			Thorns.label(details_list, group, 23, Thorns.GOLD, true)
		var hero_action: int = -1
		if entry.portrait != null:
			hero_action = Glossary.SECTIONS.size() + 1 + Heroes.profiles.find(entry.portrait)
		var link: Button = _add_detail_card(entry, hero_action)
		if link != null and hero_action == codex_return:
			restore = link
	codex_return = -1
	details_scroll.show()
	_action(sheet, Glossary.SECTIONS.size(), "Назад", 224, false, 46)
	_open_options()
	if restore == null:
		buttons[section].grab_focus()
	else:
		restore.grab_focus.call_deferred()


func show_hero_branches(kind: Heroes.Kind) -> void:
	var data: Heroes.Profile = Heroes.profile(kind)
	_page(data.name + " · Ветки и мутации", "Развей две ветки до 3-го ранга. Выбери пару или посмотри готовую мутацию справа.", true)
	codex_return = Glossary.SECTIONS.size() + 1 + int(kind)
	var codex: BranchCodex = BranchCodex.new()
	sheet.add_child(codex)
	codex.setup(kind, data.color, _branch_medallion)
	_action(sheet, 0, "К персонажам", 256, false, 46)
	_open_options()
	codex.cards[0].button.grab_focus()


func _setup_codex_art() -> void:
	foe_atlas = _load_ui_texture(FOE_ATLAS)
	depths_atlas = _load_ui_texture(DEPTHS_ATLAS)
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
	frame.content_margin_left = 42.0
	frame.content_margin_right = 42.0
	frame.content_margin_top = 25.0
	frame.content_margin_bottom = 26.0
	codex_frame = frame


func _foe_portrait(portrait: Glossary.FoePortrait) -> AtlasTexture:
	var depth: bool = portrait >= Glossary.FoePortrait.CLAW
	var source: Texture2D = depths_atlas if depth else foe_atlas
	if source == null:
		return null
	var index: int = int(portrait) - (Glossary.FoePortrait.CLAW if depth else 0)
	var cell: Vector2 = source.get_size() / Vector2(4.0, 2.0)
	var tile: AtlasTexture = AtlasTexture.new()
	tile.atlas = source
	tile.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * cell, cell).grow(-5.0)
	tile.filter_clip = true
	return tile


func _add_detail_card(entry: Glossary.Entry, hero_action: int) -> Button:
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
		icon_size = 116.0
	elif entry.visitor >= 0:
		var kind: Glossary.WakeCatalog.Kind = entry.visitor as Glossary.WakeCatalog.Kind
		texture = Glossary.WakeCatalog.portrait(kind)
		icon_size = 114.0 if Glossary.WakeCatalog.is_chief(kind) else 98.0
	elif entry.foe_portrait != Glossary.FoePortrait.NONE:
		texture = _foe_portrait(entry.foe_portrait)
		icon_size = 104.0 if entry.foe_portrait in [Glossary.FoePortrait.GOLEM, Glossary.FoePortrait.SYLVARIA, Glossary.FoePortrait.MATRIARCH, Glossary.FoePortrait.WARDEN, Glossary.FoePortrait.HEART] else 86.0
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
	var line: HBoxContainer = Thorns.row(labels, 14)
	var heading: Label = Thorns.label(line, entry.title, 25, Color("#f9dfb9"), true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var description: String = entry.description
	var open: Button
	if hero_action >= 0:
		var info: PackedStringArray = description.split("\n\n", true, 1)
		if info.size() == 2:
			heading.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			Thorns.label(line, info[0], 18, Thorns.PALE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			description = info[1]
		open = Button.new()
		open.text = "Ветки и мутации"
		open.accessibility_name = entry.title + ". Ветки и мутации"
		open.custom_minimum_size = Vector2(201, 37)
		open.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		Thorns.dress(open, Finish.ACTION)
		open.add_theme_font_size_override("font_size", 17)
		open.pressed.connect(choice_selected.emit.bind(hero_action))
		open.focus_entered.connect(func() -> void:
			if not open.is_hovered():
				details_scroll.ensure_control_visible(panel)
		)
		line.add_child(open)
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.gui_input.connect(_on_hero_card_input.bind(hero_action))
		for child: Node in panel.find_children("*", "Control", true, false):
			if child != open:
				var control: Control = child as Control
				control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body: Label = Thorns.label(labels, description, 18, Color("#f1dfd0"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_constant_override("line_spacing", 1)
	if entry.awakened_icon >= 0:
		var upgrade: HBoxContainer = Thorns.row(labels, 12)
		var art: TextureRect = TextureRect.new()
		art.texture = _skill_icon(entry.awakened_icon)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(50, 50)
		upgrade.add_child(art)
		var next: VBoxContainer = Thorns.column(upgrade, 1)
		next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Thorns.label(next, "III   Пробуждение с 13-го уровня", 17, Thorns.GOLD, true)
		var effect: Label = Thorns.label(next, entry.awakening, 17, Thorns.IVORY)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return open


func _on_hero_card_input(event: InputEvent, hero_action: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		get_viewport().set_input_as_handled()
		choice_selected.emit(hero_action)


func show_hero_selection(heroes: Array[Heroes.Profile]) -> void:
	_page("Выбор героя", "Выбери портрет, чтобы начать забег", true)
	var group: HBoxContainer = Thorns.row(sheet, 18)
	var roster: GridContainer = GridContainer.new()
	roster.columns = 3
	roster.add_theme_constant_override("h_separation", 13)
	roster.add_theme_constant_override("v_separation", 13)
	roster.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	group.add_child(roster)
	var panel: PanelContainer = Thorns.panel(Vector2(400, 494))
	group.add_child(panel)
	var card: VBoxContainer = Thorns.column(panel, 7)
	for index: int in heroes.size():
		var data: Heroes.Profile = heroes[index]
		var button: Button = _new_button(index, "", data.color)
		button.custom_minimum_size = Vector2(236, 227 if heroes.size() > 3 else 346)
		button.accessibility_name = data.name + ". " + data.role
		button.accessibility_description = data.attack_description + " " + data.skill_description
		roster.add_child(button)
		Thorns.dress(button, Finish.PORTRAIT, data.color)
		var portrait: TextureRect = TextureRect.new()
		portrait.texture = _hero_portrait(data)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.clip_contents = true
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(portrait)
		Thorns.cover(portrait, Vector2(9, 9))
		var fade: Gradient = Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.41, 0.66, 0.87, 1.0])
		fade.colors = PackedColorArray([Color("#110b0e22"), Color.TRANSPARENT, Color("#150b1242"), Color("#0d0a11ea"), Color("#100b12")])
		var shade: GradientTexture2D = GradientTexture2D.new()
		shade.gradient = fade
		shade.width = 2
		shade.height = 192
		shade.fill_to = Vector2.DOWN
		var veil: TextureRect = TextureRect.new()
		veil.texture = shade
		veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var identity: VBoxContainer = Thorns.column(portrait, -4)
		identity.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		identity.offset_top = -63.0
		identity.offset_left = 5.0
		identity.offset_right = -5.0
		var name: Label = Thorns.label(identity, data.name, 28, data.color.lightened(0.10), true, true)
		name.add_theme_constant_override("outline_size", 4)
		name.add_theme_color_override("font_outline_color", Color("#160d13cc"))
		Thorns.label(identity, data.role, 16, Thorns.IVORY, false, true)
		button.focus_entered.connect(_hero_details.bind(card, data))
	_action(sheet, heroes.size(), "Назад", 224, false, 46)
	_open_options()


func _hero_details(card: VBoxContainer, data: Heroes.Profile) -> void:
	for child: Node in card.get_children():
		card.remove_child(child)
		child.queue_free()
	var identity: HBoxContainer = Thorns.row(card)
	Thorns.label(identity, data.name, 34, data.color, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Thorns.label(identity, "%d HP" % int(data.health), 21, Thorns.ROSE, true)
	Thorns.label(card, "%s    ·    Броня %d    ·    Скорость %d" % [data.role, int(data.armor), int(data.speed)], 17, Thorns.PALE)
	Thorns.rule(card)
	_ability(card, data.attack, "Автоатака", data.attack_description)
	var cooldown: String = str(data.cooldown).trim_suffix(".0").replace(".", ",")
	_ability(card, data.skill, "Пробел   ·   %s с" % cooldown, data.skill_description)
	_ability(card, "Печать Возвышения", "Голем", data.seal)
	Thorns.rule(card)
	Thorns.label(card, "Две ветки из пяти   ·   10 мутаций", 17, Thorns.GOLD, false, true)


func _ability(parent: Control, heading: String, hint: String, copy: String) -> void:
	var box: VBoxContainer = Thorns.column(parent, 2)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row: HBoxContainer = Thorns.row(box, 7)
	Thorns.label(row, heading, 20, Thorns.IVORY, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Thorns.label(row, hint, 15, Thorns.GOLD)
	var body: Label = Thorns.label(box, copy, 17, Thorns.PALE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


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


func _face_for(name: String) -> Texture2D:
	for hero: Heroes.Profile in Heroes.profiles:
		if hero.name == name:
			return _hero_portrait(hero, true)
	return null


func show_history(runs: Array[RunHistory.Record]) -> void:
	_page("История забегов", "Здесь появятся пять последних забегов" if runs.is_empty() else "Выбери забег, чтобы посмотреть билд и урон", true)
	sheet.add_theme_constant_override("separation", 9)
	for index: int in runs.size():
		var run: RunHistory.Record = runs[index]
		var entry: Button = _new_button(index, "", GOLD)
		RecordBook.history_entry(entry, run, _face_for(run.hero), _skill_icon)
		sheet.add_child(entry)
	_action(sheet, runs.size(), "Назад", 236)
	_open_options()


func show_expedition() -> void:
	_page("За Колыбелью", "Пробный переход   ·   Готовый герой 20-го уровня   ·   Без сохранения добычи", true)
	var row: HBoxContainer = Thorns.row(sheet, 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var clues: Array[String] = [
		"Поверни маяк, растопи соль и доберись до Лоцмана.",
		"Выбери жёлоб, отлей линзу и пройди через литейный зал.",
		"Сверь атлас с небесной сферой и найди причал под архивом.",
	]
	for i: int in 3:
		var frame: PanelContainer = Thorns.panel(Vector2(312, 352), Vector2(18, 14))
		row.add_child(frame)
		var stack: VBoxContainer = Thorns.column(frame, 7)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		var art: TextureRect = TextureRect.new()
		art.texture = Glossary.WakeCatalog.portrait((i*3+2) as Glossary.WakeCatalog.Kind)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.custom_minimum_size = Vector2(252, 142)
		stack.add_child(art)
		Thorns.label(stack, "Глава %d" % (i+4), 16, Glossary.WakeMap.TINT[i], true, true)
		Thorns.label(stack, Glossary.WakeMap.TITLES[i], 24, Thorns.IVORY, true, true)
		var hint: Label = Thorns.label(stack, clues[i], 18, Thorns.PALE, false, true)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size.y = 63
		_action(stack, i, "%d    Перейти" % (i+1), 227)
	Thorns.label(sheet, "Текущий забег в Роще завершится. Пробный переход не меняет сохранение, награды и историю.", 17, Thorns.PALE, false, true)
	_action(sheet, 3, "Остаться в Роще", 268, false, 46)
	_open_options()


func show_wake_choice(region: int, rotation: bool, owned: int = -1) -> void:
	var hint: String = "Выбери путь. У сферы можно открыть и второй мост." if rotation else "Реликвия останется с тобой до конца забега."
	if owned >= 0 and not rotation:
		hint = "Оставь текущую реликвию биома или замени её."
	_page("Поворот сферы" if rotation else "Реликвия отлива", Glossary.WakeMap.TITLES[region]+"   ·   "+hint)
	var row: HBoxContainer = Thorns.row(sheet, 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in 2:
		var title_text: String = WakeRelics.TITLES[region*2+i]
		var copy: String = WakeRelics.EFFECTS[region*2+i]
		if rotation:
			title_text = "К балкону" if i==0 else "В галереи"
			copy = "Короткий путь к купели. Лунная вода лечит и расширяет укрытие при затмении." if i==0 else "Сундук в северном крыле и Большой каталог. Сверь записи, чтобы унять эхо."
		var panel: PanelContainer = Thorns.panel(Vector2(376, 226), Vector2(23, 18))
		row.add_child(panel)
		var stack: VBoxContainer = Thorns.column(panel, 12)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		Thorns.label(stack, title_text, 26, Thorns.GOLD if i==0 else Thorns.JADE, true, true)
		Thorns.rule(stack)
		var body: Label = Thorns.label(stack, copy, 20, Thorns.IVORY, false, true)
		body.custom_minimum_size.y = 89
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var action: String = "Выбрать"
		if owned >= 0 and not rotation:
			action = "Оставить" if i == owned else "Заменить"
		_action(stack, i, "%d    %s" % [i + 1, action], 254, i==0, 54)
	_open_options()


func show_wake_loadout(loadout: WakeRelics, mastery: String = "", details: String = "") -> void:
	if not mastery.is_empty():
		var meter: Label = Thorns.label(sheet, mastery, 17, Thorns.GOLD, false, true)
		meter.tooltip_text = details
		meter.mouse_filter = Control.MOUSE_FILTER_STOP
	if loadout.gifts.is_empty():
		return
	Thorns.rule(sheet)
	var row: HBoxContainer = Thorns.row(sheet, 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in loadout.gifts:
		var gem: Label = Thorns.label(row, WakeRelics.TITLES[i], 18, Thorns.JADE, true, true)
		gem.tooltip_text = WakeRelics.EFFECTS[i]
		gem.mouse_filter = Control.MOUSE_FILTER_STOP


func show_hauled_loot(loot: Vector2i, gift: String, count: int) -> void:
	var cargo: String = "Под угрозой    ·    Смола %d    ·    Сердца %d    ·    %s × %d" % [loot.x, loot.y, gift, count]
	Thorns.label(sheet, cargo, 18, Thorns.GOLD, false, true)


func show_step(index: int, lesson: int, inspired: bool) -> void:
	var caption: String = "%s   ·   %s" % [RefugeView.Bonds.MOVES[index], RefugeView.Lessons.GRADES[lesson - 1]]
	if inspired:
		caption += "    ·    Вдохновение   −12% к откату рывка"
	var title_line: Label = Thorns.label(sheet, caption, 17, RefugeView.Lessons.TONES[index], false, true)
	title_line.mouse_filter = Control.MOUSE_FILTER_STOP
	for i: int in lesson:
		title_line.tooltip_text += ("\n" if i > 0 else "") + RefugeView.Lessons.LESSONS[index][i]


func show_results(run: RunHistory.Record, from_history: bool = false) -> void:
	_page("Победа" if run.won else "Поражение", run.reason, from_history)
	title.add_theme_color_override("font_color", Thorns.GOLD if run.won else Thorns.ROSE)
	RecordBook.results(sheet, run, _face_for(run.hero), _skill_icon)
	var actions: HBoxContainer = Thorns.row(sheet, 16)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	if from_history:
		_action(actions, 0, "Назад к забегам", 264)
	else:
		_action(actions, 0, "Сыграть снова", 262, true)
		_action(actions, 1, "Главное меню", 230)
		_action(actions, 2, "В Убежище", 230)
	_open_options()


func show_pause(data: Heroes.Profile, specialization: String, level: int, elapsed: int, loot: Vector2i, touch: bool, progress: String, stats: Dictionary[String, String], damage: Dictionary[String, float]) -> void:
	_page("Пауза", progress)
	var sections: HBoxContainer = Thorns.row(sheet, 18)
	var actions: VBoxContainer = Thorns.column(sections, 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_action(actions, 0, "Продолжить", 315, true, 62)
	_action(actions, 1, "Настройки", 315, false, 53)
	_action(actions, 2, "Выбрать героя заново", 315, false, 53)
	_action(actions, 3, "Главное меню", 315, false, 53)
	var panel: PanelContainer = Thorns.panel(Vector2(387, 296))
	sections.add_child(panel)
	var recap: VBoxContainer = Thorns.column(panel, 9)
	recap.alignment = BoxContainer.ALIGNMENT_CENTER
	RecordBook.hero(recap, _hero_portrait(data, true), data.name, data.role + "  ·  Ур. %d" % level, "В забеге   " + _format_time(elapsed))
	Thorns.rule(recap)
	var choice: Label = Thorns.label(recap, specialization if specialization != "Не выбрана" else "Ветки ещё не выбраны", 19, data.color, true, true)
	choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Thorns.rule(recap)
	Thorns.label(recap, "Добыча забега", 17, Thorns.PALE, false, true)
	RecordBook.rewards(recap, loot, false)
	var report: PanelContainer = Thorns.panel(Vector2(412, 345), Vector2(19, 16))
	sections.add_child(report)
	var combat: VBoxContainer = Thorns.column(report, 7)
	for stat: String in stats:
		var line: HBoxContainer = Thorns.row(combat)
		Thorns.label(line, stat, 17, Thorns.PALE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Thorns.label(line, stats[stat], 18, Thorns.IVORY, true)
	Thorns.rule(combat)
	RecordBook.damage_report(combat, damage)
	sheet.accessibility_description = "Смола %d · Сердца %d" % [loot.x, loot.y]
	var help: String = "Левая половина экрана — движение    ·    Кнопка справа — навык" if touch else "WASD   Движение      ·      Пробел / ПКМ   Навык      ·      Tab   Прицел      ·      M   Карта"
	Thorns.label(sheet, help, 17, Thorns.PALE, false, true)
	_open_options()


func _format_time(seconds: int) -> String:
	return "%02d:%02d" % [int(seconds / 60.0), seconds % 60]


func _draft(title_text: String, hint: String) -> HBoxContainer:
	_page(title_text, hint)
	var cards: HBoxContainer = Thorns.row(sheet, 16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	return cards


func _offer(cards: HBoxContainer, count: int, tint: Color, category: String, tall: bool = false) -> UpgradeCard:
	var button: Button = _new_button(cards.get_child_count(), "", tint)
	cards.add_child(button)
	var card: UpgradeCard = UpgradeCard.new()
	var width: float = minf(316.0, floorf((1180.0 - 16.0 * (count - 1)) / count))
	draft_count = cards.get_child_count()
	card.setup(button, draft_count - 1, width, 520.0 if tall else 392.0, tint, category)
	return card


func _branch_medallion(button: Button, id: ClassBuild.Branch, tint: Color) -> Control:
	var badge: SkillBadge = SkillBadge.new()
	badge.setup(button, id, tint)
	return badge


func show_draft(level: int, hero: Heroes.Profile, branches: Array[ClassBuild.Branch], build: ClassBuild, common: Array[RunSkills.Kind], skills: RunSkills, drill_bonus: float) -> void:
	var allow_drill: bool = branches.is_empty() and skills.only_replacements(common)
	var count: int = branches.size() + common.size() + int(allow_drill)
	var hint: String = "Выбери общий навык   ·   Занято %d из %d слотов" % [skills.slots.size(), skills.capacity]
	if allow_drill:
		hint = "Сохрани билд с боевой выучкой или замени один навык" if not common.is_empty() else "Усиль весь билд"
	elif level == RunSkills.Growth.GROVE_LIMIT + 1:
		hint = "Открыт третий слот. Теперь общие навыки можно пробудить, повысив их до III ранга."
	elif level == RunSkills.Growth.WATERWORKS_LIMIT + 1:
		hint = "Открыт четвёртый слот. Выбери новый навык или усиль свой билд."
	elif not branches.is_empty():
		if not common.is_empty():
			hint = "Выбери ветку героя или один из двух общих навыков"
		elif build.selected.is_empty():
			hint = "Выбери первую ветку героя"
		elif build.selected.size() == 1:
			hint = "Выбери пару для ветки «%s». Обе ветки третьего ранга откроют мутацию." % ClassBuild.BRANCH_NAMES[build.selected[0]]
		else:
			hint = "Улучши последнюю ветку, чтобы получить мутацию" if branches.size() == 1 and build.ranks[branches[0]] == ClassBuild.MAX_RANK - 1 else "Развей обе ветки до III ранга, чтобы получить мутацию"
	var cards: HBoxContainer = _draft("Уровень %d" % level, hint)
	for branch: ClassBuild.Branch in branches:
		var rank: int = build.ranks[branch] + 1
		var mutation: ClassBuild.Fusion = build.preview(branch)
		var label: String = "Ветка героя" if rank == 1 else "Улучшение"
		if mutation != ClassBuild.Fusion.NONE and rank == ClassBuild.MAX_RANK:
			label = "Слияние веток"
		var card: UpgradeCard = _offer(cards, count, hero.color, label, mutation != ClassBuild.Fusion.NONE)
		card.branch(branch, rank, mutation, _branch_medallion(card.button, branch, hero.color))
	for kind: RunSkills.Kind in common:
		var swap: bool = skills.needs_replacement(kind)
		var tag: String = "На замену" if swap else ("Улучшение" if skills.ranks[kind] > 0 else "Общий навык")
		var tint: Color = Thorns.ROSE if swap else Thorns.JADE
		if skills.ranks[kind] + 1 == RunSkills.Growth.MAX_RANK:
			tag = "Пробуждение"
			tint = GOLD
		var card: UpgradeCard = _offer(cards, count, tint, tag)
		card.common(kind, skills.ranks[kind] + 1, _skill_icon(RunSkills.icon_index(kind, skills.ranks[kind] + 1)))
	if allow_drill:
		var card: UpgradeCard = _offer(cards, count, GOLD, "Оставить билд")
		card.reward("Боевая выучка", "+%d%% ко всему урону" % roundi(drill_bonus * 100.0), UpgradeCard.Profile.NodeKind.EDGE)
	_open_options()


func show_replacement(skills: RunSkills, pending: RunSkills.Kind) -> void:
	var cards: HBoxContainer = _draft("Замена навыка", "Выбери, какой навык уступит место карте «%s»" % RunSkills.NAMES[pending])
	for kind: RunSkills.Kind in skills.slots:
		var card: UpgradeCard = _offer(cards, skills.slots.size(), Thorns.ROSE, "Заменить")
		card.common(kind, skills.ranks[kind], _skill_icon(RunSkills.icon_index(kind, skills.ranks[kind])))
	_action(sheet, skills.slots.size(), "Назад к выбору", 236)
	_open_options()


func show_banishment(offers: Array[RunSkills.Kind]) -> void:
	var cards: HBoxContainer = _draft("Изгнание", "Убери навык до конца забега. Взамен появится другая карта.")
	for kind: RunSkills.Kind in offers:
		var card: UpgradeCard = _offer(cards, offers.size(), Thorns.ROSE, "Изгнать")
		card.common(kind, 1, _skill_icon(RunSkills.icon_index(kind)))
	_action(sheet, offers.size(), "Назад к выбору", 236)
	_open_options()


func show_harvest(healing: int, damage: int) -> void:
	var cards: HBoxContainer = _draft("Алтарь Жатвы", "Выбери одну награду")
	var fruit: UpgradeCard = _offer(cards, 2, Thorns.JADE, "Исцеление")
	var help: String = "Восстановить %d HP" % healing if healing > 0 else "Здоровье уже полное"
	fruit.reward("Лечебные плоды", help, UpgradeCard.Profile.NodeKind.VITALITY)
	var blessing: UpgradeCard = _offer(cards, 2, GOLD, "Благословение")
	blessing.reward("Благословение терновника", "+%d%% ко всему урону до конца забега" % damage, UpgradeCard.Profile.NodeKind.EDGE)
	_open_options()
	if healing == 0:
		buttons[1].grab_focus()


func show_card_actions(rerolls: int, banishes: int, mastery: bool = false) -> void:
	if not mastery and rerolls <= 0 and banishes <= 0:
		return
	var actions: HBoxContainer = Thorns.row(sheet, 16)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	if mastery:
		_action(actions, MASTERY_BACK, "К мастерству", 217, false, 46)
	for action: int in [REROLL, BANISH]:
		var uses: int = rerolls if action == REROLL else banishes
		if uses <= 0:
			continue
		var caption: String = ("Перебросить  ·  %d" if action == REROLL else "Изгнать карту  ·  %d") % uses
		var button: Button = _action(actions, action, caption, 236, false, 46)
		button.tooltip_text = "Сменить общие навыки. Классовая ветка сохранится." if action == REROLL else "Убрать общий навык из колоды до конца забега и получить другую карту."


func show_settings(window_mode: String, aim_mode: String, levels: PackedFloat32Array, from_pause: bool) -> void:
	_page("Настройки", "", not from_pause)
	var columns: HBoxContainer = Thorns.row(sheet, 18)
	var controls: VBoxContainer = Thorns.column(columns, 12)
	controls.custom_minimum_size.x = 518.0
	var captions: Array[String] = ["Режим экрана", "Прицел" if from_pause else "Прицел в начале забега"]
	var states: Array[String] = [window_mode, aim_mode]
	for i: int in captions.size():
		var option: Button = _new_button(i, "", GOLD)
		Thorns.dress(option, Finish.ROW)
		option.custom_minimum_size.y = 64.0
		option.accessibility_name = captions[i] + ". " + states[i]
		var line: HBoxContainer = Thorns.row(option, 12)
		Thorns.cover(line, Vector2(22, 8))
		Thorns.label(line, captions[i], 20).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Thorns.label(line, "‹", 24, Thorns.BRASS, true)
		Thorns.label(line, states[i], 19, GOLD, true, true).custom_minimum_size.x = 154.0
		Thorns.label(line, "›", 24, Thorns.BRASS, true)
		controls.add_child(option)
	var mixer: PanelContainer = Thorns.panel(Vector2(518, 191))
	controls.add_child(mixer)
	var volume: VBoxContainer = Thorns.column(mixer, 9)
	Thorns.label(volume, "Звук", 25, GOLD, true)
	Thorns.rule(volume)
	for channel: int in 2:
		_volume_slider(volume, "Общая громкость" if channel == 0 else "Музыка", levels[channel], channel)
	var bindings: PanelContainer = Thorns.panel(Vector2(328, 0))
	columns.add_child(bindings)
	var keys: VBoxContainer = Thorns.column(bindings, 6)
	Thorns.label(keys, "Управление", 25, GOLD, true)
	Thorns.rule(keys)
	var names: Array[String] = ["Движение", "Навык", "Смена прицела", "Карта", "Выбор карты", "Взаимодействие", "Статистика", "Пауза"]
	var shortcuts: Array[String] = ["WASD / стрелки", "Пробел / ПКМ", "Tab", "M  /  \\", "1 – 5", "E", "F3", "Esc"]
	if waterworks_button.pressed.has_connections():
		names.insert(4, "Роща → Водоводы")
		shortcuts.insert(4, "F9")
	if expedition_button.pressed.has_connections():
		names.insert(5, "Проба биомов")
		shortcuts.insert(5, "F10")
	for index: int in names.size():
		var key: HBoxContainer = Thorns.row(keys, 16)
		key.size_flags_vertical = Control.SIZE_EXPAND_FILL
		Thorns.label(key, names[index], 18, Thorns.IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Thorns.label(key, shortcuts[index], 17, GOLD, true)
	_action(sheet, 2, "К паузе" if from_pause else "Назад", 230)
	_open_options()


func _volume_slider(parent: Control, caption: String, value: float, channel: int) -> void:
	var row: HBoxContainer = Thorns.row(parent, 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Thorns.label(row, caption, 18).custom_minimum_size.x = 146.0
	var slider: HSlider = HSlider.new()
	slider.accessibility_name = caption
	slider.custom_minimum_size = Vector2(185.0, 29.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = roundf(value * 100.0)
	var track: StyleBoxFlat = _throne_frame(Color("#180f14"), Color("#654339"), 1)
	track.set_content_margin_all(4.0)
	slider.add_theme_stylebox_override("slider", track)
	var fill: StyleBoxFlat = track.duplicate() as StyleBoxFlat
	fill.bg_color = Color("#985144")
	fill.border_color = Color("#d0a570")
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var outline: StyleBoxFlat = _throne_frame(Color.TRANSPARENT, GOLD, 1)
	outline.draw_center = false
	slider.add_theme_stylebox_override("focus", outline)
	row.add_child(slider)
	var amount: Label = Thorns.label(row, "%d%%" % roundi(slider.value), 18, GOLD, true)
	amount.custom_minimum_size.x = 52.0
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(_on_audio_slider_changed.bind(channel, amount))


func _on_audio_slider_changed(value: float, channel: int, amount: Label) -> void:
	amount.text = "%d%%" % roundi(value)
	audio_level_changed.emit(channel, value / 100.0)


func _skill_icon(index: int) -> AtlasTexture:
	var awakened: bool = index >= RunSkills.AWAKENED_ICON_BASE
	var atlas: Texture2D = AWAKENED_ATLAS if awakened else SKILL_ATLAS
	var slot: int = index - RunSkills.AWAKENED_ICON_BASE if awakened else index
	var tile: Vector2 = atlas.get_size() / Vector2(4, 3 if awakened else 4)
	var icon: AtlasTexture = AtlasTexture.new()
	icon.atlas = atlas
	icon.region = Rect2(Vector2(slot % 4, floori(slot / 4.0)) * tile, tile)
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
	meter.experience = color == EXPERIENCE
	meter.tint = Color("#35cfae") if meter.experience else Color("#dc2746")
	meter.position = origin
	meter.size = Vector2(268, 28)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(meter)


func _clear_options() -> void:
	title.show()
	draft_count = 0
	status.hide()
	home_screen.hide()
	if refuge_view != null:
		refuge_view.hide()
	play_glow.hide()
	submenu_art.hide()
	menu.show()
	map_overlay.hide()
	details_scroll.hide()
	details_scroll.scroll_vertical = 0
	overlay.color = Color("#09080fdb")
	subtitle.show()
	options_row.hide()
	menu.custom_minimum_size.x = 496.0
	menu.add_theme_constant_override("separation", 14)
	title.add_theme_font_override("font", Thorns.display_font())
	title.add_theme_color_override("font_outline_color", Color("#0e0a0c"))
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_font_size_override("font_size", 43)
	title.add_theme_color_override("font_color", GOLD)
	for button in buttons:
		button.get_parent().remove_child(button)
		button.queue_free()
	buttons.clear()
	if sheet != null:
		menu.remove_child(sheet)
		sheet.queue_free()
		sheet = null
	for child: Node in options_row.get_children():
		options_row.remove_child(child)
		child.queue_free()
	for child: Node in details_list.get_children():
		details_list.remove_child(child)
		child.queue_free()


func _page(caption: String, hint: String = "", backdrop: bool = false) -> void:
	_clear_options()
	if backdrop:
		_show_throne_submenu()
	else:
		overlay.color = Color("#08080dc7")
	title.text = caption
	title.add_theme_font_override("font", Thorns.display_font())
	title.add_theme_color_override("font_color", Thorns.IVORY)
	subtitle.text = hint
	subtitle.visible = not hint.is_empty()
	menu.add_theme_constant_override("separation", 9)
	sheet = Thorns.column(menu, 15)


func _action(parent: Control, id: int, caption: String, width: float, primary: bool = false, size_y: float = 49.0) -> Button:
	var button: Button = _new_button(id, caption, GOLD)
	Thorns.dress(button, Finish.PRIMARY if primary else Finish.ACTION)
	button.custom_minimum_size = Vector2(width, size_y)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(button)
	return button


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
