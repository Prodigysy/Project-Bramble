extends Node3D

const Regalia = preload("res://game/vesper_regalia.gd")
const Motion = preload("res://game/hero_motion.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const Heroes = preload("res://game/heroes.gd")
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
var motion: Motion
var animating: bool = true


func load_model(path: String, clip_names: Dictionary[String, String] = {}, model_scale: float = 0.36, release_frame: float = 0.0) -> bool:
	clips.clear()
	var model: Node3D
	var scene: PackedScene = model_scenes.get(path)
	if scene == null and path.ends_with("/vesper.glb") and ResourceLoader.exists(path, "PackedScene"):
		scene = load(path) as PackedScene
	if scene == null:
		scene = FittedModel.scene_for(path, path.get_basename() + ".scn")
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
	if not clip_names.is_empty():
		motion = Motion.new()
		var kind: Heroes.Kind = Heroes.Kind.MIRA if path.ends_with("mira.glb") else Heroes.Kind.VESPER
		motion.bind(model, animator, kind, clips[RUN], clips[CAST], clips[DASH])
		if kind == Heroes.Kind.MIRA:
			motion.dress(clips[IDLE])
		if path.ends_with("/vesper.glb"):
			var regalia: Regalia = Regalia.new()
			if not regalia.fit(motion):
				regalia.free()
	_play(IDLE)
	return true


func sync_pose(moving: bool, casting: bool, dashing: bool, fallen: bool, pace: float = 1.0) -> void:
	var mira: bool = motion != null and motion.hero == Heroes.Kind.MIRA
	var cadence: float = 1.62 if mira else 1.16
	moving_rate = clampf(pace * cadence, 0.68, cadence * 1.26)
	var leap: bool = mira and dashing and not fallen and motion.steering != null
	if motion != null:
		motion.moving = moving
		motion.leaping = leap
		motion.rate = moving_rate
	if fallen:
		_play(DEATH, 0.0, 0.0, 0.12)
	elif leap:
		_play(RUN, 0.0, 0.0, 0.08)
	elif dashing:
		_play(DASH, 0.28, 0.0, 0.065)
	elif motion != null and motion.hero == Heroes.Kind.VESPER and motion.accessory != null:
		if casting:
			motion.shot_time = 0.0
		if active_clip != DASH or not animator.is_playing() or casting:
			_play(RUN if moving else IDLE, 0.0, 0.0, 0.13)
	elif casting:
		if motion != null:
			motion.flask_released = false
		_play(CAST, 0.39 if cast_contact > 0.07 else 0.28, cast_contact * 0.36, 0.086, true)
	elif active_clip not in [DASH, CAST] or not animator.is_playing():
		_play(RUN if moving else IDLE, 0.0, 0.0, 0.15 if moving else 0.17)
	set_animating(animating)


func set_animating(value: bool) -> void:
	animating = value
	animator.speed_scale = (motion.cadence if active_clip == RUN and motion != null else 1.0) if value else 0.0


func play_defeat() -> void:
	animator.speed_scale = 1.0
	animator.get_animation(clips[DEATH]).loop_mode = Animation.LOOP_NONE
	_play(DEATH, 1.15)
	await animator.animation_finished


func _play(clip: String, duration: float = 0.0, start_time: float = 0.0, blend: float = 0.10, restart: bool = false) -> void:
	if clip == active_clip and not restart:
		return
	var resume_run: bool = clip == RUN and motion != null and (motion.stride > 0.0 or active_clip in [CAST, DASH])
	active_clip = clip
	var name_in_model: StringName = clips[clip]
	var length: float = animator.get_animation(name_in_model).length
	start_time = clampf(start_time, 0.0, maxf(0.0, length - 0.001))
	var speed: float = (length - start_time) / duration if duration > 0.0 else 1.0
	animator.play(name_in_model, blend, speed)
	if resume_run:
		animator.seek(motion.phase, true)
	elif start_time > 0.0 or restart:
		animator.seek(start_time, true)
