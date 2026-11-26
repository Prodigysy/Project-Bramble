extends Node3D

const IDLE: String = "female_idle"
const RUN: String = "female_run"
const CAST: String = "female_punch"
const DASH: String = "female_runningjump"
const DEATH: String = "female_death"

var animator: AnimationPlayer
var clips: Dictionary[String, StringName] = {}
var active_clip: String = ""


func load_model(path: String) -> bool:
	var model: Node3D
	if ResourceLoader.exists(path, "PackedScene"):
		var scene: PackedScene = load(path) as PackedScene
		if scene != null:
			model = scene.instantiate() as Node3D
	if model == null:
		var document: GLTFDocument = GLTFDocument.new()
		var state: GLTFState = GLTFState.new()
		if document.append_from_file(path, state) == OK:
			model = document.generate_scene(state) as Node3D
	if model == null:
		return false
	for candidate: Node in model.find_children("*", "AnimationPlayer", true, false):
		animator = candidate as AnimationPlayer
		break
	if animator == null:
		model.free()
		return false
	for imported_name: String in animator.get_animation_list():
		var normalized: String = imported_name.to_lower()
		for suffix: String in [IDLE, RUN, CAST, DASH, DEATH]:
			if normalized.ends_with(suffix):
				clips[suffix] = StringName(imported_name)
	if clips.size() != 5:
		animator = null
		model.free()
		return false
	model.scale = Vector3.ONE * 0.36
	model.rotation.y = PI
	add_child(model)
	animator.get_animation(clips[IDLE]).loop_mode = Animation.LOOP_LINEAR
	animator.get_animation(clips[RUN]).loop_mode = Animation.LOOP_LINEAR
	_play(IDLE)
	return true


func sync_pose(moving: bool, casting: bool, dashing: bool, fallen: bool) -> void:
	if fallen:
		_play(DEATH)
	elif dashing:
		_play(DASH, 0.27)
	elif casting:
		_play(CAST, 0.33)
	elif active_clip not in [DASH, CAST] or not animator.is_playing():
		_play(RUN if moving else IDLE)


func set_animating(value: bool) -> void:
	animator.speed_scale = 1.0 if value else 0.0


func _play(clip: String, duration: float = 0.0) -> void:
	if clip == active_clip:
		return
	active_clip = clip
	var name_in_model: StringName = clips[clip]
	var speed: float = animator.get_animation(name_in_model).length / duration if duration > 0.0 else 1.0
	animator.play(name_in_model, 0.06, speed)
