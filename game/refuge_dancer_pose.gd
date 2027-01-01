extends SkeletonModifier3D

const IRIS: Array[Color] = [Color("#643314"), Color("#704017"), Color("#274a61")]
const LIDS: Array[Color] = [Color("#91513b"), Color("#8e6054"), Color("#8c594a")]
const MUSCLES: Array[StringName] = [
	&"BrowNear", &"BrowFar", &"Jaw", &"SmileNear", &"SmileFar", &"LidNear", &"LidFar", &"Lip", &"CurlNear", &"CurlFar",
]
const CHAINS: Array[Array] = [
	[&"Braid_01", &"Braid_02", &"Braid_03", &"Braid_04", &"Braid_05", &"Skirt_L_02", &"Skirt_L_03", &"Skirt_L_04", &"Skirt_R_02", &"Skirt_R_03", &"Skirt_R_04", &"WristRibbon_L_02", &"WristRibbon_L_03"],
	[&"Ginkgo_Train_01", &"Ginkgo_Train_02", &"Ginkgo_Train_03", &"Ginkgo_Train_04", &"Ginkgo_Train_05"],
	[&"Veil_01", &"Veil_02", &"Veil_03", &"Veil_04", &"Veil_05"],
]

var dancer: int
var eyes: ShaderMaterial
var complexion: ShaderMaterial
var last_speech: float = 0.0
var head: int
var hips: int
var chest: int
var neck: int
var face: PackedInt32Array = []
var links: PackedInt32Array = []
var sway: PackedVector2Array = []
var speeds: PackedVector2Array = []
var head_axes: Basis
var time: float
var response: float = 6.0
var talking: float = 0.0
var attention: float = 0.0
var emphasis: float = 0.0
var turn: float = 0.0
var focus: Vector2 = Vector2.ZERO
var glance: Vector2 = Vector2.ZERO
var hair: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var previous: Vector3 = Vector3.ZERO
var last_heading: float
var was_near: bool = false
var leading: bool = false
var fresh: bool = true
var blink: float = 0.0
var speech: float = 0.0
var last_blink: float = 0.0
var last_glance: Vector2 = Vector2.ZERO


func bind(model: Node3D, rig: Skeleton3D, id: int) -> void:
	dancer = id
	time = 1.83 * float(id)
	head = rig.find_bone(&"Head")
	hips = rig.find_bone(&"Hips")
	chest = rig.find_bone(&"Chest")
	neck = rig.find_bone(&"Neck")
	head_axes = rig.get_bone_global_rest(head).basis.orthonormalized().transposed()
	for bone: StringName in MUSCLES:
		face.append(rig.find_bone(bone))
	for bone: StringName in CHAINS[id]:
		links.append(rig.find_bone(bone))
	sway.resize(links.size())
	speeds.resize(links.size())
	var body: MeshInstance3D = model.find_child("Recital", true, false) as MeshInstance3D
	if body != null and body.mesh.get_surface_count() > 10:
		eyes = ShaderMaterial.new()
		eyes.shader = preload("res://game/refuge_eyes.gdshader")
		eyes.set_shader_parameter(&"iris", IRIS[id])
		eyes.set_shader_parameter(&"skin", LIDS[id])
		body.set_surface_override_material(10, eyes)
		var surface: int = [8, 5, 7][dancer]
		var original: ShaderMaterial = body.get_active_material(surface) as ShaderMaterial
		if original != null:
			complexion = ShaderMaterial.new()
			complexion.shader = preload("res://game/refuge_complexion.gdshader")
			for key: StringName in [&"pigment", &"relief", &"tint", &"person", &"base_tone", &"retouch"]:
				complexion.set_shader_parameter(key, original.get_shader_parameter(key))
			body.set_surface_override_material(surface, complexion)
	rig.add_child(self)


func place(on_stage: bool) -> void:
	leading = on_stage
	fresh = true
	was_near = false
	turn = 0.0
	attention = 0.0
	focus = Vector2.ZERO
	hair = Vector2.ZERO
	velocity = Vector2.ZERO
	sway.fill(Vector2.ZERO)
	speeds.fill(Vector2.ZERO)
	response = 6.0
	talking = 0.0
	speech = 0.0
	emphasis = 0.0


func speak() -> void:
	response = 0.0
	talking = 3.65 + float(dancer) * 0.37


func advance(delta: float, visitor: Vector3, focus_stage: bool, lesson: bool) -> void:
	var dt: float = minf(delta, 0.05)
	if dt <= 0.0:
		return
	var rig: Skeleton3D = get_skeleton()
	time += dt
	var base: Vector3 = rig.get_bone_global_pose(hips).origin
	var at: Vector3 = rig.get_bone_global_pose(head).origin
	var heading: Vector3 = rig.get_bone_global_pose(head).basis * head_axes.z
	var yaw: float = atan2(heading.x, heading.z)
	var distance: float = INF
	var angle: float = 0.0
	var up: float = 0.0
	if visitor.is_finite():
		var direction: Vector3 = rig.to_local(visitor) - at
		distance = Vector2(direction.x, direction.z).length()
		angle = wrapf(atan2(direction.x, direction.z) - yaw, -PI, PI)
		up = atan2(direction.y, maxf(0.8, distance))
	var near: bool = distance < (3.18 if was_near else 2.71) and not focus_stage
	if near and not was_near and response > 3.0:
		response = 0.0
	was_near = near
	response += dt
	if lesson or not focus_stage:
		talking = 0.0
	talking = maxf(0.0, talking - dt)
	var listen: bool = near or (leading and focus_stage and not lesson)
	var front: float = 1.0 - smoothstep(0.95, 2.36, absf(angle))
	var gaze_power: float = front * (0.61 if leading else 1.0) if listen else 0.0
	attention = lerpf(attention, gaze_power, 1.0 - exp(-5.4 * dt))
	turn = lerpf(turn, 0.24 if lesson else 1.0, 1.0 - exp(-7.3 * dt))
	var axis: Vector2 = Vector2(clampf(angle, -0.75, 0.75), clampf(up, -0.26, 0.29))
	focus = focus.lerp(axis * attention, 1.0 - exp(-dt * (6.2 + dancer)))
	var look: float = _arc(fposmod(time, 6.58), 0.2, 0.35, 1.23, 1.38) - _arc(fposmod(time, 5.26), 3.1, 3.32, 4.12, 4.39)
	var to_eye: Vector2 = Vector2(look * (1.0 - attention), 0.14 * sin(1.37 * time))
	glance = glance.lerp((to_eye + Vector2(axis.x, -axis.y) * gaze_power * 1.8) * 0.19, 1.0 - exp(-dt * 19.0))
	var period: float = fposmod(time, 11.41 + 0.23 * dancer)
	blink = _arc(period, 1.16, 1.23, 1.27, 1.39) + _arc(period, 4.01, 4.09, 4.11, 4.21) + _arc(period, 8.53, 8.61, 8.66, 8.79)
	if dancer == 1:
		blink += _arc(period, 4.34, 4.4, 4.42, 4.53)
	blink = maxf(blink, _arc(response, 0.48, 0.55, 0.59, 0.68))
	emphasis = _arc(response, 0.09, 0.53, 0.78, 1.93) * turn
	var line: float = 0.51 + 0.22 * sin(response * 13.41) + 0.26 * cos(response * 23.7 + 0.65 * dancer)
	var gap: float = 0.25 + 0.75 * smoothstep(-0.74, 0.38, sin(response * 4.06))
	speech = lerpf(speech, smoothstep(0.0, 0.21, talking) * line * gap, 1.0 - exp(-dt * 21.0))
	if complexion != null and absf(speech * turn - last_speech) > 0.001:
		last_speech = speech * turn
		complexion.set_shader_parameter(&"speech", last_speech)
	if eyes != null:
		if absf(blink - last_blink) > 0.001:
			eyes.set_shader_parameter(&"blink", blink)
			last_blink = blink
		if glance.distance_squared_to(last_glance) > 0.000006:
			eyes.set_shader_parameter(&"glance", glance)
			last_glance = glance
	var speed: Vector3 = (base - previous) / dt if not fresh else Vector3.ZERO
	var spin: float = clampf(angle_difference(last_heading, yaw) / dt, -5.0, 5.0) if not fresh else 0.0
	previous = base
	last_heading = yaw
	fresh = false
	_simulate(dt, speed.rotated(Vector3.UP, -yaw), spin)


func _simulate(dt: float, motion: Vector3, spin: float) -> void:
	var drive: Vector2 = Vector2(motion.x * -0.054 - spin * 0.022, motion.z * -0.036 - 0.014 * motion.y).limit_length(0.14)
	var breath: Vector2 = Vector2(sin(time * 1.79), cos(time * 2.08)) * 0.005
	var steps: int = maxi(1, ceili(dt / 0.012))
	var h: float = dt / steps
	for part: int in steps:
		velocity += ((drive + breath - hair) * 177.0 - velocity * 14.6) * h
		hair = (hair + velocity * h).limit_length(0.16)
		for j: int in links.size():
			var first: bool = j == 0 or (dancer == 0 and j in [5, 8, 11])
			var follow: Vector2 = (drive * (0.47 if j == 0 else 0.69) + breath) if first else sway[j - 1] * 0.84 + drive * 0.08
			var rate: float = 135.0 if dancer == 0 and j < 5 else 92.0
			speeds[j] += ((follow - sway[j]) * rate - speeds[j] * 13.4) * h
			sway[j] = (sway[j] + speeds[j] * h).limit_length(0.069)


func _process_modification() -> void:
	var rig: Skeleton3D = get_skeleton()
	if fresh or not rig.is_visible_in_tree():
		return
	var beat: float = sin(time * (1.87 + dancer * 0.12))
	var lift: float = emphasis * sin(response * 5.24 - 0.35)
	var tilt: float = 0.076 if dancer == 0 else (-0.041 if dancer == 1 else 0.115)
	var talk: float = speech * turn
	_rotate(rig, head, Vector3(-focus.y * 0.59 + lift * 0.082 + talk * 0.083, focus.x * 0.58, tilt * (emphasis + 0.37 * attention)))
	_rotate(rig, neck, Vector3(-focus.y * 0.29, focus.x * 0.31, -tilt * talk * 0.49))
	_rotate(rig, chest, Vector3((0.041 * emphasis + 0.012 * beat) * turn, focus.x * 0.18, 0.0))
	if not leading:
		_resting(rig, beat, lift)
	elif emphasis > 0.0:
		_acknowledge(rig, lift)
	for i: int in links.size():
		if links[i] < 0:
			continue
		var lag: Vector2 = sway[i]
		var radians: Vector3 = Vector3(lag.y, -lag.x * 0.26, lag.x)
		if dancer == 0 and i < 5:
			radians *= 0.46
		_rotate(rig, links[i], radians)
	_expression(rig, talk, beat)


func _resting(rig: Skeleton3D, beat: float, lift: float) -> void:
	var cycle: float = fposmod(time + 0.52 * dancer, 9.7 + dancer)
	var stretch: float = _arc(cycle, 0.3, 1.6, 2.11, 3.49)
	var change: float = _arc(cycle, 4.17, 5.56, 6.36, 7.72)
	var hand: int = rig.find_bone(&"LeftHand")
	match dancer:
		0:
			_rotate(rig, rig.find_bone(&"LeftLowerArm"), Vector3(-0.23 * stretch, -0.17 * stretch, 0.19 * change))
			_rotate(rig, hand, Vector3(0.092 * beat, 0.15 * stretch, -0.19 * change))
			_rotate(rig, rig.find_bone(&"RightHand"), Vector3(0.07 * lift, 0.0, -0.14 * emphasis))
		1:
			var fan: float = sin(6.78 * time + 0.42 * beat) * (0.11 + 0.19 * change)
			_rotate(rig, rig.find_bone(&"RightLowerArm"), Vector3(-0.12 - 0.17 * change, 0.084 * stretch, 0.0))
			_rotate(rig, rig.find_bone(&"RightHand"), Vector3(fan, 0.13 * change, 0.13 * stretch))
			_rotate(rig, hand, Vector3(0.12 * stretch, -0.08 * change, 0.01 * beat))
		2:
			_rotate(rig, chest, Vector3(0.043 * change, 0.068 * stretch, 0.055 * stretch))
			_rotate(rig, rig.find_bone(&"LeftLowerArm"), Vector3(-0.16 * change, 0.07 * stretch, 0.09 * lift))
			_rotate(rig, hand, Vector3(0.15 * sin(3.55 * time), 0.066 * stretch, 0.013 * beat))
			_rotate(rig, rig.find_bone(&"LeftFoot"), Vector3(0.075 * sin(time * 4.05), 0.0, 0.0))
	_acknowledge(rig, lift)


func _acknowledge(rig: Skeleton3D, lift: float) -> void:
	var size: float = 0.41 if leading else 1.0
	match dancer:
		0:
			_rotate(rig, rig.find_bone(&"LeftLowerArm"), Vector3(-0.38, -0.065, 0.12) * (size * emphasis))
			_rotate(rig, rig.find_bone(&"LeftHand"), Vector3(0.12, 0.39, 0.17) * (size * lift))
		1:
			_rotate(rig, rig.find_bone(&"RightLowerArm"), Vector3(-0.21, -0.23, 0.07) * (size * emphasis))
			_rotate(rig, rig.find_bone(&"RightHand"), Vector3(0.24, 0.04, 0.13) * (size * lift))
		2:
			_rotate(rig, rig.find_bone(&"RightLowerArm"), Vector3(-0.26, 0.065, -0.085) * (size * emphasis))
			_rotate(rig, chest, Vector3(0.081, -0.025, 0.016) * (size * emphasis))


func _expression(rig: Skeleton3D, talk: float, beat: float) -> void:
	var raise: float = 0.00086 * beat + 0.0026 * emphasis + 0.0018 * talk
	var smile: float = (0.24 + 0.11 * beat) + turn * (0.64 * emphasis + 0.24 * attention)
	if dancer == 0:
		smile *= 0.62
	var voice: float = talk * (0.82 if dancer == 0 else 1.0)
	_offset(rig, 0, Vector3(0.0, raise + (0.0013 * emphasis if dancer == 1 else 0.0), 0.0))
	_offset(rig, 1, Vector3(0.0, raise - beat * 0.00072, 0.0))
	_offset(rig, 2, Vector3(0.0, -0.0039, -0.0011) * voice)
	_offset(rig, 3, Vector3(-0.0017, 0.0024, 0.00048) * smile)
	_offset(rig, 4, Vector3(0.0017, 0.0025, 0.00044) * smile)
	_offset(rig, 5, Vector3(0.0002, -0.00655, 0.00061) * blink)
	_offset(rig, 6, Vector3(-0.0002, -0.00655, 0.00061) * blink)
	_offset(rig, 7, Vector3(0.0, 0.0012, 0.0007) * voice)
	_offset(rig, 8, Vector3(hair.x, 0.032 * beat, hair.y) * 0.048)
	_offset(rig, 9, Vector3(hair.x, -0.018 * beat, hair.y) * 0.055)


func _offset(rig: Skeleton3D, index: int, offset: Vector3) -> void:
	var bone: int = face[index]
	if bone >= 0:
		rig.set_bone_pose_position(bone, head_axes * offset)


func _rotate(rig: Skeleton3D, index: int, radians: Vector3) -> void:
	if index < 0 or radians.is_zero_approx():
		return
	var reference: Basis = rig.get_bone_global_rest(index).basis.orthonormalized()
	var rotation: Quaternion = (reference.transposed() * Basis.from_euler(radians) * reference).get_rotation_quaternion()
	rig.set_bone_pose_rotation(index, (rig.get_bone_pose_rotation(index) * rotation).normalized())


func _arc(t: float, start: float, peak: float, release: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(release, end, t))
