extends Node

const FULL_HD: Vector2 = Vector2(1920.0, 1080.0)


func _ready() -> void:
	get_window().size_changed.connect(_resize_3d)
	_resize_3d()


func _resize_3d() -> void:
	var window: Window = get_window()
	var frame: Vector2 = Vector2(window.size)
	if frame.x <= 0.0 or frame.y <= 0.0:
		return
	window.scaling_3d_scale = clampf(minf(FULL_HD.x / frame.x, FULL_HD.y / frame.y), 0.1, 2.0)
