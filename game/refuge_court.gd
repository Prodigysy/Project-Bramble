extends "res://game/district_details.gd"

const MAPLE: Color = Color("#c34a24")
const WINE: Color = Color("#80232b")
const WAX: Color = Color("#e6bc7e")


func _init() -> void:
	super(83413)


func dress(parent: Node3D, altar: Vector2, canal: float) -> void:
	var shrine: Vector3 = Vector3(altar.x, 0.0, altar.y)
	for sign_value: int in [-1, 1]:
		var place: Vector3 = shrine + Vector3(sign_value * 1.21, 0.04, 0.66)
		_votive(place)
		_votive(shrine + Vector3(sign_value * 1.29, 0.03, -0.5))
		glade(place, Vector2(0.82, 0.6), FIRE, 7)
	for post: float in [9.4, 12.8, 17.4, 20.6]:
		glow_at(Vector3(post, 1.4, 4.11), 0.97, FIRE, 0.33)
	for x: float in [10.96, 19.03]:
		_window_box(Vector3(x, 0.04, 4.10), 1.89, WINE)
	for x: float in [9.9, 13.3, 16.81, 19.88]:
		_window_box(Vector3(x, 0.025, 17.17), 1.95, MAPLE)
	for spot: Vector3 in [Vector3(8.22, 1.99, 5.36), Vector3(21.3, 2.0, 8.45), Vector3(21.3, 2.0, 12.03),
			Vector3(0.96, 2.02, 13.3), Vector3(29.08, 2.02, 11.6), Vector3(6.08, 1.31, 16.39)]:
		glow_at(spot, 1.25, FIRE, 0.345)
	glade(Vector3(4.05, 0.81, 5.43), Vector2(1.42, 0.39), ICE, 8)
	glade(Vector3(25.71, 0.28, 8.8), Vector2(2.65, 2.48), FIRE, 12)
	_leaves()
	finish_group(parent, "AutumnCourt")
	for i: int in 11:
		var x: float = 9.0 + float(i) * 1.11 + rng.randf_range(-0.25, 0.25)
		var point: Vector3 = Vector3(x, canal + 0.036, rng.randf_range(-4.84, 1.4))
		_lily(point, rng.randf_range(0.76, 1.25))
	for side: int in [-1, 1]:
		for i: int in 4:
			_lily(Vector3(3.2 + side * rng.randf_range(1.96, 3.56), canal + 0.033, 19.2 + i * 0.82), 0.95)
	finish_group(parent, "WaterVotives")


func _lily(pos: Vector3, size: float) -> void:
	var jade: Color = Color("#347064")
	for i: int in 7:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(i) * TAU / 7.0) * size
		var tip: Vector3 = pos + ray * 0.225 + Vector3.UP * 0.14
		form.blade(pos, pos + ray * 0.14 + Vector3.UP * 0.058, tip, ray.cross(Vector3.UP) * 0.075, jade.lerp(GOLD, rng.randf() * 0.59))
	_flame(pos + Vector3.UP * 0.094, size * 0.80)
	glow_at(pos + Vector3.UP * 0.098, 1.04 * size, FIRE, 0.172, Glow.FLOOR)


func _flame(at: Vector3, size: float) -> void:
	var top: Vector3 = at + Vector3.UP * size * 0.215
	form.ellipsoid(at.lerp(top, 0.37), Vector3(0.037, 0.081, 0.037) * size, Color("#ffbd61", 0.17), 6, 4)
	form.rod(at.lerp(top, 0.33), top, 0.043 * size, 0.004, Color("#ff9d3e", 0.22), 5)
	glow_at(at.lerp(top, 0.36), 0.38 * size, FIRE, 0.265)


func _votive(at: Vector3) -> void:
	form.rod(at, at + Vector3.UP * 0.059, 0.271, 0.304, COPPER, 12, true)
	for i: int in 4:
		var shift: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(i) * TAU / 4.0) * 0.148
		var base: Vector3 = at + shift + Vector3.UP * 0.048
		var top: Vector3 = base + Vector3.UP * rng.randf_range(0.15, 0.44)
		form.rod(base, top, 0.074, 0.068, WAX, 8, true)
		_flame(top, rng.randf_range(0.72, 1.18))
	glow_at(at + Vector3.UP * 0.026, 1.22, FIRE, 0.153, Glow.FLOOR)


func _window_box(at: Vector3, width: float, shade: Color) -> void:
	form.box(at + Vector3.UP * 0.14, Vector3(width, 0.28, 0.42), IRON)
	form.box(at + Vector3.UP * 0.31, Vector3(width + 0.058, 0.093, 0.484), COPPER)
	form.box(at + Vector3.UP * 0.366, Vector3(width - 0.066, 0.025, 0.362), INK)
	for i: int in 13:
		var spot: Vector3 = at + Vector3((i - 6) * width / 14.0, 0.354, rng.randf_range(-0.141, 0.15))
		foliage(spot, rng.randf_range(0.32, 0.71), Color("#293f32"), Color("#759156"), 7)
		var flower: Vector3 = spot + Vector3.UP * rng.randf_range(0.24, 0.52)
		form.rod(spot, flower, 0.022, 0.019, PATINA, 4)
		for j: int in 4:
			var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(j) * PI * 0.5)
			form.blade(flower, flower + ray * 0.071, flower + ray * 0.116 + Vector3.UP * 0.063, ray.cross(Vector3.UP) * 0.058, shade.lerp(GOLD, rng.randf() * 0.34))
		form.ellipsoid(flower + Vector3.UP * 0.034, Vector3(0.045, 0.054, 0.045), GOLD, 5, 3)


func _leaves() -> void:
	for bank: Vector2 in [Vector2(2.3, 14.46), Vector2(6.81, 13.2), Vector2(10.21, 15.18), Vector2(18.85, 15.61),
			Vector2(11.1, 6.42), Vector2(19.17, 7.18), Vector2(21.08, 10.02), Vector2(3.12, 19.53)]:
		for i: int in 23:
			var spiral: Vector2 = Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(0.15, 1.81)
			var pos: Vector3 = Vector3(bank.x + spiral.x, rng.randf_range(0.017, 0.026), bank.y + spiral.y * 0.66)
			var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.08, 0.175)
			var tint: Color = WINE.lerp(MAPLE, rng.randf()).lerp(GOLD, rng.randf() * 0.61)
			for j: int in [-1, 0, 1]:
				var axis: Vector3 = ray.rotated(Vector3.UP, j * 0.72) * (1.0 if j == 0 else 0.71)
				form.blade(pos, pos + axis * 0.54, pos + axis, axis.cross(Vector3.UP) * 0.24, tint)
