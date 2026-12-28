extends RefCounted

var vertices: PackedVector3Array = PackedVector3Array()
var normals: PackedVector3Array = PackedVector3Array()
var colors: PackedColorArray = PackedColorArray()
var indices: PackedInt32Array = PackedInt32Array()


func build(material: Material) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	if vertices.is_empty():
		return mesh
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, material)
	return mesh


func attach(parent: Node3D, material: Material, tag: String, shadows: bool = true) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = tag
	part.mesh = build(material)
	if not shadows:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _vertex(pos: Vector3, normal: Vector3, tint: Color) -> void:
	vertices.append(pos)
	normals.append(normal)
	colors.append(tint)


func _quad(a: int, b: int, c: int, d: int) -> void:
	indices.append(a)
	indices.append(b)
	indices.append(c)
	indices.append(a)
	indices.append(c)
	indices.append(d)


func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var start: int = vertices.size()
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	_vertex(a, normal, tint)
	_vertex(b, normal, tint)
	_vertex(c, normal, tint)
	_vertex(d, normal, tint)
	_quad(start, start + 1, start + 2, start + 3)


func box(pos: Vector3, size: Vector3, tint: Color, basis: Basis = Basis.IDENTITY) -> void:
	var x: Vector3 = basis.x * (size.x * 0.5)
	var y: Vector3 = basis.y * (size.y * 0.5)
	var z: Vector3 = basis.z * (size.z * 0.5)
	face(pos - x + y - z, pos + x + y - z, pos + x + y + z, pos - x + y + z, tint)
	face(pos - x - y + z, pos + x - y + z, pos + x - y - z, pos - x - y - z, tint)
	face(pos - x - y - z, pos + x - y - z, pos + x + y - z, pos - x + y - z, tint)
	face(pos + x - y + z, pos - x - y + z, pos - x + y + z, pos + x + y + z, tint)
	face(pos + x - y - z, pos + x - y + z, pos + x + y + z, pos + x + y - z, tint)
	face(pos - x - y + z, pos - x - y - z, pos - x + y - z, pos - x + y + z, tint)


func ellipsoid(pos: Vector3, size: Vector3, tint: Color, sides: int = 9, rows: int = 6, basis: Basis = Basis.IDENTITY) -> void:
	var start: int = vertices.size()
	for j: int in rows + 1:
		var lat: float = PI * (j / float(rows) - 0.5)
		var radius: float = cos(lat)
		for i: int in sides:
			var a: float = TAU * i / sides
			var dir: Vector3 = Vector3(radius * cos(a), sin(lat), radius * sin(a))
			_vertex(pos + basis * (dir * size), basis * (dir / size).normalized(), tint)
			if j > 0:
				var p: int = start + sides * j + i
				var q: int = start + sides * j + (i + 1) % sides
				_quad(p - sides, q - sides, q, p)


func tube(points: PackedVector3Array, widths: PackedFloat32Array, tint: Color, sides: int = 7, ridges: float = 0.0) -> void:
	var start: int = vertices.size()
	var last: int = points.size() - 1
	var tangent: Vector3 = (points[1] - points[0]).normalized()
	var right: Vector3 = Vector3.RIGHT if absf(tangent.x) < 0.85 else Vector3.BACK
	for i: int in points.size():
		var a: int = maxi(0, i - 1)
		var b: int = mini(last, i + 1)
		tangent = (points[b] - points[a]).normalized()
		var up: Vector3 = right.cross(tangent).normalized()
		right = tangent.cross(up)
		var slope: float = (widths[a] - widths[b]) / maxf(points[b].distance_to(points[a]), 0.001)
		for k: int in sides:
			var angle: float = TAU * k / sides + i * ridges * 0.5
			var n: Vector3 = right * cos(angle) + up * sin(angle)
			var r: float = widths[i] * (1.0 + ridges * cos(3.0 * angle + 0.3 * i))
			_vertex(points[i] + n * r, (n + tangent * slope).normalized(), tint)
			if i > 0:
				var p: int = start + sides * i + k
				var q: int = start + sides * i + (k + 1) % sides
				_quad(p - sides, q - sides, q, p)


func rod(a: Vector3, b: Vector3, r1: float, r2: float, tint: Color, sides: int = 7, caps: bool = false) -> void:
	var start: int = vertices.size()
	tube([a, b], [r1, r2], tint, sides)
	if caps:
		var dir: Vector3 = (b - a).normalized()
		for end: int in 2:
			var base: int = vertices.size()
			for i: int in sides:
				_vertex(vertices[start + end * sides + i], -dir if end == 0 else dir, tint)
			for i: int in range(1, sides - 1):
				indices.append(base)
				indices.append(base + i + 1 - end)
				indices.append(base + i + end)


func hoop(pos: Vector3, axis: Vector3, radius: float, width: float, tint: Color, steps: int = 30, sides: int = 6) -> void:
	var x: Vector3 = Vector3.RIGHT if absf(axis.x) < 0.8 else Vector3.FORWARD
	x = (x - axis * axis.dot(x)).normalized()
	var z: Vector3 = x.cross(axis)
	var pts: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for i: int in steps + 1:
		var a: float = TAU * i / steps
		pts.append(pos + (x * cos(a) + z * sin(a)) * radius)
		widths.append(width)
	tube(pts, widths, tint, sides)


func blade(a: Vector3, b: Vector3, tip: Vector3, span: Vector3, tint: Color) -> void:
	var ridge: Vector3 = span.cross(tip - a).normalized() * (span.length() * 0.42)
	var ring: Array[Vector3] = [b + span, b + ridge, b - span, b - ridge]
	for i: int in 4:
		var left: Vector3 = ring[i]
		var right: Vector3 = ring[(i + 1) % 4]
		_tri(a, right, left, tint)
		_tri(tip, left, right, tint)


func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	for point: Vector3 in [a, b, c]:
		indices.append(vertices.size())
		_vertex(point, normal, tint)
