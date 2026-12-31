extends RefCounted

const Heroes = preload("res://game/heroes.gd")
const Steering = preload("res://game/hero_steering.gd")
const CONTACT: Array[float] = [0.115, 0.147, 0.096, 0.125, 0.127, 0.117]
const TOE: Array[float] = [0.031, 0.032, 0.019, 0.035, 0.037, 0.035]
const LENGTH: Array[float] = [1.32, 1.24, 1.58, 1.02, 0.98, 1.11]


class Leg:
	var thigh: int
	var shin: int
	var ankle: int
	var toe: int
	var side: float
	var contact: bool = false
	var anchor: Vector3
	var correction: Vector3 = Vector3.ZERO
	var heel: float = 0.0
	var last: Vector3 = Vector3.ZERO
	var placement: Vector3 = Vector3.ZERO

	func _init(rig: Skeleton3D, prefix: String, sign_value: float) -> void:
		thigh = rig.find_bone(prefix + "UpLeg")
		shin = rig.find_bone(prefix + "Leg")
		ankle = rig.find_bone(prefix + "Foot")
		toe = rig.find_bone(prefix + "ToeBase")
		side = sign_value

	func clear() -> void:
		contact = false
		correction = Vector3.ZERO
		heel = 0.0
		last = Vector3.ZERO
		placement = Vector3.ZERO


var legs: Array[Leg] = []
var hero: Heroes.Kind
var pelvis: int
var height: float = 0.0
var lean: float = 0.0
var twist: float = 0.0
var direction: Vector3 = Vector3.BACK
var weight: float = 0.0
var shift: Vector3 = Vector3.ZERO
var pivot_step: float = 0.0


func bind(rig: Skeleton3D, kind: Heroes.Kind) -> void:
	hero = kind
	pelvis = rig.find_bone("Hips")
	if pelvis < 0:
		return
	for side: String in ["Left", "Right"]:
		var leg: Leg = Leg.new(rig, side, 1.0 if side == "Left" else -1.0)
		if leg.ankle >= 0 and leg.shin >= 0 and leg.thigh >= 0 and leg.toe >= 0:
			legs.append(leg)


func apply(rig: Skeleton3D, body: Steering, stride: float, dt: float, rushing: bool, transfer: Vector3) -> void:
	if legs.size() != 2:
		return
	if body.reset:
		for leg: Leg in legs:
			leg.clear()
		weight = 0.0
		shift = Vector3.ZERO
		pivot_step = 0.0
		height = 0.0
		twist = 0.0
		lean = 0.0
		direction = Vector3.BACK
		return
	if body.travel.length_squared() > 0.016:
		var yaw: float = rotate_toward(atan2(direction.x, direction.z), atan2(body.travel.x, body.travel.z), dt * 13.0)
		direction = Vector3(sin(yaw), 0.0, cos(yaw))
	weight = move_toward(weight, stride if not rushing else 0.0, dt * 13.0)
	var strafe: float = direction.x * weight
	var pivot_target: float = body.turn * (1.0 - weight) if not rushing else 0.0
	pivot_step = move_toward(pivot_step, pivot_target, dt * 7.0)
	var brake: float = maxf(0.0, weight - body.speed)
	var duck: float = absf(strafe) * 0.034 + (1.0 - direction.z) * weight * 0.017 + brake * 0.071 + absf(pivot_step) * 0.037
	var smooth: float = 1.0 - exp(-18.0 * dt)
	height = lerpf(height, duck, smooth)
	lean = lerpf(lean, strafe * 0.75 + body.turn * 0.88, smooth)
	twist = lerpf(twist, strafe * 0.34 - body.turn * weight * 0.12, smooth)
	shift = shift.lerp(transfer * (1.0 - weight * 0.78), 1.0 - exp(-27.0 * dt))
	if weight < 0.001 and height < 0.0005 and shift.length_squared() < 0.000001 and absf(pivot_step) < 0.001:
		for leg: Leg in legs:
			leg.clear()
		return
	var unit: float = rig.global_basis.get_scale().x
	var hips: Transform3D = rig.get_bone_global_pose(pelvis)
	hips.origin += (shift - Vector3.UP * height) / unit
	hips.basis = Basis(Vector3.UP, twist) * hips.basis
	rig.set_bone_global_pose(pelvis, hips)
	for leg: Leg in legs:
		_step(rig, leg, unit, dt)


func _step(rig: Skeleton3D, leg: Leg, unit: float, dt: float) -> void:
	var upper: Transform3D = rig.get_bone_global_pose(leg.thigh)
	var lower: Transform3D = rig.get_bone_global_pose(leg.shin)
	var foot: Transform3D = rig.get_bone_global_pose(leg.ankle)
	var toe: Vector3 = rig.get_bone_global_pose(leg.toe).origin
	var base: Vector3 = upper.origin * unit
	var knee: Vector3 = lower.origin * unit
	var start: Vector3 = foot.origin * unit
	var address: Vector3 = (start - base).rotated(Vector3.UP, -twist)
	var drop: float = height - shift.y
	var sole: float = toe.y * unit + drop
	var ground: float = minf(sole - TOE[hero], start.y + drop - CONTACT[hero])
	if hero == Heroes.Kind.GARRUK:
		ground = start.y + drop - CONTACT[hero]
	var plant: float = 1.0 - smoothstep(0.010, 0.088, ground)
	var backward: float = 0.5 * (1.0 - direction.z)
	var along: float = (address.z + 0.065) * lerpf(1.0, LENGTH[hero], plant)
	along *= 1.0 - 0.21 * backward
	var to_side: float = absf(direction.x)
	var spread: float = (0.036 + 0.138 * to_side + 0.025 * backward) * leg.side
	var target: Vector3 = base + Vector3(spread, address.y, -0.065) + direction * along
	target.z += (leg.side * direction.x) * 0.059
	target.x = leg.side * maxf(0.034, leg.side * target.x)
	target.y += drop
	var contact_height: float = maxf(CONTACT[hero], TOE[hero] + (start.y - toe.y * unit))
	target.y = lerpf(target.y, contact_height, plant * 0.75)
	if hero == Heroes.Kind.GARRUK:
		target.y += 0.045 * smoothstep(0.016, 0.091, ground)
	var resting: Vector3 = start - shift + Vector3.UP * height
	var desired: Vector3 = resting.lerp(target, weight)
	var pivot_lift: float = maxf(0.0, leg.side * pivot_step)
	desired.y += 0.085 * pivot_lift
	desired.z += leg.side * pivot_step * 0.074
	var axis: Basis = Basis(Vector3.UP, -twist + direction.x * weight * 0.29 + pivot_step * 0.21)
	var toe_offset: Vector3 = axis * (toe - foot.origin) * unit
	var pivot: Vector3 = desired + toe_offset * 0.68
	var gesture: Vector3 = rig.to_global(pivot / unit)
	if dt > 0.0:
		if weight > 0.72 and not leg.contact and ground < 0.029 and (leg.last.is_zero_approx() or resting.y <= leg.last.y + 0.002):
			leg.contact = true
			leg.anchor = gesture
			leg.heel = 0.0
		leg.last = resting
		if leg.contact:
			leg.heel += dt
			if ground > 0.062 or weight < 0.54 or leg.heel > 0.184 or leg.anchor.distance_squared_to(gesture) > 0.325 * 0.325:
				leg.contact = false
		if leg.contact:
			leg.correction = ((leg.anchor - gesture) * Vector3(1, 0, 1)).limit_length(0.222)
		else:
			leg.correction *= exp(-dt * 20.0)
	desired += rig.global_basis.orthonormalized().inverse() * leg.correction * weight
	desired.x = leg.side * maxf(0.014, leg.side * desired.x)
	if not leg.placement.is_zero_approx() and weight > 0.01:
		var step_limit: float = dt * lerpf(9.7, 5.7, plant)
		desired = desired.lerp(leg.placement.move_toward(desired, step_limit), weight)
		desired.y = maxf(desired.y, lerpf(desired.y, contact_height, plant))
	leg.placement = desired
	var thigh: float = base.distance_to(knee)
	var shin: float = knee.distance_to(start)
	var axis_down: Vector3 = base.direction_to(desired)
	var reach: float = clampf(base.distance_to(desired), absf(thigh - shin) + 0.012, thigh + shin - 0.001)
	var projection: float = (thigh * thigh - shin * shin + reach * reach) / (2.0 * reach)
	var flex: float = sqrt(maxf(0.0, thigh * thigh - projection * projection))
	var pole: Vector3 = Vector3(0.26 * leg.side + direction.x * 0.23, 0.0, 1.0)
	var original: Vector3 = (knee - base).slide(base.direction_to(start))
	if original.length_squared() > 0.00015:
		pole = original.normalized().lerp(pole, weight * (0.48 + 0.23 * backward))
	var bend: Vector3 = pole.slide(axis_down).normalized()
	var goal_knee: Vector3 = base + axis_down * projection + bend * flex
	var goal_foot: Vector3 = base + axis_down * reach
	upper.basis = Basis(Quaternion(base.direction_to(knee), base.direction_to(goal_knee))) * upper.basis
	lower.basis = Basis(Quaternion(knee.direction_to(start), goal_knee.direction_to(goal_foot))) * lower.basis
	lower.origin = goal_knee / unit
	foot.origin = goal_foot / unit
	foot.basis = axis * foot.basis
	rig.set_bone_global_pose(leg.thigh, upper)
	rig.set_bone_global_pose(leg.shin, lower)
	rig.set_bone_global_pose(leg.ankle, foot)
