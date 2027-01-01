extends Node3D

const Heroes = preload("res://game/heroes.gd")
const Motion = preload("res://game/hero_motion.gd")
const Ribbon = preload("res://game/witness_ribbon.gd")
const PATHS: Dictionary[Heroes.Kind, String] = {
	Heroes.Kind.LON: "res://art/heroes/lon/lon.scn",
	Heroes.Kind.SWORDSMAN: "res://art/heroes/swordsman/swordsman.scn",
	Heroes.Kind.ASSASSIN: "res://art/heroes/assassin/assassin.scn",
}
const LYNX: String = "res://art/heroes/lon/lynx.scn"

var kind: Heroes.Kind
var animator: AnimationPlayer
var motion: Motion
var rig: Skeleton3D
var shade: ShaderMaterial = ShaderMaterial.new()
var feet: PackedInt32Array = []
var right: Ribbon
var left: Ribbon
var echo: Node3D
var echo_animator: AnimationPlayer
var echo_material: ShaderMaterial
var current: StringName
var previous_bite: float = 0.0
var serial: int = -1
var fallen: bool = false
var dashing: bool = false
var calling: bool = false
var animal: bool = false


func setup(hero: Heroes.Kind, peaceful: bool = false, pet: bool = false) -> void:
	kind = hero
	animal = pet
	var scene: PackedScene = load(LYNX if pet else PATHS[hero]) as PackedScene
	var model: Node3D = scene.instantiate() as Node3D
	model.rotation.y = PI
	model.scale = Vector3.ONE * (0.90 if animal else 0.88)
	add_child(model)
	animator = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	rig = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_setup_shadow()
	if not pet:
		var pose: Motion.Idle = Motion.Idle.new()
		pose.fit(rig, animator, kind, &"Idle")
	if peaceful:
		for piece: Node in model.find_children("Insignia*", "MeshInstance3D", true, false):
			(piece as MeshInstance3D).hide()
	elif not pet:
		motion = Motion.new()
		motion.bind(model, animator, hero, &"Run", &"Strike", &"Dash")
		if model.has_meta(&"edge_right"):
			right = Ribbon.new()
			add_child(right)
			right.setup(motion.get_skeleton(), &"RightHand", model.get_meta(&"edge_right"), kind == Heroes.Kind.ASSASSIN)
		if model.has_meta(&"edge_left"):
			left = Ribbon.new()
			add_child(left)
			left.setup(motion.get_skeleton(), &"LeftHand", model.get_meta(&"edge_left"), true)
		if hero == Heroes.Kind.ASSASSIN:
			_setup_echo(scene)
	_play(&"Rest" if peaceful and not pet else &"Idle", 0.0)
	animator.seek(fmod(float(kind) * 0.93, animator.current_animation_length), true)


func _setup_shadow() -> void:
	var contact: MeshInstance3D = MeshInstance3D.new()
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(1.94, 2.20)
	contact.mesh = floor_mesh
	contact.position.y = 0.054
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.shader = preload("res://game/witness_contact.gdshader")
	shade.set_shader_parameter(&"animal", animal)
	contact.material_override = shade
	add_child(contact)
	var names: PackedStringArray = ["FrontLPaw", "FrontRPaw", "BackLPaw", "BackRPaw"] if animal else ["LeftToeBase", "RightToeBase"]
	for bone: String in names:
		feet.append(rig.find_bone(bone))
	rig.skeleton_updated.connect(_place_shadow)


func _place_shadow() -> void:
	if not is_visible_in_tree() or not can_process():
		return
	var frame: Transform3D = global_transform.affine_inverse() * rig.global_transform
	shade.set_shader_parameter(&"front_left", frame * rig.get_bone_global_pose(feet[0]).origin)
	shade.set_shader_parameter(&"front_right", frame * rig.get_bone_global_pose(feet[1]).origin)
	if animal:
		shade.set_shader_parameter(&"hind_left", frame * rig.get_bone_global_pose(feet[2]).origin)
		shade.set_shader_parameter(&"hind_right", frame * rig.get_bone_global_pose(feet[3]).origin)


func _setup_echo(scene: PackedScene) -> void:
	echo = scene.instantiate() as Node3D
	add_child(echo)
	echo.top_level = true
	echo.scale = Vector3.ONE * 0.88
	echo.hide()
	echo_material = ShaderMaterial.new()
	echo_material.shader = preload("res://game/skill_shade.gdshader")
	for node: Node in echo.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		part.material_override = echo_material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	echo_animator = echo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	echo_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func sync_echo(at: Vector3, direction: Vector2, remaining: float, strike: bool) -> void:
	echo.visible = remaining > 0.0 and not fallen
	if not echo.visible:
		return
	var t: float = 1.0 - remaining / 0.38
	var clip: StringName = &"Return" if strike else &"Dash"
	if echo_animator.assigned_animation != clip:
		echo_animator.play(clip)
	echo_animator.seek(t * echo_animator.current_animation_length, true)
	echo.global_position = at + Vector3(direction.x, 0, direction.y) * (0.18 * t)
	echo.rotation.y = atan2(direction.x, direction.y)
	echo_material.set_shader_parameter(&"elapsed", t)
	echo_material.set_shader_parameter(&"opacity", (1.0 - smoothstep(0.27, 1.0, t)) * (0.64 if strike else 0.42))
	echo_material.set_shader_parameter(&"pulse", sin(t * PI) * (0.66 if strike else 0.18))


func _play(clip: StringName, blend: float, restart: bool = false) -> void:
	if current == clip and not restart:
		return
	var resume_run: bool = clip == &"Run" and motion != null and (motion.stride > 0.0 or current == &"Dash")
	current = clip
	animator.play(clip, blend)
	if restart:
		animator.seek(0.0, true)
	elif resume_run:
		animator.seek(motion.phase, true)


func sync_pose(moving: bool, attack: int, winding: bool, dash: bool, ready: bool, charged: bool, pace: float, recall: bool) -> void:
	if fallen:
		return
	motion.moving = moving
	motion.rate = clampf(pace * (1.39 if kind == Heroes.Kind.ASSASSIN else 1.22), 0.72, 1.64)
	var strike: bool = attack != serial and winding
	serial = attack
	if not recall:
		calling = false
	if dash:
		_play(&"Dash", 0.046, not dashing)
		animator.speed_scale = 1.34
	elif strike:
		_play(&"Strike" if attack % 2 == 1 else &"Return", 0.072, true)
		animator.speed_scale = 5.0 / 3.0 if charged else 1.0
	elif recall and not calling and not winding and (current not in [&"Strike", &"Return"] or not animator.is_playing()):
		calling = true
		_play(&"Recall", 0.1)
		animator.speed_scale = 1.18
	elif current not in [&"Strike", &"Return", &"Recall"] or not animator.is_playing():
		_play(&"Run" if moving else (&"Ready" if ready else &"Idle"), 0.12)
		animator.speed_scale = motion.cadence if moving else 1.0
	if right != null:
		var phase: float = animator.current_animation_position
		var sweeping: bool = current in [&"Strike", &"Return"] and animator.is_playing()
		if left != null:
			right.active = sweeping and current == &"Strike" and phase >= 0.035 and phase < 0.226
			left.active = sweeping and current == &"Return" and phase >= 0.035 and phase < 0.226
		else:
			right.active = (sweeping and phase >= 0.067 and phase < 0.31) or (dash and charged)
	dashing = dash


func sync_room(moving: bool) -> void:
	_play(&"Run" if moving else &"Rest", 0.19)
	animator.speed_scale = 1.16 if moving else 1.0


func cast_point() -> Vector3:
	var side: String = "Left" if current == &"Return" else "Right"
	var hand: Vector3 = rig.get_bone_global_pose(rig.find_bone(side + "Hand")).origin
	var arm: Vector3 = rig.get_bone_global_pose(rig.find_bone(side + "ForeArm")).origin
	return rig.to_global(hand + arm.direction_to(hand) * 0.087)


func sync_pet(at: Vector3, direction: Vector2, speed: float, bite: float, delta: float) -> void:
	position = at
	if not direction.is_zero_approx():
		rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.y), 16.0 * delta)
	if bite > previous_bite:
		_play(&"Bite", 0.05, true)
		animator.speed_scale = 1.14
	elif current != &"Bite" or not animator.is_playing() or (speed > 145.0 and animator.current_animation_position >= animator.current_animation_length * 0.62):
		var sprint: bool = speed > (112.0 if current == &"Run" else 131.0)
		var next: StringName = &"Run" if sprint else (&"Walk" if speed > 4.0 else &"Idle")
		var changing_gait: bool = current != next and current in [&"Walk", &"Run"] and next in [&"Walk", &"Run"]
		var cycle: float = animator.current_animation_position / animator.current_animation_length if changing_gait else 0.0
		_play(next, 0.11)
		if changing_gait:
			animator.seek(cycle * animator.current_animation_length, true)
		var rate: float = 1.0
		if sprint:
			rate = clampf(speed / 248.0, 0.85, 1.72)
		elif current == &"Walk":
			rate = clampf(speed / 92.0, 0.54, 1.38)
		animator.speed_scale = move_toward(animator.speed_scale, rate, delta * 5.0)
	previous_bite = bite


func play_defeat() -> void:
	fallen = true
	motion.moving = false
	if right != null:
		right.active = false
	if left != null:
		left.active = false
	if echo != null:
		echo.hide()
	process_mode = Node.PROCESS_MODE_INHERIT
	_play(&"Fall", 0.09)
	animator.speed_scale = 1.0
	await animator.animation_finished
