extends RefCounted

const WATER_SHADER: Shader = preload("res://game/waterworks_water.gdshader")
const FLOOD_SHADER: Shader = preload("res://game/waterworks_flood.gdshader")
const PIXELS_PER_CELL: int = 6
const MARGIN_CELLS: int = 4
const MAX_STEPS: int = 54
const WATER_HEIGHT: float = -0.55


static func canal(grid: PackedByteArray, size: Vector2i, cell_scale: float, rocks: Array[Node] = []) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WATER_SHADER
	material.set_shader_parameter("shore_depth", _shore_depth(grid, size, cell_scale, rocks))
	material.set_shader_parameter("shore_origin", Vector2.ONE * -MARGIN_CELLS * cell_scale)
	material.set_shader_parameter("shore_size", Vector2(size + Vector2i.ONE * MARGIN_CELLS * 2) * cell_scale)
	material.set_shader_parameter("shore_range", float(MAX_STEPS) * cell_scale / (PIXELS_PER_CELL * 3.0))
	return material


static func channel() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WATER_SHADER
	material.set_shader_parameter("narrow_channel", true)
	return material


static func flood(parent: Node3D, half_width: float, length: float, breaking: bool) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(half_width * 2.0, length)
	if breaking:
		plane.subdivide_width = 16
		plane.subdivide_depth = 13
	var effect: MeshInstance3D = MeshInstance3D.new()
	effect.mesh = plane
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.extra_cull_margin = 0.60
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLOOD_SHADER
	material.set_shader_parameter("breaking", breaking)
	material.set_shader_parameter("half_width", half_width)
	material.set_shader_parameter("surge_length", length)
	effect.material_override = material
	effect.hide()
	parent.add_child(effect)
	return effect


static func surge(effect: MeshInstance3D, lane: float, front: float, span: float, length: float, clock: float) -> void:
	effect.global_position = Vector3(lane, 0.045, front - span * 0.5)
	effect.scale.z = maxf(0.02, span / length)
	var material: ShaderMaterial = effect.material_override as ShaderMaterial
	material.set_shader_parameter("lane_x", lane)
	material.set_shader_parameter("front_z", front)
	material.set_shader_parameter("clock", clock)


static func _shore_depth(grid: PackedByteArray, size: Vector2i, cell_scale: float, rocks: Array[Node]) -> ImageTexture:
	var margin: int = MARGIN_CELLS * PIXELS_PER_CELL
	var width: int = size.x * PIXELS_PER_CELL + margin * 2
	var height: int = size.y * PIXELS_PER_CELL + margin * 2
	var distance: PackedByteArray = PackedByteArray()
	distance.resize(width * height)
	distance.fill(MAX_STEPS)
	for y: int in size.y:
		for x: int in size.x:
			if grid[y * size.x + x] == 0:
				continue
			var top: int = y * PIXELS_PER_CELL + margin
			var left: int = x * PIXELS_PER_CELL + margin
			for row: int in PIXELS_PER_CELL:
				var start: int = (top + row) * width + left
				for column: int in PIXELS_PER_CELL:
					distance[start + column] = 0
	var meters_per_pixel: float = cell_scale / PIXELS_PER_CELL
	var texture_size: Vector2i = Vector2i(width, height)
	for node: Node in rocks:
		var rock: MeshInstance3D = node as MeshInstance3D
		if rock.position.y < WATER_HEIGHT and rock.position.y + rock.scale.y > WATER_HEIGHT:
			_mark_rock(distance, texture_size, rock, meters_per_pixel, margin)
	for y: int in range(1, height - 1):
		for x: int in range(1, width - 1):
			var index: int = y * width + x
			if distance[index] == 0:
				continue
			var straight: int = mini(distance[index - 1], distance[index - width]) + 3
			var diagonal: int = mini(distance[index - width - 1], distance[index - width + 1]) + 4
			distance[index] = mini(distance[index], mini(straight, diagonal))
	for y: int in range(height - 2, 0, -1):
		for x: int in range(width - 2, 0, -1):
			var index: int = y * width + x
			if distance[index] == 0:
				continue
			var straight: int = mini(distance[index + 1], distance[index + width]) + 3
			var diagonal: int = mini(distance[index + width + 1], distance[index + width - 1]) + 4
			distance[index] = mini(distance[index], mini(straight, diagonal))
	for index: int in distance.size():
		distance[index] = roundi(float(distance[index]) * 255.0 / MAX_STEPS)
	var image: Image = Image.create_from_data(width, height, false, Image.FORMAT_R8, distance)
	return ImageTexture.create_from_image(image)


static func _mark_rock(distance: PackedByteArray, size: Vector2i, rock: MeshInstance3D, meters_per_pixel: float, margin: int) -> void:
	var position: Vector3 = rock.global_position
	var height: float = (WATER_HEIGHT - position.y) / rock.scale.y
	var cross_section: float = lerpf(0.72, 0.96, smoothstep(0.0, 0.23, height)) * (1.0 - smoothstep(0.53, 1.0, height) * 0.72)
	var radii: Vector2 = Vector2(rock.scale.x, rock.scale.z) * (cross_section * 0.5 / meters_per_pixel)
	var center: Vector2 = Vector2(position.x, position.z) / meters_per_pixel + Vector2.ONE * margin
	var extent: int = ceili(maxf(radii.x, radii.y))
	var top: int = maxi(0, floori(center.y) - extent)
	var bottom: int = mini(size.y, ceili(center.y) + extent)
	var left: int = maxi(0, floori(center.x) - extent)
	var right: int = mini(size.x, ceili(center.x) + extent)
	for y: int in range(top, bottom):
		for x: int in range(left, right):
			var offset: Vector2 = (Vector2(x + 0.5, y + 0.5) - center).rotated(rock.rotation.y)
			if (offset / radii).length_squared() <= 1.0:
				distance[y * size.x + x] = 0
