extends Node3D

enum Kind { BITER, MOTH, GARDENER, KNOT, CYST, HEART }

const Form = preload("res://game/cradle_mesh.gd")
const Relics = preload("res://game/cradle_relics.gd")
const UP: Vector3 = Vector3.UP
const FORWARD: Vector3 = Vector3.BACK
const RIGHT: Vector3 = Vector3.RIGHT
const SHELL: Color = Color("#451b36")
const CARAPACE: Color = Color("#7d3046")
const FLESH: Color = Color("#c92e4978")
const EYE: Color = Color("#ffd38609")
const BEAK: Color = Color("#ecce96")
const CLAW: Color = Color("#b17d55")
const WING: Color = Color("#358f8a")
const TIP: Color = Color("#a3efc759")
const GOLD: Color = Color("#faab3b40")

var kind: Kind
var material: ShaderMaterial
var body: Node3D = Node3D.new()
var core: MeshInstance3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var petals: Array[Node3D] = []
var guard: MeshInstance3D
var direction: Vector2 = Vector2.DOWN
var stride: float = 0.0
var strike: float = 0.0
var shielded: bool = false
var raised: bool = false
var elite: bool = false
var opening: float = 0.0
var risen: float = 0.0
var age: float = 0.0
var last_flash: float = 0.0


func make(type: Kind, finish: ShaderMaterial, enraged: bool = false) -> void:
	kind = type
	elite = enraged
	material = finish.duplicate() as ShaderMaterial
	add_child(body)
	match kind:
		Kind.BITER:
			_biter()
		Kind.MOTH:
			_moth()
		Kind.GARDENER:
			_gardener()
		Kind.KNOT:
			_knot()
		Kind.CYST, Kind.HEART:
			_heart(kind == Kind.HEART)
	if enraged:
		var crown: Form = Form.new()
		for j: int in 5:
			var dir: Vector3 = RIGHT.rotated(UP, TAU * j / 5.0)
			crown.blade(dir * 0.21, dir * 0.32 + UP * 0.26, dir * 0.49 + UP * 0.61, dir.cross(UP) * 0.14, GOLD)
		crown.attach(body, material, "Crown").position = Vector3(0,0.24,-0.16)


func _biter() -> void:
	var shell: Form = Form.new()
	shell.ellipsoid(Vector3(0,0,-0.18), Vector3(0.325,0.36,0.57), SHELL, 12, 8)
	for i: int in 5:
		var size: float = 1.0 - 0.086 * i
		var point: Vector3 = Vector3(0,0.096 - i * 0.018,0.14 - i * 0.178)
		shell.ellipsoid(point, Vector3(0.374,0.329,0.263) * size, CARAPACE if i % 2 == 0 else Relics.TWIG, 10, 5)
		shell.blade(point + UP * size * 0.22, point + UP * size * 0.38, point + Vector3(0,0.57,-0.19) * size, RIGHT * 0.091, CLAW)
	shell.ellipsoid(FORWARD * 0.36, Vector3(0.33,0.30,0.31), SHELL)
	for side: int in [-1, 1]:
		var dir: Vector3 = RIGHT * side
		shell.ellipsoid(Vector3(side * 0.17,0.106,0.592), Vector3(0.082,0.075,0.071), EYE)
		shell.tube([dir * 0.18 + FORWARD * 0.36, dir * 0.32 + Vector3(0,0.32,0.45), dir * 0.45 + Vector3(0,0.56,0.31), dir * 0.52 + Vector3(0,0.68,0.11)], [0.133,0.075,0.048,0.004], BEAK)
		var jaw: Form = Form.new()
		jaw.tube([Vector3.ZERO,dir * 0.17 + FORWARD * 0.19, dir * 0.12 + Vector3(0,0.03,0.38),dir * -0.07 + Vector3(0,0.07,0.53)], [0.12,0.10,0.063,0.007], CLAW)
		var pivot: MeshInstance3D = jaw.attach(body, material, "Jaw")
		pivot.position = dir * 0.19 + Vector3(0,-0.08,0.36)
		arms.append(pivot)
		for j: int in 3:
			var leg: Form = Form.new()
			var k: Vector3 = dir * (0.32 + 0.044 * j) + Vector3(0,0.14,0.17 - j * 0.15)
			var foot: Vector3 = k + dir * 0.16 - UP * 0.59
			leg.rod(Vector3.ZERO, k, 0.083, 0.073, CARAPACE)
			leg.tube([k, foot.lerp(k,0.33) + dir * 0.08, foot], [0.092,0.049,0.009], CLAW)
			var joint: MeshInstance3D = leg.attach(body, material, "Foot")
			joint.position = dir * 0.19 + Vector3(0,-0.02,0.25 - j * 0.26)
			legs.append(joint)
	core = shell.attach(body, material, "Mandibles")


func _moth() -> void:
	var shell: Form = Form.new()
	shell.ellipsoid(Vector3(0,0,-0.09), Vector3(0.18,0.19,0.55), SHELL)
	for j: int in 4:
		shell.ellipsoid(Vector3(0,0.02,-0.24 - j * 0.13), Vector3(0.14,0.15,0.18) * (1.0 - j * 0.13), TIP if j % 2 == 0 else WING)
	shell.ellipsoid(FORWARD * 0.32, Vector3(0.21,0.20,0.24), BEAK)
	for side: int in [-1, 1]:
		var x: Vector3 = RIGHT * side
		shell.ellipsoid(Vector3(side * 0.135,0.065,0.46), Vector3(0.079,0.07,0.064), EYE)
		shell.tube([FORWARD * 0.33, x * 0.18 + Vector3(0,0.26,0.51), x * 0.38 + Vector3(0,0.36,0.70)], [0.056,0.032,0.01], BEAK)
		var wing: Form = Form.new()
		for j: int in 5:
			var size: float = 1.16 - j * 0.135
			var blade: Vector3 = x * size + Vector3(0,0.08,0.63 - 0.40 * j)
			var bend: Vector3 = blade * 0.65 + UP * 0.095
			wing.blade(Vector3.ZERO, bend, blade, FORWARD * 0.273, WING if j % 2 == 0 else Color("#276476"))
			wing.rod(UP * 0.054, bend + UP * 0.094, 0.025, 0.012, BEAK, 4)
			wing.ellipsoid(bend + UP * 0.09, Vector3(0.112,0.042,0.087), TIP, 7, 4)
		wing.tube([Vector3.ZERO,x * 0.58 + Vector3(0,0.21,0.59), x * 1.18 + Vector3(0,0.08,0.64)], [0.046,0.031,0.006], Relics.TRIM)
		var pivot: MeshInstance3D = wing.attach(body, material, "Wing")
		pivot.position = x * 0.086
		arms.append(pivot)
		shell.tube([Vector3.ZERO, x * 0.12 + Vector3(0,-0.31,-0.36),x * 0.32 + Vector3(0,-0.48,-0.87)], [0.033,0.024,0.003], TIP)
	core = shell.attach(body, material, "Lantern")


func _gardener() -> void:
	var shell: Form = Form.new()
	shell.ellipsoid(Vector3.ZERO, Vector3(0.52,0.68,0.43), Relics.BARK, 12, 8)
	shell.ellipsoid(UP * 0.39 + FORWARD * 0.28, Vector3(0.278,0.43,0.27), BEAK)
	for i: int in 6:
		var y: float = -0.38 + i * 0.14
		shell.ellipsoid(Vector3(0,y,-0.05), Vector3(0.48 + 0.043 * i,0.196,0.38), Relics.TWIG, 10, 5)
		shell.ellipsoid(Vector3(0,y,0.39), Vector3(0.12,0.18,0.11), GOLD, 7, 5)
	for side: int in [-1, 1]:
		var dir: Vector3 = RIGHT * side
		shell.ellipsoid(dir * 0.11 + Vector3(0,0.47,0.53), Vector3(0.061,0.089,0.049), SHELL)
		shell.blade(dir * 0.19 + UP * 0.49, dir * 0.41 + UP * 0.87, dir * 0.72 + UP * 1.31, RIGHT * 0.143, CLAW)
		shell.ellipsoid(dir * 0.61 + UP * 0.34, Vector3(0.385,0.32,0.38), Relics.VINE)
		for j: int in 5:
			var base: Vector3 = dir * (0.32 + j * 0.13) + Vector3(0,0.54,-0.06)
			shell.blade(base, base + dir * 0.12 + UP * 0.22, base + dir * 0.32 + Vector3(0,0.39,-0.24), FORWARD * 0.24, Color("#748249"))
		var arm: Form = Form.new()
		var elbow: Vector3 = dir * 0.295 + Vector3(0,-0.58,0.061)
		var fist: Vector3 = dir * 0.22 + Vector3(0,-1.03,0.49)
		arm.rod(Vector3.ZERO, elbow, 0.21, 0.14, Relics.BARK, 8)
		arm.rod(elbow, fist, 0.26, 0.34, Relics.TWIG, 9)
		arm.ellipsoid(fist, Vector3(0.31,0.33,0.29), CARAPACE)
		for i: int in 3:
			var at: Vector3 = fist + dir * (i - 1) * 0.17
			arm.tube([at, at + Vector3(0,-0.08,0.28), at + Vector3(0,-0.35,0.44)], [0.131,0.107,0.003], BEAK)
		var limb: MeshInstance3D = arm.attach(body, material, "Claw")
		limb.position = dir * 0.59 + UP * 0.23
		arms.append(limb)
		var leg: Form = Form.new()
		leg.tube([Vector3.ZERO,dir * 0.11 + Vector3(0,-0.47,0.13),dir * 0.2 + Vector3(0,-1.03,-0.17)], [0.238,0.186,0.146], Relics.TWIG)
		leg.ellipsoid(dir * 0.2 + Vector3(0,-1.01,0), Vector3(0.25,0.146,0.36), Relics.BARK)
		var root: MeshInstance3D = leg.attach(body, material, "Stilt")
		root.position = dir * 0.21 - UP * 0.22
		legs.append(root)
	core = shell.attach(body, material, "Mask")


func _knot() -> void:
	var seed: Form = Form.new()
	for i: int in 7:
		var dir: Vector3 = RIGHT.rotated(UP, TAU * i / 7.0)
		seed.tube([dir * 1.04, dir * 0.55 + UP * 0.23, dir * 0.34 + UP * 0.75, dir * 0.28 + UP * 0.99], [0.015,0.188,0.12,0.032], CARAPACE)
		seed.blade(dir * 0.25, dir * 0.52 + UP * 0.44, dir * 0.83 + UP * 1.19, dir.cross(UP) * 0.21, CLAW)
	seed.attach(body, material, "Nest")
	var shard: Form = Form.new()
	shard.blade(-UP * 0.57, Vector3.ZERO, UP * 0.82, RIGHT * 0.32, EYE)
	shard.blade(-UP * 0.46, Vector3.ZERO, UP * 0.73, FORWARD * 0.28, GOLD)
	shard.hoop(Vector3.ZERO, UP, 0.47, 0.039, GOLD)
	shard.hoop(Vector3.ZERO, FORWARD, 0.56, 0.029, BEAK)
	core = shard.attach(body, material, "Thread")


func _heart(boss: bool) -> void:
	var bulb: Form = Form.new()
	bulb.ellipsoid(Vector3.ZERO, Vector3(1.05,1.33,0.98), CARAPACE, 20, 12)
	for i: int in 10:
		var dir: Vector3 = RIGHT.rotated(UP, i * TAU / 10.0)
		var mid: Vector3 = dir * 0.82 + UP * 0.09
		bulb.ellipsoid(mid, Vector3(0.307,1.091,0.295), FLESH if i % 2 == 0 else Color("#81243a"), 10, 8)
		bulb.tube([dir * 0.31 - UP, mid * 1.39, dir * 0.76 + UP * 0.91, dir * 0.25 + UP * 1.41], [0.038,0.048,0.034,0.012], Relics.AMBER, 5)
	for j: int in 3:
		var base: Vector3 = FORWARD * 1.07 + RIGHT * (j - 1) * 0.42
		base += UP * (0.36 - 0.32 * absf(j - 1))
		bulb.ellipsoid(base, Vector3(0.249,0.318,0.21), SHELL)
		bulb.ellipsoid(base + FORWARD * 0.128, Vector3(0.151,0.213,0.16), EYE)
		bulb.ellipsoid(base + FORWARD * 0.265, Vector3(0.043,0.16,0.031), SHELL)
	core = bulb.attach(body, material, "Pulse")
	for j: int in 8:
		var turn: float = TAU * j / 8.0
		var petal: Form = Form.new()
		var start: Vector3 = FORWARD * 0.31 - UP * 1.34
		var mid: Vector3 = FORWARD * 1.37 + UP * 0.22
		var tip: Vector3 = FORWARD * 0.49 + UP * (1.69 + (j % 2) * 0.5)
		petal.blade(start, mid, tip, RIGHT * 0.65, SHELL if j % 2 else CARAPACE)
		petal.tube([start,mid + FORWARD * 0.27,tip], [0.103,0.084,0.005], CLAW)
		for signum: int in [-1,1]:
			var edge: Vector3 = mid + RIGHT * 0.63 * signum
			petal.tube([start,edge,tip], [0.107,0.038,0.009], Relics.BRASS, 6)
			petal.blade(edge - UP * 0.38, edge, edge + FORWARD * 0.49 + UP * 0.61, RIGHT * 0.12, BEAK)
		var axis: Node3D = Node3D.new()
		body.add_child(axis)
		axis.rotation.y = turn
		axis.position.y = -1.29
		var shell: MeshInstance3D = petal.attach(axis, material, "Sepal")
		shell.position.y = 1.29
		petals.append(axis)
	var veil: Form = Form.new()
	veil.hoop(Vector3.ZERO, UP, 1.96, 0.041, Relics.JADE, 42)
	veil.hoop(UP * 0.16, UP, 1.91, 0.022, TIP, 42)
	for i: int in 9:
		var dir: Vector3 = RIGHT.rotated(UP, TAU * i / 9.0)
		var at: Vector3 = dir * 1.965
		veil.blade(at - UP * 0.29, at, at + UP * 0.29, dir.cross(UP) * 0.14, TIP)
	guard = veil.attach(body, material, "Ward", false)
	if not boss:
		return
	var diadem: Form = Form.new()
	for j: int in 7:
		var x: float = (j - 3) / 3.0
		var base: Vector3 = Vector3(x * 0.92,0.54,-0.42)
		var bend: Vector3 = base + Vector3(x * 0.42,1.18,-0.23)
		var point: Vector3 = bend + Vector3(x * 0.66,1.24 - absf(x) * 0.72,0.56)
		diadem.tube([base,bend,point], [0.25,0.131,0.004], BEAK, 8)
		diadem.ellipsoid(bend + FORWARD * 0.13, Vector3(0.091,0.178,0.083), FLESH)
	for side: int in [-1,1]:
		diadem.tube([UP * 0.31, Vector3(side * 1.53,1.32,-0.63), Vector3(side * 2.19,1.47,-0.67), Vector3(side * 2.45,2.1,-0.79), Vector3(side * 2.26,2.61,-0.16)], [0.22,0.276,0.181,0.086,0.01], CLAW, 9, 0.12)
	diadem.attach(body, material, "Diadem")
	for j: int in 8:
		var root: Form = Form.new()
		root.tube([FORWARD * 0.43,Vector3(0,0.35,1.27),Vector3(0,0.78,1.83),Vector3(0,-0.24,2.39),Vector3(0,-1.82,2.89)], [0.284,0.229,0.247,0.149,0.033], Relics.TWIG, 9, 0.13)
		root.blade(Vector3(0,0.34,1.41),Vector3(0,0.85,1.94),Vector3(0,1.49,2.36),RIGHT * 0.28, CLAW)
		root.ellipsoid(Vector3(0,0.85,1.94), Vector3(0.166,0.161,0.16), FLESH)
		var leg: MeshInstance3D = root.attach(body, material, "Tendon")
		leg.rotation.y = (TAU * j + PI) / 8.0
		legs.append(leg)


func pose(delta: float, flash: float, dying: float = 0.0) -> void:
	age += delta
	var t: float = age
	var pulse: float = 0.5 + 0.5 * sin(t * 4.7)
	var size: float = (1.22 if elite else 1.0) * (1.0 - dying * dying * 0.86)
	size *= lerpf(0.31, 1.0, smoothstep(0.0, 0.32, t))
	if flash != last_flash:
		last_flash = flash
		material.set_shader_parameter("scorch", flash * 0.7)
	if not direction.is_zero_approx():
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.y), 1.0 - exp(-10.0 * delta))
	match kind:
		Kind.BITER:
			body.position.y = 0.46 + 0.052 * sin(t * 22.0) * stride - strike * 0.118
			body.rotation.x = strike * 0.27
			for i: int in legs.size():
				var step: float = sin(t * 17.4 + i * PI) * stride
				legs[i].rotation.x = step * 0.57
				legs[i].position.y = -0.02 + maxf(step, 0.0) * 0.135
			arms[0].rotation.y = -0.9 * strike - 0.12 * pulse
			arms[1].rotation.y = -arms[0].rotation.y
		Kind.MOTH:
			body.position.y = 1.34 + 0.13 * sin(t * 4.75) + 0.32 * strike
			body.rotation.x = strike * 0.35 + sin(t * 5.2) * 0.079
			arms[0].rotation.z = -lerpf(0.21 + 0.62 * sin(t * 16.37), 1.08, strike)
			arms[1].rotation.z = -arms[0].rotation.z
		Kind.GARDENER:
			var step: float = sin(t * 6.0) * stride
			body.position.y = 1.34 + 0.099 * absf(step)
			body.rotation.x = -strike * 0.25
			body.rotation.z = 0.092 * step
			for i: int in 2:
				var s: float = step * (1.0 if i == 0 else -1.0)
				legs[i].rotation.x = s * 0.52
				arms[i].rotation.x = -s * 0.4 - strike * 2.46
		Kind.KNOT:
			core.position.y = 1.16 + 0.15 * pulse
			core.rotation.y = t * 1.79
			core.scale = Vector3.ONE * (0.9 + pulse * 0.19)
		Kind.CYST, Kind.HEART:
			opening = move_toward(opening, 0.0 if shielded else 1.0, delta * 2.9)
			risen = move_toward(risen, 1.0 if raised else 0.0, delta * 1.4)
			var beat: float = pow(pulse, 3.0) + 0.42 * pow(1.0 - pulse, 5.0)
			size *= 0.62 if kind == Kind.CYST else 1.0
			body.position.y = 1.32 + risen * 0.49 + beat * 0.076 + 0.29 * strike
			body.rotation.z = sin(t * 5.6) * stride * 0.058
			core.scale = Vector3.ONE * (0.96 + 0.098 * beat + 0.063 * strike)
			guard.visible = shielded
			guard.rotation.y = -t * 0.49
			guard.position.y = 0.73 * sin(t * 2.38)
			for i: int in petals.size():
				petals[i].rotation.x = opening * (0.93 + 0.089 * sin(t * 3.0 + i) - 0.32 * strike)
			for i: int in legs.size():
				legs[i].rotation.x = 0.231 * (1.0 - risen) - stride * 0.18 * maxf(sin(i * PI + t * 8.5), 0.0)
				legs[i].rotation.y = (TAU * i + PI) / 8.0 + stride * sin(t * 8.5 + i * PI) * 0.18
	body.position.y *= size
	body.scale = Vector3(size, size * (1.0 - dying * 0.68), size)
	body.rotation.z += dying * 0.028
