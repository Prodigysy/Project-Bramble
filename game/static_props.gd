extends RefCounted


static func combine(parent: Node3D, pieces: Array[Node], cell: float = 0.0, copies_only: bool = false) -> void:
	var groups: Dictionary[String, Array] = {}
	for node: Node in pieces:
		var part: MeshInstance3D = node as MeshInstance3D
		if part == null or not part.is_visible_in_tree() or part.skin != null or part.get_child_count() != 0:
			continue
		var mesh: ArrayMesh = part.mesh as ArrayMesh
		if mesh == null or part.material_overlay != null or part.global_basis.determinant() <= 0.0:
			continue
		var key: String = _surface_key(part, mesh, copies_only)
		if key.is_empty():
			continue
		if cell > 0.0:
			var center: Vector3 = part.global_transform * mesh.get_aabb().get_center()
			key += "/%d/%d" % [floori(center.x / cell), floori(center.z / cell)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	var inverse: Transform3D = parent.global_transform.affine_inverse()
	for group: Array in groups.values():
		if group.size() < 2:
			continue
		var first: MeshInstance3D = group[0]
		var same: bool = true
		for part: MeshInstance3D in group:
			if part.mesh != first.mesh:
				same = false
				break
		var result: GeometryInstance3D
		if same:
			var cluster: MultiMeshInstance3D = MultiMeshInstance3D.new()
			var copies: MultiMesh = MultiMesh.new()
			copies.transform_format = MultiMesh.TRANSFORM_3D
			copies.mesh = _instance_mesh(first)
			copies.instance_count = group.size()
			for i: int in group.size():
				var piece: MeshInstance3D = group[i]
				copies.set_instance_transform(i, inverse * piece.global_transform)
			cluster.multimesh = copies
			result = cluster
		else:
			var joined: MeshInstance3D = MeshInstance3D.new()
			var shape: SurfaceTool = SurfaceTool.new()
			shape.begin(Mesh.PRIMITIVE_TRIANGLES)
			for piece: MeshInstance3D in group:
				shape.append_from(piece.mesh, 0, inverse * piece.global_transform)
			joined.mesh = shape.commit()
			result = joined
		if first.mesh.get_surface_count() == 1:
			result.material_override = first.get_active_material(0)
		result.cast_shadow = first.cast_shadow
		result.layers = first.layers
		result.lod_bias = first.lod_bias
		parent.add_child(result)
		for piece: MeshInstance3D in group:
			piece.hide()


static func _surface_key(part: MeshInstance3D, mesh: ArrayMesh, copies_only: bool) -> String:
	var count: int = mesh.get_surface_count()
	if count == 0:
		return ""
	var shape: int = mesh.get_instance_id() if copies_only or count > 1 else 0
	var key: String = "%d/%d/%d/%d" % [shape, mesh.surface_get_format(0), part.layers, part.cast_shadow]
	for i: int in count:
		var mat: Material = part.get_active_material(i)
		if mat == null or mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return ""
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return ""
		key += "/" + str(mat.get_instance_id())
	return key


static func _instance_mesh(part: MeshInstance3D) -> Mesh:
	var source: Mesh = part.mesh
	var mesh: Mesh = source
	if source.get_surface_count() > 1:
		for i: int in source.get_surface_count():
			var finish: Material = part.get_active_material(i)
			if finish != source.surface_get_material(i):
				if mesh == source:
					mesh = source.duplicate() as Mesh
				mesh.surface_set_material(i, finish)
	return mesh
