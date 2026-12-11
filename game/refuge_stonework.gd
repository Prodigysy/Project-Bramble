extends RefCounted


static func block(surface: SurfaceTool, at: Vector3, size: Vector3, bevel: float, color: Color) -> void:
	var half: Vector3 = size * 0.5
	var corners: PackedVector2Array = PackedVector2Array([
		Vector2(at.x - half.x, at.y - half.y), Vector2(at.x + half.x, at.y - half.y),
		Vector2(at.x + half.x, at.y + half.y), Vector2(at.x - half.x, at.y + half.y),
	])
	_prism(surface, corners, at.z, half.z, bevel, color)


static func arch_course(surface: SurfaceTool, at: Vector3, half_width: float, rise: float,
	thickness: float, count: int, seed: float) -> void:
	var step: float = PI / float(count)
	for index: int in count:
		var first: float = -PI * 0.5 + float(index) * step + 0.023
		var last: float = first + step - 0.045
		var middle: float = (first + last) * 0.5
		var lip: float = thickness * (1.0 + 0.14 * sin(seed + float(index) * 3.2))
		if absf(middle) < step * 0.62:
			lip += thickness * 0.30
		var corners: PackedVector2Array = PackedVector2Array([
			Vector2(at.x + sin(first) * half_width, at.y + cos(first) * rise),
			Vector2(at.x + sin(last) * half_width, at.y + cos(last) * rise),
			Vector2(at.x + sin(last) * (half_width + lip), at.y + cos(last) * (rise + lip)),
			Vector2(at.x + sin(first) * (half_width + lip), at.y + cos(first) * (rise + lip)),
		])
		var tone: float = 0.75 + 0.28 * cos(float(index) * 4.12 + seed)
		_prism(surface, corners, at.z, 0.15, 0.027, Color(0.18, tone, 0.90))


static func _prism(surface: SurfaceTool, profile: PackedVector2Array, z: float, depth: float, bevel: float, color: Color) -> void:
	var center: Vector2 = Vector2.ZERO
	for corner: Vector2 in profile:
		center += corner
	center /= float(profile.size())
	var vertices: PackedVector3Array = PackedVector3Array()
	for ring: int in 4:
		var front: bool = ring >= 2
		var rim: bool = ring == 0 or ring == 3
		var distance: float = depth if rim else depth - bevel
		for corner: Vector2 in profile:
			var point: Vector2 = corner.move_toward(center, bevel if rim else 0.0)
			vertices.append(Vector3(point.x, point.y, z + distance * (1.0 if front else -1.0)))
	surface.set_color(color)
	var sides: int = profile.size()
	for ring: int in 3:
		for side: int in sides:
			var a: int = ring * sides + side
			var b: int = ring * sides + (side + 1) % sides
			for index: int in [a, a + sides, b, b, a + sides, b + sides]:
				surface.add_vertex(vertices[index])
	var front: int = sides * 3
	for side: int in range(1, sides - 1):
		for index: int in [0, side, side + 1, front, front + side + 1, front + side]:
			surface.add_vertex(vertices[index])
