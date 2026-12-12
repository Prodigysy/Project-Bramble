extends Node3D

const Encounter = preload("res://game/grove_encounters.gd")
const AIR: Shader = preload("res://game/grove_air.gdshader")
const BLOOM: Shader = preload("res://game/grove_bloom.gdshader")
const Raven = preload("res://game/grove_raven.gd")

var gold: float = 0.0
var cured: float = 0.0
var drained: float = 0.0
var flowers: float = 0.0
var gateway: float = 0.0
var mist: ShaderMaterial
var cloud: ShaderMaterial
var spores: ShaderMaterial
var sparks: ShaderMaterial
var petals: ShaderMaterial
var crystals: ShaderMaterial
var inlay: ShaderMaterial
var threads: ShaderMaterial
var birds: Array[Raven] = []
var last_state: Vector4 = Vector4.ONE * -1.0
var last_flowers: float = -1.0
var random: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(altar: Vector2, garden: Vector2, portal: Vector2, roots: Vector2) -> void:
	random.seed = 4207
	_lit(preload("res://art/environment/grove/terrain/ropewalk.res"), 0.04)
	_lit(preload("res://art/environment/grove/terrain/marsh.res"), 0.03)
	_lit(preload("res://art/environment/grove/terrain/shards.res"), 0.04)
	petals = _lit(preload("res://art/environment/grove/terrain/blooms.res"), 0.06, true)
	crystals = _lit(preload("res://art/environment/grove/terrain/geodes.res"), 0.32)
	inlay = _lit(preload("res://art/environment/grove/terrain/sigils.res"), 0.09)
	threads = _lit(preload("res://art/environment/grove/terrain/hyphae.res"), 0.38)
	mist = _air(roots, Vector2(4.5, 3.7), 12, 0, 4.2, Color("#6aacc6"))
	cloud = _air(garden, Vector2(3.2, 2.8), 13, 0, 3.65, Color("#bd80dd"))
	spores = _air(garden, Vector2(3.4, 3.3), 75, 1, 0.19, Color("#ed96ff"))
	sparks = _air(altar, Vector2(1.81, 1.81), 48, 1, 0.17, Color("#ffcd68"))
	_air(portal, Vector2(1.25, 0.82), 23, 1, 0.18, Color("#bd84ff"))
	_air(Vector2(25.28, 15.74), Vector2(24.4, 13.42), 270, 1, 0.16, Color("#ffde81"))
	_air(Vector2(25.28, 15.74), Vector2(24.4, 13.42), 126, 2, 0.14, Color("#ac5732"))
	_air(Vector2(25.28, 15.74), Vector2(24.4, 13.42), 39, 0, 5.2, Color("#7897aa")).set_shader_parameter("strength", 0.38)
	for i: int in 3:
		var shadow: Raven = Raven.new()
		add_child(shadow)
		shadow.setup(Vector3(0, 1.78, 4.0 + i * 0.31), -PI * 0.5)
		shadow.patrol = 19.0 - i * 0.47
		shadow.scale = Vector3.ONE * 0.69
		birds.append(shadow)
	for perch: Vector3 in [Vector3(17.26, 0.67, 11.55), Vector3(13.68, 0.67, 18.67), Vector3(32.96, 1.29, 8.53), Vector3(7.83, 0.04, 12.30), Vector3(39.35, 0.04, 17.65)]:
		var bird: Raven = Raven.new()
		add_child(bird)
		bird.setup(perch, random.randf_range(-1.3, 1.3))
		birds.append(bird)


func _install(shape: Mesh) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = shape
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _lit(shape: Mesh, level: float, plant: bool = false) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = BLOOM
	material.set_shader_parameter("level", level)
	material.set_shader_parameter("flowers", plant)
	_install(shape).material_override = material
	return material


func _air(center: Vector2, spread: Vector2, count: int, kind: int, size: float, tint: Color) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = AIR
	material.set_shader_parameter("kind", kind)
	material.set_shader_parameter("cloud", preload("res://art/environment/waterworks/materials/floodplain-silt.png"))
	var patch: MultiMesh = MultiMesh.new()
	patch.transform_format = MultiMesh.TRANSFORM_3D
	patch.use_colors = true
	patch.mesh = QuadMesh.new()
	patch.instance_count = count
	for i: int in count:
		var spot: Vector2 = center + Vector2(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0)) * spread
		var height: float = random.randf_range(0.24, 0.57) if kind == 0 else random.randf_range(0.19, 1.06)
		var basis: Basis = Basis.IDENTITY.scaled(Vector3.ONE * size * random.randf_range(0.55, 1.29))
		patch.set_instance_transform(i, Transform3D(basis, Vector3(spot.x, height, spot.y)))
		patch.set_instance_color(i, tint)
	var field: MultiMeshInstance3D = MultiMeshInstance3D.new()
	field.multimesh = patch
	field.material_override = material
	field.extra_cull_margin = 4.0
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)
	return material


func sync(hero: Vector2, remaining: Array[int], altar: bool, portal: bool, delta: float) -> void:
	gold = minf(1.0, gold + delta * 0.34) if altar else 0.0
	gateway = minf(1.0, gateway + delta) if portal else 0.0
	cured = minf(1.0, cured + delta * 0.62) if remaining[Encounter.District.GARDEN] < 0 else 0.0
	drained = minf(1.0, drained + delta * 0.4) if remaining[Encounter.District.ROOTS] < 0 else 0.0
	flowers = minf(1.0, flowers + delta * 0.56) if remaining[Encounter.District.GREENHOUSE] < 0 else 0.0
	for bird: Raven in birds:
		bird.advance(hero, delta)
	var state: Vector4 = Vector4(gold, gateway, cured, drained)
	if state == last_state and flowers == last_flowers:
		return
	last_state = state
	last_flowers = flowers
	petals.set_shader_parameter("bloom", flowers)
	crystals.set_shader_parameter("bloom", gateway)
	inlay.set_shader_parameter("bloom", minf(1.0, gold * 4.0))
	threads.set_shader_parameter("bloom", 1.0 - cured)
	sparks.set_shader_parameter("strength", 0.24 + 0.76 * gold)
	mist.set_shader_parameter("strength", 0.86 - 0.67 * drained)
	cloud.set_shader_parameter("strength", 1.0 - cured)
	spores.set_shader_parameter("strength", 1.0 - cured)
