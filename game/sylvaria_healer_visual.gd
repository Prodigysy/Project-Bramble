extends Node3D

const ImpactPivot = preload("res://game/impact_pivot.gd")

const MODEL: PackedScene = preload("res://art/enemies/sylvaria/grove-healer.glb")
const POSE: Shader = preload("res://game/sylvaria_healer_pose.gdshader")
const SIGIL: Shader = preload("res://game/sylvaria_healing.gdshader")
const MAGIC: Shader = preload("res://game/sylvaria_magic.gdshader")
const FittedModel = preload("res://game/fitted_model.gd")

var recoil: ImpactPivot = ImpactPivot.new()
var subject: int = 0
var figure: Node3D
var pose_material: ShaderMaterial = ShaderMaterial.new()
var seal_material: ShaderMaterial = ShaderMaterial.new()
var mote_material: ShaderMaterial = ShaderMaterial.new()
var bud: MeshInstance3D
var sparks: Array[MeshInstance3D] = []
var gather_pose: float = 0.0


func _ready() -> void:
	add_child(recoil)
	figure = FittedModel.add(recoil, MODEL, Vector3.ZERO, Vector3(1.05, 1.64, 1.05), true)
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var surface: MeshInstance3D = node as MeshInstance3D
		var bark: StandardMaterial3D = surface.get_active_material(0) as StandardMaterial3D
		var bounds: AABB = surface.get_aabb()
		pose_material.shader = POSE
		pose_material.set_shader_parameter("bark_color", bark.albedo_texture)
		pose_material.set_shader_parameter("bark_normal", bark.normal_texture)
		pose_material.set_shader_parameter("bottom", bounds.position.y)
		pose_material.set_shader_parameter("height", bounds.size.y)
		surface.set_surface_override_material(0, pose_material)
	var seal_mesh: PlaneMesh = PlaneMesh.new()
	seal_mesh.size = Vector2.ONE * 2.06
	seal_material.shader = SIGIL
	var seal: MeshInstance3D = _effect(seal_mesh, seal_material)
	seal.position.y = 0.042
	var spark_mesh: QuadMesh = QuadMesh.new()
	spark_mesh.size = Vector2.ONE * 0.56
	mote_material.shader = MAGIC
	mote_material.set_shader_parameter("spell_color", Color("#b3e8b1"))
	bud = _effect(spark_mesh, mote_material)
	for index: int in 5:
		sparks.append(_effect(spark_mesh, mote_material))


func sync(at: Vector3, target: Vector3, appearance: float, charging: float, pulse: float, time: float, delta: float) -> void:
	var charge: float = smoothstep(0.0, 0.92, charging)
	gather_pose = charge if not position.is_equal_approx(at) else move_toward(gather_pose, charge, delta * 11.0)
	position = at
	var direction: Vector3 = at.direction_to(target)
	var clock: float = time + at.x * 0.47 + at.z * 0.30
	var emergence: float = smoothstep(0.0, 0.84, appearance)
	var gathering: float = gather_pose
	var opening: float = smoothstep(0.06, 0.88, pulse)
	figure.rotation.y = atan2(direction.x, direction.z)
	pose_material.set_shader_parameter("clock", clock)
	pose_material.set_shader_parameter("unfold", emergence)
	pose_material.set_shader_parameter("gather", gathering)
	pose_material.set_shader_parameter("release", opening)
	var emerging: float = sin(appearance * PI)
	seal_material.set_shader_parameter("clock", clock)
	seal_material.set_shader_parameter("energy", 0.32 * emergence + maxf(maxf(gathering, opening), emerging) * 0.56)
	seal_material.set_shader_parameter("gather", gathering)
	seal_material.set_shader_parameter("release", opening)
	mote_material.set_shader_parameter("clock", clock)
	mote_material.set_shader_parameter("energy", maxf(maxf(gathering, pulse), emerging * 0.62))
	var source: Vector3 = direction * (0.25 + 0.28 * gathering) + Vector3.UP * (0.85 + emergence * 0.64 - 0.10 * gathering)
	bud.visible = gathering > 0.04 and pulse <= 0.0
	bud.position = source
	bud.scale = Vector3.ONE * lerpf(0.45, 1.46, gathering)
	for i: int in sparks.size():
		var wisp: MeshInstance3D = sparks[i]
		if pulse > 0.0:
			var flight: float = (1.0 - pulse) * 1.75 - float(i) * 0.13
			var t: float = clampf(flight, 0.0, 1.0)
			var arc: float = sin(t * PI)
			wisp.visible = flight > 0.0 and flight < 1.0
			wisp.position = source.lerp(target - at + Vector3.UP * 1.17, t)
			wisp.position += (Vector3.UP * 0.57 + direction.cross(Vector3.UP) * (0.36 if i % 2 == 0 else -0.29)) * arc
			wisp.scale = Vector3.ONE * (0.54 + 0.52 * arc) * (1.0 - float(i) * 0.10)
		else:
			var phase: float = TAU * float(i) / sparks.size() - clock * 1.45
			var orbit: Vector3 = Vector3(cos(phase), 0.0, sin(phase)) * lerpf(0.72, 0.10, gathering)
			orbit.y = lerpf(0.12 + emergence * 0.40, source.y, gathering)
			wisp.position = orbit + direction * (0.25 + 0.25 * gathering) * gathering
			wisp.visible = emerging > 0.08 or gathering > 0.06
			wisp.scale = Vector3.ONE * (0.37 + gathering * 0.24)
	show()


func _effect(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
