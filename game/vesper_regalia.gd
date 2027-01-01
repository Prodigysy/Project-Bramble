extends SkeletonModifier3D

const Motion = preload("res://game/hero_motion.gd")
const DRESS: ArrayMesh = preload("res://art/heroes/vesper/martlet.res")
const BOW: ArrayMesh = preload("res://art/heroes/vesper/martlet_bow.res")
const WEAVE: Shader = preload("res://game/vesper_weave.gdshader")
const FILIGREE: Shader = preload("res://game/burnished_trim.gdshader")
const JOINTS: Array[StringName] = [&"Plume", &"PlumeMiddle", &"PlumeTip", &"LeftPanel", &"LeftHem", &"RightPanel", &"RightHem"]
const PIVOTS: Array[Vector3] = [
	Vector3(-0.004, 1.689, -0.114), Vector3(-0.003, 1.558, -0.15), Vector3(-0.005, 1.427, -0.14),
	Vector3(0.119, 0.895, -0.112), Vector3(0.166, 0.616, -0.15),
	Vector3(-0.119, 0.895, -0.112), Vector3(-0.166, 0.616, -0.15),
]

var motion: Motion
var head: int
var rest: Array[Quaternion] = []
var joints: PackedInt32Array = []
var angles: PackedVector2Array = []
var velocities: PackedVector2Array = []
var chin: float = 0.19
var elapsed: float = 0.0
var drive_string: bool = false
var frame: int = -1


func fit(driver: Motion) -> bool:
	var rig: Skeleton3D = driver.get_parent() as Skeleton3D
	var body: MeshInstance3D = rig.find_child("Vesper", true, false) as MeshInstance3D if rig != null else null
	if body == null or body.skin == null or body.skin.get_bind_count() != 24:
		return false
	head = rig.find_bone(&"Head")
	var hips: int = rig.find_bone(&"Hips")
	if head < 0 or hips < 0 or body.skin.get_bind_name(0) != &"Hips" or body.skin.get_bind_name(17) != &"Head":
		return false
	var base: StandardMaterial3D = body.get_active_material(0) as StandardMaterial3D
	if base == null or base.albedo_texture == null or base.normal_texture == null or base.roughness_texture == null:
		return false
	motion = driver
	var skin: Skin = body.skin.duplicate() as Skin
	var bind: Transform3D = rig.get_bone_global_rest(hips) * skin.get_bind_pose(0)
	for i: int in JOINTS.size():
		var parent: int = head if i == 0 else (hips if i in [3, 5] else joints[i - 1])
		var target: Transform3D = Transform3D(Basis.IDENTITY, bind * PIVOTS[i])
		var joint: int = rig.add_bone(JOINTS[i])
		rig.set_bone_parent(joint, parent)
		rig.set_bone_rest(joint, rig.get_bone_global_rest(parent).affine_inverse() * target)
		rig.reset_bone_pose(joint)
		skin.add_named_bind(JOINTS[i], target.affine_inverse() * bind)
		joints.append(joint)
		rest.append(rig.get_bone_rest(joint).basis.get_rotation_quaternion())
	angles.resize(joints.size())
	velocities.resize(joints.size())
	var fabric: ShaderMaterial = ShaderMaterial.new()
	fabric.shader = WEAVE
	fabric.set_shader_parameter(&"paint", base.albedo_texture)
	fabric.set_shader_parameter(&"relief", base.normal_texture)
	fabric.set_shader_parameter(&"finish", base.roughness_texture)
	body.mesh = DRESS
	body.skin = skin
	body.set_surface_override_material(0, fabric)
	driver.dress(&"Idle", base)
	var ornaments: ShaderMaterial = ShaderMaterial.new()
	ornaments.shader = FILIGREE
	body.set_surface_override_material(1, ornaments)
	if driver.accessory != null:
		drive_string = driver.accessory.get_blend_shape_count() == 0
		driver.accessory.mesh = BOW
		driver.accessory.material_override = ornaments
	rig.add_child(self)
	return true


func _process_modification() -> void:
	var rig: Skeleton3D = get_skeleton()
	if not rig.is_visible_in_tree() or not motion.animator.is_playing():
		return
	if drive_string:
		var release: float = motion.shot_time - 1.0 / 12.0
		var snap: float = smoothstep(0.0, 0.022, release) * (1.0 - smoothstep(0.084, 0.22, release))
		motion.accessory.set_blend_shape_value(0, snap)
	var now: int = Engine.get_process_frames()
	if now != frame and motion.animator.speed_scale > 0.0:
		frame = now
		_sway(minf(0.05, get_process_delta_time()))
	var pose: Transform3D = rig.get_bone_global_pose(head)
	pose.basis = Basis(Vector3.RIGHT, -chin) * pose.basis
	rig.set_bone_global_pose(head, pose)
	for i: int in joints.size():
		var joint: int = joints[i]
		var bend: Quaternion = Quaternion(Vector3.RIGHT, angles[i].x) * Quaternion(Vector3.BACK, angles[i].y)
		rig.set_bone_pose_rotation(joint, rest[i] * bend)


func _sway(dt: float) -> void:
	elapsed += dt
	var clip: StringName = motion.animator.current_animation
	var progress: float = clampf(motion.animator.current_animation_position / motion.animator.current_animation_length, 0.0, 1.0)
	var run: float = motion.stride * motion.rate if clip == motion.run_name else 0.0
	var dash: float = sin(progress * PI) if clip == motion.dash_name else 0.0
	var look: float = 0.19 + 0.092 * motion.stride - 0.044 * motion.ready_pose
	chin = move_toward(chin, look if clip == motion.run_name or clip == &"Idle" else 0.0, dt * 1.65)
	var cycle: float = TAU * progress
	var shot: float = sin(PI * smoothstep(0.08, 0.28, motion.shot_time))
	var breeze: float = sin(elapsed * 1.72) + 0.36 * sin(elapsed * 3.13)
	var pull: float = run * (0.24 + 0.094 * sin(cycle * 2.0)) + dash * 0.34
	_spring(0, Vector2(chin - 0.085 + pull + shot * 0.095, 0.041 * breeze + run * 0.12 * sin(cycle)), 24.0, dt)
	_spring(1, Vector2(pull * 0.43, 0.045 * breeze + run * 0.11 * sin(cycle - 0.85)), 19.0, dt)
	_spring(2, Vector2(0.024 * breeze - 0.11 * run * cos(2.0 * cycle), angles[1].y * 0.8), 13.0, dt)
	for i: int in [3, 5]:
		var side: float = 1.0 if i == 3 else -1.0
		var step: float = side * sin(cycle - 0.3)
		var sweep: float = run * (0.26 + 0.125 * step) + dash * 0.4
		_spring(i, Vector2(0.182 + sweep - 0.15 * run, side * (0.057 + sweep * 0.19) + 0.014 * breeze), 28.0, dt)
		_spring(i + 1, Vector2(0.056 + 0.26 * sweep + 0.024 * breeze, side * (0.042 + run * 0.16 * step) + breeze * 0.025), 17.0, dt)


func _spring(i: int, target: Vector2, response: float, dt: float) -> void:
	var offset: Vector2 = angles[i] - target
	var drive: Vector2 = velocities[i] + offset * response
	var decay: float = exp(-response * dt)
	angles[i] = target + (offset + drive * dt) * decay
	velocities[i] = (velocities[i] - drive * response * dt) * decay
