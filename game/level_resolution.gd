extends Node

const FULL_HD: Vector2 = Vector2(1920.0, 1080.0)
const QHD: Vector2 = Vector2(2560.0, 1440.0)

var throne: bool = false
var previous_msaa: Viewport.MSAA


func set_throne(active: bool) -> void:
	if active == throne:
		return
	throne = active
	if active:
		previous_msaa = get_window().msaa_3d
	else:
		get_window().msaa_3d = previous_msaa
	_resize_3d()


func _exit_tree() -> void:
	if throne:
		set_throne(false)


func _ready() -> void:
	get_window().size_changed.connect(_resize_3d)
	_resize_3d()


func _resize_3d() -> void:
	var window: Window = get_window()
	var frame: Vector2 = Vector2(window.size)
	if frame.x <= 0.0 or frame.y <= 0.0:
		return
	var limit: Vector2 = FULL_HD
	if throne:
		limit = frame.clamp(FULL_HD, QHD)
		window.msaa_3d = Viewport.MSAA_2X if previous_msaa == Viewport.MSAA_DISABLED else previous_msaa
	window.scaling_3d_scale = clampf(minf(limit.x / frame.x, limit.y / frame.y), 0.1, 2.0)
