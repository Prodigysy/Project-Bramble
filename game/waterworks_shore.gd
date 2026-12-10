extends Node3D

const BANK_SHADER: Shader = preload("res://game/waterworks_bank.gdshader")
const WATER: int = 0
const SILT: int = 2
const TIMBER: int = 3
const ROCK_GROUP: StringName = &"waterworks_rocks"
const ADJACENT: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const CORNERS: Array[Vector2i] = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN, Vector2i.ZERO]
const ROCK_SIDES: int = 24
const ROCK_PROFILE: Array[Vector2] = [
	Vector2(0.0, 0.69), Vector2(0.17, 0.89), Vector2(0.35, 1.0), Vector2(0.57, 0.95),
	Vector2(0.74, 0.81), Vector2(0.87, 0.59), Vector2(0.94, 0.34), Vector2(0.98, 0.17),
]

var random: RandomNumberGenerator = RandomNumberGenerator.new()
static var rock_meshes: Array[ArrayMesh] = []
static var bank_material: ShaderMaterial


static func add_rock(parent: Node3D, at: Vector3, size: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	if rock_meshes.is_empty():
		for variant: int in 4:
			rock_meshes.append(_make_rock(float(variant) * 1.73))
	var variant: int = posmod(roundi(at.x * 17.0 + at.z * 41.0), rock_meshes.size())
	var rock: MeshInstance3D = MeshInstance3D.new()
	rock.mesh = rock_meshes[variant]
	rock.material_override = bank_material
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rock.position = at
	rock.rotation.y = yaw
	rock.scale = size
	parent.add_child(rock)
	rock.add_to_group(ROCK_GROUP)
	return rock


static func rock_height(rock: MeshInstance3D, at: Vector3) -> float:
	var above: Vector3 = Vector3(at.x, rock.position.y + rock.scale.y + 1.0, at.z)
	var origin: Vector3 = rock.transform.affine_inverse() * above
	var faces: PackedVector3Array = rock.mesh.get_faces()
	var top: float = rock.position.y
	for i: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			var point: Vector3 = rock.transform * (hit as Vector3)
			top = maxf(top, point.y)
	return top


static func _make_rock(seed: float) -> ArrayMesh:
	var mesh: SurfaceTool = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(ROCK_PROFILE.size() - 1):
		for side: int in ROCK_SIDES:
			var a: Vector3 = _rock_point(side, ROCK_PROFILE[row], seed)
			var b: Vector3 = _rock_point(side + 1, ROCK_PROFILE[row], seed)
			var c: Vector3 = _rock_point(side + 1, ROCK_PROFILE[row + 1], seed)
			var d: Vector3 = _rock_point(side, ROCK_PROFILE[row + 1], seed)
			for point: Vector3 in [a, b, d, b, c, d]:
				mesh.set_color(Color(smoothstep(0.14, 0.85, point.y), 0.93, 1.0))
				mesh.add_vertex(point)
	for side: int in ROCK_SIDES:
		mesh.set_color(Color(1.0, 0.93, 1.0))
		mesh.add_vertex(Vector3(-0.06, 1.0, 0.02))
		mesh.add_vertex(_rock_point(side, ROCK_PROFILE.back(), seed))
		mesh.add_vertex(_rock_point(side + 1, ROCK_PROFILE.back(), seed))
	mesh.generate_normals()
	mesh.index()
	return mesh.commit()


static func _rock_point(side: int, ring: Vector2, seed: float) -> Vector3:
	var angle: float = float(side % ROCK_SIDES) * TAU / float(ROCK_SIDES)
	var width: float = 0.47 + sin(angle * 3.0 + seed + ring.x) * 0.066 + cos(angle * 5.0 - seed) * 0.029
	var edge: float = width * ring.y
	var height: float = ring.x + (sin(angle * 2.0 + seed) * 0.06 + sin(angle * 5.0 - seed) * 0.022) * ring.y
	return Vector3(cos(angle) * edge - ring.x * 0.06, height, sin(angle) * edge + ring.x * 0.02)


func build(grid: PackedByteArray, size: Vector2i, cell_scale: float, silt: Texture2D, slate: Texture2D) -> void:
	random.seed = 7811
	if bank_material == null:
		bank_material = ShaderMaterial.new()
		bank_material.shader = BANK_SHADER
		bank_material.set_shader_parameter("silt", silt)
		bank_material.set_shader_parameter("slate", slate)
	var stems: StandardMaterial3D = StandardMaterial3D.new()
	stems.vertex_color_use_as_albedo = true
	stems.cull_mode = BaseMaterial3D.CULL_DISABLED
	stems.roughness = 0.94
	for top: int in range(0, size.y, 8):
		for left: int in range(0, size.x, 8):
			var bank: SurfaceTool = _surface(bank_material)
			var reeds: SurfaceTool = _surface(stems, false)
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
						_edge(bank, reeds, Vector2(first_corner) * cell_scale, Vector2(last_corner) * cell_scale, first, last, direction, surface == SILT)
			_finish(bank)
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
	var irregularity: float = sin(float(corner.x) * 0.57 + float(corner.y) * 0.94) * 0.66
	irregularity += cos(float(corner.x) * 1.21 - float(corner.y) * 0.61) * 0.34
	return direction * (0.68 + irregularity * 0.24)


func _edge(surface: SurfaceTool, reeds: SurfaceTool, start: Vector2, finish: Vector2, first: Vector2, last: Vector2, outward: Vector2, is_mud: bool) -> void:
	var widths: Array[float] = [-0.68, -0.22, 0.22, 0.52, 0.88, 1.30]
	var heights: Array[float] = [-0.033, 0.012, 0.032, -0.12, -0.38, -0.69]
	var previous: PackedVector3Array = PackedVector3Array()
	for column: int in 7:
		var fraction: float = float(column) / 6.0
		var along: Vector2 = start.lerp(finish, fraction)
		var inset: float = sin(fraction * PI) * (0.18 if is_mud else 0.11)
		var swell: float = sin(along.x * 1.58 + along.y * 0.93) * 0.67 + cos(along.x * 0.83 - along.y * 1.73) * 0.33
		var bank: Vector2 = first.lerp(last, fraction) + outward * inset * (0.64 + swell)
		var profile: PackedVector3Array = PackedVector3Array()
		for row: int in widths.size():
			var position: Vector2 = along + bank * widths[row]
			var height: float = heights[row] + inset * swell * (0.10 if row < 3 else 0.20)
			profile.append(_point(position, height))
		if not previous.is_empty():
			for row: int in range(widths.size() - 1):
				var cover: float = lerpf(0.92 if is_mud else 0.63, 0.19, float(row) / float(widths.size() - 2))
				_quad(surface, previous[row], profile[row], profile[row + 1], previous[row + 1], Color(cover, 0.96, 1.0))
		previous = profile
		if column in [2, 4] and random.randf() > (0.49 if is_mud else 0.83):
			_tuft(reeds, profile[3].lerp(profile[4], random.randf_range(0.02, 0.32)), outward, is_mud)


func _tuft(surface: SurfaceTool, root: Vector3, outward: Vector2, dense: bool) -> void:
	var leaf: Color = Color("#88744d").lerp(Color("#455843"), random.randf())
	var bank: Vector3 = Vector3(outward.x, 0.0, outward.y)
	for i: int in (8 if dense else 5):
		var angle: float = random.randf_range(0.0, TAU)
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var foot: Vector3 = root + side * random.randf_range(0.02, 0.20)
		var height: float = random.randf_range(0.21, 0.67)
		var elbow: Vector3 = foot + Vector3.UP * height * 0.62 + side * height * 0.13
		var tip: Vector3 = foot + Vector3.UP * height + side * height * 0.49 + bank * 0.11
		var width: Vector3 = side.cross(Vector3.UP) * random.randf_range(0.015, 0.034)
		var narrow: Vector3 = width * 0.54
		_quad(surface, foot - width, foot + width, elbow + narrow, elbow - narrow, leaf.darkened(0.21))
		surface.set_color(leaf)
		surface.add_vertex(elbow - narrow)
		surface.add_vertex(elbow + narrow)
		surface.add_vertex(tip)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	surface.set_color(color)
	for point: Vector3 in [a, b, c, a, c, d]:
		surface.add_vertex(point)


func _point(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)


func _surface(material: Material, smooth: bool = true) -> SurfaceTool:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	surface.set_smooth_group(0 if smooth else -1)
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
