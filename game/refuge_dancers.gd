extends Node3D

const MODELS: Array[String] = [
	"res://art/concepts/refuge-dancer/poppy-blockout-v5.glb",
	"res://art/concepts/refuge-dancer/amber-fan-fitting-v3.glb",
	"res://art/concepts/refuge-dancer/moon-bells-fitting-v3.glb",
]
const TITLES: Array[String] = ["Алый мак", "Янтарный веер", "Серебряные колокольчики"]
const DANCE: StringName = &"Dance_Turn"

var models: Dictionary[int, Node3D] = {}
var dancer_index: int = -1
var animator: AnimationPlayer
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
	if not models.has(0):
		var lead: Node3D = _load_model(0)
		if lead == null:
			return false
		animator = lead.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for node: Node in lead.find_children("*", "Skeleton3D", true, false):
			source = node as Skeleton3D
			break
		if animator == null or source == null or not animator.has_animation(DANCE):
			models.erase(0)
			lead.queue_free()
			animator = null
			source = null
			return false
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		animator.get_animation(DANCE).loop_mode = Animation.LOOP_LINEAR
		animator.play(DANCE)
		animator.advance(0.0)
	if index == dancer_index:
		return true
	var model: Node3D = models.get(index)
	if model == null:
		model = _load_model(index)
		if model == null:
			return false
	if index != 0:
		var skeleton: Skeleton3D
		for node: Node in model.find_children("*", "Skeleton3D", true, false):
			skeleton = node as Skeleton3D
			break
		if skeleton == null:
			return false
		_retarget_to(skeleton)
	else:
		target = null
	dancer_index = index
	for variant: int in models:
		models[variant].visible = variant == dancer_index
	return true


func _process(delta: float) -> void:
	if not is_visible_in_tree() or animator == null:
		return
	animator.advance(delta)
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
	if ResourceLoader.exists(path, "PackedScene"):
		var scene: PackedScene = load(path) as PackedScene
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
