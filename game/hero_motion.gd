extends SkeletonModifier3D

const Heroes = preload("res://game/heroes.gd")
const Crescent = preload("res://game/garruk_crescent.gd")
const Bracer = preload("res://game/vesper_bracer.gd")
const LOWER_BODY: Array[String] = ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
var hero: Heroes.Kind
var animator: AnimationPlayer
var run: Animation
var run_name: StringName
var attack_name: StringName
var dash_name: StringName
var tracks: Dictionary[int, int] = {}
var moving: bool = false
var rate: float = 1.0
var phase: float = 0.0
var stride: float = 0.0
var crescent: MeshInstance3D
var accessory: MeshInstance3D
var flask_released: bool = false
var palm: int
var forearm: int
var tilt: float = 0.0
var technique: bool = false
var accent: bool = false
var guard: float = 0.0
var brace: float = 0.0
var blend_out: float = 0.0
var shot_time: float = 1.0
var ready_pose: float = 0.0
var spectral: bool = false


func bind(model: Node3D, player: AnimationPlayer, kind: Heroes.Kind, jog: StringName, strike: StringName, dash: StringName) -> void:
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		queue_free()
		return
	var rig: Skeleton3D = skeletons[0] as Skeleton3D
	animator = player
	hero = kind
	run_name = jog
	attack_name = strike
	dash_name = dash
	run = animator.get_animation(jog)
	for i: int in run.get_track_count():
		var path: NodePath = run.track_get_path(i)
		if path.get_subname_count() != 1 or run.track_get_key_count(i) == 0:
			continue
		var bone: String = path.get_subname(0)
		if (bone in LOWER_BODY or (hero == Heroes.Kind.LON and bone.begins_with("Mantle"))) and rig.find_bone(bone) >= 0:
			tracks[i] = rig.find_bone(bone)
	if hero == Heroes.Kind.GARRUK and rig.find_bone("RightHand") >= 0:
		crescent = Crescent.new()
		rig.add_child(crescent)
	elif hero in [Heroes.Kind.MIRA, Heroes.Kind.VESPER]:
		var side: String = "Right" if hero == Heroes.Kind.MIRA else "Left"
		palm = rig.find_bone(side + "Hand")
		forearm = rig.find_bone(side + "ForeArm")
		if palm >= 0 and forearm >= 0:
			accessory = MeshInstance3D.new()
			accessory.mesh = preload("res://art/heroes/mira/elixir.res") if hero == Heroes.Kind.MIRA else Bracer.new().mesh()
			rig.add_child(accessory)
	rig.add_child(self)


func _process_modification() -> void:
	var rig: Skeleton3D = get_skeleton()
	if not rig.is_visible_in_tree() or not animator.is_playing():
		return
	var dt: float = minf(0.05, get_process_delta_time()) if animator.speed_scale > 0.0 else 0.0
	var clip: StringName = animator.current_animation
	var time: float = animator.current_animation_position
	var t: float = clampf(time / animator.current_animation_length, 0.0, 1.0)
	var striking: bool = clip == attack_name or (hero >= Heroes.Kind.LON and clip == &"Return")
	var layered: bool = striking or (clip == dash_name and hero == Heroes.Kind.GARRUK) or (clip == &"Recall" and hero == Heroes.Kind.LON)
	if clip == run_name:
		phase = time
	elif layered and moving:
		phase = fposmod(phase + dt * rate, run.length)
	stride = move_toward(stride, 1.0 if moving and (layered or clip == run_name) else 0.0, dt * 10.0)
	if layered:
		blend_out = 1.0
	elif clip == run_name:
		blend_out = move_toward(blend_out, 0.0, dt * 6.0)
	else:
		blend_out = 0.0
	if stride * blend_out > 0.0:
		_layer_stride(rig, stride * blend_out)
	if hero >= Heroes.Kind.LON:
		return
	brace = move_toward(brace, guard if not striking and clip != dash_name else 0.0, dt * 8.0)
	if brace > 0.0:
		_twist(rig, "Spine01", Vector3(6.0, -13.0, 3.0) * brace)
		_twist(rig, "Head", Vector3(-3.0, 8.0, -2.0) * brace)
		_reach(rig, "Left", Vector3(0.24, -0.29, 1.0), 0.51 * brace)
	if clip == dash_name and hero != Heroes.Kind.GARRUK:
		var drive: float = sin(PI * t)
		var side: float = -1.0 if hero == Heroes.Kind.VESPER else 1.0
		_twist(rig, "Spine01", Vector3(14.0, side * 13.0, -7.0 * side) * drive)
		_twist(rig, "Head", Vector3(-8.0, -7.0 * side, 2.0 * side) * drive)
		_reach(rig, "Right" if side < 0.0 else "Left", Vector3(0.5 * side, -0.36, -1.0), 0.56 * drive)
	elif clip == run_name and hero == Heroes.Kind.GARRUK:
		_reach(rig, "Right", Vector3(-0.49, -0.83, 0.41), 0.52 * stride)
	if hero == Heroes.Kind.VESPER and accessory != null:
		_sync_bracer(rig, dt, clip != dash_name and not clip.to_lower().contains("death"))
	if striking:
		var pull: float = sin(PI * smoothstep(0.0, 0.39, t))
		var follow: float = sin(PI * smoothstep(0.22, 1.0, t))
		if hero == Heroes.Kind.MIRA:
			var high: float = 1.0 if technique else (0.44 if accent else 0.0)
			_twist(rig, "Spine01", Vector3((-5.0 - 4.0 * high) * pull + 10.0 * follow, -14.0 * pull + 18.0 * follow, 6.0 * pull - 3.0 * follow))
			_twist(rig, "Head", Vector3(3.0 * pull - 5.0 * follow, 7.0 * pull - 9.0 * follow, 0.0))
			_reach(rig, "Right", Vector3(-0.27, 0.73 + high * 0.41, 0.46), pull * 0.48)
			_reach(rig, "Right", Vector3(-0.15, 0.18 + 0.17 * high - t * 0.27, 1.0), follow * 0.69)
			_reach(rig, "Left", Vector3(0.80, -0.64, -0.27), follow * 0.32)
		else:
			var reap: float = sin(PI * smoothstep(0.26, 0.92, t)) if technique else 0.0
			var weight: float = sin(PI * smoothstep(0.10, 0.87, t)) if accent else 0.0
			_twist(rig, "Spine01", Vector3(6.0 * weight - 5.0 * reap, 7.0 * reap, -3.0 * weight))
			_reach(rig, "Right", Vector3(0.65 - 0.28 * reap, -0.42 - 0.20 * weight, 1.0 - 0.34 * reap), 0.78 * sin(PI * sqrt(t)))
	if accessory != null and hero == Heroes.Kind.MIRA:
		accessory.visible = (not striking or not flask_released or t > 0.92) and clip != dash_name and not clip.to_lower().contains("death")
		if accessory.visible:
			var wrist: Transform3D = rig.get_bone_global_pose(palm)
			var unit: float = 1.0 / rig.global_transform.basis.get_scale().x
			var axis: Vector3 = rig.get_bone_global_pose(forearm).origin.direction_to(wrist.origin)
			var grip: Vector3 = wrist.origin + axis * 0.064 * unit
			var basis: Basis = Basis(Vector3.RIGHT, -0.22 + axis.z * 0.52)
			accessory.transform = Transform3D(basis.scaled(Vector3.ONE * unit * 0.205), grip - basis.y * unit * 0.055)
	if crescent != null and crescent.visible:
		_sync_crescent(rig, t, striking, clip == dash_name, dt)


func cast_point() -> Vector3:
	return accessory.to_global(Vector3(0, 0.085, 0.14))


func _sync_bracer(rig: Skeleton3D, dt: float, active: bool) -> void:
	shot_time = minf(1.0, shot_time + dt)
	var aim: float = 1.0 - smoothstep(0.20, 0.43, shot_time) if active else 0.0
	if spectral:
		aim = 1.0
	ready_pose = move_toward(ready_pose, aim, dt * 15.0)
	var recoil: float = sin(PI * smoothstep(0.083, 0.203, shot_time)) * ready_pose
	if ready_pose > 0.0:
		_twist(rig, "Spine01", Vector3(4.0 - 8.0 * recoil, -17.0, -3.0) * ready_pose)
		_twist(rig, "Head", Vector3(-3.0, 15.0, 2.0) * ready_pose)
		_guide(rig, rig.find_bone("LeftArm"), forearm, Vector3(0.11, -0.34 - recoil * 0.33, 1.0), ready_pose)
		_guide(rig, forearm, palm, Vector3(-0.12, 0.035 + recoil * 0.24, 1.0), ready_pose)
		_guide(rig, rig.find_bone("RightArm"), rig.find_bone("RightForeArm"), Vector3(0.21, -0.75, 0.71), ready_pose * 0.9)
		_guide(rig, rig.find_bone("RightForeArm"), rig.find_bone("RightHand"), Vector3(0.9, 0.55, 0.4), ready_pose * 0.92)
	var wrist: Vector3 = rig.get_bone_global_pose(palm).origin
	var forward: Vector3 = rig.get_bone_global_pose(forearm).origin.direction_to(wrist)
	var outside: Vector3 = Vector3.RIGHT.lerp(Vector3.UP, 0.18 + ready_pose * 0.82)
	var lateral: Vector3 = outside.cross(forward)
	if lateral.length_squared() < 0.0001:
		lateral = Vector3.BACK.cross(forward)
	lateral = lateral.normalized()
	var frame: Basis = Basis(lateral, forward.cross(lateral), forward)
	accessory.transform = Transform3D(frame.scaled(Vector3.ONE / rig.global_basis.get_scale().x), wrist)


func _guide(rig: Skeleton3D, start: int, end: int, target: Vector3, weight: float) -> void:
	if start < 0 or end < 0:
		return
	var pose: Transform3D = rig.get_bone_global_pose(start)
	var from: Vector3 = pose.origin.direction_to(rig.get_bone_global_pose(end).origin)
	pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(from, target.normalized()), weight)) * pose.basis
	rig.set_bone_global_pose(start, pose)


func _layer_stride(rig: Skeleton3D, amount: float) -> void:
	for track: int in tracks:
		var bone: int = tracks[track]
		match run.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				rig.set_bone_pose_position(bone, rig.get_bone_pose_position(bone).lerp(run.position_track_interpolate(track, phase), amount))
			Animation.TYPE_ROTATION_3D:
				var weight: float = amount * 0.82 if rig.get_bone_name(bone) == &"Hips" else amount
				rig.set_bone_pose_rotation(bone, rig.get_bone_pose_rotation(bone).slerp(run.rotation_track_interpolate(track, phase), weight))


func _twist(rig: Skeleton3D, bone: StringName, degrees: Vector3) -> void:
	var index: int = rig.find_bone(bone)
	if index < 0:
		return
	var pose: Transform3D = rig.get_bone_global_pose(index)
	pose.basis = Basis.from_euler(degrees * (PI / 180.0)) * pose.basis
	rig.set_bone_global_pose(index, pose)


func _reach(rig: Skeleton3D, side: String, axis: Vector3, weight: float) -> void:
	var hand: int = rig.find_bone(side + "Hand")
	var arm: int = rig.find_bone(side + "Arm")
	if hand < 0 or arm < 0:
		return
	var pose: Transform3D = rig.get_bone_global_pose(arm)
	var from: Vector3 = pose.origin.direction_to(rig.get_bone_global_pose(hand).origin)
	pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(from, axis.normalized()), weight)) * pose.basis
	rig.set_bone_global_pose(arm, pose)


func _sync_crescent(rig: Skeleton3D, t: float, striking: bool, rushing: bool, dt: float) -> void:
	var hand: Vector3 = rig.get_bone_global_pose(rig.find_bone("RightHand")).origin
	var elbow: Vector3 = rig.get_bone_global_pose(rig.find_bone("RightForeArm")).origin
	var unit: float = 1.0 / rig.global_transform.basis.get_scale().x
	var grip: Vector3 = hand + elbow.direction_to(hand) * 0.074 * unit
	tilt = move_toward(tilt, 1.0 if rushing else stride * 0.48, dt * 7.0)
	var pitch: float = 0.49 + tilt * 1.00 + brace * 0.47 + 0.056 * sin(TAU * phase / run.length)
	var yaw: float = -0.88 + tilt * 0.76 + 0.38 * brace
	if striking:
		var cut: float = smoothstep(0.0, 0.92, t)
		var recover: float = smoothstep(0.57, 1.0, t)
		yaw = lerpf(yaw, lerpf(-1.22, 1.16, smoothstep(0.02, 0.48, t)), smoothstep(0.0, 0.085, t) * (1.0 - recover))
		pitch = lerpf(pitch, 1.33 + cut * 0.47, smoothstep(0.0, 0.19, t) * (1.0 - recover))
		if technique:
			yaw -= 0.35 * sin(PI * smoothstep(0.4, 0.96, t))
		if accent:
			pitch += 0.14 * sin(PI * t)
	var orientation: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, 0.63)
	var size: float = unit * 1.07
	crescent.transform = Transform3D(orientation.scaled(Vector3.ONE * size), grip - orientation.y * 0.758 * size)
