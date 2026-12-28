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
var moving_rate: float = 1.0
var animating: bool = true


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
	if clips.size() != 5 or (not clip_names.is_empty() and model.find_children("*", "Skeleton3D", true, false).is_empty()):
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


func sync_pose(moving: bool, casting: bool, dashing: bool, fallen: bool, pace: float = 1.0) -> void:
	moving_rate = clampf(pace, 0.62, 1.36)
	if fallen:
		_play(DEATH, 0.0, 0.0, 0.12)
	elif dashing:
		_play(DASH, 0.28, 0.0, 0.065)
	elif casting:
		_play(CAST, 0.30 if cast_contact > 0.07 else 0.26, cast_contact, 0.085, true)
	elif active_clip not in [DASH, CAST] or not animator.is_playing():
		_play(RUN if moving else IDLE, 0.0, 0.0, 0.15 if moving else 0.17)
	set_animating(animating)


func set_animating(value: bool) -> void:
	animating = value
	animator.speed_scale = (moving_rate if active_clip == RUN else 1.0) if value else 0.0


func play_defeat() -> void:
	animator.speed_scale = 1.0
	animator.get_animation(clips[DEATH]).loop_mode = Animation.LOOP_NONE
	_play(DEATH, 1.15)
	await animator.animation_finished


func _play(clip: String, duration: float = 0.0, start_time: float = 0.0, blend: float = 0.10, restart: bool = false) -> void:
	if clip == active_clip and not restart:
		return
	active_clip = clip
	var name_in_model: StringName = clips[clip]
	var length: float = animator.get_animation(name_in_model).length
	start_time = clampf(start_time, 0.0, maxf(0.0, length - 0.001))
	var speed: float = (length - start_time) / duration if duration > 0.0 else 1.0
	animator.play(name_in_model, blend, speed)
	if start_time > 0.0 or restart:
		animator.seek(start_time, true)
