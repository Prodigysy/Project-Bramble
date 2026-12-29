extends "res://game/district_details.gd"

const JUTE: Color = Color("#956e45")
const SILT: Color = Color("#525548")
const MOSS: Color = Color("#77834c")


func _init() -> void:
	super(825671)


func dress(parent: Node3D) -> void:
	for corner: Vector2 in [Vector2(7.7, 37.2), Vector2(13.7, 44.8), Vector2(19.8, 39.9), Vector2(26.0, 34.7)]:
		_drain(corner, Vector3.RIGHT, 1.75)
	for at: Vector2 in [Vector2(15.91, 33.25), Vector2(21.57, 34.58), Vector2(15.62, 46.14)]:
		_mooring(at, ICE)
	_reed_bed(Vector2(19.1, 45.38), 3.8, 7)
	finish_group(parent, "LockFork")
	_cargo()
	finish_group(parent, "Rigging")
	_bells()
	finish_group(parent, "BellRopes")
	_floodplain()
	finish_group(parent, "OrchardCauseway")
	_eels()
	finish_group(parent, "WeirMoorings")
	_pump()
	finish_group(parent, "CopperSpillways")


func _flat(pos: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(pos.x, height, pos.y)


func _drain(pos: Vector2, axis: Vector3, length: float) -> void:
	var center: Vector3 = _flat(pos, 0.021)
	var facing: Basis = Basis(Vector3.UP, 0.0 if axis.x > 0.0 else PI * 0.5)
	var side: Vector3 = axis.cross(Vector3.UP)
	form.box(center, Vector3(length + 0.14, 0.025, 0.53), INK, facing)
	form.box(center + Vector3.UP * 0.009, Vector3(length, 0.014, 0.26), Color("#142d30"), facing)
	for sign_value: int in [-1, 1]:
		var brim: Vector3 = center + side * 0.221 * sign_value + Vector3.UP * 0.018
		form.box(brim, Vector3(length + 0.08, 0.037, 0.062), COPPER, facing)
		for edge: int in [-1, 1]:
			var bolt: Vector3 = brim + axis * (length * 0.5 - 0.1) * edge
			form.rod(bolt, bolt + Vector3.UP * 0.037, 0.043, 0.033, GOLD, 6, true)
	var bars: int = maxi(4, roundi(length / 0.166))
	for i: int in range(bars + 1):
		var rib: Vector3 = center + axis * length * (float(i) / float(bars) - 0.5)
		form.box(rib + Vector3.UP * 0.021, Vector3(0.073, 0.033, 0.39), PATINA if i % 4 == 0 else IRON, facing)


func _mooring(pos: Vector2, tint: Color) -> void:
	var foot: Vector3 = _flat(pos)
	var cap: Vector3 = foot + Vector3.UP * 0.49
	form.rod(foot, cap, 0.21, 0.164, IRON, 8)
	form.rod(cap, cap + Vector3.UP * 0.096, 0.239, 0.213, COPPER, 8, true)
	for i: int in 3:
		form.hoop(foot + Vector3.UP * (0.25 + float(i) * 0.066), Vector3.UP, 0.19, 0.039, JUTE, 10, 4)
	lamp(cap + Vector3.UP * 0.048, 0.69, tint, 0.86)
	for i: int in 3:
		var coil: Vector3 = foot + Vector3(0.34 + 0.027 * i, 0.046 + i * 0.049, 0.1)
		form.hoop(coil, Vector3.UP, 0.26 + 0.01 * i, 0.041, JUTE, 12, 4)


func _cargo() -> void:
	for line: float in [23.68, 30.72]:
		_drain(Vector2(35.84, line), Vector3.RIGHT, 3.32)
		_drain(Vector2(52.62, line), Vector3.RIGHT, 3.32)
	for x: float in [38.24, 45.54]:
		var foot: Vector3 = Vector3(x, 0.021, 27.1)
		form.box(foot, Vector3(0.128, 0.033, 8.6), INK)
		form.box(foot + Vector3.UP * 0.015, Vector3(0.058, 0.016, 8.56), COPPER)
		for i: int in 12:
			var clamp_at: Vector3 = foot + Vector3(0.0, 0.016, -4.13 + i * 0.744)
			form.box(clamp_at, Vector3(0.31, 0.022, 0.087), IRON)
	_mooring(Vector2(40.61, 20.25), FIRE)
	_mooring(Vector2(50.4, 35.89), FIRE)
	_reed_bed(Vector2(53.8, 37.38), 4.12, 9)
	_reed_bed(Vector2(33.75, 20.86), 2.73, 5)


func _bells() -> void:
	for x: float in [33.21, 41.77, 50.23]:
		for side: int in [-1, 1]:
			var rim: Vector3 = Vector3(x + side * 1.21, 0.0, 10.77)
			var ring: Vector3 = rim + Vector3.UP * 0.71
			var cord: Vector3 = rim + Vector3(0.0, 2.46, -0.44)
			form.tube([cord, cord.lerp(ring, 0.59) + Vector3.FORWARD * 0.14, ring], [0.031, 0.029, 0.034], JUTE, 5)
			form.hoop(ring, Vector3.BACK, 0.128, 0.032, COPPER, 12, 4)
			glow_at(rim + Vector3.UP * 0.061, 1.84, ICE, 0.127, Glow.FLOOR)
		glade(Vector3(x, 0.17, 11.46), Vector2(2.07, 0.91), FIRE, 11)
	_drain(Vector2(37.56, 11.88), Vector3.BACK, 3.15)
	_drain(Vector2(46.04, 11.88), Vector3.BACK, 3.15)


func _reed_bed(pos: Vector2, radius: float, count: int) -> void:
	for i: int in count:
		var base: Vector3 = _flat(pos) + Vector3(rng.randf_range(-radius, radius), -0.04, rng.randf_range(-0.49, 0.49))
		foliage(base, rng.randf_range(0.49, 0.97), Color("#243e38"), MOSS, 9)
		if i % 2 == 0:
			var end: Vector3 = base + Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.66, 1.04), 0.07)
			form.rod(base, end, 0.018, 0.016, MOSS, 4)
			form.rod(end.lerp(base, 0.25), end, 0.057, 0.028, JUTE, 5)
		var pebble: Vector3 = base + Vector3(rng.randf_range(-0.28, 0.28), 0.017, 0.26)
		form.ellipsoid(pebble, Vector3(0.25, 0.12, 0.18) * rng.randf_range(0.46, 1.2), SILT, 6, 3)
	glade(_flat(pos), Vector2(radius, 0.99), ICE, 5)


func _flagstone(center: Vector3, basis: Basis, size: float) -> void:
	var dye: Color = Color("#545146").lerp(Color("#79684f"), rng.randf())
	var edge: Color = dye.darkened(0.24)
	var ring: PackedVector3Array = PackedVector3Array()
	var shape: Array[Vector2] = [Vector2(-0.49, -0.3), Vector2(-0.31, -0.51), Vector2(0.37, -0.47),
		Vector2(0.48, -0.22), Vector2(0.42, 0.36), Vector2(0.29, 0.49), Vector2(-0.36, 0.46), Vector2(-0.48, 0.19)]
	var height: float = rng.randf_range(0.069, 0.091)
	var apex: Vector3 = center + Vector3.UP * height
	for point: Vector2 in shape:
		var offset: Vector3 = basis * Vector3(point.x * 0.92, 0.0, point.y * 1.21) * rng.randf_range(0.83, 1.09) * size
		ring.append(apex + offset + Vector3.UP * rng.randf_range(-0.024, 0.004))
	for i: int in 8:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 8]
		var lower: Vector3 = center + (a - apex) * 1.11
		var other: Vector3 = center + (b - apex) * 1.11
		form.face(a, b, other, lower, edge)
	for i: int in [0, 2, 4, 6]:
		form.face(apex, ring[i], ring[i + 1], ring[(i + 2) % 8], dye)


func _floodplain() -> void:
	for site: Vector2 in [Vector2(26.4, 49.1), Vector2(24.26, 56.0), Vector2(34.85, 63.18), Vector2(43.2, 55.21),
			Vector2(51.5, 65.26), Vector2(53.0, 49.15), Vector2(58.6, 59.72), Vector2(66.46, 43.75), Vector2(62.21, 66.3)]:
		_reed_bed(site, 1.97, 8)
	for i: int in 57:
		var time: float = float(i) / 56.0
		var point: Vector3 = Vector3(18.6 + 43.0 * time, -0.051, 45.78 + sin(time * 2.35) * 14.37)
		var basis: Basis = Basis(Vector3.UP, atan2(-33.77 * cos(time * 2.35), 43.0) + rng.randf_range(-0.15, 0.15))
		for edge: int in [-1, 1]:
			if rng.randf() < 0.32:
				continue
			var tile: Vector3 = point + basis.z * edge * rng.randf_range(0.35, 0.76)
			var scale: float = rng.randf_range(0.63, 1.12)
			_flagstone(tile, basis, scale)
			if rng.randf() < 0.42:
				var broken: Vector3 = tile + basis.z * edge * 0.67
				form.ellipsoid(broken, Vector3(0.194, 0.102, 0.145), SILT, 5, 3, basis)
			if i % 5 == 0:
				foliage(tile + basis.z * edge * 0.51, 0.32, Color("#395043"), MOSS, 5)
	for at: Vector2 in [Vector2(30.6, 51.72), Vector2(43.4, 61.2), Vector2(54.64, 57.51), Vector2(60.73, 64.9)]:
		lamp(_flat(at), 0.83, ICE, 0.86)
	glade(Vector3(49.1, 0.12, 63.52), Vector2(1.76, 1.2), FIRE, 14)


func _eels() -> void:
	for i: int in 5:
		var at: Vector2 = Vector2(66.32 + i * 5.01, 57.32)
		_mooring(at, ICE)
		_reed_bed(at - Vector2(1.07, 0.02), 0.74, 5)
	for side: int in [-1, 1]:
		var shore: Vector2 = Vector2(78.3 + side * 8.0, 74.95)
		_reed_bed(shore, 2.7, 8)
		_mooring(shore, ICE)
	for i: int in 3:
		_reed_bed(Vector2(76.83 + i * 6.63, 20.9), 2.1, 6)


func _pump() -> void:
	for x: float in [71.85, 86.13]:
		for z: float in [34.35, 39.51, 44.67]:
			_drain(Vector2(x, z), Vector3.BACK, 3.48)
		_reed_bed(Vector2(x, 49.6), 1.88, 6)
	_drain(Vector2(79.0, 44.93), Vector3.RIGHT, 5.82)
	for pos: Vector2 in [Vector2(89.36, 40.41), Vector2(89.36, 47.15), Vector2(98.72, 40.45), Vector2(98.72, 47.35)]:
		_mooring(pos, FIRE)
	for side: int in [-1, 1]:
		var entry: Vector3 = Vector3(79.0 + side * 2.97, 0.0, 31.7)
		glow_at(entry + Vector3.UP * 0.13, 1.81, ICE, 0.13, Glow.FLOOR)
		glade(entry, Vector2(1.48, 0.98), ICE, 11)
