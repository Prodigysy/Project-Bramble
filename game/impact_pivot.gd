extends Node3D

var falling: bool = false
var duration: float = 0.0
var age: float = 0.0
var force: float = 0.0
var push: Vector3 = Vector3.ZERO
var previous: Transform3D = Transform3D.IDENTITY
var held: float = 0.0


func clear() -> void:
	falling = false
	duration = 0.0
	force = 0.0
	transform = Transform3D.IDENTITY


func kick(direction: Vector2, power: float, heavy: bool, finish: bool) -> void:
	if falling or (duration > 0.0 and age < 0.062 and force > power and not finish):
		return
	falling = finish
	previous = transform
	age = 0.0
	force = power
	push = Vector3(direction.x, 0.0, direction.y).normalized()
	if push.is_zero_approx():
		push = Vector3.BACK
	held = 0.034 if heavy else 0.008
	duration = (0.32 if heavy else 0.245) if falling else (0.26 if heavy else 0.172)
	advance(0.008)


func advance(delta: float) -> void:
	if duration <= 0.0:
		return
	age += delta
	if age >= duration:
		clear()
		return
	var local_push: Vector3 = get_parent_node_3d().global_basis.orthonormalized().transposed() * push
	var catch: float = smoothstep(0.0, 0.041, age)
	var recoil: float = smoothstep(0.041 + held, duration, age)
	var bend: float = force * (1.0 - recoil - 0.16 * sin(PI * recoil))
	var sink: float = smoothstep(0.037, duration, age) if falling else 0.0
	var distance: float = 0.081 * bend + 0.16 * sink
	var tilt: float = 0.153 * bend + 0.75 * sink
	var axis: Vector3 = Vector3.UP.cross(local_push).normalized()
	if axis.is_zero_approx():
		axis = Vector3.RIGHT
	var lean: Basis = Basis(axis, tilt)
	var crush: float = maxf(0.032, 1.0 - 0.97 * sink * sink)
	var shape: Vector3 = Vector3(crush, crush * (1.0 - 0.067 * bend - 0.43 * sink), crush)
	var offset: Vector3 = local_push * distance + Vector3.UP * (0.035 * bend - 0.061 * sink)
	var pose: Transform3D = Transform3D(lean.scaled_local(shape), offset)
	transform = previous.interpolate_with(pose, catch) if catch < 1.0 else pose
