extends Node3D

const Heroes = preload("res://game/heroes.gd")
const Avatar = preload("res://game/refuge_avatar.gd")
const TurnPose = preload("res://game/refuge_turn_pose.gd")
const HeroIdle = preload("res://game/hero_idle.gd")
const NOTICE: float = 2.15
const RELEASE: float = 2.65
const STEP_THRESHOLD: float = deg_to_rad(36.0)
const STEP_LIMIT: float = deg_to_rad(84.0)
const LOOK_LIMIT: float = deg_to_rad(72.0)

var pose: TurnPose
var idle: HeroIdle
var reply: float = 3.0
var guest_height: float = 1.3
var height: float
var home: float
var gaze: float
var bearing: float
var tempo: float
var clock: float
var watching: bool = false
var away: float = 0.0
var reaction: float = 0.0
var nod_time: float = 1.0
var step_start: float = 0.0
var step_span: float = 0.0
var step_progress: float = 1.0


static func eye_level(model: Node3D) -> float:
	var rigs: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not rigs.is_empty():
		var rig: Skeleton3D = rigs[0] as Skeleton3D
		var head: int = rig.find_bone("Head")
		if head >= 0:
			return (rig.global_transform * rig.get_bone_global_rest(head)).origin.y - model.global_position.y
	return 1.3


func setup(kind: Heroes.Kind, facing: Vector2) -> void:
	home = Avatar.facing(facing)
	rotation.y = home
	gaze = home
	bearing = home
	tempo = 0.89 if kind == Heroes.Kind.GARRUK else 1.0 + 0.05 * cos(float(kind) * 2.4)
	clock = float(kind) * 1.73
	var model: Node3D = Avatar.create(self, kind)
	var rigs: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not rigs.is_empty():
		var rig: Skeleton3D = rigs[0] as Skeleton3D
		height = eye_level(model)
		pose = TurnPose.new()
		rig.add_child(pose)
		rig.move_child(pose, 0)
		pose.bind(rig)
		pose.greeting(kind)
		for child: Node in rig.get_children():
			if child is HeroIdle:
				idle = child as HeroIdle
				break


func follow_guest(guest: Vector3, delta: float) -> void:
	var dt: float = minf(delta, 0.10) * tempo
	clock += dt
	var offset: Vector2 = Vector2(guest.x - position.x, guest.z - position.z)
	var distance_sq: float = offset.length_squared()
	if not watching and distance_sq < NOTICE * NOTICE:
		watching = true
		away = 0.0
		reaction = 0.0
		nod_time = -1.0
	if watching:
		away = away + dt if distance_sq > RELEASE * RELEASE else 0.0
		if away > 0.46:
			watching = false
			reaction = 0.0
		elif away == 0.0 and distance_sq > 0.01:
			bearing = Avatar.facing(offset)
	reaction += dt
	var attentive: bool = watching and reaction >= 0.075
	var aim: float = bearing if attentive else home + 0.10 * sin(clock * 0.61)
	var speed: float = 5.2 if attentive else 3.6
	var error: float = angle_difference(gaze, aim)
	gaze += clampf(error * (1.0 - exp(-10.0 * dt)), -speed * dt, speed * dt)
	_step(bearing if attentive else home, dt)
	var look: float = clampf(angle_difference(rotation.y, gaze), -LOOK_LIMIT, LOOK_LIMIT)
	gaze = wrapf(rotation.y + look, -PI, PI)
	if pose == null:
		return
	pose.attention = lerpf(pose.attention, 1.0 if attentive else 0.0, 1.0 - exp(-5.0 * dt))
	if idle != null:
		idle.attention = pose.attention
	if reply < 3.0:
		reply = minf(3.0, reply + dt)
		var gesture: float = smoothstep(0.08, 0.6, reply) * (1.0 - smoothstep(1.47, 2.56, reply))
		pose.answer = gesture * (0.9 - 0.1 * cos(reply * 8.0)) * pose.attention
	pose.look = look
	var incline: float = atan2(position.y + height - guest.y - guest_height, maxf(offset.length(), 0.6))
	pose.incline = lerpf(pose.incline, clampf(incline, -0.26, 0.26) if attentive else 0.0, 1.0 - exp(-7.0 * dt))
	pose.chest = lerpf(pose.chest, look * 0.4, 1.0 - exp(-8.0 * dt))
	if attentive and nod_time < 0.0 and reaction > 0.3 and absf(error) < 0.16 and step_progress >= 1.0 and away == 0.0:
		nod_time = 0.0
	if nod_time >= 0.0:
		nod_time = minf(1.0, nod_time + dt / 0.52)
	pose.nod = 0.12 * sin(PI * smoothstep(0.0, 1.0, nod_time))
	pose.lean = (0.055 + 0.017 * sin(clock * 0.89)) * (1.0 - pose.attention)


func _step(target: float, dt: float) -> void:
	if step_progress >= 1.0:
		var turn: float = angle_difference(rotation.y, target)
		var threshold: float = STEP_THRESHOLD if watching and pose != null else 0.015
		if reaction < 0.21 or absf(turn) < threshold:
			return
		if absf(turn) > PI * 0.89:
			turn = absf(turn) * signf(angle_difference(rotation.y, gaze))
		step_start = rotation.y
		step_span = clampf(turn, -STEP_LIMIT, STEP_LIMIT)
		step_progress = 0.0
	var duration: float = 0.32 + 0.22 * absf(step_span) / STEP_LIMIT
	step_progress = minf(1.0, step_progress + dt / duration)
	var progress: float = smoothstep(0.03, 0.97, step_progress)
	rotation.y = step_start + step_span * progress
	if pose != null:
		pose.step(step_span, step_progress, progress)
