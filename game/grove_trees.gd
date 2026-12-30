extends Node3D

const STUMP: Mesh = preload("res://art/environment/grove/roots/hollow-stump.res")
const CROSSROADS: Rect2 = Rect2(17.0, 8.0, 21.0, 15.6)

const DEAD: PackedScene = preload("res://art/environment/grove/forest/quaternius-dead-trees.glb")
const TWISTED: PackedScene = preload("res://art/environment/grove/forest/quaternius-twisted-trees.glb")
const TREE_SURFACE: Shader = preload("res://game/grove_tree.gdshader")

const OAKS: Array[Mesh] = [preload("res://art/environment/grove/forest/thorn-oak-0.res"), preload("res://art/environment/grove/forest/thorn-oak-1.res")]

var last_restored: float = 0.0
var crowns: Array[ShaderMaterial] = []
var surfaces: Array[ShaderMaterial] = []


func replace_trees(map_model: Node3D, flooded_roots: Vector3, spore_garden: Vector3, world_scale: float) -> Array[Vector3]:
	var dead_tree_meshes: Array[Mesh] = _variants(DEAD)
	var bare_twisted_meshes: Array[Mesh] = _variants(TWISTED)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 85636
	for oak: Mesh in OAKS:
		var crown: ShaderMaterial = oak.surface_get_material(0).duplicate() as ShaderMaterial
		crowns.append(crown)
		surfaces.append(crown)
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
		var edge: float = minf(minf(anchor.x - 0.64, 49.92 - anchor.x), minf(anchor.z - 1.88, 29.60 - anchor.z))
		var southern: bool = anchor.z > 26.4 and anchor.x > 36.0
		var behind_arch: bool = anchor.x > 25.0 and anchor.x < 34.0 and anchor.z < 5.0
		var clearing: bool = CROSSROADS.has_point(Vector2(anchor.x, anchor.z))
		if clearing and anchor.z > 14.0 and anchor.z < 18.0:
			tree.mesh = STUMP
			tree.scale = Vector3.ONE * (height * 0.093)
		elif clearing and anchor.z < 19.0:
			tree.scale *= Vector3(0.61, 0.52, 0.61)
		elif not southern and not behind_arch and (edge < 1.72 or (not dead and circles.size() % 3 != 0)):
			var crown_size: float = 0.178 if edge < 1.72 else 0.11
			_dress(tree, 1 if circles.size() % 5 == 0 else 0, height * (0.074 if clearing else crown_size))
		elif clearing:
			tree.scale *= Vector3(0.79, 0.71, 0.79)
		old_tree.hide()
		var radius: float = clampf(scale_factor * (0.53 if dead else 0.65), 0.14, 0.27)
		circles.append(Vector3(anchor.x, anchor.z, radius) / world_scale)
	for i: int in 72:
		var point: Vector3 = Vector3(0.8 + (i % 24) * 2.11, -0.22, 0.9 if i < 24 else 33.67)
		if i >= 48:
			point = Vector3(-0.74 if i < 60 else 51.19, -0.19, 2.0 + (i % 12) * 2.48)
		if absf(point.x - 15.47) < 1.91 or (point.z > 30.0 and point.x > 36.0 and i % 2 == 0):
			continue
		var oak: MeshInstance3D = MeshInstance3D.new()
		oak.position = point
		oak.rotation.y = random.randf_range(0.0, TAU)
		oak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(oak)
		_dress(oak, 1 if random.randf() < 0.18 else 0, random.randf_range(0.82, 1.09))
	return circles


func _dress(tree: MeshInstance3D, kind: int, size: float) -> void:
	tree.mesh = OAKS[kind]
	tree.material_override = crowns[kind]
	tree.scale = Vector3(size, size * 1.06, size)
	tree.position.y -= 0.08


func update_hero(spot: Vector3, restored: float) -> void:
	if restored != last_restored:
		last_restored = restored
		for crown: ShaderMaterial in crowns:
			crown.set_shader_parameter("restored", restored)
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
