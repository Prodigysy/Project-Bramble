extends Node3D

const Motion = preload("res://game/hero_motion.gd")
const Heroes = preload("res://game/heroes.gd")
const WARRIOR: PackedScene = preload("res://art/heroes/garruk/garruk.scn")
const WARRIOR_IDLE: StringName = &"Idle"
const WARRIOR_RUN: StringName = &"Run"
const WARRIOR_SWING: StringName = &"locomotion/Glaive"
const WARRIOR_RAM: StringName = &"locomotion/Ram"
const WARRIOR_FALL: StringName = &"Fall"
const FALLBACK_PATH: String = "res://art/prototype/kaykit-adventurers/Barbarian.glb"
const IDLE: StringName = &"2H_Melee_Idle"
const RUN: StringName = &"Running_A"
const SWING: StringName = &"2H_Melee_Attack_Slice"
const RAM: StringName = &"Dodge_Forward"
const DEATH: StringName = &"Death_A"
const UNUSED_PROPS: Array[String] = ["1H_Axe", "1H_Axe_Offhand", "Barbarian_Round_Shield", "Mug"]

var animator: AnimationPlayer
var clip: StringName = &""
var warrior_model: Node3D
var death_started: bool = false
var moving_rate: float = 1.0
var motion: Motion
var animating: bool = true


func _ready() -> void:
	var warrior: Node3D = WARRIOR.instantiate() as Node3D
	if warrior != null:
		if _setup_warrior_animation(warrior):
			warrior_model = warrior
			warrior.rotation.y = PI
			add_child(warrior)
			motion = Motion.new()
			motion.bind(warrior, animator, Heroes.Kind.GARRUK, WARRIOR_RUN, WARRIOR_SWING, WARRIOR_RAM)
			motion.dress(WARRIOR_IDLE)
			_play(WARRIOR_IDLE)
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


func _setup_warrior_animation(warrior: Node3D) -> bool:
	var players: Array[Node] = warrior.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return false
	var player: AnimationPlayer = players[0] as AnimationPlayer
	for action: StringName in [WARRIOR_IDLE, WARRIOR_RUN, WARRIOR_FALL]:
		if not player.has_animation(action):
			return false
	var library: AnimationLibrary = AnimationLibrary.new()
	var skeletons: Array[Node] = warrior.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var rig: Skeleton3D = skeletons[0] as Skeleton3D
		var stance: Animation = player.get_animation(WARRIOR_IDLE)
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
	animator = player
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
			_play(WARRIOR_RUN if moving and not fallen else WARRIOR_IDLE, 0.0, 0.16)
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
	var death_clip: StringName = WARRIOR_FALL if warrior_model != null else DEATH
	if animator == null or death_started or not animator.has_animation(death_clip):
		return
	death_started = true
	if motion != null:
		motion.moving = false
		motion.stride = 0.0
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
