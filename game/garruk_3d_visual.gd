extends Node3D

const Motion = preload("res://game/hero_motion.gd")
const Heroes = preload("res://game/heroes.gd")
const WARRIOR_IDLE_PATH: String = "res://game/models/heroes/warrior-idle-grounded.glb"
const WARRIOR_RUN_PATH: String = "res://game/models/heroes/warrior-run-v2.glb"
const WARRIOR_RUN: StringName = &"locomotion/Run"
const WARRIOR_SWING: StringName = &"locomotion/Glaive"
const WARRIOR_RAM: StringName = &"locomotion/Ram"
const WARRIOR_DEATH_PATH: String = "res://game/models/heroes/warrior-death-grounded-v2.glb"
const FALLBACK_PATH: String = "res://art/prototype/kaykit-adventurers/Barbarian.glb"
const IDLE: StringName = &"2H_Melee_Idle"
const RUN: StringName = &"Running_A"
const SWING: StringName = &"2H_Melee_Attack_Slice"
const RAM: StringName = &"Dodge_Forward"
const DEATH: StringName = &"Death_A"
const UNUSED_PROPS: Array[String] = ["1H_Axe", "1H_Axe_Offhand", "Barbarian_Round_Shield", "Mug"]

static var warrior_idle_scene: PackedScene
static var warrior_run_animation: Animation

var animator: AnimationPlayer
var clip: StringName = &""
var warrior_model: Node3D
var warrior_idle: StringName = &""
var death_started: bool = false
var moving_rate: float = 1.0
var motion: Motion
var animating: bool = true


func _ready() -> void:
	var warrior: Node3D = _load_warrior(WARRIOR_IDLE_PATH)
	if warrior != null:
		if _setup_warrior_animation(warrior):
			warrior_model = warrior
			warrior.rotation.y = PI
			add_child(warrior)
			motion = Motion.new()
			motion.bind(warrior, animator, Heroes.Kind.GARRUK, WARRIOR_RUN, WARRIOR_SWING, WARRIOR_RAM)
			motion.dress(warrior_idle)
			_play(warrior_idle)
			return
		warrior.free()
	var fallback: PackedScene = load(FALLBACK_PATH) as PackedScene
	if fallback == null:
		return
	var model: Node3D = fallback.instantiate() as Node3D
	model.scale = Vector3.ONE * 0.76
	model.rotation.y = PI
	for prop_name: String in UNUSED_PROPS:
		var prop: Node3D = model.find_child(prop_name, true, false) as Node3D
		if prop != null:
			prop.hide()
	add_child(model)
	animator = model.get_node("AnimationPlayer") as AnimationPlayer
	animator.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR
	animator.get_animation(RUN).loop_mode = Animation.LOOP_LINEAR
	_remove_ram_root_travel()
	_play(IDLE)


func _load_warrior(path: String) -> Node3D:
	var scene: PackedScene = warrior_idle_scene if path == WARRIOR_IDLE_PATH else null
	if scene == null and ResourceLoader.exists(path, "PackedScene"):
		scene = load(path) as PackedScene
		if path == WARRIOR_IDLE_PATH:
			warrior_idle_scene = scene
	if scene != null:
		return scene.instantiate() as Node3D
	if not FileAccess.file_exists(path):
		return null
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	if document.append_from_file(path, state) != OK:
		return null
	return document.generate_scene(state, 30.0, false, false) as Node3D


func _setup_warrior_animation(warrior: Node3D) -> bool:
	var player: AnimationPlayer = _find_warrior_player(warrior)
	var idle: StringName = _find_warrior_clip(player, "Idle_12")
	if idle == &"":
		return false
	if warrior_run_animation == null:
		var run_model: Node3D = _load_warrior(WARRIOR_RUN_PATH)
		if run_model == null:
			return false
		var run_player: AnimationPlayer = _find_warrior_player(run_model)
		var run_name: StringName = _find_warrior_clip(run_player, "run_fast_10_inplace")
		if run_name != &"":
			warrior_run_animation = run_player.get_animation(run_name).duplicate() as Animation
		run_model.free()
		if warrior_run_animation == null:
			return false
		warrior_run_animation.loop_mode = Animation.LOOP_LINEAR

	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation(&"Run", warrior_run_animation)
	var skeletons: Array[Node] = warrior.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var rig: Skeleton3D = skeletons[0] as Skeleton3D
		var stance: Animation = player.get_animation(idle)
		library.add_animation(&"Glaive", _combat_clip(stance, rig, 0.38, {
			"Head": [Vector3(2, 14, -2), Vector3(-6, -23, 5), Vector3(-2, -11, 3)],
			"Hips": [Vector3(1, -4, 0), Vector3(2, 6, -2), Vector3(0, 3, -1)],
			"Spine01": [Vector3(-3, -19, 3), Vector3(9, 29, -7), Vector3(3, 13, -4)],
			"RightArm": [Vector3(-34, -18, 19), Vector3(23, 35, -24), Vector3(12, 14, -10)],
			"LeftArm": [Vector3(-24, -23, -10), Vector3(21, 20, 15), Vector3(10, 12, 6)],
			"RightForeArm": [Vector3(-16, -24, 4), Vector3(-8, 18, -12), Vector3(-5, 6, -6)],
		}))
		library.add_animation(&"Ram", _combat_clip(stance, rig, 0.26, {
			"Hips": [Vector3(8, 0, 0), Vector3(13, 0, -3), Vector3(6, 0, -2)],
			"Spine01": [Vector3(11, -8, -3), Vector3(17, -10, -5), Vector3(7, -5, -2)],
			"Head": [Vector3(-8, 4, 0), Vector3(-14, 8, 0), Vector3(-5, 3, 0)],
			"LeftArm": [Vector3(-27, -5, 16), Vector3(-45, -8, 25), Vector3(-19, -6, 11)],
			"RightArm": [Vector3(-17, 8, -13), Vector3(-28, 12, -22), Vector3(-13, 5, -8)],
			"LeftForeArm": [Vector3(-32, 1, 0), Vector3(-44, 6, -4), Vector3(-18, 2, 0)],
		}))
	if skeletons.is_empty() or player.add_animation_library(&"locomotion", library) != OK:
		return false
	player.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
	animator = player
	warrior_idle = idle
	return true


func _combat_clip(stance: Animation, rig: Skeleton3D, length: float, poses: Dictionary[String, Array]) -> Animation:
	var action: Animation = stance.duplicate() as Animation
	action.length = length
	action.loop_mode = Animation.LOOP_NONE
	for track: int in action.get_track_count():
		if action.track_get_key_count(track) == 0:
			continue
		var neutral: Variant = action.track_get_key_value(track, 0)
		for key: int in range(action.track_get_key_count(track) - 1, -1, -1):
			action.track_remove_key(track, key)
		action.track_insert_key(track, 0.0, neutral)
		var path: NodePath = action.track_get_path(track)
		if action.track_get_type(track) != Animation.TYPE_ROTATION_3D or path.get_subname_count() != 1:
			continue
		var name: String = path.get_subname(0)
		var bone: int = rig.find_bone(name)
		if bone < 0 or not poses.has(name):
			continue
		var rest: Quaternion = rig.get_bone_global_rest(bone).basis.orthonormalized().get_rotation_quaternion()
		var base: Quaternion = neutral
		var frames: Array = poses[name]
		action.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		var fractions: PackedFloat32Array = [0.105, 0.31, 0.58] if length > 0.3 else [0.17, 0.45, 0.76]
		for index: int in frames.size():
			var tilt: Vector3 = frames[index]
			var motion: Quaternion = Quaternion.from_euler(tilt * (PI / 180.0))
			action.track_insert_key(track, length * fractions[index], (base * rest.inverse() * motion * rest).normalized())
		action.track_insert_key(track, length, base)
	return action


func _find_warrior_player(model: Node3D) -> AnimationPlayer:
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	return players[0] as AnimationPlayer if not players.is_empty() else null


func _find_warrior_clip(player: AnimationPlayer, name_fragment: String) -> StringName:
	if player != null:
		for candidate: String in player.get_animation_list():
			if candidate.contains(name_fragment):
				return StringName(candidate)
	return &""


func sync_pose(moving: bool, swinging: bool, ramming: bool, fallen: bool, pace: float = 1.0, swing_started: bool = false) -> void:
	if animator == null or death_started:
		return
	if warrior_model != null:
		moving_rate = clampf(pace * 1.34, 0.67, 1.61)
		motion.moving = moving
		motion.rate = moving_rate
		if not fallen and ramming and animator.has_animation(WARRIOR_RAM):
			_play(WARRIOR_RAM, 0.26, 0.055)
		elif not fallen and swinging and animator.has_animation(WARRIOR_SWING):
			_play(WARRIOR_SWING, 0.38, 0.067, swing_started)
		elif clip not in [WARRIOR_SWING, WARRIOR_RAM] or not animator.is_playing():
			_play(WARRIOR_RUN if moving and not fallen else warrior_idle, 0.0, 0.16)
		set_animating(animating)
		return
	if fallen:
		_play(DEATH)
	elif ramming:
		_play(RAM, 0.25)
	elif swinging:
		_play(SWING, 0.34, 0.08, swing_started)
	elif clip not in [RAM, SWING] or not animator.is_playing():
		_play(RUN if moving else IDLE)


func set_animating(enabled: bool) -> void:
	animating = enabled
	if animator != null:
		animator.speed_scale = (motion.cadence if clip == WARRIOR_RUN and motion != null else 1.0) if enabled else 0.0


func play_death() -> void:
	var death_clip: StringName = DEATH
	if warrior_model != null:
		if not ResourceLoader.exists(WARRIOR_DEATH_PATH, "PackedScene"):
			return
		var death_scene: PackedScene = load(WARRIOR_DEATH_PATH) as PackedScene
		if death_scene == null:
			return
		var death_model: Node3D = death_scene.instantiate() as Node3D
		var death_animator: AnimationPlayer = _find_warrior_player(death_model)
		death_clip = _find_warrior_clip(death_animator, "Dead")
		if death_clip == &"":
			death_model.free()
			return
		death_model.transform = warrior_model.transform
		warrior_model.hide()
		add_child(death_model)
		if animator != null:
			animator.stop()
		animator = death_animator
	if animator == null or not animator.has_animation(death_clip):
		return
	death_started = true
	animator.get_animation(death_clip).loop_mode = Animation.LOOP_NONE
	animator.speed_scale = 1.0
	_play(death_clip)
	await animator.animation_finished


func _play(next_clip: StringName, duration: float = 0.0, blend: float = 0.08, restart: bool = false) -> void:
	if clip == next_clip and not restart:
		return
	var resume_run: bool = next_clip == WARRIOR_RUN and (motion.stride > 0.0 or clip in [WARRIOR_SWING, WARRIOR_RAM])
	clip = next_clip
	var speed: float = animator.get_animation(clip).length / duration if duration > 0.0 else 1.0
	animator.play(clip, blend, speed)
	if restart:
		animator.seek(0.0, true)
	elif resume_run:
		animator.seek(motion.phase, true)


func _remove_ram_root_travel() -> void:
	var ram: Animation = animator.get_animation(RAM)
	for track: int in ram.get_track_count():
		if ram.track_get_type(track) != Animation.TYPE_POSITION_3D or not str(ram.track_get_path(track)).ends_with(":root"):
			continue
		var origin: Vector3 = ram.track_get_key_value(track, 0)
		for key: int in ram.track_get_key_count(track):
			var translation: Vector3 = ram.track_get_key_value(track, key)
			ram.track_set_key_value(track, key, Vector3(origin.x, translation.y, origin.z))
		return
