extends SkeletonModifier3D

const Heroes = preload("res://game/heroes.gd")

var look: float = 0.0
var incline: float = 0.0
var chest: float = 0.0
var lean: float = 0.0
var attention: float = 0.0
var nod: float = 0.0
var answer: float = 0.0
var arm: int = -1
var forearm: int = -1
var hand: int = -1
var swing: Vector3 = Vector3.ZERO
var spine: int
var neck: int
var head: int
var front: int
var hips: int
var left: int
var right: int
var weight: Vector3 = Vector3.ZERO
var left_step: Vector2 = Vector2.ZERO
var right_step: Vector2 = Vector2.ZERO


func bind(rig: Skeleton3D) -> void:
	spine = rig.find_bone("Spine01")
	neck = rig.find_bone("neck")
	head = rig.find_bone("Head")
	front = rig.find_bone("headfront")
	hips = rig.find_bone("Hips")
	left = rig.find_bone("LeftFoot")
	right = rig.find_bone("RightFoot")


func greeting(kind: Heroes.Kind) -> void:
	var side: String = "Right" if kind in [Heroes.Kind.VESPER, Heroes.Kind.SWORDSMAN] else "Left"
	var rig: Skeleton3D = get_skeleton()
	arm = rig.find_bone(side + "Arm")
	forearm = rig.find_bone(side + "ForeArm")
	hand = rig.find_bone(side + "Hand")
	match kind:
		Heroes.Kind.VESPER:
			swing = Vector3(0.15, 0.66, 0.15)
		Heroes.Kind.GARRUK:
			swing = Vector3(0.08, 0.43, -0.07)
		Heroes.Kind.MIRA:
			swing = Vector3(0.22, 0.62, -0.19)
		Heroes.Kind.LON:
			swing = Vector3(0.12, 0.44, 0.14)
		Heroes.Kind.SWORDSMAN:
			swing = Vector3(0.27, 0.71, -0.27)
		Heroes.Kind.ASSASSIN:
			swing = Vector3(0.14, 0.68, 0.30)


func step(span: float, phase: float, body: float) -> void:
	var effort: float = smoothstep(0.0, 1.3, absf(span))
	var lead: float = smoothstep(0.055, 0.49, phase)
	var trail: float = smoothstep(0.51, 0.945, phase)
	var first: Vector2 = Vector2(span * (lead - body), sin(PI * lead) * 0.077 * effort)
	var last: Vector2 = Vector2(span * (trail - body), sin(PI * trail) * 0.061 * effort)
	left_step = first if span > 0.0 else last
	right_step = last if span > 0.0 else first
	var shift: float = sin(TAU * phase)
	weight = Vector3(-signf(span) * shift * 0.027, -sin(PI * phase) * 0.034, 0.0) * effort


func _process_modification() -> void:
	var rig: Skeleton3D = get_skeleton()
	if not rig.is_visible_in_tree():
		return
	if hips >= 0 and left >= 0 and right >= 0 and weight.length_squared() > 0.00000001:
		var scale_factor: float = 1.0 / maxf(0.0001, rig.global_basis.y.length())
		var offset: Vector3 = weight * scale_factor
		var root: Transform3D = rig.get_bone_global_pose(hips)
		root.origin += offset
		rig.set_bone_global_pose(hips, root)
		_place_foot(rig, left, left_step, offset, scale_factor)
		_place_foot(rig, right, right_step, offset, scale_factor)
	if head < 0:
		return
	var bias: float = 0.0
	var tilt: float = 0.0
	if front >= 0:
		var forward: Vector3 = rig.get_bone_global_pose(front).origin - rig.get_bone_global_pose(head).origin
		bias = clampf(atan2(forward.x, forward.z), -0.5, 0.5) * attention
		tilt = clampf(asin(clampf(-forward.normalized().y, -1.0, 1.0)), -0.4, 0.4) * attention
	var twist: float = chest if spine >= 0 else 0.0
	var turn: float = clampf(look - twist - bias, -0.83, 0.83)
	var pitch: float = clampf(incline - tilt, -0.48, 0.35) + nod - lean * 0.35
	_rotate(rig, spine, twist, lean + nod * 0.18)
	if answer > 0.0:
		_rotate(rig, arm, 0.0, -swing.x * answer)
		_rotate(rig, forearm, swing.z * answer, -swing.y * answer)
		_rotate(rig, hand, -0.36 * swing.z * answer, 0.16 * answer)
	_rotate(rig, neck, turn * 0.36, pitch * 0.32)
	_rotate(rig, head, turn * (0.64 if neck >= 0 else 1.0), pitch * (0.68 if neck >= 0 else 1.0))


func _rotate(rig: Skeleton3D, index: int, yaw: float, pitch: float) -> void:
	if index < 0:
		return
	var bone: Transform3D = rig.get_bone_global_pose(index)
	var lateral: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, chest if index == spine else look)
	bone.basis = Basis(lateral, pitch) * Basis(Vector3.UP, yaw) * bone.basis
	rig.set_bone_global_pose(index, bone)


func _place_foot(rig: Skeleton3D, foot: int, motion: Vector2, offset: Vector3, scale_factor: float) -> void:
	var knee: int = rig.get_bone_parent(foot)
	var thigh: int = rig.get_bone_parent(knee) if knee >= 0 else -1
	if thigh < 0:
		return
	var upper: Transform3D = rig.get_bone_global_pose(thigh)
	var lower: Transform3D = rig.get_bone_global_pose(knee)
	var ankle: Transform3D = rig.get_bone_global_pose(foot)
	var pivot: Basis = Basis(Vector3.UP, motion.x)
	var target: Vector3 = pivot * (ankle.origin - offset) + Vector3.UP * motion.y * scale_factor
	var reach: Vector3 = target - upper.origin
	var a: float = upper.origin.distance_to(lower.origin)
	var b: float = lower.origin.distance_to(ankle.origin)
	if minf(a, b) < 0.0001 or reach.is_zero_approx():
		return
	var distance: float = clampf(reach.length(), absf(a - b) + 0.00001, a + b - 0.00001)
	var axis: Vector3 = reach.normalized()
	target = upper.origin + axis * distance
	var along: float = (a * a + distance * distance - b * b) / (2.0 * distance)
	var bend: Vector3 = (lower.origin - upper.origin).slide(upper.origin.direction_to(ankle.origin))
	if bend.length() < 0.006 * scale_factor:
		bend = Vector3.BACK
	bend = (Basis(Vector3.UP, motion.x * 0.4) * bend).slide(axis).normalized()
	var joint: Vector3 = upper.origin + axis * along + bend * sqrt(maxf(0.0, a * a - along * along))
	upper.basis = Basis(Quaternion(upper.origin.direction_to(lower.origin), upper.origin.direction_to(joint))) * upper.basis
	rig.set_bone_global_pose(thigh, upper)
	lower = rig.get_bone_global_pose(knee)
	var current: Vector3 = rig.get_bone_global_pose(foot).origin
	lower.basis = Basis(Quaternion(lower.origin.direction_to(current), lower.origin.direction_to(target))) * lower.basis
	rig.set_bone_global_pose(knee, lower)
	ankle.origin = rig.get_bone_global_pose(foot).origin
	ankle.basis = pivot * ankle.basis
	rig.set_bone_global_pose(foot, ankle)
