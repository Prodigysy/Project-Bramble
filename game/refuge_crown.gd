extends "res://game/district_details.gd"

const BRASS: Color = Color("#c99054")
const BRONZE: Color = Color("#503127")
const JADE: Color = Color("#57dcb9")
const HUES: Array[Color] = [Color("#ff664c"), Color("#ffb22e"), Color("#99cfff")]


func _init() -> void:
	super(37561)


func hearth(parent: Node3D, posts: PackedVector3Array) -> void:
	for post: Vector3 in posts:
		var rim: Vector3 = post + Vector3.UP * 0.374
		form.rod(post, post + Vector3.UP * 0.086, 0.241, 0.186, INK, 16, true)
		form.rod(post + Vector3.UP * 0.086, rim - Vector3.UP * 0.15, 0.175, 0.111, COPPER, 12)
		form.hoop(post + Vector3.UP * 0.093, Vector3.UP, 0.176, 0.021, GOLD, 16)
		form.rod(rim - Vector3.UP * 0.204, rim, 0.121, 0.343, BRONZE, 20, true)
		form.hoop(rim - Vector3.UP * 0.043, Vector3.UP, 0.31, 0.034, COPPER, 20)
		form.hoop(rim, Vector3.UP, 0.339, 0.018, GOLD, 20)
		for index: int in 10:
			var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(index) * TAU / 10.0)
			var foot: Vector3 = rim + ray * 0.137 - Vector3.UP * 0.2
			var shoulder: Vector3 = rim + ray * 0.364 - Vector3.UP * 0.038
			var tip: Vector3 = rim + ray * 0.325 + Vector3.UP * (0.117 if index % 2 == 0 else 0.063)
			form.blade(foot, shoulder, tip, ray.cross(Vector3.UP) * 0.064, BRASS)
			form.rod(foot, shoulder + ray * 0.025, 0.012, 0.019, GOLD, 5)
			var coal: Vector3 = rim + ray * rng.randf_range(0.142, 0.194)
			form.ellipsoid(coal, Vector3(0.105, 0.038, 0.10), Color("#da4916", 0.31), 6, 3)
			form.ellipsoid(coal + Vector3.UP * 0.021, Vector3(0.077, 0.033, 0.069), Color("#551904"), 5, 3)
		glow_at(rim + Vector3.UP * 0.14, 1.28, FIRE, 0.34)
	finish_group(parent, "EmberCups")


func garland(parent: Node3D, ranks: Array[int], lessons: PackedInt32Array, awake: bool) -> void:
	var center: Vector3 = Vector3(15.15, 1.97, 4.15)
	for side: int in 2:
		var sign_x: float = -1.0 if side == 0 else 1.0
		var twig: Vector3 = center + Vector3(sign_x * 1.56, -1.07, 0.0)
		var base: Vector3 = center + Vector3(sign_x * 1.59, -0.73, 0.0)
		form.rod(twig, base, 0.044, 0.036, BRASS)
		form.rod(base, center + Vector3(sign_x * 1.17, -0.34, 0.0), 0.024, 0.018, BRASS)
		twig = base
		for k: int in 6:
			var part: float = float(k + 1) / 7.0
			var angle: float = 1.48 - part * 1.39
			var node: Vector3 = center + Vector3(sign_x * sin(angle) * 1.83, cos(angle) * 1.44 - 0.91, 0.037 * sin(8.0 * part))
			var rank: int = ranks[k * 2 + side]
			var axis: Vector3 = Vector3(sign_x * sin(angle), cos(angle), -0.085)
			var spread: Vector3 = axis.cross(Vector3.BACK)
			var height: float = 0.184 + float(rank) * 0.076
			var tip: Vector3 = node + axis * height
			var hull: Vector3 = node + axis * height * 0.47
			form.rod(twig, node, 0.031, 0.024, BRASS, 7)
			form.blade(node, hull, tip, spread * height * 0.32, GOLD if rank > 0 else COPPER)
			var enamel: Color = Color(JADE.lerp(Color("#e1ffa4"), float(rank) * 0.122), 0.48) if rank > 0 else PATINA
			form.blade(node.lerp(tip, 0.08) + Vector3.BACK * 0.019, hull + Vector3.BACK * 0.03, tip.lerp(node, 0.095) + Vector3.BACK * 0.013, spread * height * 0.21, enamel)
			form.ellipsoid(node, Vector3.ONE * 0.051, GOLD, 7, 4)
			if rank > 0:
				glow_at(hull, 0.57, JADE, 0.25)
			twig = node
		form.rod(twig, center + Vector3.UP * 0.53, 0.025, 0.02, GOLD)
	var gem: Vector3 = center + Vector3.UP * 0.39 + Vector3.BACK * 0.123
	form.hoop(gem, Vector3.BACK, 0.34, 0.032, BRASS, 28)
	form.hoop(gem, Vector3.BACK, 0.281, 0.012, GOLD, 24)
	var low: Vector3 = gem + Vector3.DOWN * 0.365
	var high: Vector3 = gem + Vector3.UP * 0.524
	form.blade(low, gem, high, Vector3.RIGHT * 0.185, GOLD)
	form.blade(low + Vector3(0.0, 0.081, 0.043), gem + Vector3.BACK * 0.061, high + Vector3(0.0, -0.101, 0.044), Vector3.RIGHT * 0.129, Color(JADE, 0.34) if awake else IRON)
	if awake:
		glow_at(gem + Vector3.BACK * 0.16, 1.37, JADE, 0.43)
		glade(gem, Vector2(0.86, 0.4), JADE, 9)
	for i: int in 3:
		if lessons[i] <= 0:
			continue
		var root: Vector3 = center + Vector3(0.57 * (i - 1), -0.08 * absf(i - 1), 0.155)
		var end: Vector3 = root - Vector3.UP * (0.23 + (0.18 if i == 1 else 0.0))
		form.rod(root, end, 0.014, 0.012, GOLD, 6)
		for bead: int in lessons[i]:
			form.ellipsoid(root.lerp(end, (bead + 0.5) / lessons[i]), Vector3.ONE * 0.038, Color(HUES[i], 0.31), 6, 4)
		var radius: float = 0.077 + 0.015 * lessons[i]
		var point: Vector3 = end + Vector3.DOWN * radius
		form.hoop(point, Vector3.BACK, radius, 0.014, GOLD, 14)
		form.blade(end, point, end + Vector3.DOWN * radius * 2.67, Vector3.RIGHT * radius * 0.83, Color(HUES[i], 0.38))
		glow_at(point, 0.69, HUES[i], 0.34)
	finish_group(parent, "RootCrown")


func maple_leaf() -> ArrayMesh:
	var lower: Vector3 = Vector3.FORWARD * 0.044
	for i: int in range(-2, 3):
		var axis: Vector3 = Vector3.BACK.rotated(Vector3.UP, float(i) * 0.72)
		var tip: Vector3 = lower + axis * (0.157 - absf(i) * 0.033) + Vector3.UP * 0.016
		var vein: Vector3 = lower.lerp(tip, 0.47) + Vector3.UP * 0.014
		form.blade(lower, vein, tip, axis.cross(Vector3.UP) * 0.042, Color("#ce4820").lerp(GOLD, rng.randf() * 0.56))
	form.rod(lower, lower + Vector3.FORWARD * 0.058, 0.005, 0.002, GOLD, 4)
	return form.build(finish)


func flotilla(parent: Node3D) -> PackedVector3Array:
	var lanterns: PackedVector3Array = PackedVector3Array()
	for i: int in 5:
		var at: Vector3 = Vector3(float(i - 2) * 1.17, 0.0, sin(float(i) * 1.93) * 0.64)
		var size: float = 1.0 if i == 2 else rng.randf_range(0.41, 0.64)
		var candle: Vector3 = at + Vector3.UP * size * 0.13
		var cap: Vector3 = candle + Vector3.UP * size * 0.70
		var color: Color = Color("#ff9840", 0.18) if i == 2 else Color("#ffa859", 0.27)
		form.rod(at, candle, 0.14 * size, 0.29 * size, BRONZE, 8, true)
		form.rod(candle, cap, 0.207 * size, 0.184 * size, color, 8, true)
		for edge: int in 8:
			var axis: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * float(edge) / 8.0) * size
			var tip: Vector3 = at + axis * 0.49 + Vector3.UP * 0.293 * size
			form.blade(at, at.lerp(tip, 0.51) + Vector3.DOWN * 0.086 * size, tip, axis.cross(Vector3.UP) * 0.148, PATINA if edge % 2 == 0 else BRASS)
			form.rod(candle + axis * 0.202, cap + axis * 0.183, size * 0.018, size * 0.016, IRON, 4)
		form.hoop(cap, Vector3.UP, 0.193 * size, 0.029 * size, BRASS, 12, 4)
		form.rod(cap, cap + Vector3.UP * 0.124 * size, 0.20 * size, 0.037 * size, COPPER, 8)
		glow_at(candle.lerp(cap, 0.58), 0.62 * size, FIRE, 0.54)
		lanterns.append(Vector3(at.x, size, at.z))
	finish_group(parent, "Lanterns")
	return lanterns
