extends Node3D

const IDLE: StringName = &"idle"
const CHARGE: StringName = &"charge"
const BRAKE: StringName = &"charge_brake"

var animator: AnimationPlayer
var meshes: Array[MeshInstance3D] = []
var motion_clip: StringName
var attack_clip: StringName
var contact_time: float
var active_clip: StringName
var last_bite: int
var overlay_material: Material


func setup(scene: PackedScene, model_scale: float, movement: StringName, attack: StringName, contact: float) -> bool:
	var model: Node3D = scene.instantiate() as Node3D
	if model == null:
		return false
	add_child(model)
	model.scale = Vector3.ONE * model_scale
	motion_clip = movement
	attack_clip = attack
	contact_time = contact
	animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animator == null:
		return false
	var clips: Array[StringName] = [IDLE, motion_clip, attack_clip]
	if attack_clip == &"charge_windup":
		clips.append_array([CHARGE, BRAKE])
	for clip: StringName in clips:
		if not animator.has_animation(clip):
			return false
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		meshes.append(mesh)
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip: StringName in [IDLE, motion_clip]:
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return true


func spawn_at(spot: Vector3) -> void:
	position = spot
	show()
	last_bite = 0
	active_clip = &""
	_play(IDLE)
	var length: float = animator.get_animation(IDLE).length
	animator.seek(randf() * length, true)


func release() -> void:
	hide()
	animator.stop()


func sync_pose(spot: Vector3, facing: Vector2, windup: float, charge_left: float, bite: int, moving_with_parent: bool = false) -> void:
	var moving: bool = moving_with_parent or position.distance_squared_to(spot) > 0.000004
	position = spot
	if facing != Vector2.ZERO and (charge_left > 0.0 or active_clip not in [CHARGE, BRAKE]):
		rotation.y = atan2(facing.x, facing.y)
	if charge_left > 0.0:
		_play(CHARGE, animator.get_animation(CHARGE).length / charge_left)
	elif active_clip == CHARGE:
		_play(BRAKE)
	elif windup > 0.0:
		_play(attack_clip, contact_time / windup)
	elif bite != last_bite:
		last_bite = bite
		active_clip = &""
		_play(attack_clip)
		animator.seek(contact_time, true)
	elif active_clip in [IDLE, motion_clip] or not animator.is_playing():
		_play(motion_clip if moving else IDLE)


func is_attacking() -> bool:
	return active_clip == attack_clip and animator.is_playing()


func set_overlay(material: Material) -> void:
	if material == overlay_material:
		return
	overlay_material = material
	for mesh: MeshInstance3D in meshes:
		mesh.material_overlay = material


func _play(clip: StringName, speed: float = 1.0) -> void:
	if clip == active_clip:
		return
	active_clip = clip
	animator.play(clip, 0.06, speed)
