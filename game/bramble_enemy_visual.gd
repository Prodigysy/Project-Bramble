extends Node3D

const ImpactPivot = preload("res://game/impact_pivot.gd")

const IDLE: StringName = &"idle"
const CHARGE: StringName = &"charge"
const BRAKE: StringName = &"charge_brake"
const GREENHOUSE_WARD: Shader = preload("res://game/greenhouse_ward.gdshader")

var recoil: ImpactPivot = ImpactPivot.new()
var animator: AnimationPlayer
var figure: Node3D
var figure_scale: float
var meshes: Array[MeshInstance3D] = []
var motion_clip: StringName
var attack_clip: StringName
var contact_time: float
var active_clip: StringName
var last_bite: int
var planted: bool = false
var overlay_material: Material
var greenhouse_mark: MeshInstance3D
var greenhouse_material: ShaderMaterial


func setup(scene: PackedScene, model_scale: float, movement: StringName, attack: StringName, contact: float) -> bool:
	var model: Node3D = scene.instantiate() as Node3D
	if model == null:
		return false
	add_child(recoil)
	recoil.add_child(model)
	figure = model
	figure_scale = model_scale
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
	recoil.clear()
	position = spot
	show()
	last_bite = 0
	planted = false
	figure.position = Vector3.ZERO
	active_clip = &""
	figure.scale = Vector3.ONE * figure_scale
	if greenhouse_mark != null:
		greenhouse_mark.hide()
	_play(IDLE)
	var length: float = animator.get_animation(IDLE).length
	animator.seek(randf() * length, true)


func collapse() -> void:
	animator.pause()
	set_overlay(null)
	if greenhouse_mark != null:
		greenhouse_mark.hide()


func release() -> void:
	recoil.clear()
	hide()
	animator.stop()


func sync_pose(spot: Vector3, facing: Vector2, windup: float, charge_left: float, bite: int, moving_with_parent: bool = false, delta: float = 0.0) -> void:
	var moving: bool = moving_with_parent or position.distance_squared_to(spot) > 0.000004
	position = spot
	if facing != Vector2.ZERO and (charge_left > 0.0 or active_clip not in [CHARGE, BRAKE]):
		var goal: float = atan2(facing.x, facing.y)
		var rate: float = 7.5 if attack_clip == &"sweep" else 12.0
		if not planted or charge_left > 0.0 or delta <= 0.0 or last_bite != bite:
			rotation.y = goal
		else:
			var heading: float = lerp_angle(rotation.y, goal, 1.0 - exp(-delta * rate))
			rotation.y = rotate_toward(rotation.y, heading, delta * rate)
		planted = true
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
	if attack_clip == &"bite" and not moving_with_parent:
		var weight: float = 0.0
		if is_attacking():
			var recovery: float = animator.current_animation_position - contact_time
			weight = 1.0 - smoothstep(0.0, 0.185, recovery)
		figure.position.z = lerpf(figure.position.z, 0.104 * weight, 1.0 - exp(-delta * 32.0))


func is_attacking() -> bool:
	return active_clip == attack_clip and animator.is_playing()


func sync_greenhouse(emergence: float, ward: float, impact: float, clock: float) -> void:
	if greenhouse_mark == null:
		greenhouse_mark = MeshInstance3D.new()
		greenhouse_mark.name = "GreenhouseWard"
		var floor: PlaneMesh = PlaneMesh.new()
		floor.size = Vector2.ONE * (2.24 if attack_clip == &"guard_pulse" else 1.65)
		greenhouse_mark.mesh = floor
		greenhouse_mark.position.y = 0.02
		greenhouse_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		greenhouse_material = ShaderMaterial.new()
		greenhouse_material.shader = GREENHOUSE_WARD
		greenhouse_mark.material_override = greenhouse_material
		add_child(greenhouse_mark)
	var growth: float = smoothstep(0.0, 0.86, emergence)
	if emergence < 1.0 or not figure.scale.is_equal_approx(Vector3.ONE * figure_scale):
		var width: float = lerpf(0.76, 1.0, growth)
		figure.scale = Vector3(width, lerpf(0.28, 1.0, growth), width) * figure_scale
	greenhouse_mark.visible = emergence < 1.0 or ward > 0.0 or impact > 0.0
	if greenhouse_mark.visible:
		greenhouse_mark.global_rotation = Vector3.ZERO
		greenhouse_material.set_shader_parameter("emergence", emergence)
		greenhouse_material.set_shader_parameter("ward", ward)
		greenhouse_material.set_shader_parameter("impact", impact)
		greenhouse_material.set_shader_parameter("clock", clock)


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
	var blend: float = 0.06 if clip == attack_clip or clip == CHARGE else 0.108
	animator.play(clip, blend, speed)
