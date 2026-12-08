extends Node3D

const TRAILS: Texture2D = preload("res://art/environment/grove/terrain/trail-mask.png")
const TERRAIN_SIZE: Vector2 = Vector2(49.28, 27.72)
const MOSS_COLOR: Color = Color("#70804a")
const FERN_COLOR: Color = Color("#3d6040")


func setup(map_model: Node3D, altar: Vector2, garden: Vector2, portal: Vector2, channel: Rect2, clearings: Array[Rect2]) -> void:
	var origin: Vector3 = map_model.global_position
	var cover: ShaderMaterial = ShaderMaterial.new()
	cover.shader = preload("res://game/grove_terrain.gdshader")
	cover.set_shader_parameter("trail_mask", TRAILS)
	cover.set_shader_parameter("terrain_origin", Vector2(origin.x, origin.z))
	cover.set_shader_parameter("altar_center", altar)
	cover.set_shader_parameter("garden_center", garden)
	cover.set_shader_parameter("portal_center", portal)
	for floor_node: Node in map_model.find_children("Forest floor*", "MeshInstance3D", true, false):
		var floor_tile: MeshInstance3D = floor_node as MeshInstance3D
		floor_tile.material_override = cover
	for trail: Node in map_model.find_children("Packed trail*", "MeshInstance3D", true, false):
		(trail as MeshInstance3D).hide()
	var plaza: MeshInstance3D = map_model.find_child("Weathered altar plaza*", true, false) as MeshInstance3D
	if plaza != null:
		plaza.hide()
	_add_grass(origin, channel, clearings)


func _add_grass(origin: Vector3, channel: Rect2, clearings: Array[Rect2]) -> void:
	var atlas: Image = TRAILS.get_image()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 72613
	var points: Array[Transform3D] = []
	var colors: PackedColorArray = []
	for index: int in 4100:
		var uv: Vector2 = Vector2(random.randf_range(0.012, 0.988), random.randf_range(0.015, 0.985))
		var pixel: Vector2i = Vector2i(uv * Vector2(atlas.get_size()))
		var world: Vector2 = Vector2(origin.x, origin.z) + (uv - Vector2.ONE * 0.5) * TERRAIN_SIZE
		if atlas.get_pixelv(pixel).r > 0.16 or channel.has_point(world):
			continue
		var in_clearing: bool = false
		for clearing: Rect2 in clearings:
			if clearing.has_point(world):
				in_clearing = true
				break
		if in_clearing:
			continue
		var size: Vector3 = Vector3(1.0, random.randf_range(0.45, 1.25), 1.0) * random.randf_range(0.72, 1.64)
		var basis: Basis = Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(size)
		points.append(Transform3D(basis, Vector3(world.x, origin.y + 0.015, world.y)))
		colors.append(FERN_COLOR.lerp(MOSS_COLOR, random.randf_range(0.0, 0.86)))
	var grass: MultiMesh = MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.use_colors = true
	grass.mesh = _grass_mesh()
	grass.instance_count = points.size()
	for index: int in points.size():
		grass.set_instance_transform(index, points[index])
		grass.set_instance_color(index, colors[index])
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = grass
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _grass_mesh() -> ArrayMesh:
	var blade: SurfaceTool = SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in 4:
		var angle: float = index * 2.4
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var width: Vector3 = Vector3(-direction.z, 0.0, direction.x) * 0.026
		var base: Vector3 = direction * (0.025 + index * 0.017)
		var tip: Vector3 = base + direction * 0.08 + Vector3.UP * (0.13 + index * 0.019)
		for point: Vector3 in [base - width, base + width, tip]:
			blade.set_normal(Vector3.UP)
			blade.add_vertex(point)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.set_material(material)
	return blade.commit()
