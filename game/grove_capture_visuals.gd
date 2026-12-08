extends Node3D

const ALTAR_COLOR: Color = Color("#ffc060")
const SPORE_COLOR: Color = Color("#be8acf")

var altar_lights: Array[StandardMaterial3D] = []
var garden_lights: Array[StandardMaterial3D] = []
var liquid: MeshInstance3D
var liquid_surface: ShaderMaterial
var last_altar: Vector2 = Vector2(-1, -1)
var last_garden: Vector2 = Vector2(-1, -1)


func setup(ring: Node3D, bowl: Node3D, caps: Array[MeshInstance3D], garden_center: Vector3) -> void:
	if ring != null:
		var inserts: Array[MeshInstance3D] = []
		for node: Node in ring.find_children("Glow insert*", "MeshInstance3D", true, false):
			inserts.append(node as MeshInstance3D)
		altar_lights = _make_lights(inserts, ring.global_position, Color("#6a4e30"), ALTAR_COLOR)
	if bowl != null:
		liquid = MeshInstance3D.new()
		var pool: CylinderMesh = CylinderMesh.new()
		pool.height = 0.012
		pool.radial_segments = 48
		pool.top_radius = 1.0
		pool.bottom_radius = 1.0
		liquid.mesh = pool
		liquid_surface = ShaderMaterial.new()
		liquid_surface.shader = preload("res://game/altar_liquid.gdshader")
		liquid.material_override = liquid_surface
		liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bowl.add_child(liquid)
		liquid.hide()
	garden_lights = _make_lights(caps, garden_center, Color.TRANSPARENT, SPORE_COLOR)


func _make_lights(meshes: Array[MeshInstance3D], center: Vector3, idle: Color, glow: Color) -> Array[StandardMaterial3D]:
	meshes.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		return _clockwise_angle(a, center) < _clockwise_angle(b, center)
	)
	var lights: Array[StandardMaterial3D] = []
	for mesh: MeshInstance3D in meshes:
		var original: StandardMaterial3D = mesh.get_active_material(0) as StandardMaterial3D
		var material: StandardMaterial3D = original.duplicate() as StandardMaterial3D if original != null else StandardMaterial3D.new()
		if idle != Color.TRANSPARENT:
			material.albedo_color = idle
		material.emission_enabled = true
		material.emission = glow
		material.emission_energy_multiplier = 0.0
		mesh.set_surface_override_material(0, material)
		lights.append(material)
	return lights


func _clockwise_angle(mesh: MeshInstance3D, center: Vector3) -> float:
	var offset: Vector3 = mesh.to_global(mesh.get_aabb().get_center()) - center
	return fposmod(atan2(offset.x, -offset.z), TAU)


func sync(altar_progress: float, altar_active: bool, garden_progress: float, garden_active: bool) -> void:
	var garden_state: Vector2 = Vector2(garden_progress, float(garden_active))
	if garden_state != last_garden:
		last_garden = garden_state
		_set_lights(garden_lights, garden_progress, 0.035 if garden_active else 0.0, 0.43)
	var altar_state: Vector2 = Vector2(altar_progress, float(altar_active))
	if altar_state == last_altar:
		return
	last_altar = altar_state
	_set_lights(altar_lights, altar_progress, 0.08 if altar_active else 0.0, 1.65)
	if liquid == null:
		return
	liquid.visible = altar_progress > 0.002
	if liquid.visible:
		var radius: float = lerpf(0.35, 0.617, altar_progress)
		liquid.position.y = lerpf(0.302, 0.443, altar_progress)
		liquid.scale = Vector3(radius, 1.0, radius)
		liquid_surface.set_shader_parameter("charge", altar_progress)


func _set_lights(lights: Array[StandardMaterial3D], progress: float, idle: float, strength: float) -> void:
	var count: float = progress * lights.size()
	for index: int in lights.size():
		lights[index].emission_energy_multiplier = idle + strength * smoothstep(0.0, 1.0, clampf(count - index, 0.0, 1.0))
