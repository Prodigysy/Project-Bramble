extends Node3D

const StaticProps = preload("res://game/static_props.gd")
const TRIM_PREFIXES: Array[String] = ["Pier_", "Recess", "Gallery_", "Main_Vault", "Tracery_Stem", "Raised_Moulding", "Inner_Tracery",
	"Apse Ashlar", "Apse Thorn", "Return Ashlar", "Entry Parapet", "Stand_Wax", "Candle_Flames", "Bronze_Rod",
	"Velvet_Cloth", "Gold_Embroidery", "Apse Stone Pier"]
const GLOW: Shader = preload("res://game/throne_aura.gdshader")
const TRIM: Mesh = preload("res://art/environment/throne/decoration/royal-briar.res")
const COIL: Mesh = preload("res://art/environment/throne/decoration/briar-coil.res")

const WICKS: Mesh = preload("res://art/environment/throne/decoration/dais-wicks.res")
const LANDING: Mesh = preload("res://art/environment/throne/decoration/vesper-stairs.res")
const INLAY: Mesh = preload("res://art/environment/throne/decoration/gilt-pavement.res")
const LANCET: Mesh = preload("res://art/environment/throne/decoration/lancet-bronze.res")
const FILLET: Mesh = preload("res://art/environment/throne/decoration/pillar-fillet.res")

var ornament_finishes: Dictionary[Mesh, StandardMaterial3D] = {}
var glows: Dictionary[Color, ShaderMaterial] = {}


func dress(hall: Node3D, mounts: Array[Node3D]) -> void:
	_ornament(self, TRIM)
	_ornament(self, LANDING)
	_ornament(self, INLAY)
	var flame: StandardMaterial3D = StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.cull_mode = BaseMaterial3D.CULL_DISABLED
	flame.albedo_color = Color("#fff1ac")
	_ornament(self, WICKS).material_override = flame
	for side: float in [-1.0, 1.0]:
		var votive: MeshInstance3D = _ornament(self, preload("res://art/environment/throne/decoration/votive.res"))
		votive.position = Vector3(side * 2.64, 0.0, -7.52)
		_aura(votive.position + Vector3.UP * 1.0, Vector2(1.05, 1.03), Color("#ff9d40"))
		_aura(Vector3(side * 1.73, 1.61, -8.84), Vector2(1.64, 1.45), Color("#ff8c35"))
		_aura(Vector3(side * 3.98, 1.32, -9.12), Vector2(1.45, 1.36), Color("#ff9138"))
	for mount: Node3D in mounts:
		_ornament(mount.get_child(3) as Node3D, FILLET)
		_ornament(mount.get_child(3) as Node3D, COIL)
		_ornament(mount.get_child(2) as Node3D, COIL).scale.y = 0.65
	var details: Array[Node] = []
	var materials: Dictionary[Material, StandardMaterial3D] = {}
	for node: Node in hall.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var label: String = part.name
		for prefix: String in TRIM_PREFIXES:
			if label.begins_with(prefix):
				details.append(part)
				break
		var local_box: AABB = (global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		var at: Vector3 = local_box.get_center()
		if label.begins_with("Recess") and (label == "Recess" or label.trim_prefix("Recess_").is_valid_int()) and part.is_visible_in_tree():
			var outward: Vector3 = Vector3(at.x, 0.0, at.z).normalized()
			var frame: MeshInstance3D = _ornament(self, LANCET)
			frame.position = outward * (Vector2(at.x, at.z).length() - 0.048)
			frame.rotation.y = atan2(outward.x, outward.z)
		if label.begins_with("Candle_Flames"):
			_aura(at + Vector3(0, 0.04, 0.10), Vector2(2.42, 2.12), Color("#ff9941"))
		elif label.begins_with("Rose_Glass"):
			_aura(at + Vector3(0, 0.12, 0.16), Vector2(2.5, 3.4), Color("#b42c58"))
		elif not (label.begins_with("Damask_and_Cushion") or label.begins_with("Entry ") or label.begins_with("Velvet_Cloth") or label.begins_with("Gallery_") or label.begins_with("Balustrade") or label.begins_with("Main_Vault") or label.begins_with("Niche Backing") or label.begins_with("Pier Stone") or label.begins_with("Raised_Moulding") or label.begins_with("Terraces_and_Slate")):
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
					finish.emission_energy_multiplier = 1.66 if label.begins_with("Candle") else 0.34
				elif label.begins_with("Damask"):
					finish.albedo_color *= Color("#c598a6")
					finish.roughness = 0.79
				elif label.begins_with("Velvet"):
					finish.albedo_color = Color("#84263e")
				else:
					finish.albedo_texture = preload("res://art/environment/refuge/canal-bank-schist.png")
					finish.uv1_triplanar = true
					finish.uv1_world_triplanar = true
					finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					finish.uv1_scale = Vector3.ONE * 0.32
					finish.albedo_color *= Color(1.55, 1.43, 1.51)
				materials[source] = finish
			part.set_surface_override_material(i, materials[source])
	_batch(hall)
	StaticProps.combine(hall, details)


func _ornament(parent: Node3D, shape: Mesh) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = shape
	if shape in [TRIM, COIL, LANDING, INLAY, LANCET, FILLET] and not ornament_finishes.has(shape):
		var finish: StandardMaterial3D = shape.surface_get_material(0).duplicate() as StandardMaterial3D
		if shape == INLAY or shape == FILLET or shape == LANCET:
			finish.metallic = 0.32
			finish.roughness = 0.43
			finish.albedo_color = Color("#a59b93") if shape == INLAY else Color("#d0c0ab")
		else:
			finish.albedo_color = Color("#c3acb0")
			finish.roughness = 0.68
		ornament_finishes[shape] = finish
	if ornament_finishes.has(shape):
		piece.material_override = ornament_finishes[shape]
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
