extends RefCounted

const Heroes = preload("res://game/heroes.gd")
const FINISH: Shader = preload("res://game/hero_finish.gdshader")
const NAMES: Array[String] = ["Vesper", "char1", "Mira", "lon", "swordsman", "assassin"]
const COLORS: Array[Color] = [
	Color("#c7cfe2"), Color("#c5cad6"), Color("#d0c1c6"), Color("#e0d1bf"), Color("#c9aa8d"), Color("#dccbc7"),
]
const HAIR: Array[Color] = [
	Color("#101220"), Color("#291911"), Color("#dcdbdb"), Color("#716f6a"), Color("#201b17"), Color("#1e141a"),
]
const HAIR_MIX: Array[float] = [0.42, 0.53, 0.35, 0.22, 0.29, 0.41]
const HIGHLIGHTS: Array[Color] = [
	Color("#323d4d"), Color("#533d2c"), Color("#f6f1e7"), Color("#b8b2a7"), Color("#40372e"), Color("#422d2a"),
]
const EYES: Array[Color] = [
	Color("#956135"), Color("#645038"), Color("#64817c"), Color("#66745b"), Color("#583721"), Color("#5e514b"),
]
const SKIN: Array[Color] = [
	Color("#926c5c"), Color("#79503b"), Color("#bb8877"), Color("#b68170"), Color("#775344"), Color("#bf9180"),
]
const LAYOUT: Array[Vector4] = [
	Vector4(69, 32, 12, 0.35), Vector4(65, 32, 11, 0.13), Vector4(64, 32, 11, 0.21),
	Vector4(73, 30, 11, 0.097), Vector4(87, 36, 13, 0.18), Vector4(74, 34, 13, 0.064),
]
const FEATURES: Array[Vector4] = [
	Vector4(0.833, 0.769, 0.736, 0.061), Vector4(0.713, 0.61, 0.524, 0.06), Vector4(0.772, 0.707, 0.677, 0.053),
	Vector4(0.827, 0.77, 0.717, 0.068), Vector4(0.874, 0.764, 0.693, 0.076), Vector4(0.758, 0.685, 0.659, 0.064),
]


static func fit(rig: Skeleton3D, kind: Heroes.Kind, source: StandardMaterial3D = null) -> ShaderMaterial:
	var body: MeshInstance3D = rig.find_child(NAMES[kind], true, false) as MeshInstance3D
	if body == null or body.skin == null:
		return null
	var paint: StandardMaterial3D = source if source != null else body.get_active_material(0) as StandardMaterial3D
	if paint == null or paint.albedo_texture == null or paint.normal_texture == null or paint.roughness_texture == null:
		return null
	if kind == Heroes.Kind.GARRUK:
		body.mesh = preload("res://art/heroes/garruk/regent.res")
	if body.mesh.resource_name != "Atelier":
		return null
	if kind <= Heroes.Kind.MIRA:
		body.lod_bias = 100.0
	var fabric: ShaderMaterial = ShaderMaterial.new()
	fabric.shader = FINISH
	fabric.set_shader_parameter(&"paint", paint.albedo_texture)
	fabric.set_shader_parameter(&"relief", paint.normal_texture)
	fabric.set_shader_parameter(&"finish", paint.roughness_texture)
	fabric.set_shader_parameter(&"martlet", kind == Heroes.Kind.VESPER)
	fabric.set_shader_parameter(&"dye", COLORS[kind])
	fabric.set_shader_parameter(&"features", FEATURES[kind])
	fabric.set_shader_parameter(&"hair_tone", HAIR[kind])
	fabric.set_shader_parameter(&"hair_mix", HAIR_MIX[kind])
	fabric.set_shader_parameter(&"iris", EYES[kind])
	fabric.set_shader_parameter(&"eyelid", SKIN[kind])
	var eye: Vector4 = LAYOUT[kind]
	fabric.set_shader_parameter(&"eye_size", Vector4(eye.x / 2400.0, eye.y / 2400.0, eye.z / 2400.0, eye.w))
	fabric.set_shader_parameter(&"fabric_depth", 0.69 if kind <= Heroes.Kind.MIRA else 0.52)
	fabric.set_shader_parameter(&"metal_weight", 0.69 if kind == Heroes.Kind.GARRUK else 0.53)
	body.set_surface_override_material(0, fabric)
	_bind_hair(body, kind)
	_finish_trim(rig, kind)
	return fabric


static func _finish_trim(rig: Skeleton3D, kind: Heroes.Kind) -> void:
	var trim: ShaderMaterial = ShaderMaterial.new()
	trim.shader = preload("res://game/hero_metal.gdshader")
	for piece: Node in rig.get_children():
		var part: MeshInstance3D = piece as MeshInstance3D
		if part == null or part.skin == null or part.mesh == null:
			continue
		if part.name in [&"Alder", &"Insignia", &"Adornment"] or (kind == Heroes.Kind.GARRUK and part.mesh == preload("res://art/heroes/garruk/gorget.res")):
			part.material_override = trim


static func _bind_hair(body: MeshInstance3D, kind: Heroes.Kind) -> void:
	var strands: ArrayMesh = body.mesh.get_meta(&"groom", null) as ArrayMesh
	if strands == null:
		return
	var groom: MeshInstance3D = MeshInstance3D.new()
	groom.name = "Locks"
	groom.mesh = strands
	groom.transform = body.transform
	groom.skeleton = body.skeleton
	groom.skin = body.skin
	groom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	groom.extra_cull_margin = 1.6
	groom.visibility_range_end = 8.5
	groom.visibility_range_end_margin = 0.85
	var fiber: ShaderMaterial = ShaderMaterial.new()
	fiber.shader = preload("res://game/hero_groom.gdshader")
	fiber.set_shader_parameter(&"tint", HAIR[kind])
	fiber.set_shader_parameter(&"glint", HIGHLIGHTS[kind])
	groom.material_override = fiber
	body.get_parent().add_child(groom)
