extends RefCounted

const World = preload("res://game/refuge_world.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const RUG: Shader = preload("res://game/refuge_rug.gdshader")
const BOTTLE_ROOTS: PackedScene = preload("res://art/environment/grove/roots/roots-fork.glb")
const PLANTER: PackedScene = preload("res://art/environment/grove/greenhouse/greenhouse-planter.glb")
const BLOOMS: PackedScene = preload("res://art/environment/grove/greenhouse/flower_purpleB.glb")
const DIR: String = "res://art/environment/refuge/"

var world: World
var door_left: Node3D
var door_right: Node3D
var evidence: MeshInstance3D
var record: MeshInstance3D
var active_assets: PackedStringArray = []
var drawer_iron: StandardMaterial3D
var cloth: StandardMaterial3D
var dark_glass: StandardMaterial3D
var glass_green: StandardMaterial3D
var glass_honey: StandardMaterial3D
var hammered_copper: StandardMaterial3D
var evidence_material: StandardMaterial3D
var sphere: SphereMesh = SphereMesh.new()
var brass_ring: TorusMesh = TorusMesh.new()


func build(level: World) -> void:
	world = level
	drawer_iron = world.material(Color("#332d2b"))
	cloth = world.material(Color("#714536"))
	dark_glass = world.material(Color("#584c69"))
	glass_green = world.material(Color("#50655a"))
	glass_honey = world.material(Color("#936b42"))
	hammered_copper = world.bronze.duplicate() as StandardMaterial3D
	hammered_copper.albedo_color = Color("#985930")
	hammered_copper.metallic = 0.67
	hammered_copper.roughness = 0.44
	sphere.radial_segments = 12
	sphere.rings = 6
	brass_ring.inner_radius = 0.38
	brass_ring.outer_radius = 0.50
	brass_ring.rings = 16
	brass_ring.ring_segments = 7
	_entry()
	_cartography()
	_laboratory()
	_altar()
	_dance_hall()
	_gramophone(Vector3(27.30, 0.0, 14.16))
	_weapon_stand(Vector3(19.73, 0.0, 5.26))


func _entry() -> void:
	var at: Vector3 = world.point(World.DOOR)
	var frame: Node3D = _asset("refuge-entry-frame.glb", at, Vector3(3.24, 3.928, 0.80))
	if frame == null:
		for side: float in [-1.0, 1.0]:
			var column: Vector3 = at + Vector3(1.40 * side, 0, 0)
			world.box(column + Vector3.UP * 1.19, Vector3(0.53, 2.38, 0.65), world.stone)
			world.box(column + Vector3.UP * 0.13, Vector3(0.67, 0.26, 0.75), world.edge_stone)
			world.box(column + Vector3.UP * 2.30, Vector3(0.66, 0.19, 0.74), world.edge_stone)
		world.arch(at + Vector3.UP * 2.32, 3.35, 1.18, 0.30, 0.68, world.edge_stone)
		world.arch(at + Vector3.UP * 2.31 + Vector3.BACK * 0.37, 2.87, 0.91, 0.064, 0.10, world.bronze)
	var model_leaf: Node3D
	for direction: float in [-1.0, 1.0]:
		world.collision(Rect2(World.DOOR + Vector2(direction * 1.41 - 0.21, -0.39), Vector2(0.42, 0.79)))
		var hinge: Node3D = Node3D.new()
		hinge.position = at + Vector3(direction * 1.16, 0.0, 0.42)
		world.terrain.add_child(hinge)
		if direction < 0:
			door_left = hinge
			model_leaf = _asset("refuge-entry-leaf.glb", Vector3(0.551, 0.145, -0.064), Vector3(1.168, 3.336, 0.324), hinge)
		else:
			door_right = hinge
			if model_leaf != null:
				var mirrored: Node3D = model_leaf.duplicate() as Node3D
				mirrored.position.x *= -1.0
				mirrored.scale.x *= -1.0
				hinge.add_child(mirrored)
		if model_leaf == null:
			_door_leaf(hinge, -direction)
		world.lantern(at + Vector3(direction * 1.65, 1.53, -0.25), 0.60)
	world.box(at + Vector3(0, 0.012, -0.26), Vector3(2.42, 0.027, 0.055), world.gilding)
	_rug(at + Vector3(0, 0.022, -1.88), Vector2(1.4, 2.34), Color("#5c3c39"))
	update_door(Vector3.INF, 1.0)


func _door_leaf(hinge: Node3D, side: float) -> void:
	world.box(Vector3(side * 0.57, 1.115, 0), Vector3(1.13, 2.23, 0.12), world.copper, hinge)
	world.box(Vector3(side * 0.50, 2.40, 0), Vector3(0.99, 0.35, 0.12), world.copper, hinge)
	world.box(Vector3(side * 0.57, 2.66, 0), Vector3(0.82, 0.23, 0.12), world.copper, hinge)
	for z: float in [-0.070, 0.070]:
		for x: float in [0.09, 1.05]:
			world.box(Vector3(side * x, 1.20, z), Vector3(0.042, 2.40, 0.042), world.bronze, hinge)
		for y: float in [0.28, 1.34, 2.19]:
			world.box(Vector3(side * 0.56, y, z), Vector3(1.10, 0.055, 0.04), world.bronze, hinge)
		for tilt: float in [-1, 1]:
			world.beam(Vector3(side * 0.55, 1.03, z), Vector3(side * (0.55 + tilt * 0.36), 1.70, z), 0.021, world.gilding, hinge)
			world.beam(Vector3(side * 0.55, 1.03, z), Vector3(side * (0.55 + tilt * 0.33), 0.53, z), 0.019, world.gilding, hinge)
		var handle: MeshInstance3D = world.mesh(brass_ring, Vector3(side * 0.96, 1.17, z * 1.5), world.gilding, hinge)
		handle.rotation.x = PI * 0.5
		handle.scale = Vector3.ONE * 0.15


func update_door(player: Vector3, delta: float) -> void:
	var doorway: Vector3 = world.point(World.DOOR)
	var opened: bool = player.distance_squared_to(doorway) < 12.0
	var angle: float = 1.48 if opened else 0.90
	door_left.rotation.y = move_toward(door_left.rotation.y, -angle, delta * 4.0)
	door_right.rotation.y = move_toward(door_right.rotation.y, angle, delta * 4.0)


func _cartography() -> void:
	var at: Vector3 = world.point(World.TABLE)
	_desk(at, 1.75, 0.82, 0.92)
	world.collision(Rect2(World.TABLE - Vector2(0.90, 0.44), Vector2(1.8, 0.88)))
	var parchment: MeshInstance3D = world.box(at + Vector3(-0.15, 0.977, 0.04), Vector3(1.04, 0.018, 0.57), world.material(Color("#ad9063")))
	parchment.rotation.y = -0.14
	var top: PackedVector3Array = PackedVector3Array()
	for i: int in 18:
		var x: float = -0.56 + float(i) * 0.044
		top.append(at + Vector3(x, 0.991, sin(float(i) * 0.41) * 0.098 + 0.06))
	world.inlay(top, 0.027, Color("#586d6a"))
	_scroll(at + Vector3(0.45, 0.992, -0.16), -0.33)
	_scroll(at + Vector3(-0.60, 0.992, 0.25), 0.10)
	_compass(at + Vector3(0.55, 1.00, 0.19))
	_candles(at + Vector3(-0.60, 0.965, -0.25), 3)
	world.glow(at + Vector3(-0.47, 1.58, 0.10), Color("#ffaf54"), 0.85, 2.1)
	var chart_cloth: MeshInstance3D = world.box(at + Vector3(0.52, 0.765, 0.44), Vector3(0.31, 0.47, 0.016), cloth)
	chart_cloth.rotation.z = 0.042
	world.box(at + Vector3(0.53, 0.558, 0.452), Vector3(0.29, 0.017, 0.013), world.gilding)


func _laboratory() -> void:
	var at: Vector3 = world.point(World.WORKBENCH)
	var prefab: Node3D = _asset("mira-workbench.glb", at, Vector3(2.76, 2.02, 1.035), null, true)
	if prefab == null:
		_desk(at, 2.85, 1.12, 0.92)
		_retort(at + Vector3(-0.72, 0.958, -0.04))
		for i: int in 5:
			_bottle(at + Vector3(0.17 + float(i) * 0.147, 0.958, -0.31), 0.18 + float(i % 3) * 0.065, glass_green if i % 2 == 0 else dark_glass)
	world.collision(Rect2(World.WORKBENCH - Vector2(1.43, 0.57), Vector2(2.86, 1.14)))
	var clamp_at: Vector3 = at + Vector3(0.71, 0.96, 0.19)
	if prefab == null:
		world.box(clamp_at + Vector3.UP * 0.023, Vector3(0.31, 0.045, 0.25), drawer_iron)
		world.beam(clamp_at, clamp_at + Vector3.UP * 0.72, 0.027, world.bronze)
		world.beam(clamp_at + Vector3.UP * 0.56, clamp_at + Vector3(0.25, 0.56, 0.0), 0.019, world.gilding)
		var cradle: MeshInstance3D = world.mesh(brass_ring, clamp_at + Vector3(0.27, 0.56, 0), world.gilding)
		cradle.scale = Vector3.ONE * 0.19
	var crystal: PrismMesh = PrismMesh.new()
	evidence_material = world.material(Color("#9bc4b2")).duplicate() as StandardMaterial3D
	evidence_material.emission_enabled = true
	evidence_material.emission = Color("#75bfad")
	evidence_material.emission_energy_multiplier = 0.66
	var shard_position: Vector3 = at + Vector3(0.35, 1.79, -0.14) if prefab != null else clamp_at + Vector3(0.27, 0.5, 0.08)
	evidence = world.mesh(crystal, shard_position, evidence_material)
	evidence.scale = Vector3(0.083, 0.23, 0.045)
	evidence.rotation.z = -0.36
	evidence.hide()
	for x: float in [2.28, 4.49, 6.72]:
		world.arch(Vector3(x, 2.85, 1.64), 1.99, 0.58, 0.078, 0.18, world.oak)
		world.arch(Vector3(x, 2.85, 1.74), 1.86, 0.49, 0.028, 0.042, world.gilding)
		var shelf: Vector3 = Vector3(x, 0, 1.8)
		_desk(shelf, 1.97, 0.70, 0.96)
		world.collision(Rect2(x - 0.995, 1.39, 1.99, 0.82))
		for y: float in [1.50, 2.13, 2.72]:
			world.box(shelf + Vector3(0, y, -0.25), Vector3(1.94, 0.11, 0.45), world.oak)
			for i: int in 8:
				var color: Material = glass_green if i % 3 == 0 else (glass_honey if i % 3 == 1 else dark_glass)
				_bottle(shelf + Vector3(-0.82 + i * 0.226, y + 0.058, -0.20), 0.19 + 0.066 * ((i + int(y * 10)) % 4), color)
		for side: float in [-1, 1]:
			world.box(shelf + Vector3(side * 0.96, 1.78, -0.28), Vector3(0.1, 2.23, 0.55), world.oak)
	world.lantern(Vector3(7.5, 1.02, 2.02), 0.54)
	world.glow(at + Vector3(-0.52, 2.12, 0.68), Color("#ffbd71"), 1.24, 3.31)
	_copper_still(Vector3(2.14, 1.03, 2.05))
	_retort(Vector3(6.6, 1.01, 1.94))
	_open_book(Vector3(4.52, 1.027, 1.96))
	for i: int in 4:
		var z: float = 3.45 + float(i) * 1.48
		var holder: Vector3 = Vector3(1.23, 0.0, z)
		world.box(holder + Vector3.UP * 0.36, Vector3(0.60, 0.72, 1.33), world.oak)
		world.collision(Rect2(0.88, z - 0.68, 0.66, 1.36))
		for item: int in 4:
			_bottle(holder + Vector3(0, 0.722, float(item) * 0.27 - 0.41), 0.20 + float(item % 3) * 0.11, glass_green)
	_planter(Vector3(1.64, 0, 8.64), 1.48)
	_planter(Vector3(7.78, 0, 3.28), 1.12)
	_rug(Vector3(4.21, 0.018, 8.10), Vector2(2.52, 1.27), Color("#434c4a"))


func _altar() -> void:
	var at: Vector3 = world.point(World.ALTAR)
	var altar: Node3D = _asset("root-altar.glb", at, Vector3(3.40, 0.98, 2.72), null, true)
	if altar != null:
		for node: Node in altar.find_children("*Amber*", "MeshInstance3D", true, false):
			var insert: MeshInstance3D = node as MeshInstance3D
			insert.material_override = world.amber
	else:
		var core: CylinderMesh = CylinderMesh.new()
		core.top_radius = 1.0
		core.bottom_radius = 1.13
		core.height = 0.79
		core.radial_segments = 12
		world.mesh(core, at + Vector3.UP * 0.38, world.stone)
		var lip: CylinderMesh = CylinderMesh.new()
		lip.top_radius = 1.14
		lip.bottom_radius = 1.12
		lip.height = 0.19
		lip.radial_segments = 18
		world.mesh(lip, at + Vector3.UP * 0.79, world.edge_stone)
		for i: int in 9:
			var angle: float = float(i) * TAU / 9.0
			var reach: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var root: Node3D = FittedModel.add(world.terrain, BOTTLE_ROOTS, at + reach * 1.09, Vector3(1.06, 0.52, 0.95))
			root.rotation.y = -angle + 0.39
		for angle: float in [0.48, 1.87, 3.48, 5.02]:
			var offset: Vector3 = Vector3(cos(angle), 0, sin(angle)) * 1.36
			world.lantern(at + offset, 0.34)
	for x: float in [-1.0, 1.0]:
		world.halo(at + Vector3(x * 0.61, 0.91, -0.35), 1.22)
		world.halo(at + Vector3(x * 0.94, 0.39, 0.67), 0.96)
	world.collision(Rect2(World.ALTAR - Vector2(1.21, 1.14), Vector2(2.42, 2.28)))


func _dance_hall() -> void:
	var center: Vector3 = world.point(World.DANCE, 0.013)
	var rug_art: Texture2D = World.surface_texture(DIR + "dance-hall-rug.png")
	if rug_art == null:
		_rug(center, Vector2(5.67, 5.70), Color("#783d35"))
	else:
		var rug: PlaneMesh = PlaneMesh.new()
		rug.size = Vector2(5.67, 5.70)
		var weave: StandardMaterial3D = StandardMaterial3D.new()
		weave.albedo_texture = rug_art
		weave.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		weave.roughness = 0.99
		world.mesh(rug, center, weave).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var textile: Texture2D = World.surface_texture(DIR + "six-witnesses.png")
	if textile != null:
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_texture = textile
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paint.roughness = 0.98
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		var cloth_mesh: QuadMesh = QuadMesh.new()
		cloth_mesh.size = Vector2(5.88, 2.72)
		world.mesh(cloth_mesh, Vector3(25.50, 2.36, 2.991), paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.beam(Vector3(22.36, 3.75, 3.04), Vector3(28.64, 3.75, 3.04), 0.059, world.gilding)
	for x: float in [22.45, 23.45, 24.48, 25.50, 26.52, 27.56, 28.56]:
		var loop: MeshInstance3D = world.mesh(brass_ring, Vector3(x, 3.68, 3.03), world.bronze)
		loop.scale = Vector3.ONE * 0.125
		loop.rotation.z = PI * 0.5
	_bench(Vector3(24.05, 0.0, 3.55), 2.7, 0.0)
	_bench(Vector3(27.29, 0.0, 3.55), 2.7, 0.0)
	_bench(Vector3(28.74, 0.0, 6.02), 2.58, -PI * 0.5)
	_bench(Vector3(28.74, 0.0, 9.45), 2.26, -PI * 0.5)
	_bench(Vector3(28.74, 0.0, 12.53), 2.22, -PI * 0.5)
	world.collision(Rect2(22.69, 3.01, 5.94, 0.95))
	world.collision(Rect2(28.31, 4.67, 0.91, 9.03))
	for at: Vector3 in [Vector3(22.43, 0.0, 5.45), Vector3(22.54, 0.0, 13.72)]:
		var pillar: CylinderMesh = CylinderMesh.new()
		pillar.top_radius = 0.31
		pillar.bottom_radius = 0.24
		pillar.height = 0.61
		pillar.radial_segments = 9
		world.mesh(pillar, at + Vector3.UP * 0.30, world.oak)
		_candles(at + Vector3.UP * 0.61, 3)
		world.collision(Rect2(Vector2(at.x, at.z) - Vector2.ONE * 0.30, Vector2.ONE * 0.60))
	_planter(Vector3(28.66, 0, 14.61), 1.08)
	var velvet: StandardMaterial3D = world.material(Color("#57252a")).duplicate() as StandardMaterial3D
	velvet.cull_mode = BaseMaterial3D.CULL_DISABLED
	velvet.vertex_color_use_as_albedo = true
	_drape(Vector3(22.02, 3.73, 3.09), 1.0, velvet)
	_drape(Vector3(29.00, 3.73, 3.09), -1.0, velvet)


func _gramophone(at: Vector3) -> void:
	_desk(at, 1.16, 0.76, 0.87)
	world.collision(Rect2(Vector2(at.x - 0.59, at.z - 0.38), Vector2(1.18, 0.76)))
	world.box(at + Vector3.UP * 0.98, Vector3(0.85, 0.15, 0.66), world.oak)
	world.box(at + Vector3(0, 1.056, 0), Vector3(0.85, 0.024, 0.65), world.bronze)
	var disk: CylinderMesh = CylinderMesh.new()
	disk.top_radius = 0.264
	disk.bottom_radius = 0.264
	disk.height = 0.022
	disk.radial_segments = 42
	record = world.mesh(disk, at + Vector3(-0.09, 1.079, 0.074), drawer_iron)
	var groove: MeshInstance3D = world.mesh(brass_ring, Vector3.UP * 0.013, world.material(Color("#665654")), record)
	groove.scale = Vector3(0.475, 0.023, 0.475)
	world.box(Vector3(0, 0.015, 0), Vector3(0.138, 0.013, 0.129), cloth, record)
	world.box(Vector3(-0.042, 0.023, 0.012), Vector3(0.050, 0.009, 0.018), world.gilding, record)
	world.beam(at + Vector3(0.24, 1.10, 0.18), at + Vector3(0.24, 1.165, -0.02), 0.027, world.bronze)
	world.beam(at + Vector3(0.24, 1.165, -0.02), at + Vector3(0.085, 1.11, 0.12), 0.022, world.gilding)
	var base: Vector3 = at + Vector3(0.18, 1.060, -0.20)
	world.beam(base, base + Vector3.UP * 0.25, 0.066, hammered_copper)
	var horn: SurfaceTool = SurfaceTool.new()
	horn.begin(Mesh.PRIMITIVE_TRIANGLES)
	horn.set_smooth_group(0)
	var lining: SurfaceTool = SurfaceTool.new()
	lining.begin(Mesh.PRIMITIVE_TRIANGLES)
	lining.set_smooth_group(0)
	var rings: PackedVector3Array = PackedVector3Array()
	var inner_rings: PackedVector3Array = PackedVector3Array()
	var aim: Vector3 = Vector3(-0.31, 0.37, 0.89).normalized()
	var side: Vector3 = aim.cross(Vector3.UP).normalized()
	var up: Vector3 = side.cross(aim).normalized()
	var origin: Vector3 = base + Vector3.UP * 0.23
	for row: int in 10:
		var phase: float = float(row) / 9.0
		for index: int in 24:
			var angle: float = float(index) * TAU / 24.0
			var rim: float = (0.055 + pow(phase, 2.55) * 0.33) * (1.0 + cos(angle * 6.0) * phase * 0.062)
			var radial: Vector3 = side * cos(angle) + up * sin(angle)
			var center: Vector3 = origin + aim * (phase * 0.79)
			rings.append(center + radial * rim)
			inner_rings.append(center + radial * (rim - 0.016))
	for row: int in 9:
		for angle: int in 24:
			var a: int = row * 24 + angle
			var b: int = row * 24 + (angle + 1) % 24
			for index: int in [a, b, a + 24, b, b + 24, a + 24]:
				horn.add_vertex(rings[index])
			for index: int in [a, a + 24, b, b, a + 24, b + 24]:
				lining.add_vertex(inner_rings[index])
	for index: int in 24:
		var a: int = 216 + index
		var b: int = 216 + (index + 1) % 24
		for vertex: Vector3 in [rings[a], rings[b], inner_rings[a], rings[b], inner_rings[b], inner_rings[a]]:
			horn.add_vertex(vertex)
	horn.generate_normals()
	horn.index()
	lining.generate_normals()
	lining.index()
	var brass: StandardMaterial3D = hammered_copper.duplicate() as StandardMaterial3D
	brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	brass.albedo_color = Color("#c18b50")
	world.mesh(horn.commit(), Vector3.ZERO, brass)
	var inner_brass: StandardMaterial3D = brass.duplicate() as StandardMaterial3D
	inner_brass.albedo_color = Color("#704126")
	inner_brass.roughness = 0.67
	world.mesh(lining.commit(), Vector3.ZERO, inner_brass)
	world.glow(at + Vector3(-0.1, 1.50, -0.12), Color("#f0b879"), 0.24, 2.38)


func _weapon_stand(at: Vector3) -> void:
	_desk(at, 1.29, 0.61, 0.88)
	world.collision(Rect2(Vector2(at.x - 0.67, at.z - 0.33), Vector2(1.34, 0.66)))
	world.box(at + Vector3(-0.28, 0.98, 0.02), Vector3(0.28, 0.07, 0.26), world.edge_stone)
	var grip: Vector3 = at + Vector3(-0.53, 1.01, 0.24)
	var tip: Vector3 = at + Vector3(0.51, 1.04, -0.18)
	world.beam(grip, tip, 0.036, world.bronze)
	var blade: MeshInstance3D = world.box(tip + Vector3(-0.07, 0.001, -0.053), Vector3(0.27, 0.038, 0.126), drawer_iron)
	blade.rotation.y = 0.38


func _drape(at: Vector3, side: float, velvet: Material) -> void:
	const FOLDS: int = 26
	const ROWS: int = 12
	var folds: SurfaceTool = SurfaceTool.new()
	folds.begin(Mesh.PRIMITIVE_TRIANGLES)
	folds.set_smooth_group(0)
	var point_grid: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	for row: int in ROWS + 1:
		var fall: float = float(row) / ROWS
		var gather: float = exp(-pow((fall - 0.55) * 4.9, 2.0))
		for column: int in FOLDS + 1:
			var across: float = float(column) / FOLDS
			var pleat: float = cos(across * TAU * 5.0 + fall * 0.7)
			var span: float = 0.91 - gather * 0.62
			var x: float = (across - 0.5) * span + side * (0.32 - gather * 0.29)
			point_grid.append(Vector3(x, -fall * 2.65 + pleat * 0.040 * fall, pleat * (0.068 - gather * 0.040) + gather * 0.062))
			var shadow: float = 0.75 + pleat * 0.23 + across * 0.17
			colors.append(Color(shadow, shadow, shadow))
	for row: int in ROWS:
		for column: int in FOLDS:
			var a: int = row * (FOLDS + 1) + column
			var next: int = a + FOLDS + 1
			for index: int in [a, a + 1, next, next, a + 1, next + 1]:
				folds.set_color(colors[index])
				folds.add_vertex(point_grid[index])
	folds.index()
	folds.generate_normals()
	world.mesh(folds.commit(), at, velvet)
	var tie: Vector3 = at + Vector3(side * 0.03, -1.45, 0.11)
	world.beam(tie - Vector3.RIGHT * 0.15, tie + Vector3.RIGHT * 0.15, 0.022, world.gilding)
	for direction: float in [-1, 1]:
		world.beam(tie + Vector3(direction * 0.09, 0, 0), tie + Vector3(direction * 0.17, -0.22, 0.025), 0.013, world.gilding)


func _copper_still(at: Vector3) -> void:
	world.box(at, Vector3(0.83, 0.072, 0.46), drawer_iron)
	var kettle: MeshInstance3D = world.mesh(sphere, at + Vector3.UP * 0.39, hammered_copper)
	kettle.scale = Vector3(0.77, 0.71, 0.65)
	var seam: MeshInstance3D = world.mesh(brass_ring, at + Vector3.UP * 0.38, world.bronze)
	seam.scale = Vector3(0.78, 0.36, 0.68)
	var cap: MeshInstance3D = world.mesh(sphere, at + Vector3.UP * 0.71, hammered_copper)
	cap.scale = Vector3(0.47, 0.19, 0.44)
	var pipe: Array[Vector3] = [
		Vector3(0.0, 0.76, 0), Vector3(0.0, 1.21, 0), Vector3(0.067, 1.35, 0),
		Vector3(0.20, 1.39, -0.01), Vector3(0.69, 1.39, -0.01), Vector3(0.80, 1.31, -0.01),
		Vector3(0.84, 1.18, 0), Vector3(0.84, 0.48, 0),
	]
	for index: int in range(1, pipe.size()):
		world.beam(at + pipe[index - 1], at + pipe[index], 0.038, hammered_copper)
	for offset: Vector3 in [Vector3(0.0, 0.82, 0), Vector3(0.84, 1.10, 0)]:
		world.beam(at + offset, at + offset + Vector3.UP * 0.042, 0.048, world.gilding)
	_bottle(at + Vector3(0.84, 0.012, 0), 0.47, glass_green)
	world.glow(at + Vector3(-0.2, 1.13, 0.73), Color("#ffb474"), 0.45, 2.9)


func _open_book(at: Vector3) -> void:
	var leather: Material = world.material(Color("#4b2d25"))
	var vellum: Material = world.material(Color("#bba078"))
	var ink: Material = world.material(Color("#715540"))
	world.box(at, Vector3(0.62, 0.051, 0.36), leather)
	for side: float in [-1, 1]:
		var page: Node3D = Node3D.new()
		page.position = at + Vector3(side * 0.143, 0.042, 0.0)
		page.rotation.z = -side * 0.12
		world.terrain.add_child(page)
		world.box(Vector3.ZERO, Vector3(0.282, 0.036, 0.32), vellum, page)
		for row: int in 5:
			world.box(Vector3(0.0, 0.020, 0.102 - row * 0.043), Vector3(0.16 + 0.014 * float(row % 3), 0.004, 0.009), ink, page)


func _rug(at: Vector3, size: Vector2, tone: Color) -> void:
	var patch: PlaneMesh = PlaneMesh.new()
	patch.size = size
	var textile: ShaderMaterial = ShaderMaterial.new()
	textile.shader = RUG
	textile.set_shader_parameter("dye", tone)
	world.mesh(patch, at, textile).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _desk(at: Vector3, width: float, depth: float, height: float) -> void:
	world.box(at + Vector3.UP * height, Vector3(width + 0.13, 0.13, depth + 0.13), world.oak)
	world.box(at + Vector3.UP * (height - 0.16), Vector3(width, 0.25, depth), world.oak)
	for side: float in [-1, 1]:
		for z: float in [-1, 1]:
			var corner: Vector3 = at + Vector3(side * (width * 0.5 - 0.15), 0.0, z * (depth * 0.5 - 0.13))
			world.box(corner + Vector3.UP * 0.38, Vector3(0.14, 0.76, 0.14), world.oak)
			world.box(corner + Vector3.UP * 0.11, Vector3(0.18, 0.15, 0.18), drawer_iron)
		var drawer: Vector3 = at + Vector3(side * width * 0.227, height - 0.20, depth * 0.50 + 0.023)
		world.box(drawer, Vector3(width * 0.41, 0.175, 0.06), world.oak)
		world.box(drawer + Vector3.BACK * 0.041, Vector3(0.16, 0.045, 0.06), world.bronze)


func _bench(at: Vector3, length: float, yaw: float) -> void:
	var base: Node3D = Node3D.new()
	base.position = at
	base.rotation.y = yaw
	world.terrain.add_child(base)
	world.box(Vector3(0, 0.40, 0), Vector3(length, 0.24, 0.76), world.oak, base)
	var velvet: Material = world.material(Color("#4b272a"))
	world.box(Vector3(0, 0.54, 0), Vector3(length - 0.08, 0.15, 0.67), velvet, base)
	world.box(Vector3(0, 0.52, 0.343), Vector3(length - 0.1, 0.025, 0.035), cloth, base)
	world.box(Vector3(0, 0.76, -0.32), Vector3(length, 0.36, 0.12), world.oak, base)
	var back: MeshInstance3D = world.box(Vector3(0, 0.81, -0.24), Vector3(length - 0.26, 0.27, 0.14), velvet, base)
	back.rotation.x = -0.18
	for side: float in [-1, 1]:
		for z: float in [-0.29, 0.29]:
			world.beam(Vector3(side * (length * 0.5 - 0.14), 0.0, z), Vector3(side * (length * 0.5 - 0.14), 0.38, z), 0.076, world.oak, base)
		var bolster: MeshInstance3D = world.mesh(sphere, Vector3(side * length * 0.37, 0.70, -0.16), cloth, base)
		bolster.scale = Vector3(0.43, 0.28, 0.30)
		bolster.rotation.z = side * 0.22


func _planter(at: Vector3, width: float) -> void:
	FittedModel.add(world.terrain, PLANTER, at, Vector3(width, 0.43, 0.62))
	for index: int in 3:
		var at_flower: Vector3 = at + Vector3((float(index) - 1.0) * width * 0.26, 0.32, 0)
		var plant: Node3D = FittedModel.add(world.terrain, BLOOMS, at_flower, Vector3(0.45, 0.53 + 0.15 * float(index % 2), 0.47))
		plant.rotation.y = float(index) * 2.4
	world.collision(Rect2(Vector2(at.x - width * 0.5, at.z - 0.31), Vector2(width, 0.62)))


func _bottle(at: Vector3, height: float, glass: Material) -> void:
	var base: MeshInstance3D = world.mesh(sphere, at + Vector3.UP * height * 0.34, glass)
	base.scale = Vector3(height * 0.60, height * 0.69, height * 0.60)
	world.beam(at + Vector3.UP * height * 0.5, at + Vector3.UP * height * 0.95, height * 0.11, glass)
	world.beam(at + Vector3.UP * height * 0.92, at + Vector3.UP * height, height * 0.13, world.bronze)


func _retort(at: Vector3) -> void:
	_bottle(at + Vector3.UP * 0.06, 0.62, dark_glass)
	world.box(at + Vector3.UP * 0.025, Vector3(0.43, 0.05, 0.40), world.bronze)
	world.beam(at + Vector3.UP * 0.67, at + Vector3(0.22, 0.72, 0), 0.030, world.gilding)
	world.beam(at + Vector3(0.22, 0.72, 0), at + Vector3(0.43, 0.47, 0.02), 0.025, world.gilding)


func _candles(at: Vector3, count: int) -> void:
	world.halo(at + Vector3.UP * 0.17, 1.42)
	for index: int in count:
		var offset: Vector3 = Vector3(float(index) * 0.098 - 0.12, 0, sin(float(index) * 1.73) * 0.071)
		var height: float = 0.10 + float(index % 3) * 0.047
		var base: Vector3 = at + offset
		world.beam(base, base + Vector3.UP * height, 0.033, world.material(Color("#c2a581")))
		var flame: MeshInstance3D = world.mesh(sphere, base + Vector3.UP * (height + 0.032), world.amber)
		flame.scale = Vector3(0.034, 0.093, 0.034)


func _scroll(at: Vector3, yaw: float) -> void:
	var axis: Vector3 = Vector3(cos(yaw), 0, sin(yaw)) * 0.19
	world.beam(at - axis, at + axis, 0.048, world.material(Color("#b3966b")))
	world.beam(at - axis * 0.33, at + axis * 0.33, 0.051, cloth)


func _compass(at: Vector3) -> void:
	var hoop: MeshInstance3D = world.mesh(brass_ring, at + Vector3.UP * 0.037, world.gilding)
	hoop.scale = Vector3.ONE * 0.24
	var needle: MeshInstance3D = world.box(at + Vector3.UP * 0.051, Vector3(0.16, 0.015, 0.012), world.gilding)
	needle.rotation.y = -0.60


func set_evidence(found: bool, traced: bool) -> void:
	evidence.visible = found
	evidence_material.emission = Color("#c398e5") if traced else Color("#75bfad")
	evidence_material.albedo_color = Color("#cfb5e7") if traced else Color("#9bc4b2")


func _asset(filename: String, position: Vector3, size: Vector3, parent: Node3D = null, keep_proportions: bool = false) -> Node3D:
	var path: String = DIR + filename
	var model: Node3D
	if ResourceLoader.exists(path, "PackedScene"):
		var packaged: PackedScene = load(path) as PackedScene
		if packaged != null:
			model = packaged.instantiate() as Node3D
	elif FileAccess.file_exists(path):
		var gltf: GLTFDocument = GLTFDocument.new()
		var state: GLTFState = GLTFState.new()
		if gltf.append_from_file(path, state) == OK:
			model = gltf.generate_scene(state, 30) as Node3D
	if model == null:
		return null
	active_assets.append(filename)
	return FittedModel.fit(world.terrain if parent == null else parent, model, position, size, keep_proportions)
