extends Node3D

const ROOT_FORK: PackedScene = preload("res://art/environment/grove/roots/roots-fork.glb")
const SPLIT_STUMP: PackedScene = preload("res://art/environment/grove/roots/roots-split-stump.glb")
const Shore = preload("res://game/waterworks_shore.gd")
const DEAD_TREES: PackedScene = preload("res://art/environment/grove/forest/quaternius-dead-trees.glb")
const ENTRY_ARCH: PackedScene = preload("res://art/environment/waterworks/root-entrance.glb")
const CRANE: PackedScene = preload("res://art/environment/waterworks/freight-crane.glb")
const BARREL: PackedScene = preload("res://art/environment/grove/roots/barrel-body.glb")
const BARREL_LID: PackedScene = preload("res://art/environment/grove/roots/barrel-plain-lid.glb")
const STANDARD: PackedScene = preload("res://art/environment/throne/decoration/briar_standard.glb")
const MASONRY: Shader = preload("res://game/waterworks_masonry.gdshader")
const FittedModel = preload("res://game/fitted_model.gd")
const STONE: Color = Color("#716754")
const TRIM: Color = Color("#8b795f")
const DARK_STONE: Color = Color("#454740")
const WOOD: Color = Color("#514033")
const COPPER: Color = Color("#aa7845")
const VERDIGRIS: Color = Color("#4c7266")
const MOSS: Color = Color("#555e3b")

var palette: Dictionary[Color, Material] = {}
var masonry: Dictionary[Color, ShaderMaterial] = {}
var timber: Dictionary[Color, ShaderMaterial] = {}
var lamp_glass: StandardMaterial3D = StandardMaterial3D.new()
var stone_collisions: StaticBody3D = StaticBody3D.new()
var fruit_cluster: Node3D


func _ready() -> void:
	add_child(stone_collisions)
	lamp_glass.albedo_color = Color("#f0ad57")
	lamp_glass.emission_enabled = true
	lamp_glass.emission = Color("#ffb05a")
	lamp_glass.emission_energy_multiplier = 0.9
	_entrance()
	_freight()
	_belfry()
	_floodplain()
	_pumping_station()
	_hive()
	_ferry_landings()
	_warden_headgate()
	_arena_border()
	_shores()
	_merge_static_architecture()


func _entrance() -> void:
	FittedModel.add(self, ENTRY_ARCH, Vector3(8.9, 0.0, 35.6), Vector3(5.65, 5.85, 2.20))
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(8.9 + side * 2.23, 1.45, 35.6), Vector3(1.05, 2.9, 1.5))
	_wall(Vector3(4.5, 0.0, 35.8), 3.0, 2.35)
	_wall(Vector3(13.45, 0.0, 35.8), 3.0, 2.35)
	_lantern(Vector3(6.6, 2.4, 36.3))
	_lantern(Vector3(11.25, 2.4, 36.3))
	_winch(Vector3(10.3, 0.0, 40.1))
	_winch(Vector3(18.9, 0.0, 38.8))


func _freight() -> void:
	var crane: Node3D = FittedModel.add(self, CRANE, Vector3(40.42, 0.0, 27.1), Vector3(6.7, 5.45, 2.42))
	crane.rotation.y = PI
	_beam(Vector3(43.6, 4.77, 27.1), Vector3(43.6, 2.82, 27.1), 0.038, Color("#6a5139"))
	_arch(Vector3(60.2, 0.0, 20.25), 2.9, 2.85)
	_wall(Vector3(55.8, 0.0, 20.2), 2.85, 2.15)
	_wall(Vector3(64.6, 0.0, 20.2), 2.85, 2.15)
	_awning(Vector3(29.4, 0.0, 21.3), 5.2)
	_awning(Vector3(49.8, 0.0, 19.45), 6.1)
	for x: float in [27.0, 33.3, 57.8, 62.5]:
		_lantern(Vector3(x, 1.56, 20.8))


func _belfry() -> void:
	_arch(Vector3(33.2, 0, 10.1), 1.23, 3.24)
	_arch(Vector3(41.7, 0, 10.1), 1.71, 3.48)
	_arch(Vector3(50.2, 0, 10.1), 1.39, 3.24)
	_wall(Vector3(37.45, 0, 9.91), 3.37, 2.55)
	_wall(Vector3(46.0, 0, 9.91), 3.20, 2.55)
	_lantern(Vector3(37.45, 2.37, 10.42))
	_lantern(Vector3(46.0, 2.37, 10.42))
	for x: float in [37.45, 46.0]:
		FittedModel.add(self, STANDARD, Vector3(x, 0.69, 10.30), Vector3(0.83, 1.55, 0.19))
	for x: float in [33.2, 41.7, 50.2]:
		_bronze_ring(Vector3(x, 0.016, 12.02), 1.38)
		_bronze_ring(Vector3(x, 0.017, 12.02), 1.18)


func _pumping_station() -> void:
	for x: float in [69.55, 79.0, 88.4]:
		_pillar(Vector3(x, 0.0, 31.7), 3.12)
		_lantern(Vector3(x, 2.25, 32.17))
	_arch(Vector3(74.6, 0.0, 31.68), 2.35, 3.48)
	_arch(Vector3(84.55, 0.0, 31.68), 2.35, 3.48)
	for x: float in [73.3, 85.7]:
		_pipe(Vector3(x, 0.22, 31.42), Vector3(x, 2.21, 31.42), 0.23)
		_pipe(Vector3(x, 2.21, 31.42), Vector3(x, 2.21, 33.10), 0.23)
		_pipe(Vector3(x, 2.16, 32.88), Vector3(x, 2.16, 33.11), 0.34)
	_winching_stand(Vector3(79.0, 0.0, 32.26))


func _floodplain() -> void:
	var base: Vector3 = Vector3(48.15, 0.0, 62.65)
	var fork: Node3D = FittedModel.add(self, ROOT_FORK, base, Vector3(2.2, 1.27, 1.6))
	fork.rotation.y = -0.57
	_beam(base, base + Vector3(-0.15, 2.08, -0.31), 0.29, WOOD)
	var branch_tips: Array[Vector3] = [
		Vector3(-1.39, 2.18, 0.17), Vector3(-0.91, 2.72, -0.38),
		Vector3(0.08, 3.04, -0.60), Vector3(0.89, 2.47, 0.13), Vector3(1.46, 1.98, 0.26),
	]
	var leaves: SurfaceTool = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_smooth_group(-1)
	fruit_cluster = Node3D.new()
	fruit_cluster.position = base
	add_child(fruit_cluster)
	for index: int in branch_tips.size():
		var tip: Vector3 = branch_tips[index]
		_beam(base + Vector3(-0.12, 1.36 + float(index % 3) * 0.24, -0.17), base + tip, 0.12, WOOD)
		for i: int in 10:
			var angle: float = float(i) * 2.399
			var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var start: Vector3 = base + tip - side * (0.18 + float(i % 4) * 0.11) - Vector3.UP * 0.19
			var end: Vector3 = start + side * (0.16 + float(i % 4) * 0.084) + Vector3.UP * (0.15 + float(i % 2) * 0.12)
			var mid: Vector3 = start.lerp(end, 0.47) + Vector3.UP * 0.08
			var wing: Vector3 = side.cross(Vector3.UP) * 0.099
			_face(leaves, start, mid + wing, end, mid - wing, Color("#6a6b30").lerp(Color("#b98b42"), float(i % 6) * 0.16))
		if index != 2:
			var fruit: SphereMesh = SphereMesh.new()
			fruit.radius = 0.11
			fruit.height = 0.29
			fruit.radial_segments = 8
			fruit.rings = 4
			var amber: MeshInstance3D = MeshInstance3D.new()
			amber.mesh = fruit
			amber.material_override = lamp_glass
			amber.position = tip + Vector3(0.04, -0.26, 0.04)
			fruit_cluster.add_child(amber)
	leaves.generate_normals()
	var canopy: MeshInstance3D = _mesh(leaves.commit(), Vector3.ZERO, MOSS)
	var foliage: StandardMaterial3D = StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo = true
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.roughness = 0.92
	canopy.material_override = foliage
	_solid(base + Vector3.UP * 0.70, Vector3(0.66, 1.4, 0.61))
	_post_light(Vector3(50.04, 1.09, 62.76))


func _hive() -> void:
	var origin: Vector3 = Vector3(82.95, 1.62, 14.10)
	Shore.add_rock(self, origin - Vector3(0.0, 1.66, 0.81), Vector3(5.65, 3.30, 1.38), PI)
	for side: int in [-1, 1]:
		var root: Node3D = FittedModel.add(self, ROOT_FORK, origin + Vector3(side * 2.24, -1.60, -0.02), Vector3(2.56, 3.58, 1.34))
		root.rotation.y = float(side) * 0.60
	var comb: SurfaceTool = SurfaceTool.new()
	comb.begin(Mesh.PRIMITIVE_TRIANGLES)
	comb.set_smooth_group(-1)
	for row: int in 7:
		for column: int in 10:
			var xy: Vector2 = Vector2((column - 4.7) * 0.47 + float(row % 2) * 0.235, (row - 3.0) * 0.38)
			var rim: float = xy.length() + absf(xy.x) * 0.10
			if rim > 2.28 or (rim > 1.8 and (row * 3 + column) % 4 == 2):
				continue
			var center: Vector3 = origin + Vector3(xy.x, xy.y, 0.55 - rim * 0.19 + sin(xy.x * 2.0) * 0.09)
			var gold: Color = Color("#a9702c").lerp(Color("#edb052"), float((row * 2 + column) % 5) * 0.19)
			_comb_cell(comb, center, 0.264, gold)
	comb.generate_normals()
	var wax: StandardMaterial3D = StandardMaterial3D.new()
	wax.vertex_color_use_as_albedo = true
	wax.cull_mode = BaseMaterial3D.CULL_DISABLED
	wax.roughness = 0.68
	var honey: MeshInstance3D = _mesh(comb.commit(), Vector3.ZERO, COPPER)
	honey.material_override = wax
	_post_light(Vector3(80.0, 1.17, 15.14))
	_post_light(Vector3(86.05, 0.98, 15.25))


func _comb_cell(mesh: SurfaceTool, center: Vector3, radius: float, color: Color) -> void:
	for side: int in 6:
		var start: float = PI / 6.0 + float(side) * TAU / 6.0
		var finish: float = start + TAU / 6.0
		var a: Vector3 = Vector3(cos(start), sin(start), 0.0)
		var b: Vector3 = Vector3(cos(finish), sin(finish), 0.0)
		var back: Vector3 = center - Vector3.BACK * 0.20
		_face(mesh, center + a * radius, center + b * radius, center + b * radius * 0.74, center + a * radius * 0.74, color)
		_face(mesh, center + a * radius * 0.74, center + b * radius * 0.74, back + b * radius * 0.62, back + a * radius * 0.62, color.darkened(0.45))
		mesh.set_color(color.darkened(0.78))
		mesh.add_vertex(back)
		mesh.add_vertex(back + a * radius * 0.62)
		mesh.add_vertex(back + b * radius * 0.62)


func _face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	mesh.set_color(color)
	for point: Vector3 in [a, b, c, a, c, d]:
		mesh.add_vertex(point)


func _ferry_landings() -> void:
	for x: float in [89.72, 99.87]:
		for z: float in [39.78, 48.21]:
			var base: Vector3 = Vector3(x, -0.48, z)
			_beam(base, base + Vector3.UP * 1.62, 0.42, WOOD)
			_block(base + Vector3.UP * 1.43, Vector3(0.49, 0.13, 0.49), VERDIGRIS)
			_block(base + Vector3.UP * 1.05, Vector3(0.46, 0.14, 0.46), COPPER)
	for x: float in [87.95, 100.15]:
		_post_light(Vector3(x, 0.93, 46.74))


func _warden_headgate() -> void:
	for x: float in [100.2, 105.3, 118.75, 123.2]:
		_pillar(Vector3(x, 0, 19.9), 4.45)
		_lantern(Vector3(x, 2.75, 20.52))
	_wall(Vector3(102.6, 0.0, 19.63), 4.10, 3.4)
	_wall(Vector3(121.0, 0.0, 19.63), 3.65, 3.4)
	_arch(Vector3(111.9, 2.5, 19.59), 4.3, 0.96)
	_lantern(Vector3(107.3, 2.37, 20.3))
	_lantern(Vector3(116.5, 2.37, 20.3))
	for x: float in [103.5, 120.7]:
		FittedModel.add(self, STANDARD, Vector3(x, 1.03, 20.07), Vector3(0.88, 2.10, 0.20))
	for x: float in [105.71, 118.21]:
		_stone(Vector3(x, 0.34, 20.0), Vector3(0.95, 0.68, 1.69), DARK_STONE)
		_stone(Vector3(x, 0.83, 20.0), Vector3(0.72, 0.32, 1.66), STONE)
	FittedModel.add(self, ENTRY_ARCH, Vector3(112.0, 0.0, 15.05), Vector3(5.8, 5.7, 2.04))
	_lantern(Vector3(109.76, 1.75, 15.91))
	_lantern(Vector3(114.24, 1.75, 15.91))


func _arena_border() -> void:
	for side: float in [97.73, 126.23]:
		for row: int in range(10, 32, 2):
			if side < 100.0 and row >= 20 and row < 24:
				continue
			var at: Vector3 = Vector3(side, 0.0, float(row) * 2.0 + 1.9)
			_stone(at + Vector3.UP * 0.24, Vector3(0.57, 0.52, 3.78), DARK_STONE)
			_stone(at + Vector3.UP * 0.61, Vector3(0.43, 0.32, 3.86), STONE)
			_stone(at + Vector3.UP * 0.80, Vector3(0.61, 0.14, 3.82), TRIM)
			if row % 4 == 0:
				_stone(at + Vector3(0.0, 0.75, 1.73), Vector3(0.76, 1.49, 0.72), STONE)
				_stone(at + Vector3(0.0, 1.52, 1.73), Vector3(0.94, 0.16, 0.86), TRIM)
		for z: float in [28.2, 48.0, 58.2]:
			_post_light(Vector3(side, 1.1, z))


func _awning(center: Vector3, width: float) -> void:
	var half: float = width * 0.5
	for x: float in [-half + 0.25, 0.0, half - 0.25]:
		for z: float in [-0.74, 0.74]:
			var base: Vector3 = center + Vector3(x, 0.0, z)
			_stone(base + Vector3.UP * 0.17, Vector3(0.48, 0.34, 0.48), STONE)
			_beam(base + Vector3.UP * 0.27, base + Vector3.UP * 2.46, 0.22, WOOD)
			var brace: Vector3 = base + Vector3.UP * 2.51 - Vector3(0.57 if x > 0.0 else -0.57, 0.0, 0.0)
			_beam(base + Vector3.UP * 1.87, brace, 0.13, WOOD)
			_solid(base + Vector3.UP * 0.84, Vector3(0.44, 1.68, 0.44))
	var boards: int = ceili(width / 0.43)
	var panel: float = width / boards
	for side: float in [-1.0, 1.0]:
		for row: int in 2:
			for i: int in boards:
				var x: float = -half + panel * (i + 0.5)
				var top: float = 3.03 - float(row) * 0.26
				var at: Vector3 = center + Vector3(x, top, side * (0.28 + float(row) * 0.50))
				var tone: Color = WOOD.lerp(TRIM, float((i + row) % 4) * 0.07)
				var roof: MeshInstance3D = _block(at, Vector3(panel - 0.014, 0.16, 0.77), tone)
				roof.material_override = _wood_material(tone)
				roof.rotation.x = side * 0.47
	for x: float in [-0.9, 0.12, 0.93]:
		var barrel: Vector3 = center + Vector3(x, 0, -0.44)
		FittedModel.add(self, BARREL, barrel, Vector3(0.76, 0.93, 0.76))
		FittedModel.add(self, BARREL_LID, barrel + Vector3.UP * 0.89, Vector3(0.69, 0.09, 0.69))
		_solid(barrel + Vector3.UP * 0.40, Vector3(0.67, 0.81, 0.67))
	_lantern(center + Vector3(half * 0.63, 1.93, 0.91))


func _winch(at: Vector3) -> void:
	_winching_stand(at)
	var wheel: TorusMesh = TorusMesh.new()
	wheel.inner_radius = 0.32
	wheel.outer_radius = 0.42
	wheel.rings = 16
	wheel.ring_segments = 7
	var rim: MeshInstance3D = _mesh(wheel, at + Vector3(0.0, 1.02, 0.23), VERDIGRIS)
	rim.rotation.x = PI * 0.5
	for index: int in 5:
		var angle: float = float(index) * TAU / 5.0
		var center: Vector3 = rim.position
		_beam(center, center + Vector3(cos(angle), sin(angle), 0.0) * 0.34, 0.055, COPPER)


func _winching_stand(at: Vector3) -> void:
	_stone(at + Vector3.UP * 0.18, Vector3(1.0, 0.36, 0.72), STONE)
	_stone(at + Vector3.UP * 0.66, Vector3(0.55, 0.68, 0.58), DARK_STONE)
	_solid(at + Vector3.UP * 0.45, Vector3(0.90, 0.90, 0.68))


func _pipe(start: Vector3, finish: Vector3, radius: float) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.height = start.distance_to(finish)
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	var pipe: MeshInstance3D = _mesh(mesh, start.lerp(finish, 0.5), VERDIGRIS)
	pipe.basis = Basis(Quaternion(Vector3.UP, start.direction_to(finish)))


func _bronze_ring(at: Vector3, radius: float) -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = radius - 0.017
	ring.outer_radius = radius + 0.017
	ring.rings = 36
	ring.ring_segments = 5
	_mesh(ring, at, COPPER.darkened(0.24)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _shores() -> void:
	var banks: Array[Vector3] = [
		Vector3(3.1, -0.3, 35.6), Vector3(3.6, -0.3, 49.2), Vector3(16.7, -0.3, 56.0),
		Vector3(20.1, -0.3, 21.3), Vector3(58.7, -0.3, 43.4), Vector3(64.8, -0.3, 57.8),
		Vector3(89.6, -0.3, 31.0), Vector3(92.1, -0.3, 38.1), Vector3(95.2, -0.3, 48.95),
		Vector3(92.0, -0.3, 65.8), Vector3(120.9, -0.3, 16.8), Vector3(126.0, -0.3, 42.6),
	]
	for index: int in banks.size():
		var at: Vector3 = banks[index]
		Shore.add_rock(self, at - Vector3.UP * 0.30, Vector3(2.4 + (index % 4) * 0.47, 1.13, 1.85), index * 0.72)
		_prop(ROOT_FORK if index % 3 != 0 else SPLIT_STUMP, at + Vector3.UP * 0.32, 0.89 + float(index % 3) * 0.31, index * 0.81)
	var tree_set: Node3D = DEAD_TREES.instantiate() as Node3D
	var treeline: Array[Vector3] = [
		Vector3(2.6, -0.3, 38.0), Vector3(2.3, -0.3, 47.6), Vector3(18.9, -0.3, 20.4),
		Vector3(53.8, -0.3, 41.0), Vector3(64.8, -0.3, 58.2), Vector3(89.6, -0.3, 30.8),
		Vector3(91.4, -0.3, 37.2), Vector3(95.9, -0.3, 51.2), Vector3(126.9, -0.3, 37.8),
	]
	for index: int in treeline.size():
		var source: MeshInstance3D = tree_set.get_child(index % tree_set.get_child_count()) as MeshInstance3D
		if source == null:
			continue
		var tree: MeshInstance3D = source.duplicate() as MeshInstance3D
		Shore.add_rock(self, treeline[index] - Vector3.UP * 0.38, Vector3(4.05, 0.95, 2.88), index * 0.48)
		Shore.add_rock(self, treeline[index] + Vector3(1.37, -0.29, -0.27), Vector3(2.23, 0.84, 1.75), index * 0.59)
		tree.position = treeline[index] + Vector3.UP * 0.32
		tree.rotation.y = index * 0.64
		tree.scale = Vector3.ONE * (0.25 + float(index % 3) * 0.045)
		add_child(tree)
	var fringes: Array[Vector3] = [
		Vector3(4.0, 0.0, 27.1), Vector3(18.9, 0.0, 16.4),
		Vector3(36.8, 0.0, 1.91), Vector3(52.4, 0.0, 2.53),
		Vector3(73.1, 0.0, 9.16), Vector3(95.6, 0.0, 10.1),
		Vector3(109.8, 0.0, 7.89), Vector3(130.3, 0.0, 17.45),
		Vector3(131.5, 0.0, 45.3), Vector3(116.8, 0.0, 72.9),
		Vector3(89.25, 0.0, 74.4), Vector3(63.3, 0.0, 80.4),
		Vector3(35.9, 0.0, 72.0), Vector3(18.3, 0.0, 66.8),
	]
	for index: int in fringes.size():
		_marsh_fringe(tree_set, fringes[index], index)
	tree_set.free()


func _marsh_fringe(tree_set: Node3D, center: Vector3, index: int) -> void:
	var yaw: float = float(index % 5) * 0.38
	Shore.add_rock(self, center - Vector3.UP * 0.84, Vector3(8.7, 1.22, 4.7), yaw)
	Shore.add_rock(self, center + Vector3(1.83, -0.66, 0.95), Vector3(6.6, 0.97, 3.76), yaw - 0.28)
	for i: int in 3:
		var source: MeshInstance3D = tree_set.get_child((index + i * 2) % tree_set.get_child_count()) as MeshInstance3D
		if source == null:
			continue
		var tree: MeshInstance3D = source.duplicate() as MeshInstance3D
		tree.position = center + Vector3(float(i - 1) * 2.10, 0.18, sin(float(i + index) * 1.6) * 0.98)
		tree.scale = Vector3.ONE * (0.37 + float((index + i) % 4) * 0.075)
		tree.rotation.y = yaw + i * 0.97
		add_child(tree)
	var roots: Node3D = FittedModel.add(self, ROOT_FORK, center + Vector3(-1.2, -0.25, 1.46), Vector3(4.2, 1.13, 2.85))
	roots.rotation.y = yaw + 0.30


func _prop(scene: PackedScene, at: Vector3, factor: float, yaw: float) -> void:
	var object: Node3D = scene.instantiate() as Node3D
	object.position = at
	object.rotation.y = yaw
	object.scale = Vector3.ONE * factor
	add_child(object)


func _arch(origin: Vector3, radius: float, base_height: float) -> void:
	for direction: float in [-1.0, 1.0]:
		_pillar(origin + Vector3(direction * radius, 0, 0), base_height)
	for index: int in 16:
		var start: float = (float(index) + 0.025) * PI / 16.0
		var end: float = (float(index) + 0.975) * PI / 16.0
		var a: Vector3 = origin + _vault_point(start, radius, base_height)
		var b: Vector3 = origin + _vault_point(end, radius, base_height)
		var section: Vector3 = Vector3(a.distance_to(b) + 0.16, 0.32, 0.67)
		var skew: float = atan2(b.y - a.y, b.x - a.x)
		var tone: Color = STONE.lerp(TRIM, float(index % 5) * 0.12)
		_stone(a.lerp(b, 0.5), section, tone).rotation.z = skew
		_stone(a.lerp(b, 0.5) + Vector3.BACK * 0.34, Vector3(section.x, 0.095, 0.14), TRIM).rotation.z = skew
	var key: Vector3 = origin + _vault_point(PI * 0.5, radius, base_height)
	_stone(key + Vector3.UP * 0.12, Vector3(0.29, 0.40, 0.81), TRIM)


func _vault_point(angle: float, radius: float, base_height: float) -> Vector3:
	var horizontal: float = cos(angle)
	var height: float = sin(angle) * radius * (1.24 - 0.24 * absf(horizontal))
	return Vector3(horizontal * radius, base_height + height, 0.0)


func _pillar(base: Vector3, height: float) -> void:
	var center: Vector3 = base + Vector3.UP * height * 0.5
	_stone(center, Vector3(0.68, height, 0.68), STONE)
	_stone(base + Vector3.UP * 0.20, Vector3(0.91, 0.40, 0.89), DARK_STONE)
	_stone(base + Vector3.UP * (height - 0.12), Vector3(0.84, 0.23, 0.81), TRIM)
	_stone(base + Vector3(0.0, height * 0.55, 0.34), Vector3(0.24, height * 0.78, 0.16), DARK_STONE)
	_stone(base + Vector3.UP * 0.51, Vector3(0.79, 0.15, 0.78), TRIM.darkened(0.14))
	if base.y <= 0.1:
		_solid(center, Vector3(0.83, height, 0.79))


func _wall(base: Vector3, width: float, height: float) -> void:
	var center: Vector3 = base + Vector3.UP * height * 0.5
	_stone(center, Vector3(width, height, 0.51), DARK_STONE)
	_solid(center, Vector3(width, height, 0.61))
	for row: int in 3:
		var bricks: int = 3 if row % 2 == 0 else 4
		for column: int in bricks:
			var x: float = (float(column) + 0.5) / bricks * width - width * 0.5
			var y: float = (float(row) + 0.5) * height / 3.0
			_stone(base + Vector3(x, y, 0.26), Vector3(width / bricks - 0.035, height / 3.0 - 0.04, 0.12), STONE.lerp(TRIM, float((row + column) % 4) * 0.12))
	_stone(base + Vector3.UP * height, Vector3(width + 0.15, 0.22, 0.65), TRIM)


func _lantern(at: Vector3) -> void:
	_block(at - Vector3.UP * 0.20, Vector3(0.33, 0.13, 0.33), COPPER)
	_block(at, Vector3(0.19, 0.35, 0.19), COPPER).material_override = lamp_glass
	_block(at + Vector3.UP * 0.21, Vector3(0.26, 0.11, 0.26), DARK_STONE)
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at + Vector3(0.0, 0.0, 0.21)
	light.light_color = Color("#ffb56e")
	light.light_energy = 1.22
	light.omni_range = 3.85
	add_child(light)


func _post_light(at: Vector3) -> void:
	_stone(Vector3(at.x, 0.15, at.z), Vector3(0.52, 0.32, 0.49), DARK_STONE)
	_stone(Vector3(at.x, at.y * 0.46, at.z), Vector3(0.30, at.y * 0.53, 0.30), STONE)
	_stone(at - Vector3.UP * 0.27, Vector3(0.38, 0.13, 0.37), TRIM)
	_lantern(at)


func _beam(start: Vector3, end: Vector3, thickness: float, color: Color) -> void:
	var axis: Vector3 = end - start
	var timber: MeshInstance3D = _block((start + end) * 0.5, Vector3(thickness, axis.length(), thickness), color)
	timber.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	if color == WOOD:
		timber.material_override = _wood_material(color)


func _stone(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if not masonry.has(color):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = MASONRY
		material.set_shader_parameter("tint", color)
		masonry[color] = material
	var block: MeshInstance3D = _block(at, size, color)
	block.material_override = masonry[color]
	return block


func _wood_material(color: Color) -> ShaderMaterial:
	if not timber.has(color):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = MASONRY
		material.set_shader_parameter("tint", color)
		material.set_shader_parameter("timber", true)
		timber[color] = material
	return timber[color]


func _merge_static_architecture() -> void:
	var districts: Dictionary[Vector2i, Dictionary] = {}
	for child: Node in get_children():
		var part: MeshInstance3D = child as MeshInstance3D
		if part == null or not (part.mesh is BoxMesh or part.mesh is CylinderMesh):
			continue
		var sector: Vector2i = Vector2i(floori(part.position.x / 12.0), floori(part.position.z / 12.0))
		var batches: Dictionary = districts.get_or_add(sector, {})
		var material: Material = part.material_override
		var batch: SurfaceTool = batches.get(material)
		if batch == null:
			batch = SurfaceTool.new()
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			batches[material] = batch
		batch.append_from(part.mesh, 0, part.transform)
		part.free()
	for batches: Dictionary in districts.values():
		for material: Material in batches:
			var batch: SurfaceTool = batches[material]
			batch.set_material(material)
			var segment: MeshInstance3D = MeshInstance3D.new()
			segment.mesh = batch.commit()
			add_child(segment)


func _solid(at: Vector3, size: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	stone_collisions.add_child(collision)


func _block(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, at, color)


func _mesh(mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	if not palette.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.92
		palette[color] = material
	var item: MeshInstance3D = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = palette[color]
	item.position = at
	add_child(item)
	return item
