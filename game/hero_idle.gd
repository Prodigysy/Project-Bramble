extends SkeletonModifier3D

const Heroes = preload("res://game/heroes.gd")
const Finish = preload("res://game/hero_finish.gd")
const RHYTHM: Array[float] = [1.71, 1.49, 1.61, 1.43, 1.57, 1.82]
const BEAT: Array[float] = [9.4, 12.7, 11.6, 14.2, 10.1, 8.6]
const BREATHE: Array[Vector3] = [
	Vector3(-0.54, 0.6, -0.5), Vector3(-2.04, 1.1, 0.3), Vector3(-1.06, 1.23, -0.91),
	Vector3(-1.89, -0.91, 0.57), Vector3(-1.46, 0.36, -0.67), Vector3(-1.01, 1.28, 1.08),
]

var kind: Heroes.Kind
var animator: AnimationPlayer
var finish: ShaderMaterial
var idle_name: StringName
var elapsed: float
var rest: float = 0.0
var frame: int = -1
var attention: float = 0.0
var last_blink: float = 0.0


func fit(rig: Skeleton3D, player: AnimationPlayer, id: Heroes.Kind, idle: StringName, original: StandardMaterial3D = null) -> void:
	kind = id
	animator = player
	idle_name = idle
	elapsed = 0.71 * float(id)
	finish = Finish.fit(rig, kind, original)
	rig.add_child(self)
	rig.move_child(self, 0)


func _process_modification() -> void:
	var rig: Skeleton3D = get_skeleton()
	if not rig.is_visible_in_tree() or not is_instance_valid(animator):
		return
	var current: int = Engine.get_process_frames()
	var clip: StringName = animator.assigned_animation
	if current != frame and animator.can_process() and animator.speed_scale > 0.0 and animator.is_playing():
		frame = current
		var dt: float = minf(0.06, get_process_delta_time())
		var calm: bool = clip == idle_name or clip == &"Ready" or clip == &"Rest"
		rest = move_toward(rest, 1.0 if calm else 0.0, dt * (3.3 if calm else 10.3))
		elapsed += dt
		_eyes()
	if rest <= 0.0 or clip == &"Fall" or clip.to_lower().contains("death"):
		return
	var inhale: float = sin(elapsed * RHYTHM[kind] + 0.14 * sin(0.83 * elapsed))
	var time: float = fposmod(elapsed, BEAT[kind])
	var adjust: float = _move(time, 1.64, 2.74, 3.21, 4.12)
	var study: float = _move(time, 5.54, 6.14, 7.07, 8.28) * (1.0 - attention)
	var shift: float = sin(elapsed * 0.73 + 0.43 * float(kind))
	var turn: Vector3 = Vector3.ZERO
	var head: Vector3 = Vector3.ZERO
	match kind:
		Heroes.Kind.VESPER:
			turn = Vector3(1.3, -5.2, 1.2) * adjust
			head = Vector3(7.0, -9.0, -2.0) * adjust + Vector3(-4.3, 5.0, -2.7) * study
			_pose(rig, "LeftForeArm", Vector3(-12.0, -5.0, 7.0) * adjust)
		Heroes.Kind.GARRUK:
			turn = Vector3(-3.1 * adjust, -3.2 * shift, 1.7 * shift)
			head = Vector3(-6.0 + 1.3 * shift, 14.0 * study, 4.2 * adjust)
			_pose(rig, "RightShoulder", Vector3(-4.0, 8.0, -7.0) * adjust)
			_pose(rig, "RightHand", Vector3(0, -9.0, -3.0) * adjust)
		Heroes.Kind.MIRA:
			turn = Vector3(-4.1 + 2.1 * adjust, -6.0 * adjust, 2.1 * shift)
			head = Vector3(-8.3 + 9.0 * adjust, -11.0 * adjust + 8.0 * study, -2.2 * shift)
			_pose(rig, "RightForeArm", Vector3(-24.0, 5.2, 3.6) * adjust)
			_pose(rig, "RightHand", Vector3(-6.2, 9.7, -11.0) * adjust)
		Heroes.Kind.LON:
			turn = Vector3(5.1 * adjust, 6.0 * adjust - 2.4 * shift, -2.3 * shift)
			head = Vector3(-7.0 + 13.0 * adjust, 16.0 * adjust - 12.0 * study, -4.5 * adjust)
			_pose(rig, "LeftArm", Vector3(-11.0, -5.0, 6.9) * adjust)
		Heroes.Kind.SWORDSMAN:
			turn = Vector3(-2.9 * adjust, 4.1 * study, -1.6 * shift)
			head = Vector3(-6.1 - 4.7 * adjust, -12.0 * study, 2.3 * shift)
			_pose(rig, "RightForeArm", Vector3(-7.1, -3.0, 5.9) * adjust)
			_pose(rig, "RightHand", Vector3(-5.3, 11.0, 3.0) * adjust)
		Heroes.Kind.ASSASSIN:
			turn = Vector3(3.0 * adjust, -6.8 * adjust, 3.6 * shift)
			head = Vector3(-6.0 - 4.6 * adjust, -11.6 * adjust + 15.0 * study, -4.2 * shift)
			_pose(rig, "LeftForeArm", Vector3(-8.8, 3.0, 4.6) * adjust)
			_pose(rig, "LeftHand", Vector3(7.0, -12.0, 6.3) * adjust)
	_pose(rig, "Spine01", turn + BREATHE[kind] * inhale)
	_pose(rig, "Head", head - BREATHE[kind] * inhale * 0.58)


func _eyes() -> void:
	if finish == null:
		return
	var cycle: float = fposmod(elapsed, 10.27 + float(kind) * 0.17)
	var blink: float = _move(cycle, 0.51, 0.58, 0.61, 0.72) + _move(cycle, 4.06, 4.14, 4.16, 4.27) + _move(cycle, 7.87, 7.941, 7.96, 8.09)
	if last_blink != blink:
		finish.set_shader_parameter(&"blink", blink)
		last_blink = blink
	var look: float = _move(cycle, 1.5, 1.65, 2.49, 2.8) - _move(cycle, 5.45, 5.59, 6.4, 6.67)
	finish.set_shader_parameter(&"gaze", look * rest * 0.103 * (1.0 - attention))


func _move(t: float, start: float, peak: float, release: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(release, end, t))


func _pose(rig: Skeleton3D, bone: StringName, angles: Vector3) -> void:
	if angles.is_zero_approx():
		return
	var index: int = rig.find_bone(bone)
	if index < 0:
		return
	var pose: Transform3D = rig.get_bone_global_pose(index)
	pose.basis = Basis.from_euler(angles * (rest * PI / 180.0)) * pose.basis
	rig.set_bone_global_pose(index, pose)
