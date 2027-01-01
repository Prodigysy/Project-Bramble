extends MeshInstance3D

const MODEL: Mesh = preload("res://art/heroes/garruk/crescent.res")
const CENTER: Vector3 = Vector3(0.0, 0.975, 0.0)

var released: bool = false
var launch: Transform3D
var landing: Basis


func _init() -> void:
	mesh = MODEL


func fall(time: float, unit: float) -> void:
	if not released:
		launch = transform
		released = true
		var forward: Vector3 = Vector3(-0.49, 0.0, 0.87).normalized()
		var up: Vector3 = Vector3.UP if launch.basis.z.y >= 0.0 else Vector3.DOWN
		landing = Basis(forward.cross(up), forward, up)
	var t: float = minf(1.0, time / 0.59)
	var pivot: Vector3 = launch * CENTER
	var turn: Basis = launch.basis.orthonormalized().slerp(landing, smoothstep(0.0, 1.0, t))
	turn = turn.scaled(launch.basis.get_scale())
	var rotated: AABB = Transform3D(turn, -(turn * CENTER)) * mesh.get_aabb()
	var bounce: float = sin(PI * smoothstep(0.59, 0.79, time)) * 0.038
	pivot.x = lerpf(pivot.x, -0.91 * unit, 1.0 - (1.0 - t) * (1.0 - t))
	pivot.z += 0.17 * unit * t
	pivot.y = maxf(pivot.y - 4.905 * unit * time * time, -rotated.position.y + bounce * unit)
	transform = Transform3D(turn, pivot - turn * CENTER)
