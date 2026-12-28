extends Node3D

const Map = preload("res://game/cradle_map.gd")
const Form = preload("res://game/cradle_mesh.gd")
const Relics = preload("res://game/cradle_relics.gd")
const BARK: Shader = preload("res://game/cradle_bark.gdshader")
const GROUND: Shader = preload("res://game/cradle_ground.gdshader")
const DEPTHS: Shader = preload("res://game/cradle_depths.gdshader")
const UP: Vector3 = Vector3.UP
const BLOCKS: Array[Color] = [Color("#534849"), Color("#685956"), Color("#594b53"), Color("#766253")]

var finish: ShaderMaterial = ShaderMaterial.new()
var gates: Array[Node3D] = []
var fountains: Array[Node3D] = []
var sockets: Array[Node3D] = []
var dust: CPUParticles3D
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var grain: ImageTexture


func assemble(light: DirectionalLight3D, environment: Environment) -> void:
	rng.seed = 878441
	light.rotation_degrees = Vector3(-52, -28, 0)
	light.light_color = Color("#ffe4c8")
	light.light_energy = 0.63
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 43.0
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#210e1d")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a3a2ca")
	environment.ambient_light_energy = 0.46
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 21645
	noise.frequency = 0.029
	noise.fractal_octaves = 5
	var map_image: Image = noise.get_seamless_image(384, 384)
	map_image.generate_mipmaps()
	grain = ImageTexture.create_from_image(map_image)
	finish.shader = BARK
	finish.set_shader_parameter("grain", grain)
	var cloud: ShaderMaterial = ShaderMaterial.new()
	cloud.shader = DEPTHS
	cloud.set_shader_parameter("grain", grain)
	var sea: Form = Form.new()
	sea.face(Vector3(-32, -4, -38), Vector3(96, -4, -38), Vector3(96, -4, 97), Vector3(-32, -4, 97), Color.WHITE)
	sea.attach(self, cloud, "Miasma", false)
	for i: int in Map.CENTRES.size():
		_room(i)
	for i: int in Map.ROADS.size():
		_road(i)
	for point: Vector2 in Map.GATES:
		_gate(Map.world(point))
	for point: Vector2 in [Map.REAGENT, Map.AMPOULE]:
		_fountain(Map.world(point))
	for point: Vector2 in Map.SOCKETS:
		_socket(Map.world(point))
	_make_dust()


func _floor_material(centre: Vector3, radius: float, room: int) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter("grain", grain)
	mat.set_shader_parameter("origin", Vector2(centre.x, centre.z))
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("room", room)
	return mat


func illuminate(at: Vector3, tint: Color, power: float, reach: float, parent: Node3D = self) -> OmniLight3D:
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = tint
	glow.light_energy = power
	glow.omni_range = reach
	glow.omni_attenuation = 1.18
	glow.position = at
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 33.0
	glow.distance_fade_length = 4.0
	parent.add_child(glow)
	return glow


func _room(room: int) -> void:
	var centre: Vector3 = Map.world(Map.CENTRES[room])
	var radius: float = Map.RADII[room] * Map.SCALE
	var count: int = ceili(radius * 6.3)
	var top: Form = Form.new()
	top.rod(centre - UP * 0.55, centre, radius, radius, Color.WHITE, count, true)
	top.attach(self, _floor_material(centre, radius, room), "Floor%d" % room, false)
	var batch: Form = Form.new()
	var decor: Relics = Relics.new(batch, rng)
	for i: int in count:
		var yaw: float = i * TAU / count
		var dir: Vector3 = Vector3.RIGHT.rotated(UP, yaw)
		var side: Vector3 = dir.cross(UP)
		var outside: Vector3 = centre + dir * (radius + 0.16)
		var clear: bool = Map.on_floor(Map.CENTRES[room] + Vector2(dir.x, dir.z) * (Map.RADII[room] + 26.0), -19.0)
		if clear:
			continue
		var high: float = rng.randf_range(0.06, 0.29)
		var stone: Color = BLOCKS[rng.randi_range(0, BLOCKS.size() - 1)]
		var pose: Basis = Basis(UP, yaw + rng.randf_range(-0.057, 0.057))
		batch.box(outside - UP * (0.32 - high), Vector3(0.69, 0.64, 0.955), stone, pose)
		batch.box(outside - UP * 1.8 + dir * 0.17, Vector3(rng.randf_range(0.6, 1.18), 3.1, 0.975), stone.darkened(0.38), pose)
		if (i + room) % 4 == 0:
			_grass(batch, outside - dir * 0.35 + UP * 0.084, side)
		for j: int in 3:
			var chip: Vector3 = outside - dir * rng.randf_range(0.32, 1.0) + side * rng.randf_range(-0.54, 0.54)
			batch.ellipsoid(chip, Vector3(0.11, 0.065, 0.16) * rng.randf_range(0.37, 1.57), stone, 6, 3)
		if i % 2 == 0:
			_briar(batch, outside, dir, side, i, room)
	decor.trim_room(room, centre)
	batch.attach(self, finish, "Rim%d" % room)
	var tone: Color = Color("#78d8c6") if room < 2 else Color("#ff694d")
	if room == Map.Place.RELIQUARY:
		tone = Color("#ffbb64")
	for side: int in [-1, 1]:
		illuminate(centre + Vector3(side * radius * 0.55, 2.22, -radius * 0.57), tone, 1.79, 6.75)
	if room == Map.Place.HEART:
		illuminate(centre + Vector3(0.0, 3.43, -1.0), Color("#ffb682"), 1.94, 8.19)


func _grass(batch: Form, base: Vector3, side: Vector3) -> void:
	for j: int in 13:
		var at: Vector3 = base + side * rng.randf_range(-0.38, 0.38)
		var dir: Vector3 = Vector3.RIGHT.rotated(UP, rng.randf_range(0.0, TAU))
		var size: float = rng.randf_range(0.33, 1.12)
		var tint: Color = Relics.VINE.lerp(Color("#b49a47"), rng.randf_range(0.0, 0.53))
		batch.blade(at, at + (dir * 0.27 + UP * 0.4) * size, at + (dir * 0.65 + UP * 0.44) * size, dir.cross(UP) * 0.119, tint)


func _briar(batch: Form, base: Vector3, dir: Vector3, side: Vector3, index: int, room: int) -> void:
	var size: float = rng.randf_range(0.48, 1.1)
	var curve: float = rng.randf_range(-1.0,1.0)
	var pts: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for i: int in 11:
		var t: float = i * 0.10
		var dist: float = 7.3 * t - 0.91 * size
		var h: float = 0.10 + sin(t * TAU * 1.11 + 0.28) * size - t * 1.23 - 4.12 * pow(t, 3)
		var p: Vector3 = base + dir * dist + side * (0.64 * sin(t * 9.0) + curve * t * 3.0) + UP * h
		if i == 0:
			p.y = 0.028
		pts.append(p)
		widths.append(size * (0.042 + t * 0.71))
	batch.tube(pts, widths, Relics.BARK.lerp(Relics.TWIG, rng.randf() * 0.64), 9, 0.16)
	for j: int in 3:
		var length: float = rng.randf_range(0.48, 1.21) * size
		var k: int = 2 + j * 2
		var p: Vector3 = pts[k]
		var tip: Vector3 = p + (UP + side * curve) * length
		batch.tube([p, p.lerp(tip, 0.56) + dir * 0.19, tip], [length * 0.29, length * 0.17, 0.008], Relics.TWIG, 6)
		if j == 1 and index % 4 == 0 and curve < 0.34:
			batch.ellipsoid(p + UP * length * 0.38 + side * length * 0.26, Vector3(0.12, 0.21, 0.14), Color("#ae342596"))
	if index % 6 == 0 and room != Map.Place.BRIDGE:
		var trunk: Vector3 = pts[7]
		var end: Vector3 = trunk + dir * 3.3 + UP * (5.0 if dir.z < -0.07 else 1.19)
		batch.tube([trunk - UP * 3.0, trunk, trunk + side + UP * 1.64, end - UP * 0.51, end + dir], [1.32, 1.05, 0.87, 0.49, 0.01], Relics.BARK, 12, 0.23)


func _road(id: int) -> void:
	var road: Rect2 = Map.ROADS[id]
	var at: Vector3 = Map.world(road.get_center(), -0.024)
	var horizontal: bool = road.size.x > road.size.y
	var length: float = maxf(road.size.x, road.size.y) * Map.SCALE
	var half: float = minf(road.size.x, road.size.y) * Map.SCALE * 0.5
	var side: Vector3 = Vector3.BACK if horizontal else Vector3.RIGHT
	var forward: Vector3 = Vector3.RIGHT if horizontal else Vector3.BACK
	var surface: Form = Form.new()
	surface.box(at - UP * 0.15, Vector3(road.size.x * Map.SCALE, 0.30, road.size.y * Map.SCALE), Color.WHITE)
	surface.attach(self, _floor_material(at, half, -2 if horizontal else -1), "Bridge%d" % id, false)
	var batch: Form = Form.new()
	var decor: Relics = Relics.new(batch, rng)
	var steps: int = ceili(length)
	for signum: int in [-1, 1]:
		var edge: Vector3 = at + side * half * signum
		for i: int in steps:
			var centre: Vector3 = edge + forward * length * ((i + 0.5) / steps - 0.5)
			if Map.on_floor(Vector2(centre.x, centre.z) / Map.SCALE + Vector2(side.x, side.z) * signum * 19.0):
				continue
			batch.box(centre - UP * 0.13, side * 0.37 + UP * 0.58 + forward * 0.952, Relics.ROCK)
			if i % 3 == 0:
				decor.lantern(centre + UP * 0.12, Relics.AMBER if id in [0,2] else Relics.RUBY)
			if i % 2 == 0:
				_grass(batch, centre - side * 0.11 * signum, forward)
		for j: int in 3:
			var pts: PackedVector3Array = PackedVector3Array()
			var widths: PackedFloat32Array = PackedFloat32Array()
			for i: int in 19:
				var p: Vector3 = edge + forward * (length - 1.56) * (i / 18.0 - 0.5)
				var amount: float = minf(1.0, mini(i, 18 - i) * 0.51)
				p.y -= (1.0 - amount) * 0.52
				var arc: float = j * TAU / 3.0 + i * 0.68
				p += side * signum * (0.32 + sin(arc) * 0.32) + UP * (cos(arc) * 0.45 - 0.59)
				pts.append(p)
				widths.append((0.39 + 0.072 * sin(arc)) * amount + 0.002)
			batch.tube(pts, widths, Relics.TWIG if j == 0 else Relics.BARK, 9, 0.14)
	illuminate(at + UP * 2.67, Color("#f39a56"), 1.28, 5.01)
	batch.attach(self, finish, "BridgeRim%d" % id)


func _gate(at: Vector3) -> void:
	var batch: Form = Form.new()
	var decor: Relics = Relics.new(batch, rng)
	for signum: int in [-1,1]:
		decor.pillar(at + Vector3(signum * 2.39, -0.06, 0), 2.38, 0.35, true)
	batch.attach(self, finish, "Sentinels")
	var seal: Form = Form.new()
	for i: int in 15:
		var x: float = (i - 7) * 0.319
		var length: float = 1.06 + absf(x) * 0.53 + 0.35 * sin(i * 2.73)
		var base: Vector3 = Vector3(x, -0.25, 0)
		var top: Vector3 = Vector3(x * 0.92, length, -0.055)
		var bend: Vector3 = base.lerp(top, 0.47) + Vector3(0.32, 0, 0.09)
		seal.tube([base, bend, top - UP * 0.35, top], [0.26, 0.20, 0.10, 0.01], Relics.TWIG if i % 2 == 0 else Relics.BARK, 8)
		seal.ellipsoid(bend + Vector3.BACK * 0.157, Vector3(0.064, 0.159, 0.053), Relics.RUBY)
	seal.hoop(UP * 0.89 + Vector3.BACK * 0.37, Vector3.BACK, 0.48, 0.054, Relics.TRIM)
	seal.blade(Vector3(0,0.27,0.39), Vector3(0,0.87,0.39), Vector3(0,1.56,0.39), Vector3.RIGHT * 0.26, Relics.RUBY)
	var wall: MeshInstance3D = seal.attach(self, finish, "BriarGate")
	wall.position = at
	gates.append(wall)


func _fountain(at: Vector3) -> void:
	var basin: Form = Form.new()
	basin.rod(at, at + UP * 0.27, 0.69, 0.49, Relics.ROCK, 12, true)
	basin.hoop(at + UP * 0.27, UP, 0.5, 0.058, Relics.TRIM, 18)
	for i: int in 5:
		var dir: Vector3 = Vector3.RIGHT.rotated(UP, TAU * i / 5.0)
		basin.blade(at + dir * 0.38, at + dir * 0.39 + UP * 0.48, at + dir * 0.66 + UP * 0.9, dir.cross(UP) * 0.14, Relics.BRASS)
	basin.attach(self, finish, "Basin")
	var flask: Form = Form.new()
	flask.ellipsoid(UP * 0.76, Vector3(0.23,0.29,0.23), Relics.JADE)
	flask.rod(UP * 0.88, UP * 1.22, 0.105, 0.086, Relics.JADE, 9, true)
	flask.hoop(UP * 1.16, UP, 0.094, 0.037, Relics.TRIM, 12)
	flask.rod(UP * 1.19, UP * 1.31, 0.096, 0.11, Relics.COPPER, 9, true)
	flask.hoop(UP * 0.87, UP, 0.48, 0.019, Relics.JADE, 24)
	var effect: MeshInstance3D = flask.attach(self, finish, "Reagent", false)
	effect.position = at
	illuminate(UP * 1.44, Color("#4cffe0"), 2.46, 4.12, effect)
	fountains.append(effect)


func _socket(at: Vector3) -> void:
	var batch: Form = Form.new()
	for r: float in [0.73, 1.01]:
		batch.hoop(at + UP * 0.023, UP, r, 0.043, Relics.BRASS, 24)
	for i: int in 8:
		var dir: Vector3 = Vector3.RIGHT.rotated(UP, i * TAU / 8.0)
		batch.blade(at + dir * 0.65, at + dir * 0.88 + UP * 0.09, at + dir * 1.29, dir.cross(UP) * 0.18, Relics.TWIG)
	sockets.append(batch.attach(self, finish, "Socket", false))


func _make_dust() -> void:
	dust = CPUParticles3D.new()
	dust.amount = 98
	dust.lifetime = 5.4
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(13.5, 2.3, 10.1)
	dust.direction = Vector3(0.2, 1, -0.1)
	dust.spread = 32.0
	dust.initial_velocity_min = 0.32
	dust.initial_velocity_max = 0.73
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.37
	dust.scale_amount_max = 1.25
	var spark: SphereMesh = SphereMesh.new()
	spark.radius = 0.033
	spark.height = 0.084
	spark.rings = 2
	spark.radial_segments = 5
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#ff9962")
	spark.material = mat
	dust.mesh = spark
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)


func tick(at: Vector2, clock: float, delta: float, path: Map, used: bool) -> void:
	dust.position = Map.world(at)
	finish.set_shader_parameter("hero", Map.world(at, 0.89))
	for i: int in gates.size():
		var opened: bool = path.revealed if i == 0 else path.unlocked()
		if opened and gates[i].visible:
			gates[i].position.y = move_toward(gates[i].position.y, -3.2, delta * 4.1)
			gates[i].visible = gates[i].position.y > -3.19
		fountains[i].visible = not path.revealed if i == 0 else (not used and path.freed.has(true))
		fountains[i].position.y = 0.28 + sin(clock * 2.7) * 0.089
