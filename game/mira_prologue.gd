extends Control

signal comic_closed

const ART: String = "res://art/story/mira/awakening.webp"
const PANEL_CAPTIONS: Array[String] = [
	"Как я здесь оказалась?\nПомню только звон стекла.",
	"Эта пробка от моей колбы.\nОткуда я это знаю?",
	"В саду шаги.\nМожет, там мне помогут?",
]
const STORY_SAVE: String = "user://mira_prologue.cfg"
const FLIGHT: float = 0.75

var progress: ConfigFile = ConfigFile.new()
var sheet: Texture2D
var lettering: Font
var panels: int = 0
var controls: HBoxContainer = HBoxContainer.new()
var advance: Button = Button.new()
var time_left: float = 0.0
var spark_origin: Vector2
var spark_position: Vector2
var flying: bool = false
var waiting_for_enemy: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.load(STORY_SAVE)
	add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top = -57
	controls.offset_bottom = -15
	controls.offset_right = -30
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.add_theme_constant_override("separation", 20)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skip: Button = Button.new()
	skip.text = "Пропустить"
	skip.flat = true
	skip.pressed.connect(close_comic)
	controls.add_child(skip)
	advance.custom_minimum_size.x = 150
	advance.pressed.connect(next_panel)
	controls.add_child(advance)
	controls.hide()
	hide()


func start_run() -> bool:
	waiting_for_enemy = not bool(progress.get_value("mira", "spark_seen", progress.get_value("mira", "heard", false)))
	if progress.get_value("mira", "awakened", false):
		return false
	if ResourceLoader.exists(ART):
		sheet = load(ART) as Texture2D
	else:
		var source: Image = Image.load_from_file(ART)
		if source != null and not source.is_empty():
			sheet = ImageTexture.create_from_image(source)
	if sheet == null:
		return false
	var font_path: String = "res://art/ui/glossary/Alegreya.ttf"
	lettering = load(font_path) as Font if ResourceLoader.exists(font_path) else get_theme_default_font()
	panels = 1
	mouse_filter = Control.MOUSE_FILTER_STOP
	advance.text = "Дальше"
	show()
	controls.show()
	advance.grab_focus()
	queue_redraw()
	return true


func next_panel() -> void:
	if panels == 3:
		close_comic()
	elif panels > 0:
		panels += 1
		if panels == 3:
			advance.text = "Выйти в Рощу"
		queue_redraw()


func close_comic() -> void:
	if panels == 0:
		return
	panels = 0
	controls.hide()
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_remember("awakened")
	comic_closed.emit()


func enemy_defeated(world_position: Vector2) -> void:
	if not waiting_for_enemy:
		return
	waiting_for_enemy = false
	flying = true
	spark_origin = world_position
	time_left = FLIGHT


func tick(delta: float, project_point: Callable, player: Vector2) -> void:
	if not flying:
		return
	time_left -= delta
	if time_left <= 0.0:
		flying = false
		hide()
		_remember("spark_seen")
		return
	var t: float = 1.0 - time_left / FLIGHT
	var start: Vector2 = project_point.call(spark_origin)
	var finish: Vector2 = project_point.call(player)
	spark_position = start.lerp(finish + Vector2.UP * 22, smoothstep(0.0, 1.0, t))
	spark_position.y -= sin(t * PI) * 54.0
	show()
	queue_redraw()


func set_menu_open(open: bool) -> void:
	if flying:
		visible = not open


func _remember(key: String) -> void:
	progress.set_value("mira", key, true)
	var error: Error = progress.save(STORY_SAVE)
	if error != OK:
		push_warning("Не удалось сохранить пролог Миры: %s" % error_string(error))


func _draw() -> void:
	if panels > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#16151a"))
		var source_size: Vector2 = sheet.get_size()
		var scale_factor: float = minf((size.x - 56.0) / source_size.x, (size.y - 90.0) / source_size.y)
		var page: Vector2 = source_size * scale_factor
		var fraction: float = panels / 3.0
		var visible_page: Vector2 = Vector2(page.x * fraction, page.y)
		var corner: Vector2 = Vector2((size.x - visible_page.x) * 0.5, (size.y - 62.0 - page.y) * 0.5)
		draw_texture_rect_region(sheet, Rect2(corner, visible_page), Rect2(Vector2.ZERO, Vector2(source_size.x * fraction, source_size.y)))
		var panel_width: float = page.x / PANEL_CAPTIONS.size()
		for index: int in panels:
			_draw_caption(index, Rect2(corner + Vector2(index * panel_width, 0), Vector2(panel_width, page.y)))
	elif flying:
		draw_circle(spark_position, 11.0, Color("#f3ad482f"), true, -1.0, true)
		draw_circle(spark_position, 5.0, Color("#ffcd68"), true, -1.0, true)
		draw_circle(spark_position, 2.4, Color("#fff9d8"), true, -1.0, true)


func _draw_caption(index: int, panel: Rect2) -> void:
	var lines: PackedStringArray = PANEL_CAPTIONS[index].split("\n")
	var font_size: int = maxi(1, roundi(panel.size.x * 0.068))
	var width: float = 0.0
	for line: String in lines:
		width = maxf(width, lettering.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var padding: Vector2 = Vector2(font_size * 0.65, font_size * 0.34)
	var line_height: float = lettering.get_height(font_size)
	var box_size: Vector2 = Vector2(width, line_height * lines.size()) + padding * 2.0
	var inset: float = panel.size.x * 0.05
	var origin: Vector2 = panel.position + Vector2(inset, inset)
	if index == 2:
		origin = panel.end - box_size - Vector2(inset, inset)
	var box: Rect2 = Rect2(origin, box_size)
	draw_rect(Rect2(origin + Vector2(2, 3), box_size), Color("#241a14a6"))
	draw_rect(box, Color("#f4e8d2"))
	draw_rect(box, Color("#463529"), false, 1.0)
	var baseline: Vector2 = origin + padding + Vector2.DOWN * lettering.get_ascent(font_size)
	for line: String in lines:
		draw_string(lettering, baseline, line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#30251e"))
		baseline.y += line_height
