extends Node3D

const Crown = preload("res://game/refuge_crown.gd")
const World = preload("res://game/refuge_world.gd")
const Profile = preload("res://game/root_profile.gd")
const POSTS: PackedVector3Array = [Vector3(11.74, 0.795, 17.19), Vector3(18.30, 0.795, 17.19)]

var brazier: Array[OmniLight3D] = []
var powers: PackedFloat32Array = PackedFloat32Array()
var phases: PackedFloat32Array = PackedFloat32Array()
var crown: Node3D = Node3D.new()
var lanterns: Node3D = Node3D.new()
var canal: ShaderMaterial
var hulls: PackedVector3Array
var reflections: PackedVector3Array = PackedVector3Array()
var leaves: MultiMeshInstance3D = MultiMeshInstance3D.new()
var wind: float = -18.0
var gust: float = 1.0
var remembered: Array[int] = []
var steps: PackedInt32Array = PackedInt32Array()
var awakened: bool = false
var time: float = 0.0
var passage: float = -9.0
var drift: float = 1.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build(world: World) -> void:
	var maker: Crown = Crown.new()
	maker.hearth(self, POSTS)
	add_child(crown)
	add_child(lanterns)
	canal = world.canal_surface
	hulls = maker.flotilla(lanterns)
	reflections.resize(hulls.size())
	leaves.name = "Windfall"
	leaves.multimesh = MultiMesh.new()
	leaves.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	leaves.multimesh.mesh = maker.maple_leaf()
	leaves.multimesh.instance_count = 15
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)
	leaves.hide()
	lanterns.hide()
	passage = -rng.randf_range(6.5, 14.0)
	for post: Vector3 in POSTS:
		world.glow(post + Vector3(0.0, 0.76, -0.07), Color("#ff973a"), 1.56, 3.14)
	for child: Node in world.terrain.get_children():
		var lamp: OmniLight3D = child as OmniLight3D
		if lamp != null and (lamp.position.z > 16.0 or lamp.position.distance_to(Vector3(15.1, 2.25, 5.55)) < 0.1):
			brazier.append(lamp)
			powers.append(lamp.light_energy)
			phases.append(lamp.position.x * 17.2 + lamp.position.z * 11.6)
	_flames(world.wicks)


func _flames(wicks: PackedVector4Array) -> void:
	var sprites: MultiMesh = MultiMesh.new()
	sprites.transform_format = MultiMesh.TRANSFORM_3D
	sprites.use_custom_data = true
	sprites.mesh = QuadMesh.new()
	sprites.instance_count = wicks.size() + POSTS.size() * 18
	var index: int = 0
	for wick: Vector4 in wicks:
		sprites.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(wick.x, wick.y, wick.z)))
		sprites.set_instance_custom_data(index, Color(index * 3.2, wick.w, 0.0, 1.0))
		index += 1
	for post: Vector3 in POSTS:
		for i: int in 18:
			var spark: bool = i > 7
			var offset: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (0.067 * sqrt(i) if not spark else 0.075)
			var pos: Vector3 = post + offset + Vector3.UP * (0.58 if spark else 0.395)
			sprites.set_instance_transform(index, Transform3D(Basis.IDENTITY, pos))
			var height: float = 0.85 if spark else 0.655 - 0.055 * float(i)
			sprites.set_instance_custom_data(index, Color(1.71 * index, height, 2.0 if spark else 1.0, 1.0))
			index += 1
	var fire: MultiMeshInstance3D = MultiMeshInstance3D.new()
	fire.name = "Candlelight"
	fire.multimesh = sprites
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.extra_cull_margin = 1.7
	var flame: ShaderMaterial = ShaderMaterial.new()
	flame.shader = preload("res://game/refuge_fire.gdshader")
	fire.material_override = flame
	add_child(fire)


func refresh(profile: Profile, atlas: bool) -> void:
	if profile == null or (remembered == profile.ranks and steps == profile.bonds.lessons and awakened == atlas):
		return
	remembered = profile.ranks.duplicate()
	steps = profile.bonds.lessons.duplicate()
	awakened = atlas
	for old: Node in crown.get_children():
		old.queue_free()
	if atlas or remembered.max() > 0 or steps != PackedInt32Array([0, 0, 0]):
		Crown.new().garland(crown, remembered, steps, atlas)


func _process(delta: float) -> void:
	time += delta
	for i: int in brazier.size():
		var moment: float = time + phases[i]
		var strength: float = 0.12 if brazier[i].omni_range < 4.0 else 0.059
		var sway: float = sin(moment * 4.5) + 0.58 * sin(moment * 9.1 + sin(moment * 3.8))
		brazier[i].light_energy = powers[i] * (1.0 + strength * sway)
	wind += delta
	if wind >= 0.0:
		_windfall()
	passage += delta
	if passage < 0.0:
		return
	if passage > 21.0:
		lanterns.hide()
		canal.set_shader_parameter(&"passing", false)
		passage = -rng.randf_range(29.0, 73.0)
		drift = 1.0 if rng.randf() > 0.5 else -1.0
		return
	if not lanterns.visible:
		lanterns.show()
		canal.set_shader_parameter(&"passing", true)
	var travel: float = (passage / 21.0 - 0.5) * drift
	lanterns.position = Vector3(15.0 + travel * 24.0, World.WATER_LEVEL + 0.038 + 0.026 * sin(1.4 * time), -1.37 - 3.74 * cos(travel * PI))
	lanterns.rotation.y = -atan(0.49 * sin(travel * PI))
	lanterns.rotation.x = 0.039 * sin(time * 1.3)
	for i: int in hulls.size():
		var lamp: Vector3 = lanterns.global_transform * Vector3(hulls[i].x, 0.0, hulls[i].z)
		reflections[i] = Vector3(lamp.x, lamp.z, hulls[i].y)
	canal.set_shader_parameter(&"flotilla", reflections)


func _windfall() -> void:
	if wind > 10.0:
		leaves.hide()
		wind = -rng.randf_range(24.0, 55.0)
		gust = rng.randf_range(-1.0, 1.0)
		return
	leaves.show()
	for i: int in leaves.multimesh.instance_count:
		var seed_phase: float = float(i) * 2.71
		var t: float = clampf((wind - 0.15 * i) / (6.2 + sin(seed_phase)), 0.0, 1.0)
		var strength: float = smoothstep(0.0, 0.11, t) * (1.0 - smoothstep(0.88, 1.0, t))
		var across: float = sin(t * TAU + seed_phase)
		var x: float = 14.94 + 4.0 * cos(seed_phase) + 1.12 * across + gust * (2.8 * t - 1.7)
		var y: float = lerpf(5.36 + sin(seed_phase), 0.03, t) + 0.36 * sin(18.9 * t + seed_phase) * strength
		var z: float = lerpf(1.9, 12.62 + 2.1 * cos(seed_phase * 1.67), t)
		var spin: Basis = Basis.from_euler(Vector3(across * 0.81, seed_phase + 8.6 * t, 3.1 * wind))
		leaves.multimesh.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE * maxf(0.002, strength)), Vector3(x, y, z)))
