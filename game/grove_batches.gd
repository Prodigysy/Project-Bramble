extends RefCounted

const CELL: float = 6.0


static func bake(model: Node3D) -> void:
	var groups: Dictionary[String, Array] = {}
	for pattern: String in ["Leaf_*", "Rough stone*", "Cool paving*", "Sedge *"]:
		for node: Node in model.find_children(pattern, "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			if not part.is_visible_in_tree() or part.skin != null or part.mesh == null or part.mesh.get_surface_count() != 1:
				continue
			var surface: Material = part.get_active_material(0)
			if surface == null or part.global_basis.determinant() <= 0.0:
				continue
			var at: Vector3 = part.global_position
			var key: String = "%d/%d/%d/%d/%d" % [floori(at.x / CELL), floori(at.z / CELL), surface.get_instance_id(), part.layers, part.cast_shadow]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(part)
	var inverse: Transform3D = model.global_transform.affine_inverse()
	for group: Array in groups.values():
		if group.size() < 3:
			continue
		var first: MeshInstance3D = group[0]
		var batch: SurfaceTool = SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in group:
			batch.append_from(part.mesh, 0, inverse * part.global_transform)
		batch.set_material(first.get_active_material(0))
		var merged: ArrayMesh = batch.commit()
		if merged == null:
			continue
		var cluster: MeshInstance3D = MeshInstance3D.new()
		cluster.mesh = merged
		cluster.layers = first.layers
		cluster.cast_shadow = first.cast_shadow
		model.add_child(cluster)
		for part: MeshInstance3D in group:
			part.hide()
