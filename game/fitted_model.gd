extends RefCounted


static func scene_for(source: String, compact: String) -> PackedScene:
	for path: String in [compact, source]:
		if ResourceLoader.exists(path, "PackedScene"):
			var scene: PackedScene = load(path) as PackedScene
			if scene != null:
				return scene
	return null


static func add(parent: Node3D, source: PackedScene, at: Vector3, size: Vector3, keep_proportions: bool = false) -> Node3D:
	return fit(parent, source.instantiate() as Node3D, at, size, keep_proportions)


static func fit(parent: Node3D, model: Node3D, at: Vector3, size: Vector3, keep_proportions: bool = false) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = at
	parent.add_child(holder)
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.push_front(model)
	holder.add_child(model)
	var bounds: AABB = AABB()
	for item: Node in meshes:
		var surface: MeshInstance3D = item as MeshInstance3D
		var relative: Transform3D = holder.global_transform.affine_inverse() * surface.global_transform
		var surface_bounds: AABB = relative * surface.get_aabb()
		bounds = surface_bounds if not bounds.has_volume() else bounds.merge(surface_bounds)
	if bounds.has_volume():
		var factor: Vector3 = size / bounds.size
		if keep_proportions:
			factor = Vector3.ONE * minf(factor.x, minf(factor.y, factor.z))
		var pivot: Vector3 = Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		holder.scale = factor
		model.position -= pivot
	return holder
