extends SkeletonModifier3D

const Idle = preload("res://game/hero_idle.gd")
const Gestures = preload("res://game/hero_gestures.gd")
const Footwork = preload("res://game/hero_footwork.gd")
const Steering = preload("res://game/hero_steering.gd")
const Heroes = preload("res://game/heroes.gd")
const Crescent = preload("res://game/garruk_crescent.gd")
const Bracer = preload("res://game/vesper_bracer.gd")
const LOWER_BODY: Array[String] = ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
var feet: Footwork = Footwork.new()
var gestures: Gestures
var steering: Steering
var hero: Heroes.Kind
var animator: AnimationPlayer
var run: Animation
var run_name: StringName
var attack_name: StringName
var dash_name: StringName
var tracks: Dictionary[int, int] = {}
var moving: bool = false
var rate: float = 1.0
var cadence: float = 1.0
var phase: float = 0.0
var stride: float = 0.0
var crescent: Crescent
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
var motion_frame: int = -1
var leaping: bool = false
var flight: float = 0.0
var landing: float = 0.0
var drawing_bolt: bool = false
var rest_time: float = 0.0
var rest_weight: float = 0.0


func bind(model: Node3D, player: AnimationPlayer, kind: Heroes.Kind, jog: StringName, strike: StringName, dash: StringName) -> void:
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		queue_free()
		return
	var rig: Skeleton3D = skeletons[0] as Skeleton3D
	animator = player
	hero = kind
	feet.bind(rig, kind)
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
		var body: MeshInstance3D = rig.find_child("char1", true, false) as MeshInstance3D
		if body != null:
			var gorget: MeshInstance3D = MeshInstance3D.new()
			gorget.mesh = preload("res://art/heroes/garruk/gorget.res")
			gorget.skin = body.skin
			gorget.skeleton = body.skeleton
			gorget.transform = body.transform
			gorget.extra_cull_margin = 1.6
			rig.add_child(gorget)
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


func dress(idle: StringName, source: StandardMaterial3D = null) -> void:
	var pose: Idle = Idle.new()
	pose.fit(get_parent() as Skeleton3D, animator, hero, idle, source)


func _process_modification() -> void:
	var rig: Skeleton3D = get_skeleton()
	if not rig.is_visible_in_tree() or animator.assigned_animation.is_empty():
		return
	var frame: int = Engine.get_process_frames()
	var dt: float = minf(0.05, get_process_delta_time()) if motion_frame != frame and animator.can_process() and animator.speed_scale > 0.0 else 0.0
	motion_frame = frame
	var clip: StringName = animator.assigned_animation
	var time: float = animator.current_animation_position
	var t: float = clampf(time / animator.current_animation_length, 0.0, 1.0)
	var striking: bool = clip == attack_name or (hero >= Heroes.Kind.LON and clip == &"Return")
	var layered: bool = striking or (clip == dash_name and hero == Heroes.Kind.GARRUK) or (clip == &"Recall" and hero == Heroes.Kind.LON)
	if clip == run_name:
		phase = time
	elif (layered and moving) or stride > 0.0:
		phase = fposmod(phase + dt * cadence * (1.0 if moving else stride), run.length)
	cadence = lerpf(cadence, rate, 1.0 - exp(-dt * 19.0))
	stride = move_toward(stride, 1.0 if moving and (layered or clip == run_name) else 0.0, dt * 10.0)
	if layered:
		blend_out = 1.0
	elif clip == run_name or (stride > 0.0 and clip != dash_name):
		blend_out = move_toward(blend_out, 0.0, dt * 6.0)
	else:
		blend_out = 0.0
	if stride * blend_out > 0.0:
		_layer_stride(rig, stride * blend_out)
	if steering != null and not spectral and not clip.to_lower().contains("death") and clip != &"Fall":
		var rush: bool = clip == dash_name or leaping
		var transfer: Vector3 = _transfer(clip, t, striking) if not rush else Vector3.ZERO
		feet.apply(rig, steering, stride, dt, rush, transfer)
		var upper: float = rad_to_deg(steering.look) * (0.52 if not rush else 0.14)
		var roll: float = feet.lean * (4.7 if hero == Heroes.Kind.GARRUK else 6.9)
		var lean: float = (steering.speed - stride) * 9.0
		_twist(rig, "Spine01", Vector3(lean, upper - rad_to_deg(feet.twist), -roll))
		_twist(rig, "Head", Vector3(-lean * 0.74, upper * 0.52, roll * 0.69))
		if hero == Heroes.Kind.MIRA:
			_leap(rig, dt)
		if gestures != null and not gestures.chest.is_zero_approx():
			_gesture(rig, 0.34 if rush else (0.72 if striking else 1.0))
	if clip == run_name:
		var cycle: float = time * TAU / run.length
		var steps: float = 2.0 if hero == Heroes.Kind.MIRA else 1.0
		var sway: float = sin(cycle * steps - 0.42) * stride
		var lift: float = cos(2.0 * cycle * steps - 0.45) * stride
		_twist(rig, "Spine01", Vector3(1.7 * lift, 2.8 * sway, 2.2 * sway))
		_twist(rig, "Head", Vector3(-1.5 * lift, -2.0 * sway, -1.8 * sway))
	if hero >= Heroes.Kind.LON:
		_follow_through(rig, clip, t, striking)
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
		var pull: float = sin(PI * smoothstep(0.0, 0.32, t))
		var follow: float = sin(PI * smoothstep(0.16, 0.81, t))
		if hero == Heroes.Kind.MIRA:
			pull *= smoothstep(0.074, 0.219, t)
			var high: float = 1.0 if technique else (0.44 if accent else 0.0)
			_twist(rig, "Spine01", Vector3((-5.0 - 4.0 * high) * pull + 10.0 * follow, -14.0 * pull + 18.0 * follow, 6.0 * pull - 3.0 * follow))
			_twist(rig, "Head", Vector3(3.0 * pull - 5.0 * follow, 7.0 * pull - 9.0 * follow, 0.0))
			_reach(rig, "Right", Vector3(-0.27, 0.73 + high * 0.41, 0.46), pull * 0.48)
			_reach(rig, "Right", Vector3(-0.15, 0.18 + 0.17 * high - t * 0.27, 1.0), follow * 0.83)
			_reach(rig, "Left", Vector3(0.80, -0.64, -0.27), follow * 0.51)
			_twist(rig, "RightHand", Vector3(20.0 * follow - 12.0 * pull, -8.0 * follow, 6.0 * pull))
		else:
			var reap: float = sin(PI * smoothstep(0.26, 0.92, t)) if technique else 0.0
			var weight: float = sin(PI * smoothstep(0.10, 0.87, t)) if accent else 0.0
			_twist(rig, "Spine01", Vector3(6.0 * weight - 5.0 * reap, 7.0 * reap, -3.0 * weight))
			_reach(rig, "Right", Vector3(0.65 - 0.28 * reap, -0.42 - 0.20 * weight, 1.0 - 0.34 * reap), 0.71 * sin(PI * smoothstep(0.045, 0.715, t)))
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
		if clip == &"Fall":
			crescent.fall(time, 1.0 / rig.global_basis.y.length())
		else:
			_sync_crescent(rig, t, striking, clip == dash_name, dt)


func _gesture(rig: Skeleton3D, weight: float) -> void:
	var pose: Vector3 = gestures.chest * weight
	_twist(rig, "Spine01", pose)
	_twist(rig, "Head", Vector3(-pose.x * 0.61, -pose.y * 0.58, -pose.z * 0.42))
	if not gestures.left.is_zero_approx():
		_reach(rig, "Left", gestures.left, minf(0.65, gestures.left.length()) * weight)
	if not gestures.right.is_zero_approx():
		_reach(rig, "Right", gestures.right, minf(0.59, gestures.right.length()) * weight)


func _support(rig: Skeleton3D, side: String, grip: Vector3, pole: Vector3, amount: float, palm_length: float = 0.044) -> void:
	var arm: int = rig.find_bone(side + "Arm")
	var elbow: int = rig.find_bone(side + "ForeArm")
	var hand: int = rig.find_bone(side + "Hand")
	var start: Vector3 = rig.get_bone_global_pose(arm).origin
	var bend: Vector3 = rig.get_bone_global_pose(elbow).origin
	var wrist: Vector3 = rig.get_bone_global_pose(hand).origin
	var upper: float = start.distance_to(bend)
	var lower: float = bend.distance_to(wrist) + palm_length / rig.global_basis.get_scale().x
	var axis: Vector3 = start.direction_to(grip)
	var outward: Vector3 = pole.slide(axis).normalized()
	var reach: float = clampf(start.distance_to(grip), absf(upper - lower) + 0.001, (upper + lower) * 0.992)
	var along: float = (upper * upper + reach * reach - lower * lower) / (2.0 * reach)
	var first: Vector3 = axis * along + outward * sqrt(maxf(0.0, upper * upper - along * along))
	_guide(rig, arm, elbow, first, amount)
	_guide(rig, elbow, hand, axis * reach - first, amount)


func _transfer(clip: StringName, t: float, striking: bool) -> Vector3:
	if hero == Heroes.Kind.VESPER:
		var steady: float = 1.0 - smoothstep(0.19, 0.38, shot_time)
		var recoil: float = sin(PI * smoothstep(0.082, 0.237, shot_time))
		return Vector3(0.018, -0.024, 0.027) * steady - Vector3(0.033, 0.009, 0.059) * recoil
	if not striking:
		return Vector3.ZERO
	var contact: float = 0.29 if hero == Heroes.Kind.GARRUK else 0.39
	var wind: float = sin(PI * smoothstep(0.0, contact, t))
	var follow: float = sin(PI * smoothstep(contact * 0.48, 0.85, t))
	match hero:
		Heroes.Kind.GARRUK:
			return Vector3(-0.045, -0.045, -0.072) * wind + Vector3(0.059, -0.067, 0.093) * follow
		Heroes.Kind.MIRA:
			return Vector3(-0.043, -0.026, -0.057) * wind + Vector3(0.037, -0.044, 0.072) * follow
		Heroes.Kind.LON:
			return Vector3(0.0, -0.015, 0.022) * follow
		Heroes.Kind.SWORDSMAN:
			return Vector3(0.0, -0.032, 0.026) * follow
		_:
			var side: float = 1.0 if clip == attack_name else -1.0
			return Vector3(0.025 * side, -0.045, 0.036) * follow


func _leap(rig: Skeleton3D, dt: float) -> void:
	if steering.reset:
		flight = 0.0
		landing = 0.0
	if not leaping and landing == 0.0:
		return
	if leaping:
		flight = minf(1.0, flight + dt * 5.0)
		landing = move_toward(landing, 1.0, dt * 12.0)
	else:
		flight = minf(1.0, flight + dt * 8.0)
		landing = move_toward(landing, 0.0, dt * 5.5)
	var lift: float = sin(PI * flight) * landing
	var brace_down: float = landing * smoothstep(0.65, 1.0, flight)
	if feet.pelvis >= 0:
		var hips: Transform3D = rig.get_bone_global_pose(feet.pelvis)
		hips.origin.y += lift * 0.079 / rig.global_basis.get_scale().x
		rig.set_bone_global_pose(feet.pelvis, hips)
	_twist(rig, "Spine01", Vector3(12.0 * landing + 6.5 * brace_down, -8.0 * lift, 5.0 * landing))
	_twist(rig, "Head", Vector3(-8.0 * landing, 5.0 * lift, -3.0 * landing))
	_reach(rig, "Left", Vector3(0.62, -0.37, -0.92), 0.61 * landing)
	_reach(rig, "Right", Vector3(-0.31, -0.46, 0.84), 0.55 * landing)
	if landing == 0.0:
		flight = 0.0


func _follow_through(rig: Skeleton3D, clip: StringName, t: float, striking: bool) -> void:
	if striking:
		var hand: float = 1.0 if clip == attack_name else -1.0
		var draw: float = sin(PI * smoothstep(0.0, 0.32, t))
		var swing: float = sin(PI * smoothstep(0.16, 0.83, t))
		var settle: float = sin(PI * smoothstep(0.48, 1.0, t))
		var arc: float = hand * (swing - 0.67 * draw + 0.26 * settle)
		match hero:
			Heroes.Kind.LON:
				_twist(rig, "Spine01", Vector3(6.0 * swing - 3.0 * draw, 8.0 * arc, -3.2 * arc))
				_reach(rig, "Left" if hand > 0 else "Right", Vector3(0.73 * hand, -0.75, -0.27), swing * 0.44)
				_twist(rig, "RightHand" if hand > 0 else "LeftHand", Vector3(-12.0 * draw + 16.0 * settle, 6.0 * arc, 0.0))
			Heroes.Kind.SWORDSMAN:
				_twist(rig, "Spine01", Vector3(5.5 * swing - 4.0 * draw, 11.0 * arc, -3.5 * arc))
				_reach(rig, "Left", Vector3(0.69, -0.53, -0.48 * hand), 0.48 * swing)
				_twist(rig, "RightHand", Vector3(5.0 * settle, -8.0 * arc, -6.0 * hand * settle))
			Heroes.Kind.ASSASSIN:
				_twist(rig, "Spine01", Vector3(9.0 * swing - 3.0 * settle, 12.0 * arc, -6.0 * arc))
				_reach(rig, "Left" if hand > 0 else "Right", Vector3(0.76 * hand, -0.21, -0.69), swing * 0.62)
		_twist(rig, "Head", Vector3(-3.8 * swing, -6.5 * arc, 2.0 * arc))
	elif clip == &"Recall":
		var beckon: float = sin(PI * smoothstep(0.0, 1.0, t))
		_twist(rig, "Head", Vector3(13.0, 18.0, -6.0) * beckon)
		_twist(rig, "Spine01", Vector3(6.0, 7.0, 0.0) * beckon)
	elif clip == dash_name:
		var lean: float = sin(PI * t)
		var side: float = -1.0 if hero == Heroes.Kind.ASSASSIN else 1.0
		_twist(rig, "Spine01", Vector3(7.5, 6.0 * side, 4.0 * side) * lean)
		_twist(rig, "Head", Vector3(-6.0, -4.5 * side, 0.0) * lean)


func cast_point() -> Vector3:
	return accessory.to_global(Vector3(0, 0.075, 0.138))


func sync_trigger(winding: bool) -> void:
	if drawing_bolt and not winding:
		shot_time = 1.0
	drawing_bolt = winding


func release_bolt() -> void:
	drawing_bolt = false
	ready_pose = 1.0
	shot_time = 1.0 / 12.0


func _watch(rig: Skeleton3D, dt: float, resting: bool) -> void:
	rest_time += dt
	rest_weight = move_toward(rest_weight, 1.0 if resting else 0.0, dt * 4.5)
	var weight: float = rest_weight * (1.0 - ready_pose)
	if weight <= 0.0:
		return
	var air: float = sin(rest_time * 1.81 + 0.24 * sin(rest_time * 0.83))
	var shift: float = sin(rest_time * 1.09) * (0.82 + 0.18 * cos(rest_time * 0.53))
	var look: float = smoothstep(0.25, 0.87, sin(rest_time * 0.97)) * sin(rest_time * 0.48 + 1.2)
	_twist(rig, "Spine02", Vector3(-1.6 * air, 2.8 * shift, 3.1 * shift) * weight)
	_twist(rig, "Spine01", Vector3(0.5 * air, 3.0 * look, -1.7 * shift) * weight)
	_twist(rig, "Head", Vector3(air - 2.8 * look, 12.0 * look - 2.6 * shift, -2.0 * shift) * weight)
	_twist(rig, "LeftShoulder", Vector3(-1.8 * air, -2.0 * shift, 1.4 * air) * weight)
	_twist(rig, "LeftForeArm", Vector3(-5.0 * shift, 1.6 * air, -2.2 * air) * weight)
	_reach(rig, "Right", Vector3(-0.38 + 0.08 * shift, -1.0, 0.10 + 0.12 * air), weight * 0.58)


func _sync_bracer(rig: Skeleton3D, dt: float, active: bool) -> void:
	shot_time = minf(1.0 / 12.0 if drawing_bolt else 1.0, shot_time + dt)
	var aim: float = 1.0 - smoothstep(0.215, 0.49, shot_time) if active else 0.0
	if spectral:
		aim = 1.0
	var lift_time: float = minf(0.069, maxf(0.05, 0.08333 - dt * 0.6))
	ready_pose = move_toward(ready_pose, aim, dt / lift_time if aim > ready_pose else dt * 10.0)
	_watch(rig, dt, active and not moving and not spectral and animator.current_animation != run_name)
	var release: float = shot_time - 1.0 / 12.0
	var snap: float = smoothstep(0.0, 0.022, release) * (1.0 - smoothstep(0.084, 0.22, release))
	accessory.set_blend_shape_value(0, snap)
	if ready_pose > 0.0:
		var raise: float = smoothstep(0.0, 1.0, ready_pose)
		var kick: float = smoothstep(0.0, 0.037, release) * (1.0 - smoothstep(0.037, 0.132, release))
		var settle: float = smoothstep(0.089, 0.15, release) * (1.0 - smoothstep(0.15, 0.235, release))
		var shoulder: float = smoothstep(0.013, 0.076, release) * (1.0 - smoothstep(0.076, 0.193, release))
		var follow: float = smoothstep(0.047, 0.108, release) * (1.0 - smoothstep(0.108, 0.228, release))
		var recoil: float = kick - 0.21 * settle
		var cant: float = 1.5 if accent else -1.5
		_twist(rig, "Spine02", Vector3(3.2 - 5.4 * shoulder, -5.0, -2.0 + cant) * raise)
		_twist(rig, "Spine01", Vector3(2.4 - 3.8 * shoulder, -12.0 + 3.0 * shoulder, -1.5) * raise)
		_twist(rig, "Head", Vector3(-4.3 + 6.0 * follow, 15.0 - 2.2 * follow, 2.0 - cant) * raise)
		_twist(rig, "LeftShoulder", Vector3(-3.0 * kick, 7.0 * shoulder, 3.5 * kick) * raise)
		_guide(rig, rig.find_bone("LeftArm"), forearm, Vector3(-0.73, -0.34 - shoulder * 0.18, 0.88 - kick * 0.14), raise)
		_guide(rig, forearm, palm, Vector3(-0.015, 0.02 + recoil * 0.19, 1.0), smoothstep(0.07, 1.0, ready_pose))
	var wrist: Vector3 = rig.get_bone_global_pose(palm).origin
	var forward: Vector3 = rig.get_bone_global_pose(forearm).origin.direction_to(wrist)
	var outside: Vector3 = Vector3.RIGHT.lerp(Vector3.UP, 0.12 + smoothstep(0.0, 0.87, ready_pose) * 0.88)
	var lateral: Vector3 = outside.cross(forward)
	if lateral.length_squared() < 0.0001:
		lateral = Vector3.BACK.cross(forward)
	lateral = lateral.normalized()
	var frame: Basis = Basis(lateral, forward.cross(lateral), forward)
	accessory.transform = Transform3D(frame.scaled(Vector3.ONE / rig.global_basis.get_scale().x), wrist)
	if ready_pose > 0.0:
		var stock: Vector3 = accessory.transform * Vector3(-0.053, -0.06, -0.061)
		_support(rig, "Right", stock, Vector3(-0.76, -1.0, -0.19), smoothstep(0.22, 1.0, ready_pose))
		var hand: int = rig.find_bone("RightHand")
		var pose: Transform3D = rig.get_bone_global_pose(hand)
		var rest: Basis = rig.get_bone_global_rest(hand).basis.orthonormalized()
		var fingers: Basis = Basis.looking_at(Vector3(-0.26, -0.954, 0.148), Vector3(0.274, 0.074, 0.959))
		var support: Basis = frame * Basis.looking_at(Vector3(0.87, 0.19, 0.44), Vector3.FORWARD)
		pose.basis = pose.basis.slerp(support * fingers.inverse() * rest, smoothstep(0.26, 1.0, ready_pose))
		rig.set_bone_global_pose(hand, pose)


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


func _close_grip(rig: Skeleton3D, shaft: Vector3, support: float = -1.0) -> Vector3:
	var left: bool = support >= 0.0
	var wrist: int = rig.find_bone(&"LeftHand" if left else &"RightHand")
	var pose: Transform3D = rig.get_bone_global_pose(wrist)
	var initial: Basis = pose.basis
	var across: Vector3 = Vector3(0.64468, 0.05920, 0.76118) if left else Vector3(-0.76879, 0.05912, 0.63676)
	var axis: Vector3 = (pose.basis * across).normalized()
	var turn: Quaternion = Quaternion(axis, shaft.normalized())
	var angle: float = minf(turn.get_angle(), 1.63)
	if angle > 0.0001:
		pose.basis = Basis(turn.get_axis().normalized(), angle) * pose.basis
	var grip: Vector3 = Vector3(2.269, 10.357, -0.154) if left else Vector3(-1.745, 9.378, -0.386)
	var forearm: Vector3 = rig.get_bone_global_pose(rig.find_bone(&"LeftForeArm" if left else &"RightForeArm")).origin
	var palm: Vector3 = (pose.basis * grip).slide(shaft)
	var reach: Vector3 = (pose.origin - forearm).slide(shaft)
	if not reach.is_zero_approx() and not palm.is_zero_approx():
		var roll: float = clampf(palm.signed_angle_to(reach, shaft), -0.64, 0.64)
		pose.basis = Basis(shaft, 0.56 * roll) * pose.basis
	var straight: Vector3 = forearm.direction_to(pose.origin)
	var fingers: Vector3 = (pose.basis * grip).normalized()
	var limit: float = fingers.angle_to(straight) - 0.83
	if limit > 0.0:
		pose.basis = Basis(fingers.cross(straight).normalized(), limit) * pose.basis
	if left:
		pose.basis = initial.slerp(pose.basis, support)
	rig.set_bone_global_pose(wrist, pose)
	return pose * grip


func _sync_crescent(rig: Skeleton3D, t: float, striking: bool, rushing: bool, dt: float) -> void:
	var hand: Vector3 = rig.get_bone_global_pose(rig.find_bone("RightHand")).origin
	var elbow: Vector3 = rig.get_bone_global_pose(rig.find_bone("RightForeArm")).origin
	var unit: float = 1.0 / rig.global_transform.basis.get_scale().x
	var grip: Vector3 = hand + elbow.direction_to(hand) * 0.055 * unit
	tilt = move_toward(tilt, 1.0 if rushing else stride * 0.48, dt * 7.0)
	var pitch: float = 0.49 + tilt * 1.00 + brace * 0.47 + 0.056 * sin(TAU * phase / run.length)
	var yaw: float = -0.88 + tilt * 0.76 + 0.38 * brace
	if striking:
		var cut: float = smoothstep(0.09, 0.77, t)
		var recover: float = smoothstep(0.57, 1.0, t)
		yaw = lerpf(yaw, lerpf(-1.22, 1.16, smoothstep(0.104, 0.424, t)), smoothstep(0.0, 0.085, t) * (1.0 - recover))
		pitch = lerpf(pitch, 1.33 + cut * 0.47, smoothstep(0.0, 0.19, t) * (1.0 - recover))
		if technique:
			yaw -= 0.35 * sin(PI * smoothstep(0.4, 0.96, t))
		if accent:
			pitch += 0.14 * sin(PI * t)
	var orientation: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, 0.63)
	var size: float = unit * 1.07
	if not striking and not rushing:
		grip = _close_grip(rig, orientation.y)
	if striking or rushing:
		var gather: float = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.54, 0.91, t))
		var span: Vector3 = orientation.y * size * (0.235 if rushing else 0.19)
		var shoulders: Vector3 = rig.get_bone_global_pose(rig.find_bone("LeftArm")).origin
		var shared: Vector3 = shoulders + (grip + span - shoulders).limit_length(0.433 * unit) - span
		_support(rig, "Right", shared, Vector3(-0.92, -0.85, -0.12), gather)
		grip = _close_grip(rig, orientation.y)
		_support(rig, "Left", grip + span, Vector3(0.75, -1.0, 0.18), gather)
		if gather > 0.0:
			var contact: Vector3 = _close_grip(rig, orientation.y, gather)
			var left: int = rig.find_bone(&"LeftHand")
			var wrist: Transform3D = rig.get_bone_global_pose(left)
			var target: Vector3 = grip + span - (contact - wrist.origin)
			_support(rig, "Left", target, Vector3(0.75, -1.0, 0.18), gather * gather, 0.0)
			wrist.origin = rig.get_bone_global_pose(left).origin
			rig.set_bone_global_pose(left, wrist)
	crescent.transform = Transform3D(orientation.scaled(Vector3.ONE * size), grip - orientation.y * 0.758 * size)
