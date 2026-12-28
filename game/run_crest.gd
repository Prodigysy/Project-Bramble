extends Control

const Thorns = preload("res://game/thorn_ui.gd")
const FACE: Vector2 = Vector2(56, 48)
const LEVEL: Vector2 = Vector2(1224, 48)
const TOP: Color = Color("#07070cbd")
const CLEAR: Color = Color("#07070c00")

var portrait: AtlasTexture
var accent: Color = Thorns.GOLD
var low: bool = false
var level: int = 0
var charge: int = -1
var ready_ring: Control = Control.new()
var warning_width: float = 0.0
var urgent: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280.0, 98.0)
	ready_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ready_ring)
	ready_ring.draw.connect(_draw_charge)


func set_state(tier: int, danger: bool, remaining: float, total: float) -> void:
	if low != danger or level != tier:
		low = danger
		level = tier
		queue_redraw()
	var amount: int = clampi(roundi(144.0 * (1.0 - remaining / maxf(total, 0.01))), 0, 144)
	if amount != charge:
		charge = amount
		ready_ring.queue_redraw()


func alert(width: float) -> void:
	if not is_equal_approx(width, warning_width):
		warning_width = width
		queue_redraw()


func _draw_charge() -> void:
	var color: Color = Thorns.JADE if charge == 144 else accent
	ready_ring.draw_arc(FACE, 32, -PI * 0.5, TAU * charge / 144.0 - PI * 0.5, 76, color, 2.2, true)
	if charge < 144:
		var hand: Vector2 = FACE + Vector2.UP.rotated(TAU * charge / 144.0) * 32.0
		Thorns.Inlay.gem(ready_ring, hand, 2.8, 2.8, Thorns.IVORY)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, 112), Vector2(0, 112)]), PackedColorArray([TOP, TOP, CLEAR, CLEAR]))
	if warning_width > 0.0:
		var half: float = warning_width * 0.5 + 18.0
		draw_colored_polygon(Thorns.Inlay.path(Rect2(640.0 - half, 58, half * 2.0, 27), 8), Color("#300c18d6"))
		for side: int in [-1, 1]:
			var edge: Vector2 = Vector2(640.0 + side * (half - 6), 71.5)
			Thorns.Inlay.gem(self, edge, 3.0, 5.0, Thorns.ROSE)
	for side: int in [-1, 1]:
		var origin: Vector2 = Vector2(640.0 + side * 64.0, 43)
		Thorns.Inlay.sprig(self, origin, side, 62.0, Thorns.ROSE if urgent else Thorns.BRASS)
		Thorns.Inlay.gem(self, origin, 3.0, 4.0, Thorns.ROSE if urgent else Thorns.GOLD)
	for center: Vector2 in [FACE, LEVEL]:
		draw_circle(center, 37, Color("#0c0a10e6"), true, -1.0, true)
		draw_circle(center, 35, Color("#b58a54"), false, 1.15, true)
		draw_circle(center, 32, Color("#5b3434") if center == FACE else Color("#375150"), false, 2.2, true)
		for sign_y: float in [-1.0, 1.0]:
			var point: Vector2 = center + Vector2.DOWN * 36.0 * sign_y
			Thorns.Inlay.gem(self, point, 4.5, 5.2, Thorns.GOLD)
			Thorns.Inlay.gem(self, point, 2.0, 2.5, Color("#4c171b") if center == FACE else Thorns.JADE)
	if portrait != null:
		var points: PackedVector2Array = []
		var uv: PackedVector2Array = []
		var region: Rect2 = portrait.region
		for i: int in 48:
			var dir: Vector2 = Vector2.from_angle(i * TAU / 48.0)
			points.append(FACE + dir * 29.0)
			uv.append((region.get_center() + dir * region.size * 0.49) / portrait.atlas.get_size())
		draw_polygon(points, PackedColorArray([Color.WHITE]), uv, portrait.atlas)
	if low:
		draw_circle(FACE, 29, Color("#ed3c57"), false, 2.0, true)
	draw_string(Thorns.display_font(), LEVEL + Vector2(-30, 5), str(level), HORIZONTAL_ALIGNMENT_CENTER, 60, 29, Thorns.IVORY)
	draw_string(Thorns.display_font(), LEVEL + Vector2(-30, 19), "УР.", HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Thorns.JADE)
