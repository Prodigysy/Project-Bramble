extends RefCounted

const Kind = preload("res://game/root_profile.gd").NodeKind
const RESIN: int = -1
const HEART: int = -2


static func draw(canvas: Control, kind: int, center: Vector2, scale: float, ink: Color) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * scale)
	match kind:
		Kind.REROLL:
			for angle: float in [0.0, PI]:
				canvas.draw_arc(Vector2.ZERO, 12.0, angle - 1.65, angle + 0.75, 24, ink, 2.4, true)
				_path(canvas, [-3,-7, -2,-12, -6,-16], ink, angle)
			_star(canvas, 4.5, ink)
		Kind.BANISH:
			_path(canvas, [-7,-13, 8,-13, 8,8, -7,8, -7,-13], ink)
			_path(canvas, [-3,-3, 0,-8, 4,-3, 0,3, -3,-3], ink)
			canvas.draw_line(Vector2(-14,14), Vector2(14,-14), ink, 2.6, true)
			_path(canvas, [-7,13, 8,13, 13,8, 13,-3], Color(ink,0.68))
		Kind.CHOICE:
			for angle: float in [-0.76, 0.0, 0.76]:
				_path(canvas, [-5,3, -5,-14, 5,-14, 5,3], ink, angle)
			_path(canvas, [-13,4, 0,14, 13,4], ink)
			_star(canvas, 4.0, ink)
		Kind.MAGNET:
			for i: int in 4:
				var angle: float = i * PI * 0.5
				_path(canvas, [-4,-13, 0,-8, 4,-13], ink, angle)
				_path(canvas, [0,-15, 0,-8], ink, angle)
			_star(canvas, 5.0, ink)
		Kind.PULL:
			_path(canvas, [-14,-8, -2,-8, -13,0, -3,0, -13,9, -5,9], Color(ink,0.60))
			_path(canvas, [9,-15, -3,2, 4,2, 0,15, 14,-3, 6,-3, 9,-15], ink)
		Kind.HARVEST:
			_path(canvas, [-14,12, -7,5, -6,-7, 0,-14, 6,-7, 7,5, 14,12, -14,12], ink)
			_path(canvas, [-14,-7, -10,-1, 0,3, 10,-1, 14,-7], ink)
			_star(canvas, 4.5, ink)
		Kind.VITALITY, RESIN:
			_path(canvas, [0,-16, 5,-7, 10,1, 10,7, 6,12, 0,14, -6,12, -10,7, -10,1, -5,-7, 0,-16], ink)
			if kind == RESIN:
				_path(canvas, [-6,3, -5,7, -2,9], ink)
				_path(canvas, [0,-9, 6,3, 2,10], Color(ink,0.48))
			else:
				_path(canvas, [0,-3, 0,9], ink)
				_path(canvas, [-6,3, 6,3], ink)
		Kind.ARMOR:
			_path(canvas, [0,-14, 12,-9, 10,4, 6,10, 0,15, -6,10, -10,4, -12,-9, 0,-14], ink)
			_path(canvas, [0,11, 0,-10], ink)
			_path(canvas, [-7,-4, 0,2, 7,-4], ink)
		Kind.STRIDE:
			_path(canvas, [-14,1, -6,-1, -1,-9, 14,-12, 8,-4, 0,1, -6,10, -14,12, -10,6, -14,1], ink)
			_path(canvas, [-9,6, 0,-3, 8,-7], ink)
			_path(canvas, [0,6, 9,3, 13,-3], Color(ink,0.62))
		Kind.EDGE:
			_path(canvas, [-12,13, 6,-5, 14,-14], ink)
			_path(canvas, [-8,3, 4,-10, 14,-14, 10,-4, -3,8], ink)
			_path(canvas, [-14,0, -8,3, -3,8, 0,14], ink)
		Kind.HASTE:
			_path(canvas, [-11,-13, 11,-13, 8,-6, -8,6, -11,13, 11,13, 8,6, -8,-6, -11,-13], ink)
			_path(canvas, [-5,-8, 5,-8], ink)
			_path(canvas, [-5,10, 0,6, 5,10], ink)
		Kind.SALVAGE:
			_path(canvas, [-9,-13, 9,-13, 12,-4, 12,5, 9,13, -9,13, -12,5, -12,-4, -9,-13], ink)
			_path(canvas, [-13,-7, 13,-7], ink)
			_path(canvas, [-13,7, 13,7], ink)
			_star(canvas, 4.8, ink)
		HEART:
			_path(canvas, [0,15, -11,4, -14,-5, -9,-11, -4,-11, 0,-7, 4,-11, 9,-11, 14,-5, 11,4, 0,15], ink)
			_path(canvas, [-7,-4, 0,2, 7,-4], ink)
			_path(canvas, [0,-6, 0,11], ink)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _path(canvas: Control, coords: Array[int], ink: Color, angle: float = 0.0) -> void:
	var points: PackedVector2Array = []
	for i: int in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]).rotated(angle))
	canvas.draw_polyline(points, ink, 1.85, true)


static func _star(canvas: Control, radius: float, ink: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 8:
		points.append(Vector2.from_angle(PI * i * 0.25) * radius * (1.0 if i % 2 == 0 else 0.46))
	canvas.draw_colored_polygon(points, ink)
