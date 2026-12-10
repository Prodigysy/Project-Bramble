extends Node3D

const MASONRY: Shader = preload("res://game/waterworks_masonry.gdshader")
const WATER: int = 0
const SILT: int = 2
const TIMBER: int = 3
const ROCK_GROUP: StringName = &"waterworks_rocks"
const ADJACENT: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CORNERS: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN, Vector2i.ZERO]

var random: RandomNumberGenerator = RandomNumberGenerator.new()
static var rock_mesh: ArrayMesh
static var rock_material: ShaderMaterial


static func add_rock(parent: Node3D, at: Vector3, size: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	if rock_mesh == null:
		rock_mesh = _make_rock()
		rock_material = ShaderMaterial.new()
		rock_material.shader = MASONRY
		rock_material.set_shader_parameter("tint", Color("#625b4b"))
		rock_material.set_shader_parameter("bank", true)
	var rock: MeshInstance3D = MeshInstance3D.new()
	rock.mesh = rock_mesh
	rock.material_override = rock_material
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rock.position = at
	rock.rotation.y = yaw
	rock.scale = size
	parent.add_child(rock)
	rock.add_to_group(ROCK_GROUP)
	return rock


static func _make_rock() -> ArrayMesh:
	var mesh: SurfaceTool = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var rings: Array[Vector2] = [Vector2(0.0, 0.77), Vector2(0.23, 1.0), Vector2(0.66, 0.94), Vector2(0.92, 0.62)]
	for row: int in range(rings.size() - 1):
		for side: int in 8:
			var a: Vector3 = _rock_point(side, rings[row], row)
			var b: Vector3 = _rock_point(side + 1, rings[row], row)
			var c: Vector3 = _rock_point(side + 1, rings[row + 1], row + 1)
			var d: Vector3 = _rock_point(side, rings[row + 1], row + 1)
			mesh.set_color(Color(0.80, 0.77, 0.66).lerp(Color.WHITE, float((side * 3 + row) % 7) * 0.038))
			for point: Vector3 in [a, b, d, b, c, d]:
				mesh.add_vertex(point)
	for side: int in 8:
		mesh.set_color(Color(0.93, 0.92, 0.79))
		mesh.add_vertex(Vector3(-0.08, 1.0, 0.02))
		mesh.add_vertex(_rock_point(side, rings[3], 3))
		mesh.add_vertex(_rock_point(side + 1, rings[3], 3))
	mesh.generate_normals()
	return mesh.commit()


static func _rock_point(side: int, ring: Vector2, row: int) -> Vector3:
	var angle: float = float(side) * TAU / 8.0
	var ridge: float = (0.50 + sin(angle * 3.0 + row * 0.87) * 0.060) * ring.y
	return Vector3(cos(angle) * ridge - row * 0.025, ring.x + sin(angle * 2.0 + row) * 0.068, sin(angle) * ridge + row * 0.014)


func build(grid: PackedByteArray, size: Vector2i, cell_scale: float) -> void:
	random.seed = 7811
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = MASONRY
	stone.set_shader_parameter("tint", Color("#7d7360"))
	stone.set_shader_parameter("bank", true)
	var mud: ShaderMaterial = stone.duplicate() as ShaderMaterial
	mud.set_shader_parameter("tint", Color("#625344"))
	var stems: StandardMaterial3D = StandardMaterial3D.new()
	stems.vertex_color_use_as_albedo = true
	stems.cull_mode = BaseMaterial3D.CULL_DISABLED
	stems.roughness = 0.94
	for top: int in range(0, size.y, 8):
		for left: int in range(0, size.x, 8):
			var cliffs: SurfaceTool = _surface(stone)
			var slopes: SurfaceTool = _surface(mud)
			var reeds: SurfaceTool = _surface(stems)
			for y: int in range(top, mini(top + 8, size.y)):
				for x: int in range(left, mini(left + 8, size.x)):
					var cell: Vector2i = Vector2i(x, y)
					var surface: int = _at(grid, size, cell)
					if surface == WATER or surface == TIMBER:
						continue
					for side: int in ADJACENT.size():
						if _at(grid, size, cell + ADJACENT[side]) != WATER:
							continue
						var first_corner: Vector2i = cell + CORNERS[side]
						var last_corner: Vector2i = cell + CORNERS[side + 1]
						var direction: Vector2 = Vector2(ADJACENT[side])
						var first: Vector2 = _bank_offset(grid, size, first_corner, direction)
						var last: Vector2 = _bank_offset(grid, size, last_corner, direction)
						_edge(slopes if surface == SILT else cliffs, reeds, Vector2(first_corner) * cell_scale, Vector2(last_corner) * cell_scale, first, last, direction, surface == SILT)
			_finish(cliffs)
			_finish(slopes)
			_finish(reeds)


func _at(grid: PackedByteArray, size: Vector2i, point: Vector2i) -> int:
	if not Rect2i(Vector2i.ZERO, size).has_point(point):
		return WATER
	return grid[point.y * size.x + point.x]


func _bank_offset(grid: PackedByteArray, size: Vector2i, corner: Vector2i, outward: Vector2) -> Vector2:
	var water: Vector2 = Vector2.ZERO
	for y: int in [-1, 0]:
		for x: int in [-1, 0]:
			if _at(grid, size, corner + Vector2i(x, y)) == WATER:
				water += Vector2(x + 0.5, y + 0.5)
	var direction: Vector2 = water.normalized() if not water.is_zero_approx() else outward
	var irregularity: float = sin(float(corner.x * 17 + corner.y * 41) * 0.31)
	return direction * (0.44 + irregularity * 0.13)


func _edge(surface: SurfaceTool, reeds: SurfaceTool, start: Vector2, finish: Vector2, first: Vector2, last: Vector2, outward: Vector2, is_mud: bool) -> void:
	var middle: Vector2 = start.lerp(finish, random.randf_range(0.34, 0.69))
	var width: float = random.randf_range(0.46, 0.76) if is_mud else random.randf_range(0.26, 0.58)
	var rim: PackedVector2Array = PackedVector2Array([start, middle, finish])
	var ledge: PackedVector2Array = PackedVector2Array([start + first * 0.41, middle + outward * width * 0.38, finish + last * 0.41])
	var toe: PackedVector2Array = PackedVector2Array([start + first, middle + outward * width, finish + last])
	var hue: Color = Color(0.88, 0.78, 0.63) if is_mud else Color(0.93, 0.91, 0.82)
	for i: int in 2:
		var next: int = i + 1
		_quad(surface, _point(rim[i], 0.013), _point(rim[next], 0.013), _point(ledge[next], -0.14), _point(ledge[i], -0.14), hue)
		_quad(surface, _point(ledge[i], -0.14), _point(ledge[next], -0.14), _point(toe[next], -0.65), _point(toe[i], -0.65), hue.darkened(0.14))
	if random.randf() > (0.17 if is_mud else 0.68):
		var root: Vector3 = _point(middle + outward * width * 0.51, -0.18)
		_tuft(reeds, root, outward, is_mud)


func _tuft(surface: SurfaceTool, root: Vector3, outward: Vector2, dense: bool) -> void:
	var leaf: Color = Color("#a9944e").lerp(Color("#536d51"), random.randf())
	var bank: Vector3 = Vector3(outward.x, 0.0, outward.y)
	for i: int in (8 if dense else 5):
		var angle: float = random.randf_range(0.0, TAU)
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var foot: Vector3 = root + side * random.randf_range(0.02, 0.20)
		var height: float = random.randf_range(0.21, 0.67)
		var tip: Vector3 = foot + Vector3.UP * height + side * height * 0.29 + bank * 0.10
		var width: Vector3 = side.cross(Vector3.UP) * random.randf_range(0.012, 0.033)
		surface.set_color(leaf.darkened(0.23))
		surface.add_vertex(foot - width)
		surface.add_vertex(foot + width)
		surface.set_color(leaf.lightened(0.13))
		surface.add_vertex(tip)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	surface.set_color(color)
	for point: Vector3 in [a, b, c, a, c, d]:
		surface.add_vertex(point)


func _point(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)


func _surface(material: Material) -> SurfaceTool:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	surface.set_smooth_group(-1)
	return surface


func _finish(surface: SurfaceTool) -> void:
	surface.generate_normals()
	var geometry: ArrayMesh = surface.commit()
	if geometry == null or geometry.get_surface_count() == 0:
		return
	var chunk: MeshInstance3D = MeshInstance3D.new()
	chunk.mesh = geometry
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chunk)
