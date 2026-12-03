extends Node3D

const IDLE: String = "female_idle"
const RUN: String = "female_run"
const CAST: String = "female_punch"
const DASH: String = "female_runningjump"
const DEATH: String = "female_death"

static var model_scenes: Dictionary[String, PackedScene] = {}

var animator: AnimationPlayer
var clips: Dictionary[String, StringName] = {}
var active_clip: String = ""
var cast_contact: float = 0.0


func load_model(path: String, clip_names: Dictionary[String, String] = {}, model_scale: float = 0.36, release_frame: float = 0.0) -> bool:
	clips.clear()
	var model: Node3D
	var scene: PackedScene = model_scenes.get(path)
	if scene == null and ResourceLoader.exists(path, "PackedScene"):
		scene = load(path) as PackedScene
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
			var expected_name: String = clip_names.get(suffix, suffix)
			if normalized.ends_with(expected_name):
				clips[suffix] = StringName(imported_name)
	if clips.size() != 5:
		animator = null
		model.free()
		return false
	if scene != null:
		model_scenes[path] = scene
	model.scale = Vector3.ONE * model_scale
	cast_contact = release_frame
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
		_play(CAST, 0.33, cast_contact)
	elif active_clip not in [DASH, CAST] or not animator.is_playing():
		_play(RUN if moving else IDLE)


func set_animating(value: bool) -> void:
	animator.speed_scale = 1.0 if value else 0.0


func play_defeat() -> void:
	animator.speed_scale = 1.0
	animator.get_animation(clips[DEATH]).loop_mode = Animation.LOOP_NONE
	_play(DEATH, 1.15)
	await animator.animation_finished


func _play(clip: String, duration: float = 0.0, start_time: float = 0.0) -> void:
	if clip == active_clip:
		return
	active_clip = clip
	var name_in_model: StringName = clips[clip]
	var length: float = animator.get_animation(name_in_model).length
	var speed: float = (length - start_time) / duration if duration > 0.0 else 1.0
	animator.play(name_in_model, 0.025 if start_time > 0.0 else 0.06, speed)
	if start_time > 0.0:
		animator.seek(start_time, true)
