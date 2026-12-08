extends Node3D

const DEAD: PackedScene = preload("res://art/environment/grove/forest/quaternius-dead-trees.glb")
const TWISTED: PackedScene = preload("res://art/environment/grove/forest/quaternius-twisted-trees.glb")
const TREE_SURFACE: Shader = preload("res://game/grove_tree.gdshader")

var surfaces: Array[ShaderMaterial] = []


func replace_trees(map_model: Node3D, flooded_roots: Vector3, spore_garden: Vector3, world_scale: float) -> Array[Vector3]:
	var dead_tree_meshes: Array[Mesh] = _variants(DEAD)
	var bare_twisted_meshes: Array[Mesh] = _variants(TWISTED)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 85636
	var circles: Array[Vector3] = []
	for item: Node in map_model.find_children("Forest tree*", "Node3D", true, false):
		var old_tree: Node3D = item as Node3D
		var anchor: Vector3 = old_tree.global_position
		var garden_foreground: bool = anchor.z > spore_garden.z and anchor.distance_to(spore_garden) < 5.2
		var dry: bool = random.randf() < 0.32
		var dead: bool = anchor.distance_to(flooded_roots) < 6.8 or garden_foreground or dry
		var choices: Array[Mesh] = dead_tree_meshes if dead else bare_twisted_meshes
		var mesh: Mesh = choices[random.randi_range(0, choices.size() - 1)]
		var height: float = random.randf_range(3.0, 4.65) if dead else random.randf_range(3.65, 5.20)
		var scale_factor: float = height / mesh.get_aabb().end.y
		var tree: MeshInstance3D = MeshInstance3D.new()
		tree.mesh = mesh
		tree.scale = Vector3(scale_factor * 0.83, scale_factor, scale_factor * 0.83)
		tree.rotation.y = random.randf_range(0.0, TAU)
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tree)
		tree.global_position = anchor
		old_tree.hide()
		var radius: float = clampf(scale_factor * (0.53 if dead else 0.65), 0.14, 0.27)
		circles.append(Vector3(anchor.x, anchor.z, radius) / world_scale)
	return circles


func update_hero(spot: Vector3) -> void:
	for surface: ShaderMaterial in surfaces:
		surface.set_shader_parameter("hero_position", spot)


func _variants(pack: PackedScene) -> Array[Mesh]:
	var catalog: Node3D = pack.instantiate() as Node3D
	var variants: Array[Mesh] = []
	var materials: Dictionary[Texture2D, ShaderMaterial] = {}
	for item: Node in catalog.find_children("*", "MeshInstance3D", true, false):
		var source: MeshInstance3D = item as MeshInstance3D
		var mesh: ArrayMesh = source.mesh.duplicate() as ArrayMesh
		if mesh.get_surface_count() > 1:
			mesh.shadow_mesh = null
			for index: int in range(mesh.get_surface_count() - 1, 0, -1):
				mesh.surface_remove(index)
		var original: StandardMaterial3D = source.get_active_material(0) as StandardMaterial3D
		var texture: Texture2D = original.albedo_texture
		if not materials.has(texture):
			var surface: ShaderMaterial = ShaderMaterial.new()
			surface.shader = TREE_SURFACE
			surface.set_shader_parameter("source_texture", texture)
			materials[texture] = surface
			surfaces.append(surface)
		mesh.surface_set_material(0, materials[texture])
		variants.append(mesh)
	catalog.free()
	return variants
