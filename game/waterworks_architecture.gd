extends Node3D

const ROOT_FORK: PackedScene = preload("res://art/environment/grove/roots/roots-fork.glb")
const SPLIT_STUMP: PackedScene = preload("res://art/environment/grove/roots/roots-split-stump.glb")
const Shore = preload("res://game/waterworks_shore.gd")
const DEAD_TREES: PackedScene = preload("res://art/environment/grove/forest/quaternius-dead-trees.glb")
const ENTRY_ARCH: PackedScene = preload("res://art/environment/waterworks/root-entrance.glb")
const CRANE: PackedScene = preload("res://art/environment/waterworks/freight-crane.glb")
const IRON_LANTERN: PackedScene = preload("res://art/environment/waterworks/iron-lantern.glb")
const BARREL: PackedScene = preload("res://art/environment/grove/roots/barrel-body.glb")
const BARREL_LID: PackedScene = preload("res://art/environment/grove/roots/barrel-plain-lid.glb")
const STANDARD: PackedScene = preload("res://art/environment/throne/decoration/briar_standard.glb")
const MASONRY: Shader = preload("res://game/waterworks_masonry.gdshader")
const FittedModel = preload("res://game/fitted_model.gd")
const STONE: Color = Color("#80705b")
const TRIM: Color = Color("#aa8a63")
const DARK_STONE: Color = Color("#535047")
const WOOD: Color = Color("#514033")
const COPPER: Color = Color("#aa7845")
const VERDIGRIS: Color = Color("#4c7266")
const MOSS: Color = Color("#555e3b")

var palette: Dictionary[Color, Material] = {}
var masonry: Dictionary[Color, ShaderMaterial] = {}
var timber: Dictionary[Color, ShaderMaterial] = {}
var lamp_glass: StandardMaterial3D = StandardMaterial3D.new()
var fruit_glow: StandardMaterial3D = StandardMaterial3D.new()
var crown_material: StandardMaterial3D = StandardMaterial3D.new()
var stone_collisions: StaticBody3D = StaticBody3D.new()
var fruit_cluster: Node3D
var training_wheel: Node3D
var branch_wheel: Node3D
static var rooted_tree_meshes: Dictionary[Mesh, ArrayMesh] = {}


func _ready() -> void:
	add_child(stone_collisions)
	lamp_glass.albedo_color = Color("#dcb278")
	lamp_glass.emission_enabled = true
	lamp_glass.emission = Color("#e4a95c")
	lamp_glass.emission_energy_multiplier = 0.50
	lamp_glass.roughness = 0.35
	fruit_glow.albedo_color = Color("#e9a23c")
	fruit_glow.emission_enabled = true
	fruit_glow.emission = Color("#e6a233")
	fruit_glow.emission_energy_multiplier = 0.42
	fruit_glow.roughness = 0.58
	crown_material.vertex_color_use_as_albedo = true
	crown_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	crown_material.roughness = 0.93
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
	for x: float in [4.1, 13.75]:
		_pillar(Vector3(x, 0.0, 35.81), 3.32)
		FittedModel.add(self, STANDARD, Vector3(x, 0.63, 36.12), Vector3(0.61, 1.68, 0.16))
	_lantern(Vector3(6.6, 2.4, 36.3))
	_lantern(Vector3(11.25, 2.4, 36.3))
	training_wheel = _winch(Vector3(9.55, 0.0, 41.65))
	branch_wheel = _winch(Vector3(18.9, 0.0, 38.8))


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
	var bark: SurfaceTool = SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark_tone: ShaderMaterial = ShaderMaterial.new()
	bark_tone.shader = MASONRY
	bark_tone.set_shader_parameter("tint", Color("#574735"))
	bark_tone.set_shader_parameter("bark", true)
	bark.set_material(bark_tone)
	_wood_curve(bark, base - Vector3.UP * 0.11, base + Vector3(-0.15, 1.42, 0.07), base + Vector3(0.13, 2.76, -0.36), 0.27, 0.10)
	for root: int in 4:
		var angle: float = 0.26 + float(root) * 1.51
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var reach: float = 0.43 + float(root % 3) * 0.21
		_wood_curve(bark, base + Vector3.UP * 0.24, base + direction * reach * 0.57 + Vector3.UP * 0.04, base + direction * reach - Vector3.UP * 0.05, 0.082 + (root % 2) * 0.025, 0.025)
	var branch_tips: Array[Vector3] = [
		Vector3(-1.37, 2.14, 0.32), Vector3(-0.85, 2.77, -0.41),
		Vector3(0.23, 3.01, -0.67), Vector3(0.83, 2.52, -0.18), Vector3(1.31, 1.87, 0.43),
	]
	var leaves: SurfaceTool = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_smooth_group(-1)
	fruit_cluster = Node3D.new()
	fruit_cluster.position = base
	add_child(fruit_cluster)
	for index: int in branch_tips.size():
		var tip: Vector3 = branch_tips[index]
		var joint: Vector3 = Vector3(-0.12, tip.y - 0.78, -0.07)
		var elbow: Vector3 = joint.lerp(tip, 0.66) + Vector3.DOWN * 0.09
		_wood_curve(bark, base + joint, base + elbow, base + tip, 0.062 + float(index % 2) * 0.027, 0.065)
		for twig: int in 3:
			var angle: float = index * 1.48 + twig * 2.14
			var axis: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			var end: Vector3 = tip + axis * (0.26 + twig * 0.15) - Vector3.UP * 0.07
			_wood_curve(bark, base + elbow.lerp(tip, 0.32 + twig * 0.2), base + tip.lerp(end, 0.45) - Vector3.UP * 0.10, base + end, 0.022, 0.065)
			for i: int in 7:
				var leaf_axis: Vector3 = axis.rotated(Vector3.UP, float(i - 3) * 0.44)
				var at: Vector3 = base + tip.lerp(end, 0.17 + float(i % 4) * 0.22) + leaf_axis * 0.05
				at.y += cos(float(i * 3 + twig)) * 0.13
				_fruit_leaf(leaves, at, leaf_axis, 0.15 + float(i % 4) * 0.036, Color("#405434").lerp(Color("#9b874b"), float((i + twig) % 7) * 0.11))
		if index != 2:
			var fruit: SphereMesh = SphereMesh.new()
			fruit.radius = 0.109
			fruit.height = 0.25
			fruit.radial_segments = 14
			fruit.rings = 7
			var amber: MeshInstance3D = MeshInstance3D.new()
			amber.mesh = fruit
			amber.material_override = fruit_glow
			amber.position = tip + Vector3(0.035, -0.15, 0.048)
			fruit_cluster.add_child(amber)
	bark.generate_normals()
	_mesh(bark.commit(), Vector3.ZERO, WOOD).material_override = null
	leaves.generate_normals()
	var canopy: MeshInstance3D = _mesh(leaves.commit(), Vector3.ZERO, MOSS)
	var foliage: StandardMaterial3D = StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo = true
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.roughness = 0.92
	canopy.material_override = foliage
	_solid(base + Vector3.UP * 0.70, Vector3(0.66, 1.4, 0.61))
	_post_light(Vector3(50.04, 1.31, 62.76))


func _fruit_leaf(surface: SurfaceTool, start: Vector3, direction: Vector3, length: float, color: Color) -> void:
	var side: Vector3 = direction.cross(Vector3.UP) * length * 0.26
	var ridge: Vector3 = start + direction * length * 0.45 + Vector3.UP * length * 0.27
	var tip: Vector3 = start + direction * length - Vector3.UP * length * 0.17
	var shoulder: Vector3 = ridge - Vector3.UP * length * 0.13
	var edge: Vector3 = shoulder.lerp(tip, 0.52)
	for wing: float in [-1.0, 1.0]:
		surface.set_color(color.darkened(0.13 if wing < 0.0 else 0.02))
		for point: Vector3 in [start, shoulder + side * wing, ridge, shoulder + side * wing, edge + side * wing * 0.57, ridge, edge + side * wing * 0.57, tip, ridge]:
			surface.add_vertex(point)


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


func _winch(at: Vector3) -> Node3D:
	_stone(at + Vector3(0, 0.12, -0.02), Vector3(0.94, 0.24, 0.82), DARK_STONE)
	_stone(at + Vector3(0, 0.28, -0.06), Vector3(0.83, 0.13, 0.67), STONE)
	var hub: Vector3 = at + Vector3(0, 0.98, 0.35)
	for side: float in [-1.0, 1.0]:
		var foot: Vector3 = at + Vector3(side * 0.30, 0.33, -0.10)
		var neck: Vector3 = at + Vector3(side * 0.17, 0.97, -0.09)
		_shaft(foot, neck, 0.080, 0.054, DARK_STONE)
		_shaft(foot + Vector3(0, 0, -0.20), neck, 0.050, 0.044, VERDIGRIS.darkened(0.38))
	_shaft(at + Vector3(-0.26, 0.98, -0.10), at + Vector3(0.26, 0.98, -0.10), 0.083, 0.083, COPPER.darkened(0.39))
	_shaft(at + Vector3(0, 0.98, -0.15), hub + Vector3.BACK * 0.11, 0.11, 0.085, VERDIGRIS.darkened(0.25))
	var wheel: Node3D = Node3D.new()
	wheel.position = hub
	add_child(wheel)
	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 0.339
	ring_mesh.outer_radius = 0.405
	ring_mesh.rings = 26
	ring_mesh.ring_segments = 8
	var rim: MeshInstance3D = _mesh(ring_mesh, Vector3.ZERO, COPPER.darkened(0.34))
	rim.rotation.x = PI * 0.5
	rim.reparent(wheel, false)
	for index: int in 5:
		var angle: float = float(index) * TAU / 5.0
		var spoke: MeshInstance3D = _shaft(Vector3.ZERO, Vector3(cos(angle), sin(angle), 0.0) * 0.365, 0.030, 0.022, VERDIGRIS.darkened(0.16))
		spoke.reparent(wheel, false)
	var handle: MeshInstance3D = _shaft(Vector3(0.0, 0.371, 0.0), Vector3(0.0, 0.371, 0.24), 0.048, 0.047, WOOD)
	handle.reparent(wheel, false)
	_solid(at + Vector3(0.0, 0.43, -0.04), Vector3(0.86, 0.87, 0.71))
	return wheel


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
		var rock: MeshInstance3D = Shore.add_rock(self, at - Vector3.UP * 0.39, Vector3(2.08 + (index % 4) * 0.38, 0.94, 1.69), index * 0.72)
		if index % 3 == 0:
			var top: float = Shore.rock_height(rock, at)
			var stump: Node3D = FittedModel.add(self, SPLIT_STUMP, Vector3(at.x, top - 0.17, at.z), Vector3(0.66, 0.54, 0.71), true)
			stump.rotation.y = index * 0.81
	var tree_set: Node3D = DEAD_TREES.instantiate() as Node3D
	var treeline: Array[Vector3] = [
		Vector3(2.6, -0.3, 38.0), Vector3(2.3, -0.3, 47.6), Vector3(18.9, -0.3, 20.4),
		Vector3(53.8, -0.3, 41.0), Vector3(64.8, -0.3, 58.2), Vector3(89.6, -0.3, 30.8),
		Vector3(91.4, -0.3, 37.2), Vector3(95.9, -0.3, 51.2), Vector3(126.9, -0.3, 37.8),
	]
	for index: int in treeline.size():
		var at: Vector3 = treeline[index]
		var yaw: float = index * 0.81
		var ground: MeshInstance3D = Shore.add_rock(self, at - Vector3.UP * 0.51, Vector3(3.43, 0.91, 2.64), yaw)
		var split: Vector3 = Vector3(1.19, -0.46, 0.40).rotated(Vector3.UP, yaw)
		Shore.add_rock(self, at + split, Vector3(1.85, 0.61, 1.45), yaw + 0.62)
		var source: MeshInstance3D = tree_set.get_child(index % tree_set.get_child_count()) as MeshInstance3D
		_plant_shore_tree(source, ground, at, yaw, 0.25 + float(index % 3) * 0.045)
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
	Shore.add_rock(self, center + Vector3(0.10, -0.89, 0.73), Vector3(8.0, 0.88, 4.9), yaw)
	for i: int in 3:
		var shift: Vector3 = Vector3(float(i - 1) * 2.15, 0.0, sin(float(i + index) * 1.6) * 0.98)
		var at: Vector3 = center + shift.rotated(Vector3.UP, yaw * 0.47)
		var seat: MeshInstance3D = Shore.add_rock(self, at - Vector3.UP * 0.87, Vector3(4.15, 1.16 + float((i + index) % 3) * 0.11, 3.74), yaw + i * 0.61)
		var source: MeshInstance3D = tree_set.get_child((index + i * 2) % tree_set.get_child_count()) as MeshInstance3D
		_plant_shore_tree(source, seat, at, yaw + i * 0.97, 0.34 + float((index + i) % 4) * 0.070)
	var outer: Vector3 = Vector3(-2.44, -0.76, 1.96).rotated(Vector3.UP, yaw)
	Shore.add_rock(self, center + outer, Vector3(1.7, 0.63, 1.47), yaw + 0.7)


func _plant_shore_tree(source: MeshInstance3D, rock: MeshInstance3D, at: Vector3, yaw: float, tree_scale: float) -> void:
	if source == null:
		return
	var top: float = Shore.rock_height(rock, at)
	var tree: MeshInstance3D = source.duplicate() as MeshInstance3D
	var trunk: ArrayMesh = source.mesh as ArrayMesh
	if trunk != null:
		tree.mesh = _rooted_tree_mesh(trunk)
	tree.position = Vector3(at.x, top - 0.049, at.z)
	tree.rotation.y = yaw
	tree.scale = Vector3.ONE * tree_scale
	add_child(tree)
	if trunk != null:
		_amber_crown(tree, trunk, roundi(at.x * 47.0 + at.z * 113.0))


func _amber_crown(tree: MeshInstance3D, trunk: ArrayMesh, seed: int) -> void:
	var bounds: AABB = trunk.get_aabb()
	var positions: PackedVector3Array = trunk.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed
	var clusters: PackedVector3Array = []
	for attempt: int in 140:
		if clusters.size() >= 11:
			break
		var at: Vector3 = positions[random.randi_range(0, positions.size() - 1)]
		if at.y < bounds.position.y + bounds.size.y * 0.56:
			continue
		var clear: bool = true
		for previous: Vector3 in clusters:
			if at.distance_squared_to(previous) < 0.39:
				clear = false
				break
		if clear:
			clusters.append(at)
	if clusters.is_empty():
		return
	var leaves: SurfaceTool = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_smooth_group(-1)
	for at: Vector3 in clusters:
		for count: int in 12:
			var yaw: float = random.randf_range(0.0, TAU)
			var direction: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
			var root: Vector3 = at + direction * random.randf_range(0.0, 0.38) + Vector3.UP * random.randf_range(-0.09, 0.10)
			var color: Color = Color("#694e31").lerp(Color("#cc9738"), random.randf_range(0.24, 0.93))
			_fruit_leaf(leaves, root, direction, random.randf_range(0.26, 0.58), color)
	leaves.generate_normals()
	var canopy: MeshInstance3D = MeshInstance3D.new()
	canopy.mesh = leaves.commit()
	canopy.material_override = crown_material
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.add_child(canopy)


func _rooted_tree_mesh(source: ArrayMesh) -> ArrayMesh:
	if rooted_tree_meshes.has(source):
		return rooted_tree_meshes[source]
	var grounded: ArrayMesh = ArrayMesh.new()
	var base: float = source.get_aabb().position.y
	for index: int in source.get_surface_count():
		var data: Array = source.surface_get_arrays(index)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for i: int in points.size():
			var point: Vector3 = points[i]
			var height: float = point.y - base
			if height >= 1.12:
				continue
			var angle: float = atan2(point.z, point.x)
			var lobe: float = pow(cos(angle * 3.0 - 0.4) * 0.5 + 0.5, 2.4)
			var flare: float = (1.0 - smoothstep(0.08, 1.12, height)) * (0.30 + lobe * 0.83)
			points[i] = Vector3(point.x * (1.0 + flare), point.y - flare * 0.07, point.z * (1.0 + flare))
			normals[i] = (normals[i] + Vector3.UP * flare * 0.39).normalized()
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		grounded.add_surface_from_arrays(source.surface_get_primitive_type(index), data)
		grounded.surface_set_material(index, source.surface_get_material(index))
	rooted_tree_meshes[source] = grounded
	return grounded


func _wood_curve(surface: SurfaceTool, start: Vector3, elbow: Vector3, tip: Vector3, radius: float, taper: float) -> void:
	var path: Curve3D = Curve3D.new()
	path.add_point(start, Vector3.ZERO, (elbow - start) * 0.38)
	path.add_point(elbow, (start - tip) * 0.15, (tip - start) * 0.15)
	path.add_point(tip, (elbow - tip) * 0.33)
	var rings: Array[PackedVector3Array] = []
	var guide: Vector3 = Vector3.RIGHT if absf(start.direction_to(tip).y) > 0.56 else Vector3.UP
	for sample: int in 9:
		var t: float = float(sample) * 0.25
		var point: Vector3 = path.samplef(t)
		var axis: Vector3 = path.samplef(maxf(0.0, t - 0.045)).direction_to(path.samplef(minf(2.0, t + 0.045)))
		var side: Vector3 = axis.cross(guide).normalized()
		var lift: Vector3 = side.cross(axis)
		var width: float = radius * lerpf(1.0, taper, pow(float(sample) / 8.0, 0.84))
		var ring: PackedVector3Array = PackedVector3Array()
		for i: int in 9:
			var angle: float = float(i % 8) * TAU / 8.0
			var contour: float = 1.0 + 0.09 * cos(angle * 3.0 + t * 1.4)
			ring.append(point + (side * cos(angle) + lift * sin(angle) * 0.83) * width * contour)
		rings.append(ring)
	for row: int in 8:
		for side: int in 8:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				surface.set_uv(Vector2(float(side + corner.y) / 8.0, float(row + corner.x) / 8.0))
				surface.add_vertex(rings[row + corner.x][side + corner.y])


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
	if height > 2.6:
		for side: float in [-1.0, 1.0]:
			_stone(base + Vector3(side * 0.224, height * 0.56, 0.36), Vector3(0.08, height * 0.73, 0.105), TRIM)
		_stone(base + Vector3.UP * (height + 0.12), Vector3(0.63, 0.26, 0.59), STONE)
		_stone(base + Vector3.UP * (height + 0.31), Vector3(0.38, 0.25, 0.38), TRIM)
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
	var holder: Node3D = FittedModel.add(self, IRON_LANTERN, at - Vector3.UP * 0.29, Vector3(0.44, 0.66, 0.48), true)
	for node: Node in holder.find_children("Glazing*", "MeshInstance3D", true, false):
		var glass: MeshInstance3D = node as MeshInstance3D
		glass.material_override = lamp_glass
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at + Vector3(0.0, 0.03, 0.16)
	light.light_color = Color("#ffb269")
	light.light_energy = 0.92
	light.omni_range = 3.45
	add_child(light)


func _post_light(at: Vector3) -> void:
	var foot: Vector3 = Vector3(at.x, 0.02, at.z - 0.12)
	var neck: Vector3 = at - Vector3(0.0, 0.10, 0.16)
	_shaft(foot, foot + Vector3.UP * 0.21, 0.26, 0.20, DARK_STONE)
	_shaft(foot + Vector3.UP * 0.14, neck, 0.078, 0.039, DARK_STONE)
	_shaft(foot + Vector3.UP * 0.31, foot + Vector3.UP * 0.39, 0.086, 0.077, VERDIGRIS)
	_shaft(neck - Vector3.UP * 0.47, at - Vector3.UP * 0.25, 0.027, 0.021, VERDIGRIS)
	_lantern(at)


func _shaft(start: Vector3, finish: Vector3, base_radius: float, tip_radius: float, tone: Color) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.radial_segments = 10
	mesh.height = start.distance_to(finish)
	mesh.bottom_radius = base_radius
	mesh.top_radius = tip_radius
	var part: MeshInstance3D = _mesh(mesh, start.lerp(finish, 0.5), tone)
	part.basis = Basis(Quaternion(Vector3.UP, start.direction_to(finish)))
	return part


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
