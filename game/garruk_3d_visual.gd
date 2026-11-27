extends Node3D

const WARRIOR_PATH: String = "res://art/heroes/garruk/warrior-animated.glb"
const WARRIOR_IDLE: StringName = &"Idle"
const WARRIOR_RUN: StringName = &"Run"
const FALLBACK_PATH: String = "res://art/prototype/kaykit-adventurers/Barbarian.glb"
const IDLE: StringName = &"2H_Melee_Idle"
const RUN: StringName = &"Running_A"
const SWING: StringName = &"2H_Melee_Attack_Slice"
const RAM: StringName = &"Dodge_Forward"
const DEATH: StringName = &"Death_A"
const UNUSED_PROPS: Array[String] = ["1H_Axe", "1H_Axe_Offhand", "Barbarian_Round_Shield", "Mug"]

var animator: AnimationPlayer
var clip: StringName = &""
var warrior_skeleton: Skeleton3D
var warrior_has_idle: bool = false


func _ready() -> void:
	var warrior: Node3D = _load_warrior()
	if warrior != null:
		warrior.rotation.y = PI
		add_child(warrior)
		_setup_warrior_animation(warrior)
		return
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


func _load_warrior() -> Node3D:
	if ResourceLoader.exists(WARRIOR_PATH, "PackedScene"):
		var scene: PackedScene = load(WARRIOR_PATH) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if not FileAccess.file_exists(WARRIOR_PATH):
		return null
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	if document.append_from_file(WARRIOR_PATH, state) != OK:
		return null
	return document.generate_scene(state, 30.0, false, false) as Node3D


func _setup_warrior_animation(warrior: Node3D) -> void:
	var players: Array[Node] = warrior.find_children("*", "AnimationPlayer", true, false)
	var skeletons: Array[Node] = warrior.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skeletons.is_empty():
		return
	var player: AnimationPlayer = players[0] as AnimationPlayer
	if not player.has_animation(WARRIOR_RUN):
		return
	animator = player
	warrior_skeleton = skeletons[0] as Skeleton3D
	animator.get_animation(WARRIOR_RUN).loop_mode = Animation.LOOP_LINEAR
	warrior_has_idle = animator.has_animation(WARRIOR_IDLE) and animator.get_animation(WARRIOR_IDLE).get_track_count() > 0
	if warrior_has_idle:
		animator.get_animation(WARRIOR_IDLE).loop_mode = Animation.LOOP_LINEAR
		_play(WARRIOR_IDLE)


func sync_pose(moving: bool, swinging: bool, ramming: bool, fallen: bool) -> void:
	if animator == null:
		return
	if warrior_skeleton != null:
		if moving and not fallen:
			_play(WARRIOR_RUN)
		elif warrior_has_idle:
			_play(WARRIOR_IDLE)
		elif clip == WARRIOR_RUN:
			animator.stop()
			warrior_skeleton.reset_bone_poses()
			clip = &""
		return
	if fallen:
		_play(DEATH)
	elif ramming:
		_play(RAM, 0.25)
	elif swinging:
		_play(SWING, 0.34)
	elif clip not in [RAM, SWING] or not animator.is_playing():
		_play(RUN if moving else IDLE)


func set_animating(enabled: bool) -> void:
	if animator != null:
		animator.speed_scale = 1.0 if enabled else 0.0


func _play(next_clip: StringName, duration: float = 0.0) -> void:
	if clip == next_clip:
		return
	clip = next_clip
	var speed: float = animator.get_animation(clip).length / duration if duration > 0.0 else 1.0
	animator.play(clip, 0.06, speed)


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
