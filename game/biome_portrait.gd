extends Control

const Map = preload("res://game/wake_map.gd")
const Catalog = preload("res://game/wake_bestiary.gd")
const ART: Array[String] = [
	"res://art/ui/biomes/04-salt-harbor.png",
	"res://art/ui/biomes/05-glassworks.png",
	"res://art/ui/biomes/06-rain-library.png",
]
const CUT: float = 11.0
const EDGE: Color = Color("#ae895b")
const SHADE: Color = Color("#120f16")

var button: Button
var scene: Texture2D
var boss: Texture2D
var tint: Color
var focus: float = 0.0


func _init(id: int) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(382, 173)
	scene = load(ART[id]) as Texture2D
	boss = Catalog.portrait((id * 3 + 2) as Catalog.Kind)
	tint = Map.TINT[id]
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = Map.TITLES[id]


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		button.pressed.emit()


func _process(delta: float) -> void:
	var target: float = 1.0 if button.has_focus() or button.is_hovered() or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) else 0.0
	if not is_equal_approx(target, focus):
		focus = move_toward(focus, target, delta * 4.0)
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var frame: PackedVector2Array = PackedVector2Array([
		Vector2(CUT, 0), Vector2(w - CUT, 0), Vector2(w, CUT), Vector2(w, h - CUT),
		Vector2(w - CUT, h), Vector2(CUT, h), Vector2(0, h - CUT), Vector2(0, CUT),
	])
	var uvs: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var span: Vector2 = Vector2(1.0, scene.get_size().aspect() * h / w) / (1.0 + focus * 0.035)
	for point: Vector2 in frame:
		uvs.append(Vector2(0.5, 0.44) + (point / size - Vector2.ONE * 0.5) * span)
		colors.append(Color.WHITE * (0.79 + 0.21 * focus) if point.y < h / 2.0 else Color(0.69, 0.65, 0.62, 1.0))
	draw_polygon(frame, colors, uvs, scene)
	frame.append(frame[0])
	draw_polyline(frame, EDGE.lerp(tint, focus * 0.67), 1.6, true)
	var center: Vector2 = size - Vector2(51, 46)
	draw_circle(center, 43.5, SHADE, true, -1.0, true)
	draw_arc(center, 42, 0.0, TAU, 56, EDGE, 1.4, true)
	draw_arc(center, 38, 0.0, TAU, 56, Color(tint, 0.4), 1.2, true)
	var diameter: float = 76.0 + focus * 3.0
	draw_texture_rect(boss, Rect2(center - Vector2.ONE * diameter * 0.5, Vector2.ONE * diameter), false)
