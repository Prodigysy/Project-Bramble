extends Node3D

const BANK_SHADER: Shader = preload("res://game/waterworks_bank.gdshader")
static var bracken: ArrayMesh
const TREES: Array[Mesh] = [preload("res://art/environment/waterworks/canopy-0.res"), preload("res://art/environment/waterworks/canopy-1.res")]
const ARCADE: Mesh = preload("res://art/environment/waterworks/canal-arcade.res")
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
	var shoreline: ShaderMaterial = bank_material.duplicate() as ShaderMaterial
	shoreline.shader = preload("res://game/waterworks_shore.gdshader")
	shoreline.set_shader_parameter("silt", silt)
	shoreline.set_shader_parameter("slate", slate)
	var stems: StandardMaterial3D = StandardMaterial3D.new()
	stems.vertex_color_use_as_albedo = true
	stems.cull_mode = BaseMaterial3D.CULL_DISABLED
	stems.roughness = 0.94
	for top: int in range(0, size.y, 8):
		for left: int in range(0, size.x, 8):
			var bank: SurfaceTool = _surface(shoreline)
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
	_riverside(grid, size, cell_scale)


func _riverside(grid: PackedByteArray, size: Vector2i, cell_scale: float) -> void:
	var batches: Dictionary[Vector2i, Dictionary] = {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 71751
	if bracken == null:
		bracken = _fern()
	if rock_meshes.is_empty():
		for variant: int in 4:
			rock_meshes.append(_make_rock(float(variant) * 1.73))
	for z: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = Vector2i(x, z)
			var ground: int = _at(grid, size, cell)
			if ground == WATER or ground == TIMBER:
				continue
			for step: Vector2i in ADJACENT:
				if _at(grid, size, cell + step) != WATER:
					continue
				var outward: Vector3 = Vector3(step.x, 0, step.y)
				var along: Vector3 = outward.cross(Vector3.UP)
				var edge: Vector3 = (Vector3(x + 0.5, 0, z + 0.5) + outward * 0.5) * cell_scale
				if absf(edge.x - 95.0) < 6.0 and absf(edge.z - 44.0) < 5.2:
					continue
				var pool: bool = edge.x >= 64.0 and edge.x <= 88.0 and edge.z >= 58.0 and edge.z <= 70.0
				var outer: bool = edge.z <= 20 or edge.z >= 68 or edge.x <= 20 or edge.x >= 124 or (edge.x >= 98 and edge.z >= 64)
				if edge.x > 91 and edge.x < 99 and edge.z > 18 and edge.z < 65:
					outer = false
				var open_bank: bool = true
				for check: int in [2, 3]:
					if _at(grid, size, cell + step * check) != WATER:
						open_bank = false
				for j: int in 2:
					var root: Vector3 = edge + along * rng.randf_range(-0.88, 0.88)
					var width: float = rng.randf_range(0.52, 1.5)
					var tall: float = rng.randf_range(0.66, 1.18) if not pool else rng.randf_range(0.48, 0.79)
					var rock: Vector3 = root + outward * rng.randf_range(0.43, 0.93) - Vector3.UP * 0.75
					_place(batches, rock_meshes[rng.randi_range(0, 3)], rock, Vector3(width, tall, width * 0.93), rng.randf() * TAU)
					if rng.randf() < 0.71:
						_place(batches, bracken, root - outward * 0.11, Vector3.ONE * rng.randf_range(0.43, 0.94), rng.randf() * TAU)
				if pool or not open_bank or not outer:
					continue
				var ridge: Vector3 = edge + outward * rng.randf_range(2.65, 3.25)
				var clear: bool = true
				for corner: Vector2i in [Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]:
					if _at(grid, size, cell + step * 2 + corner) != WATER:
						clear = false
				if not clear:
					continue
				var height: float = rng.randf_range(1.48, 2.26)
				_place(batches, rock_meshes[rng.randi_range(0, 3)], ridge - Vector3.UP * 1.09, Vector3(rng.randf_range(3.55,5.08), height, rng.randf_range(3.33,4.87)), rng.randf() * TAU)
				if (x + z) % 2 == 0:
					var spread: float = rng.randf_range(0.83, 1.37)
					if step.y > 0:
						spread *= 0.48
					_place(batches, TREES[rng.randi_range(0, 1)], ridge + Vector3.UP * (height - 1.36), Vector3.ONE * spread, rng.randf() * TAU)
					_place(batches, bracken, ridge + Vector3.UP * (height - 1.13), Vector3.ONE * 1.45, rng.randf() * TAU)
				if (x + z) % 3 == 0 and _at(grid, size, cell + step * 4) == WATER and _at(grid, size, cell + step * 5) == WATER:
					var far: Vector3 = ridge + outward * 4.1 + along * rng.randf_range(-1.3, 1.3)
					_place(batches, rock_meshes[2], far - Vector3.UP * 1.4, Vector3(8.5, 2.3, 7.8), rng.randf() * TAU)
					_place(batches, TREES[0], far + Vector3.UP * 0.6, Vector3.ONE * rng.randf_range(1.38, 1.81) * (0.65 if step.y > 0 else 1.0), rng.randf() * TAU)
	var galleries: Array[Vector4] = [
		Vector4(24, 5.85, 12, 0), Vector4(74, 11.84, 2, 0), Vector4(86, 11.84, 2, 0),
		Vector4(98, 19.83, 2, 0), Vector4(120, 19.83, 2, 0), Vector4(126.31, 20, 14, 1),
		Vector4(3.84, 34, 6, 1), Vector4(15.71, 48, 4, 1), Vector4(19.8, 60, 3, 1),
		Vector4(97.73, 24, 5, 1), Vector4(97.73, 48, 5, 1),
		Vector4(34.5, 40.33, 5, 0), Vector4(49, 38.41, 3, 0),
		Vector4(62.1, 19.72, 3, 0), Vector4(68.08, 27.61, 3, 0),
	]
	for run: Vector4 in galleries:
		for i: int in int(run.z):
			var distance: float = 1.5 + i * 3.0
			var at: Vector3 = Vector3(run.x + distance * (1.0 - run.w), -0.07, run.y + distance * run.w)
			var axis: Vector3 = Vector3(1.0 - run.w, 0, run.w)
			var blocked: bool = false
			for end: float in [-1.48, 0.0, 1.48]:
				var foot: Vector3 = at + axis * end
				if _at(grid, size, Vector2i(floori(foot.x / cell_scale), floori(foot.z / cell_scale))) != WATER:
					blocked = true
			if blocked:
				continue
			_place(batches, ARCADE, at, Vector3(1.0, rng.randf_range(0.72, 0.85) if run.y < 38.0 or run.w > 0 else 0.39, 1.0), run.w * PI * 0.5)
	for focus: Vector2 in [Vector2(34.7, 56.0), Vector2(48.15, 62.65), Vector2(83.62, 18.18), Vector2(40.44, 27.1)]:
		for i: int in 13:
			var offset: Vector2 = Vector2.from_angle(2.4 * i) * rng.randf_range(0.65, 1.0)
			offset *= Vector2(3.35, 1.63) if focus.x < 45 else Vector2(1.63, 0.98)
			if is_equal_approx(focus.x, 34.7):
				offset = Vector2(1.26, -0.75) + offset * 0.54 if i < 9 else Vector2(-1.74, -0.8) + offset * 0.32
			var pos: Vector3 = Vector3(focus.x + offset.x, 0, focus.y + offset.y)
			_place(batches, bracken, pos, Vector3.ONE * rng.randf_range(0.38, 0.84), rng.randf() * TAU)
			_place(batches, rock_meshes[i % 4], pos - Vector3.UP * 0.15, Vector3(0.56, 0.23, 0.42), rng.randf() * TAU)
	var cliff: ShaderMaterial = bank_material.duplicate() as ShaderMaterial
	cliff.set_shader_parameter("slate", preload("res://art/environment/refuge/canal-bank-schist.png"))
	cliff.set_shader_parameter("silt", preload("res://art/environment/refuge/canal-bank-schist.png"))
	for group: Dictionary in batches.values():
		for geometry: Mesh in group:
			var placements: Array = group[geometry]
			var batch: MultiMesh = MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = geometry
			batch.instance_count = placements.size()
			for index: int in placements.size():
				batch.set_instance_transform(index, placements[index])
			var cluster: MultiMeshInstance3D = MultiMeshInstance3D.new()
			cluster.multimesh = batch
			if rock_meshes.has(geometry):
				cluster.material_override = cliff
			cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cluster)


func _place(batches: Dictionary[Vector2i, Dictionary], geometry: Mesh, point: Vector3, size: Vector3, yaw: float) -> void:
	var sector: Vector2i = Vector2i(floori(point.x / 16.0), floori(point.z / 16.0))
	var group: Dictionary = batches.get_or_add(sector, {})
	var placements: Array = group.get_or_add(geometry, [])
	placements.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), point))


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
	var widths: Array[float] = [-1.10, -0.39, 0.22, 0.52, 0.88, 1.30]
	var heights: Array[float] = [0.006, 0.022, 0.032, -0.12, -0.38, -0.69]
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
			var height: float = heights[row] + (0.0 if row == 0 else inset * swell * (0.07 if row < 3 else 0.20))
			profile.append(_point(position, height))
		if not previous.is_empty():
			for row: int in range(widths.size() - 1):
				var cover: float = lerpf(0.92 if is_mud else 0.63, 0.19, float(row) / float(widths.size() - 2))
				var points: Array[Vector3] = [previous[row], profile[row], profile[row + 1], previous[row + 1]]
				for index: int in [0, 1, 2, 0, 2, 3]:
					var across: int = row + (1 if index >= 2 else 0)
					surface.set_color(Color(cover, 0.96, minf(1.0, float(across) * 0.5)))
					surface.add_vertex(points[index])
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

func _fern() -> ArrayMesh:
	var foliage: StandardMaterial3D = StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo = true
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.roughness = 0.79
	var mesh: SurfaceTool = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(foliage)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 679
	for index: int in 15:
		var axis: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, index * 2.4)
		var side: Vector3 = axis.cross(Vector3.UP)
		var reach: float = rng.randf_range(0.65, 0.94) - index * 0.029
		var height: float = rng.randf_range(0.41, 0.68) + index * 0.025
		var tone: Color = Color("#405134").lerp(Color("#94a05b"), rng.randf())
		if index in [2, 6, 11]:
			tone = Color("#ae733b")
		var base: Vector3 = Vector3.DOWN * 0.03
		for j: int in range(1, 10):
			var t: float = j / 9.0
			var tip: Vector3 = axis * reach * t + Vector3.UP * (height * t + sin(t * PI) * 0.32 - reach * t * t * 0.49)
			var stem: Vector3 = side * (0.012 - t * 0.007)
			var tint: Color = tone.darkened(0.46 * (1.0 - t))
			_quad(mesh, base - stem, base + stem, tip + stem, tip - stem, tint.lightened(0.09))
			if j > 1:
				for sign_dir: float in [-1.0, 1.0]:
					var length: float = (0.08 + 0.165 * sin(PI * t)) * rng.randf_range(0.78, 1.12)
					var point: Vector3 = base + (side * sign_dir + axis * (0.25 + t) + Vector3.UP * (0.51 - t)) * length
					var breadth: Vector3 = (tip - base).normalized() * (0.017 + length * 0.10)
					var ridge: Vector3 = base.lerp(point, 0.43) + Vector3.UP * 0.024
					var mid: Vector3 = base.lerp(point, 0.37)
					_quad(mesh, base, mid - breadth, point, ridge, tint.darkened(0.16))
					_quad(mesh, base, ridge, point, mid + breadth, tint)
			base = tip
	mesh.generate_normals()
	return mesh.commit()
