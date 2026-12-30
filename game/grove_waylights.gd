extends "res://game/district_details.gd"

const Grove = preload("res://game/grove_map.gd")
const SCALE: float = 0.02
const ORCHID: Color = Color("#d6a1fb")
const MARSH: Color = Color("#345552")


func _init() -> void:
	super(763121)


static func light_archer(grove: Node3D, archer: Node3D) -> void:
	const ARCHER_LAYER: int = 1 << 17
	for child: Node in archer.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).layers |= ARCHER_LAYER
	var lights: Node3D = Node3D.new()
	grove.add_child(lights)
	lights.visible = archer.is_visible_in_tree()
	archer.visibility_changed.connect(func() -> void: lights.visible = archer.is_visible_in_tree())
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-9.0, 132.0, 0.0)
	rim.light_color = Color("#ffd095")
	rim.light_energy = 1.34
	rim.light_specular = 0.95
	rim.light_cull_mask = ARCHER_LAYER
	lights.add_child(rim)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-19.0, -117.0, 0.0)
	fill.light_color = Color("#83ecff")
	fill.light_energy = 0.92
	fill.light_specular = 0.76
	fill.light_cull_mask = ARCHER_LAYER
	lights.add_child(fill)


func dress(parent: Node3D, glass_floor: float) -> void:
	for crossing: Rect2 in Grove.BRIDGES:
		_bridge(_ground(crossing.get_center()))
	var shore: float = Grove.CHANNEL.get_center().x * SCALE
	for side: int in [-1, 1]:
		for z: float in [4.1, 6.4, 8.86, 12.9, 15.9, 17.1, 21.75, 23.2, 26.3, 28.1]:
			var bank: Vector3 = Vector3(shore + side * rng.randf_range(1.34, 1.65), -0.07, z)
			_reeds(bank, side)
		glade(Vector3(shore, 0.0, 15.35 + side * 4.7), Vector2(1.43, 4.4), ICE, 23)
	finish_group(parent, "RiverReeds")
	_crossroads(_ground(Grove.ALTAR))
	finish_group(parent, "HarvestLanterns")
	_glasshouse(_ground(Grove.NESTS[1].position, glass_floor + 0.016))
	finish_group(parent, "GreenhouseMosaic")
	_gloaming(_ground(Grove.PORTAL), _ground(Grove.NESTS[2].position))
	finish_group(parent, "GardenThreshold")


func _ground(pos: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(pos.x * SCALE, height, pos.y * SCALE)


func _bridge(center: Vector3) -> void:
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var post: Vector3 = center + Vector3(end * 1.85, 0.02, side * 0.93)
			lamp(post, 1.07 if side == -1 else 0.74, FIRE, 0.84)
			foliage(post + Vector3(0.19 * end, -0.02, side * 0.28), 0.59, MARSH, Color("#849e68"), 8)
			glow_at(post + Vector3(-end * 0.43, 0.28, 0.09), 1.26, FIRE, 0.14, Glow.FLOOR)


func _reeds(at: Vector3, side: int) -> void:
	for i: int in 3:
		var root: Vector3 = at + Vector3(rng.randf_range(-0.15, 0.15), 0, float(i) * 0.28)
		foliage(root, rng.randf_range(0.43, 1.03), MARSH, Color("#719478"), 8)
		var spike: Vector3 = root + Vector3(-side * rng.randf_range(0.07, 0.26), rng.randf_range(0.55, 1.02), 0.04)
		form.rod(root, spike, 0.022, 0.009, Color("#849059"), 4)
		form.rod(spike.lerp(root, 0.21), spike, 0.04, 0.027, COPPER, 5)
	glow_at(at + Vector3(-side * 0.21, 0.15, 0.13), 1.17, Color("#36bfa1"), 0.102, Glow.FLOOR)


func _crossroads(center: Vector3) -> void:
	for i: int in 26:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, (float(i) + 0.5) * TAU / 26.0)
		var base: Vector3 = center + ray * 1.61 + Vector3.UP * 0.038
		var twig: Vector3 = ray.cross(Vector3.UP) * 0.039
		form.blade(base, base + ray * 0.14 + Vector3.UP * 0.016, base + ray * 0.31, twig, COPPER)
		if i % 2 == 0:
			glow_at(base, 0.34, FIRE, 0.146)
	glade(center, Vector2(1.6, 1.6), FIRE, 21)
	for spot: Vector2 in [Vector2(1137, 829), Vector2(1277, 687), Vector2(1363, 826), Vector2(1572, 737),
			Vector2(1678, 663), Vector2(1812, 839), Vector2(1859, 690), Vector2(1011, 556)]:
		var at: Vector3 = _ground(spot)
		lamp(at, 1.39, FIRE, 1.04)
		_flowers(at, Color("#e0a466"), 9)
		glade(at, Vector2(1.14, 0.83), FIRE, 6)
	var roots: Vector3 = _ground(Grove.NESTS[0].position)
	for i: int in 7:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(i) * 0.92)
		var tuft: Vector3 = roots + ray * rng.randf_range(2.4, 4.05)
		_flowers(tuft, Color("#73c3bc"), 7)
		glow_at(tuft + Vector3.UP * 0.16, 1.49, ICE, 0.117, Glow.FLOOR)
	glade(roots, Vector2(4.0, 2.45), ICE, 25)


func _flowers(at: Vector3, shade: Color, count: int) -> void:
	for i: int in count:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var base: Vector3 = at + ray * rng.randf_range(0.11, 0.79)
		var top: Vector3 = base + Vector3.UP * rng.randf_range(0.23, 0.48) + ray * 0.135
		foliage(base, rng.randf_range(0.21, 0.53), Color("#273e36"), Color("#678258"), 4)
		form.rod(base, top, 0.018, 0.012, MARSH, 4)
		form.ellipsoid(top, Vector3(0.07, 0.105, 0.072), Color(shade, rng.randf_range(0.73, 0.98)), 5, 3)


func _glasshouse(center: Vector3) -> void:
	for i: int in 16:
		var ray: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, float(i) * TAU / 16.0)
		var wing: Vector3 = ray.cross(Vector3.UP)
		var crown: Vector3 = center + ray * (2.14 if i % 2 == 0 else 1.77)
		var hip: Vector3 = center + ray * 1.16
		var left: Vector3 = hip - wing * 0.181
		var right: Vector3 = hip + wing * 0.181
		var base: Vector3 = center + ray * 0.35
		form.face(base, left, crown, right, Color("#39645b") if i % 2 == 0 else Color("#385566"))
		for side: Vector3 in [left, right]:
			form.tube([base, side, crown], [0.015, 0.022, 0.014], COPPER, 4)
		form.rod(base, hip, 0.013, 0.011, GOLD, 4)
		if i % 2 == 0:
			glow_at(crown, 0.185, FIRE, 0.23)
	form.hoop(center, Vector3.UP, 2.21, 0.03, COPPER, 48, 4)
	form.hoop(center, Vector3.UP, 0.39, 0.035, GOLD, 20, 4)
	for side: int in [-1, 1]:
		var bed: Vector3 = center + Vector3(side * 3.57, -0.03, -1.7)
		_flowers(bed, Color("#e07979"), 15)
		for j: int in 12:
			var point: Vector3 = bed + Vector3(-side * rng.randf_range(0.14, 1.2), 0.029, rng.randf_range(-0.58, 2.1))
			var shard: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.085, 0.25)
			form.blade(point - shard, point, point + shard * 0.74, shard.cross(Vector3.UP) * 0.31, Color("#6da39f", 0.83))
		glade(bed, Vector2(1.45, 1.4), FIRE, 8)
	glow_at(center + Vector3.UP * 0.065, 2.63, ICE, 0.087, Glow.FLOOR)


func _gloaming(gate: Vector3, garden: Vector3) -> void:
	for side: int in [-1, 1]:
		var edge: Vector3 = gate + Vector3(1.62 * side, 0.0, 0.45 * side)
		_flowers(edge, Color("#a773a1"), 7)
		glow_at(edge + Vector3.UP * 0.51, 1.28, ORCHID, 0.25)
		glade(edge, Vector2(0.7, 0.8), ORCHID, 7)
		for i: int in 4:
			var spot: Vector3 = garden + Vector3(side * rng.randf_range(2.95, 4.3), 0.02, -2.0 + i * 1.53)
			foliage(spot, 0.66, Color("#312138"), Color("#813d65"), 10)
			glow_at(spot + Vector3.UP * 0.28, 1.08, ORCHID, 0.095)
			glade(spot, Vector2(0.85, 0.85), ORCHID, 6)
