extends RefCounted

const Form = preload("res://game/cradle_mesh.gd")
const Map = preload("res://game/cradle_map.gd")
const IRON: Color = Color("#353038")
const BRASS: Color = Color("#bb8550")
const TRIM: Color = Color("#e0b172")
const ROCK: Color = Color("#544851")
const EDGE: Color = Color("#7d7065")
const BARK: Color = Color("#482632")
const TWIG: Color = Color("#784137")
const AMBER: Color = Color("#ff94392a")
const IVORY: Color = Color("#ffdf9a12")
const JADE: Color = Color("#4be4c645")
const RUBY: Color = Color("#da273e57")
const BLOOD: Color = Color("#892039")
const VINE: Color = Color("#3d604d")
const COPPER: Color = Color("#9b5836")
const UP: Vector3 = Vector3.UP

var mesh: Form
var rng: RandomNumberGenerator


func _init(batch: Form, dice: RandomNumberGenerator) -> void:
	mesh = batch
	rng = dice


func pillar(base: Vector3, height: float, size: float, cap: bool) -> void:
	var start: Vector3 = base + UP * 0.21
	var end: Vector3 = base + UP * height
	mesh.box(base + UP * 0.11, Vector3(size * 2.8, 0.28, size * 2.8), ROCK)
	mesh.rod(start, end, size, size * 0.77, EDGE, 10, true)
	for k: int in 8:
		var dir: Vector3 = Vector3.RIGHT.rotated(UP, TAU * k / 8.0)
		mesh.rod(start + dir * size, end + dir * size * 0.78, size * 0.12, size * 0.11, ROCK, 5)
	for fraction: float in [0.08, 0.17, 0.88, 0.97]:
		var at: Vector3 = start.lerp(end, fraction)
		var r: float = size * (1.19 - fraction * 0.22)
		mesh.rod(at - UP * 0.07, at + UP * 0.07, r, r, IRON, 12, true)
		mesh.hoop(at, UP, r, 0.034, BRASS, 14)
	if cap:
		mesh.rod(end, end + UP * 0.47, size, size * 0.25, ROCK, 8, true)
		mesh.blade(end + UP * 0.24, end + UP * 0.62, end + UP * 1.24, Vector3.RIGHT * size * 0.55, TRIM)
		mesh.ellipsoid(end + Vector3(0, 0.13, size), Vector3(0.10, 0.21, 0.09), AMBER)


func lantern(at: Vector3, glow: Color) -> void:
	mesh.rod(at, at + UP * 0.65, 0.18, 0.12, IRON, 8, true)
	mesh.rod(at + UP * 0.52, at + UP * 0.66, 0.16, 0.235, BRASS, 8, true)
	mesh.ellipsoid(at + UP * 0.86, Vector3(0.13, 0.25, 0.13), glow)
	mesh.rod(at + UP * 1.12, at + UP * 1.37, 0.21, 0.015, COPPER, 8, true)
	for i: int in 5:
		var side: Vector3 = Vector3.RIGHT.rotated(UP, TAU * i / 5.0) * 0.17
		mesh.tube([at + UP * 0.58, at + side + UP * 0.64, at + side + UP * 1.1, at + UP * 1.18], [0.03, 0.02, 0.02, 0.029], TRIM, 5)


func arch(at: Vector3, span: float, height: float, eye: Color, yaw: float = 0.0) -> void:
	var x: Vector3 = Vector3.RIGHT.rotated(UP, yaw)
	var z: Vector3 = x.cross(UP)
	var peak: Vector3 = at + UP * (height + span * 0.79)
	for signum: int in [-1, 1]:
		var side: Vector3 = x * signum * span
		pillar(at + side, height, 0.37, true)
		var path: PackedVector3Array = PackedVector3Array()
		var trim: PackedVector3Array = PackedVector3Array()
		var width: PackedFloat32Array = PackedFloat32Array()
		var cord: PackedFloat32Array = PackedFloat32Array()
		for j: int in 10:
			var a: float = j / 9.0
			var p: Vector3 = at + side * (1.0 - pow(a, 1.83)) + UP * (height + span * (a - 0.21 * a * a))
			path.append(p)
			trim.append(p + z * 0.265 - UP * 0.06)
			width.append(0.30 - 0.12 * a)
			cord.append(0.036)
			if j in [2, 5, 7]:
				mesh.blade(p, p + UP * 0.34 + side * 0.07, p + UP * 0.76 + side * 0.14, x * 0.13, BRASS)
		mesh.tube(path, width, ROCK, 9)
		mesh.tube(trim, cord, TRIM, 6)
		mesh.rod(at + side * 0.71 + UP * (height * 0.56), path[5], 0.024, 0.017, TRIM, 5)
		lantern(at + side * 0.71 + UP * (height * 0.56 - 1.15), eye)
	for r: float in [0.42, 0.52]:
		mesh.hoop(peak - UP * 0.51, z, r, 0.037, BRASS, 28)
	mesh.blade(peak - UP * 1.26, peak - UP * 0.5, peak + UP * 0.53, x * 0.204, eye)


func alembic(at: Vector3, size: float, fill: Color, broken: bool = false) -> void:
	var foot: Vector3 = at + UP * size * 0.5
	var top: Vector3 = foot + UP * size * 2.75
	mesh.rod(at, foot, size * 1.20, size * 0.92, IRON, 12, true)
	mesh.hoop(foot, UP, size, 0.06, TRIM, 16)
	if not broken:
		mesh.ellipsoid(foot + UP * 1.35 * size, Vector3(0.81, 1.34, 0.81) * size, fill.darkened(0.34), 14, 9)
		mesh.rod(top, top + UP * 0.6 * size, size, size * 0.39, COPPER, 12, true)
		mesh.hoop(top, UP, size, 0.069, BRASS, 18)
		mesh.tube([top, top + UP * size, top + Vector3(0.58, 1.22, 0) * size, top + Vector3(1.46, 1.22, 0) * size, top + Vector3(1.9, 0.57, 0) * size, at + Vector3(1.9, 0, 0) * size], [0.17, 0.14, 0.13, 0.12, 0.12, 0.18], COPPER)
		for j: int in 4:
			mesh.hoop(foot + UP * (0.25 + 0.67 * j) * size, UP, 0.93 * size, 0.036, BRASS, 16)
	for i: int in 8:
		var side: Vector3 = Vector3.RIGHT.rotated(UP, TAU * i / 8.0) * size * 0.9
		if broken:
			mesh.blade(foot + side, foot + side * 1.07 + UP * 0.38, foot + side * 1.42 + UP * rng.randf_range(0.67,1.3), side.cross(UP) * 0.38, fill.darkened(0.45))
		else:
			mesh.rod(foot + side, top + side, 0.053, 0.056, IRON, 6)
		var point: Vector3 = foot + side + UP * rng.randf_range(0.1, 1.69) * size
		mesh.ellipsoid(point, Vector3.ONE * rng.randf_range(0.036, 0.105), fill, 6, 4)



func desk(at: Vector3, yaw: float) -> void:
	var basis: Basis = Basis(UP, yaw)
	mesh.box(at + UP * 0.41, Vector3(2.45, 0.82, 0.84), BARK, basis)
	mesh.box(at + UP * 0.85, Vector3(2.55, 0.105, 0.92), EDGE, basis)
	for i: int in 4:
		var pos: Vector3 = at + basis.x * (0.57 * i - 0.87)
		for y: float in [0.26, 0.61]:
			mesh.box(pos + UP * y + basis.z * 0.426, Vector3(0.52, 0.25, 0.042), TWIG, basis)
			mesh.ellipsoid(pos + UP * y + basis.z * 0.49, Vector3.ONE * 0.055, BRASS, 6, 4)
	for i: int in 9:
		var pos: Vector3 = at + basis * Vector3(rng.randf_range(-1.07, 1.08), 0.91, rng.randf_range(-0.31, 0.29))
		if i < 4:
			mesh.box(pos + UP * i * 0.032, Vector3(0.39, 0.026, 0.25), Color("#d4ae7e"), Basis(UP, yaw + rng.randf_range(-0.65, 0.65)))
		else:
			var tone: Color = JADE if i % 2 == 0 else AMBER
			mesh.ellipsoid(pos + UP * 0.13, Vector3(0.11, 0.15, 0.11), tone.darkened(0.33))
			mesh.rod(pos + UP * 0.15, pos + UP * 0.36, 0.057, 0.035, TRIM, 6, true)


func egg(at: Vector3, size: float) -> void:
	var top: Vector3 = at + UP * size * 2.71
	mesh.ellipsoid(at + UP * size * 1.24, Vector3(0.82, 1.36, 0.82) * size, Color("#6a2133"))
	for j: int in 7:
		var side: Vector3 = Vector3.RIGHT.rotated(UP, j * TAU / 7.0) * size
		var bud: Vector3 = at + side * 0.98 + UP * size
		mesh.tube([at + side * 1.9, bud, top + side * 0.46, top - side * 0.25 + UP * 0.25], [0.23 * size, 0.17 * size, 0.096 * size, 0.018], BARK, 7)
		mesh.ellipsoid(bud - side * 0.21 + UP * size * 0.37, Vector3(0.14, 0.37, 0.14) * size, RUBY)
		mesh.blade(bud, bud + side * 0.3 + UP * 0.3, bud + side * 0.69 + UP * size, side.cross(UP) * 0.21, TWIG)


func astrolabe(at: Vector3, radius: float, tone: Color) -> void:
	mesh.rod(at, at + UP * 0.47, radius * 0.72, radius * 0.51, ROCK, 10, true)
	var middle: Vector3 = at + UP * (radius + 0.31)
	for i: int in 4:
		var axis: Vector3 = Vector3.BACK.rotated(UP, i * 0.91).rotated(Vector3.RIGHT, i * 0.42)
		mesh.hoop(middle, axis, radius * (1.0 - i * 0.106), 0.049, BRASS if i % 2 == 0 else TRIM, 32)
	mesh.blade(middle - UP * radius * 0.66, middle, middle + UP * radius * 0.81, Vector3.RIGHT * radius * 0.34, tone)
	for j: int in 12:
		var dir: Vector3 = UP.rotated(Vector3.BACK, j * TAU / 12.0)
		mesh.rod(middle + dir * radius * 0.94, middle + dir * radius * 1.09, 0.038, 0.072, COPPER)


func trim_room(room: int, centre: Vector3) -> void:
	match room:
		Map.Place.ENTRANCE:
			arch(centre + Vector3(0, -0.5, 6.43), 2.16, 1.76, JADE)
			for k: int in [-1, 1]:
				alembic(centre + Vector3(4.62 * k, 0, -3.1), 0.71, JADE, k > 0)
				desk(centre + Vector3(3.82 * k, 0, -4.35), -0.82 * k)
				pillar(centre + Vector3(5.96 * k, 0, 0.64), 1.58, 0.38, false)
		Map.Place.LAB:
			for k: int in [-1, 1]:
				alembic(centre + Vector3(4.42 * k, 0, -5.15), 0.86, JADE, k < 0)
				desk(centre + Vector3(5.77 * k, 0, -3.45), -1.14 * k)
				desk(centre + Vector3(4.65 * k, 0, 4.77), 0.78 * k)
				astrolabe(centre + Vector3(3.21 * k, 0, 5.95), 0.69, AMBER)
		Map.Place.NURSERY:
			for k: int in 11:
				var pos: Vector3 = centre + Vector3.LEFT.rotated(UP, k * 0.41 - 2.54) * rng.randf_range(6.13, 6.74)
				egg(pos, rng.randf_range(0.52, 1.07))
				egg(pos + Vector3(0.67, 0, -0.39), rng.randf_range(0.24, 0.5))
			arch(centre + Vector3(-3.92, 0, -5.41), 1.74, 2.75, RUBY, 0.59)
		Map.Place.RELIQUARY:
			astrolabe(centre + Vector3(1.33, 0, -6.03), 1.72, AMBER)
			for k: int in 6:
				var a: float = k * 0.53 - 1.12
				var pos: Vector3 = centre + Vector3.RIGHT.rotated(UP, a) * 6.88
				pillar(pos, 2.47 + sin(a) * 1.22, 0.52, true)
				if k > 0:
					lantern(pos - Vector3.RIGHT.rotated(UP, a - 0.14) * 0.89, AMBER)
		Map.Place.BRIDGE:
			for k: int in [-1, 1]:
				astrolabe(centre + Vector3(k * 2.64, 0, 0), 0.68, RUBY)
		Map.Place.HEART:
			arch(centre + Vector3(0, -0.52, -10.14), 2.71, 3.93, RUBY)
			for k: int in [-1, 1]:
				arch(centre + Vector3(k * 7.32, -0.32, -7.24), 2.4, 3.4, RUBY, -0.79 * k)
				for i: int in 4:
					var pos: Vector3 = centre + Vector3(k * 10.91, -0.58, 0).rotated(UP, k * (0.28 - 0.41 * i))
					pillar(pos, 3.79 - 0.64 * i, 0.51, true)
					egg(pos + Vector3(0.68 * k, -0.08, 0.47), 0.72)
