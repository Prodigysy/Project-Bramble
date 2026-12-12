extends Node3D

const GLOW: Shader = preload("res://game/throne_aura.gdshader")
const TRIM: Mesh = preload("res://art/environment/throne/decoration/royal-briar.res")
const COIL: Mesh = preload("res://art/environment/throne/decoration/briar-coil.res")

var glows: Dictionary[Color, ShaderMaterial] = {}


func dress(hall: Node3D, mounts: Array[Node3D]) -> void:
	_ornament(self, TRIM)
	for mount: Node3D in mounts:
		_ornament(mount.get_child(3) as Node3D, COIL)
		_ornament(mount.get_child(2) as Node3D, COIL).scale.y = 0.65
	var materials: Dictionary[Material, StandardMaterial3D] = {}
	for node: Node in hall.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var label: String = part.name
		var local_box: AABB = (global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		var at: Vector3 = local_box.get_center()
		if label.begins_with("Candle_Flames"):
			_aura(at + Vector3(0, 0.04, 0.10), Vector2(2.42, 2.12), Color("#ff9941"))
		elif label.begins_with("Rose_Glass"):
			_aura(at + Vector3(0, 0.12, 0.16), Vector2(4.3, 5.3), Color("#fc5989"))
		elif not (label.begins_with("Velvet_Cloth") or label.begins_with("Gallery_") or label.begins_with("Balustrade") or label.begins_with("Main_Vault") or label.begins_with("Niche Backing") or label.begins_with("Pier Stone") or label.begins_with("Raised_Moulding") or label.begins_with("Terraces_and_Slate")):
			continue
		for i: int in part.mesh.get_surface_count():
			var source: StandardMaterial3D = part.get_active_material(i) as StandardMaterial3D
			if source == null:
				continue
			if not materials.has(source):
				var finish: StandardMaterial3D = source.duplicate() as StandardMaterial3D
				if label.begins_with("Candle") or label.begins_with("Rose"):
					finish.emission_enabled = true
					finish.emission = Color("#ffbd61") if label.begins_with("Candle") else Color("#ff5981").lerp(source.albedo_color, 0.47)
					finish.emission_energy_multiplier = 1.66 if label.begins_with("Candle") else 0.64
				elif label.begins_with("Velvet"):
					finish.albedo_color = Color("#84263e")
				else:
					finish.albedo_texture = preload("res://art/environment/refuge/canal-bank-schist.png")
					finish.uv1_triplanar = true
					finish.uv1_world_triplanar = true
					finish.uv1_scale = Vector3.ONE * 0.45
					finish.albedo_color *= Color(1.89, 1.68, 1.74)
				materials[source] = finish
			part.set_surface_override_material(i, materials[source])
	_batch(hall)


func _ornament(parent: Node3D, shape: Mesh) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = shape
	if shape == TRIM or shape == COIL:
		var finish: StandardMaterial3D = shape.surface_get_material(0).duplicate() as StandardMaterial3D
		finish.albedo_color = Color("#d6c5c6")
		finish.roughness = 0.62
		piece.material_override = finish
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece


func _aura(at: Vector3, extent: Vector2, tint: Color) -> void:
	if not glows.has(tint):
		var light: ShaderMaterial = ShaderMaterial.new()
		light.shader = GLOW
		light.set_shader_parameter("tint", tint)
		glows[tint] = light
	var card: QuadMesh = QuadMesh.new()
	card.size = extent
	card.material = glows[tint]
	var glow: MeshInstance3D = _ornament(self, card)
	glow.position = at
	glow.rotation_degrees.x = -44.0


func _batch(hall: Node3D) -> void:
	var groups: Dictionary[Material, Array] = {}
	for child: Node in hall.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = child as MeshInstance3D
		if not part.is_visible_in_tree() or part.mesh.get_surface_count() != 1 or part.get_child_count() != 0:
			continue
		var label: String = part.name
		if not (label.begins_with("Arch Masonry") or label.begins_with("Thorn_") or label.begins_with("Briar_") or label.begins_with("Balustrade") or label.begins_with("Niche Backing") or label.begins_with("Curved Slate") or label.begins_with("Pier ") or label.begins_with("Rosette") or label.begins_with("Compass")):
			continue
		var finish: Material = part.get_active_material(0)
		if finish == null:
			continue
		if not groups.has(finish):
			groups[finish] = []
		groups[finish].append(part)
	var inverse: Transform3D = global_transform.affine_inverse()
	for finish: Material in groups:
		var pieces: Array = groups[finish]
		if pieces.size() < 4:
			continue
		var surface: SurfaceTool = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(finish)
		for piece: MeshInstance3D in pieces:
			surface.append_from(piece.mesh, 0, inverse * piece.global_transform)
			piece.hide()
		_ornament(self, surface.commit())
