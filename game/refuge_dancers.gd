extends Node3D

const DancerPose = preload("res://game/refuge_dancer_pose.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const MODELS: Array[String] = [
	"res://art/concepts/refuge-dancer/poppy-blockout-v5.glb",
	"res://art/concepts/refuge-dancer/amber-fan-fitting-v3.glb",
	"res://art/concepts/refuge-dancer/moon-bells-fitting-v3.glb",
]
const STAGE_MODELS: Array[String] = [
	"res://art/environment/refuge/cast/poppy.scn",
	"res://art/environment/refuge/cast/amber.scn",
	"res://art/environment/refuge/cast/moon.scn",
]
const TITLES: Array[String] = ["Алый мак", "Янтарный веер", "Серебряные колокольчики"]
const REST_SPOTS: Array[Vector3] = [Vector3(1.47, 0.0, -5.51), Vector3(2.94, 0.0, 0.25)]
const REST_DIRECTIONS: Array[Vector3] = [Vector3.BACK, Vector3.LEFT]
const DANCE: StringName = &"Dance_Turn"

var models: Dictionary[int, Node3D] = {}
var rigs: Dictionary[int, Skeleton3D] = {}
var resting: Array[int] = []
var performers: Dictionary[int, AnimationPlayer] = {}
var seat_bones: Dictionary[int, PackedInt32Array] = {}
var seat_axes: Dictionary[int, Array] = {}
var seated: Dictionary[int, Array] = {}
var rest_clock: float = 0.0
var poses: Dictionary[int, DancerPose] = {}
var visitor: Vector3 = Vector3.INF
var focus_stage: bool = false
var lesson: bool = false
var dancer_index: int = -1
var animator: AnimationPlayer
var contact_shadows: Array[MeshInstance3D] = []
var foot_joints: PackedInt32Array = PackedInt32Array()
var sole_materials: Array[StandardMaterial3D] = []
var source: Skeleton3D
var target: Skeleton3D
var source_bones: PackedInt32Array = PackedInt32Array()
var target_bones: PackedInt32Array = PackedInt32Array()
var rest_alignments: Array[Quaternion] = []
var source_rest_rotations: Array[Quaternion] = []
var target_rest_rotations: Array[Quaternion] = []


func _ready() -> void:
	_add_shadow()


func select_dancer(index: int) -> bool:
	if index < 0 or index >= MODELS.size() or not _prepare_cast() or not rigs.has(index):
		return false
	if index == dancer_index:
		return true
	if performers.has(dancer_index):
		animator.stop()
		animator.active = false
	dancer_index = index
	resting.clear()
	for variant: int in MODELS.size():
		if not rigs.has(variant):
			continue
		var model: Node3D = models[variant]
		if poses.has(variant):
			poses[variant].place(variant == index)
		if variant == index:
			model.position = Vector3.ZERO
			model.rotation.y = -0.15
			if performers.has(variant):
				target = rigs[variant]
				target.reset_bone_poses()
				animator = performers[variant]
				animator.active = true
				animator.play(&"Recital")
				animator.advance(0.0)
			else:
				_retarget_to(rigs[variant])
		else:
			_seat(variant, resting.size())
			resting.append(variant)
		model.show()
	foot_joints.clear()
	for side: String in ["Left", "Right"]:
		foot_joints.append(target.find_bone(side + "Foot"))
		foot_joints.append(target.find_bone(side + "Toes"))
	_follow_feet()
	return true


func _prepare_cast() -> bool:
	if animator != null:
		return true
	var lead: Node3D = _load_model(0)
	if lead == null:
		return false
	for index: int in MODELS.size():
		var model: Node3D = lead if index == 0 else _load_model(index)
		if model == null:
			continue
		var skeleton: Skeleton3D = _rig(model)
		if skeleton == null:
			continue
		rigs[index] = skeleton
		var player: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player != null:
			player.stop()
			player.active = false
			if player.has_animation(&"Recital"):
				player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				performers[index] = player
				var pose: DancerPose = DancerPose.new()
				pose.bind(model, skeleton, index)
				poses[index] = pose
	if performers.size() != MODELS.size():
		performers.clear()
		var driver: Node3D = lead.duplicate() as Node3D
		add_child(driver)
		driver.hide()
		animator = driver.find_child("AnimationPlayer", true, false) as AnimationPlayer
		source = _rig(driver)
		if animator == null or source == null or not animator.has_animation(DANCE):
			driver.queue_free()
			animator = null
			source = null
			return false
		animator.active = true
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		animator.get_animation(DANCE).loop_mode = Animation.LOOP_LINEAR
		animator.play(DANCE)
		animator.advance(0.0)
	return rigs.has(0)


func _rig(model: Node3D) -> Skeleton3D:
	var bones: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	return null if bones.is_empty() else bones[0] as Skeleton3D


func _seat(index: int, slot: int) -> void:
	var model: Node3D = models[index]
	var rig: Skeleton3D = rigs[index]
	rig.reset_bone_poses()
	var hip: int = rig.find_bone("Hips")
	var toe: int = rig.find_bone("LeftToes")
	var foot: int = rig.find_bone("LeftFoot")
	var forward: Vector3 = rig.get_bone_global_rest(toe).origin - rig.get_bone_global_rest(foot).origin
	forward.y = 0.0
	forward = forward.normalized()
	var left: Vector3 = rig.get_bone_global_rest(rig.find_bone("LeftUpperLeg")).origin - rig.get_bone_global_rest(rig.find_bone("RightUpperLeg")).origin
	left.y = 0.0
	left = left.normalized()
	var natural: Vector3 = model.global_basis.inverse() * rig.global_basis * forward
	var facing: Vector3 = REST_DIRECTIONS[slot]
	model.rotation.y = atan2(facing.x, facing.z) - atan2(natural.x, natural.z)
	model.position = REST_SPOTS[slot]
	var parent: int = rig.get_bone_parent(hip)
	var pelvis: Vector3 = rig.get_bone_global_pose(hip).origin
	var seat_height: float = rig.to_local(to_global(model.position + Vector3.UP * 0.645)).y
	var drop: Vector3 = rig.get_bone_global_pose(parent).basis.inverse() * Vector3.UP * (seat_height - pelvis.y)
	rig.set_bone_pose_position(hip, rig.get_bone_pose_position(hip) + drop)
	for side: String in ["Left", "Right"]:
		var outward: Vector3 = left if side == "Left" else -left
		_aim(rig, side + "UpperLeg", side + "LowerLeg", forward + outward * 0.18 - Vector3.UP * 0.17)
		_aim(rig, side + "LowerLeg", side + "Foot", -Vector3.UP + forward * 0.18)
		_aim(rig, side + "Foot", side + "Toes", forward - Vector3.UP * 0.16)
		_aim(rig, side + "UpperArm", side + "LowerArm", -Vector3.UP + outward * 0.26 + forward * 0.11)
		_aim(rig, side + "LowerArm", side + "Hand", forward * 0.79 - Vector3.UP * 0.45 - outward * 0.23)
	var fan: int = rig.find_bone("Fan_Root")
	if fan >= 0:
		_aim(rig, "RightLowerArm", "RightHand", forward * 0.83 + Vector3.UP * 0.18 + left * 0.32)
		var parent_basis: Basis = rig.get_bone_global_pose(rig.get_bone_parent(fan)).basis.orthonormalized()
		var opened: Basis = Basis.looking_at(Vector3(-0.90, -0.39, 0.19), Vector3(-0.42, 0.89, -0.18))
		var resting_fan: Basis = Basis.looking_at(Vector3(0.61, 0.68, 0.42), Vector3(0.71, -0.72, 0.0))
		var pose: Basis = resting_fan * opened.inverse() * rig.get_bone_global_rest(fan).basis.orthonormalized()
		rig.set_bone_pose_rotation(fan, (parent_basis.inverse() * pose).get_rotation_quaternion())
	var base: Array[Quaternion] = []
	var joints: PackedInt32Array = []
	var axes: Array[Quaternion] = []
	for key: String in ["Chest", "Head", "LeftLowerArm", "RightLowerArm", "Neck", "RightHand", "LeftHand"]:
		var joint: int = rig.find_bone(key)
		joints.append(joint)
		axes.append(rig.get_bone_global_rest(joint).basis.orthonormalized().get_rotation_quaternion())
		base.append(rig.get_bone_pose_rotation(joint))
	seat_bones[index] = joints
	seat_axes[index] = axes
	seated[index] = base


func _rest(index: int) -> void:
	var rig: Skeleton3D = rigs[index]
	var base: Array = seated[index]
	var phase: float = rest_clock * (1.35 + index * 0.091) + index * 2.19
	var glance: float = smoothstep(0.35, 0.94, sin(phase * 0.58))
	var breath: float = sin(phase + 0.2 * sin(phase * 0.46))
	var tilt: float = 1.0 if resting[0] == index else -1.0
	var lean: float = smoothstep(0.42, 0.97, cos(phase * 0.71 - 0.9))
	var follow: float = sin(phase * 1.78 + index) * lean
	var nod: float = cos(phase * 4.1) * smoothstep(0.64, 0.93, sin(phase * 0.81))
	var fan: float = sin(phase * 4.8) * glance if index == 1 else 0.0
	var joints: PackedInt32Array = seat_bones[index]
	var offsets: Array[Vector3] = [
		Vector3(0.042 + breath * 0.026 + 0.068 * lean, tilt * 0.05 * glance, 0.035 * cos(phase * 0.53)),
		Vector3(0.026 - 0.095 * glance + 0.041 * nod, -0.12 + tilt * 0.26 * glance + 0.09 * follow, -0.048 * breath),
		Vector3(-0.027 * breath - 0.035 * lean, -0.026 * glance, 0.018 * breath),
		Vector3(0.024 * breath - 0.038 * lean, 0.038 * glance, -0.032 * glance - 0.061 * fan),
		Vector3(0.026 - 0.054 * lean, -0.042 + 0.072 * follow, -0.035 * lean * tilt),
		Vector3(0.21 * fan, 0.034 * follow, -0.054 * fan),
		Vector3(-0.046 * lean, 0.05 * glance, 0.033 * nod),
	]
	for i: int in joints.size():
		var bone: int = joints[i]
		var rest: Quaternion = seat_axes[index][i]
		var delta: Quaternion = rest.inverse() * Quaternion.from_euler(offsets[i]) * rest
		var initial: Quaternion = base[i]
		rig.set_bone_pose_rotation(bone, (initial * delta).normalized())


func _aim(rig: Skeleton3D, name: String, end_name: String, direction: Vector3) -> void:
	var bone: int = rig.find_bone(name)
	var end: int = rig.find_bone(end_name)
	if bone < 0 or end < 0:
		return
	var pose: Transform3D = rig.get_bone_global_pose(bone)
	var before: Vector3 = rig.get_bone_global_pose(end).origin - pose.origin
	var parent: Basis = rig.get_bone_global_pose(rig.get_bone_parent(bone)).basis.orthonormalized()
	var aim: Quaternion = Quaternion(before.normalized(), direction.normalized())
	var desired: Basis = parent.inverse() * Basis(aim) * pose.basis.orthonormalized()
	rig.set_bone_pose_rotation(bone, desired.get_rotation_quaternion())


func reply(index: int) -> void:
	if poses.has(index):
		poses[index].speak()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or animator == null:
		return
	animator.advance(delta)
	rest_clock += delta
	for index: int in resting:
		_rest(index)
	if source == null:
		for pose: DancerPose in poses.values():
			pose.advance(delta, visitor, focus_stage, lesson)
		_follow_feet()
		return
	if target == null:
		return
	for index: int in source_bones.size():
		var from: int = source_bones[index]
		var to: int = target_bones[index]
		var rest: Quaternion = rest_alignments[index]
		var motion: Quaternion = source_rest_rotations[index].inverse() * source.get_bone_pose_rotation(from)
		target.set_bone_pose_rotation(to, (target_rest_rotations[index] * rest * motion * rest.inverse()).normalized())
	var hips_from: int = source.find_bone("Hips")
	var hips_to: int = target.find_bone("Hips")
	var step: Vector3 = source.get_bone_pose_position(hips_from) - source.get_bone_rest(hips_from).origin
	target.set_bone_pose_position(hips_to, target.get_bone_rest(hips_to).origin + step)
	_follow_feet()


func _follow_feet() -> void:
	if target == null or foot_joints.size() != 4:
		return
	var frame: Transform3D = global_transform.affine_inverse() * target.global_transform
	for i: int in contact_shadows.size():
		var shadow: MeshInstance3D = contact_shadows[i]
		var ankle: int = foot_joints[i * 2]
		var toe: int = foot_joints[i * 2 + 1]
		shadow.visible = ankle >= 0 and toe >= 0
		if not shadow.visible:
			continue
		var heel: Vector3 = frame * target.get_bone_global_pose(ankle).origin
		var tip: Vector3 = frame * target.get_bone_global_pose(toe).origin
		var center: Vector3 = heel.lerp(tip, 0.47)
		var rise: float = smoothstep(0.0, 0.088, tip.y - target.get_bone_global_rest(toe).origin.y)
		shadow.position = Vector3(center.x, 0.003, center.z)
		shadow.rotation.y = atan2(tip.x - heel.x, tip.z - heel.z)
		shadow.scale = Vector3.ONE * (1.0 + rise * 0.34)
		sole_materials[i].albedo_color = Color(1.0, 1.0, 1.0, 1.0 - rise * 0.75)


func _retarget_to(skeleton: Skeleton3D) -> void:
	target = skeleton
	target.reset_bone_poses()
	source_bones.clear()
	target_bones.clear()
	rest_alignments.clear()
	source_rest_rotations.clear()
	target_rest_rotations.clear()
	for index: int in target.get_bone_count():
		var from: int = source.find_bone(target.get_bone_name(index))
		if from == -1:
			continue
		source_bones.append(from)
		target_bones.append(index)
		source_rest_rotations.append(source.get_bone_rest(from).basis.orthonormalized().get_rotation_quaternion())
		target_rest_rotations.append(target.get_bone_rest(index).basis.orthonormalized().get_rotation_quaternion())
		var facing_from: Basis = source.get_bone_global_rest(from).basis.orthonormalized()
		var facing_to: Basis = target.get_bone_global_rest(index).basis.orthonormalized()
		rest_alignments.append((facing_to.inverse() * facing_from).get_rotation_quaternion())


func _load_model(index: int) -> Node3D:
	var path: String = MODELS[index]
	var model: Node3D
	var scene: PackedScene = FittedModel.scene_for(path, STAGE_MODELS[index])
	if scene != null:
		model = scene.instantiate() as Node3D
	if model == null:
		var document: GLTFDocument = GLTFDocument.new()
		var state: GLTFState = GLTFState.new()
		if document.append_from_file(path, state) == OK:
			model = document.generate_scene(state, 30.0) as Node3D
	if model == null:
		push_warning("Не удалось открыть модель танцовщицы: " + path)
		return null
	model.hide()
	model.rotation.y = -0.15
	add_child(model)
	models[index] = model
	return model


func _add_shadow() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color("#120f12a3"), Color("#120f1273"), Color("#120f1200")])
	var shadow_map: GradientTexture2D = GradientTexture2D.new()
	shadow_map.gradient = gradient
	shadow_map.fill = GradientTexture2D.FILL_RADIAL
	shadow_map.fill_from = Vector2(0.5, 0.5)
	shadow_map.fill_to = Vector2(1.0, 0.5)
	var surface: StandardMaterial3D = StandardMaterial3D.new()
	surface.albedo_texture = shadow_map
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var patch: PlaneMesh = PlaneMesh.new()
	patch.size = Vector2(0.91, 0.74)
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.mesh = patch
	shadow.material_override = surface
	shadow.position.y = 0.028
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	var sole: PlaneMesh = PlaneMesh.new()
	sole.size = Vector2(0.17, 0.29)
	for i: int in 2:
		var contact: MeshInstance3D = MeshInstance3D.new()
		contact.mesh = sole
		var ink: StandardMaterial3D = surface.duplicate() as StandardMaterial3D
		contact.material_override = ink
		sole_materials.append(ink)
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		contact.hide()
		add_child(contact)
		contact_shadows.append(contact)
