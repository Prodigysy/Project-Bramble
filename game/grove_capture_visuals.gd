extends Node3D

const ALTAR_COLOR: Color = Color("#ffc060")
const SPORE_COLOR: Color = Color("#be8acf")
const CLEAR_COLOR: Color = Color("#f1ab6a")
const BLOOM_DURATION: float = 1.45

var altar_lights: Array[StandardMaterial3D] = []
var garden_lights: Array[StandardMaterial3D] = []
var liquid: MeshInstance3D
var liquid_surface: ShaderMaterial
var amber_light: OmniLight3D
var flow_time: float = 0.0
var last_altar: Vector2 = Vector2(-1, -1)
var last_garden: Vector2 = Vector2(-1, -1)
var garden_cleared: bool = false
var bloom_time: float = BLOOM_DURATION
var spores: CPUParticles3D
var garden_glow: OmniLight3D


func setup(ring: Node3D, bowl: Node3D, caps: Array[MeshInstance3D], garden_center: Vector3) -> void:
	if ring != null:
		var inserts: Array[MeshInstance3D] = []
		for node: Node in ring.find_children("Glow insert*", "MeshInstance3D", true, false):
			inserts.append(node as MeshInstance3D)
		altar_lights = _make_lights(inserts, ring.global_position, Color("#6a4e30"), ALTAR_COLOR)
	if bowl != null:
		var circlet: MeshInstance3D = MeshInstance3D.new()
		circlet.mesh = preload("res://art/environment/grove/altar/harvest-circlet.res")
		circlet.position.y = 0.14
		bowl.add_child(circlet)
		liquid = MeshInstance3D.new()
		var pool: CylinderMesh = CylinderMesh.new()
		pool.height = 0.012
		pool.radial_segments = 96
		pool.top_radius = 1.0
		pool.bottom_radius = 1.0
		liquid.mesh = pool
		liquid_surface = ShaderMaterial.new()
		liquid_surface.shader = preload("res://game/altar_liquid.gdshader")
		liquid.material_override = liquid_surface
		liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bowl.add_child(liquid)
		liquid.hide()
		amber_light = OmniLight3D.new()
		amber_light.light_color = Color("#ff9c49")
		amber_light.omni_range = 1.46
		amber_light.omni_attenuation = 0.76
		amber_light.light_specular = 0.36
		amber_light.hide()
		bowl.add_child(amber_light)
	garden_lights = _make_lights(caps, garden_center, Color.TRANSPARENT, SPORE_COLOR)
	_setup_garden_bloom(caps, garden_center)


func _setup_garden_bloom(caps: Array[MeshInstance3D], center: Vector3) -> void:
	spores = CPUParticles3D.new()
	spores.name = "GardenBloomSpores"
	spores.emitting = false
	spores.one_shot = true
	spores.amount = 56
	spores.lifetime = 1.24
	spores.explosiveness = 0.88
	spores.lifetime_randomness = 0.36
	spores.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var sources: PackedVector3Array = PackedVector3Array()
	for cap: MeshInstance3D in caps:
		sources.append(cap.to_global(cap.get_aabb().get_center()) - center + Vector3.UP * 0.28)
	for index: int in 10:
		var offset: Vector2 = Vector2.from_angle(float(index) * TAU / 10.0) * (1.45 + 0.42 * float(index % 3))
		sources.append(Vector3(offset.x, 0.18, offset.y))
	spores.emission_points = sources
	spores.direction = Vector3.UP
	spores.spread = 61.0
	spores.gravity = Vector3(0.0, 0.19, 0.0)
	spores.initial_velocity_min = 0.54
	spores.initial_velocity_max = 1.76
	spores.scale_amount_min = 0.36
	spores.scale_amount_max = 1.1
	var motes: SphereMesh = SphereMesh.new()
	motes.radius = 0.068
	motes.height = 0.136
	motes.radial_segments = 6
	motes.rings = 3
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	motes.material = material
	spores.mesh = motes
	spores.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var colors: Gradient = Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.17, 0.62, 1.0])
	colors.colors = PackedColorArray([Color("#fff1d2"), CLEAR_COLOR, Color("#dbabd4c9"), Color("#ba8fca00")])
	spores.color_ramp = colors
	add_child(spores)
	spores.global_position = center

	garden_glow = OmniLight3D.new()
	garden_glow.light_color = CLEAR_COLOR
	garden_glow.light_energy = 0.0
	garden_glow.omni_range = 4.65
	add_child(garden_glow)
	garden_glow.global_position = center + Vector3.UP * 0.96
	garden_glow.hide()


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


func sync(altar_progress: float, altar_active: bool, garden_progress: float, garden_remaining: int, delta: float) -> void:
	_sync_garden(garden_progress, garden_remaining, delta)
	if liquid != null and altar_progress > 0.002 and delta > 0.0:
		flow_time += delta
		liquid_surface.set_shader_parameter("flow_time", flow_time)
	var altar_state: Vector2 = Vector2(altar_progress, float(altar_active))
	if altar_state == last_altar:
		return
	last_altar = altar_state
	_set_lights(altar_lights, altar_progress, 0.065 if altar_active else 0.0, 1.04)
	if liquid == null:
		return
	liquid.visible = altar_progress > 0.002
	amber_light.visible = liquid.visible
	if liquid.visible:
		var radius: float = lerpf(0.35, 0.617, altar_progress)
		liquid.position.y = lerpf(0.302, 0.443, altar_progress)
		liquid.scale = Vector3(radius, 1.0, radius)
		liquid_surface.set_shader_parameter("charge", altar_progress)
		amber_light.position.y = liquid.position.y + 0.26
		amber_light.light_energy = smoothstep(0.0, 0.24, altar_progress) * (0.21 + 0.46 * altar_progress)


func _sync_garden(progress: float, remaining: int, delta: float) -> void:
	var cleared: bool = remaining < 0
	if cleared and not garden_cleared:
		bloom_time = 0.0
		spores.restart()
		spores.emitting = true
	garden_cleared = cleared
	var state: Vector2 = Vector2(progress, float(remaining))
	if state == last_garden and bloom_time >= BLOOM_DURATION:
		return
	last_garden = state
	var strength: float = smoothstep(0.0, 0.17, bloom_time) * (1.0 - smoothstep(0.26, 1.20, bloom_time))
	bloom_time = minf(BLOOM_DURATION, bloom_time + delta)
	garden_glow.visible = strength > 0.003
	garden_glow.light_energy = strength * 0.58
	if cleared:
		for light: StandardMaterial3D in garden_lights:
			light.emission = SPORE_COLOR.lerp(CLEAR_COLOR, 0.54 + 0.46 * strength)
			light.emission_energy_multiplier = 0.14 + strength * 0.46
	else:
		for light: StandardMaterial3D in garden_lights:
			light.emission = SPORE_COLOR
		_set_lights(garden_lights, progress, 0.049 if remaining > 0 else 0.028, 0.43)


func _set_lights(lights: Array[StandardMaterial3D], progress: float, idle: float, strength: float) -> void:
	var count: float = progress * lights.size()
	for index: int in lights.size():
		lights[index].emission_energy_multiplier = idle + strength * smoothstep(0.0, 1.0, clampf(count - index, 0.0, 1.0))
