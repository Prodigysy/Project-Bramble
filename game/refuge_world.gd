extends Node3D

const Masonry: Shader = preload("res://game/waterworks_masonry.gdshader")
const PAVING: Shader = preload("res://game/refuge_paving.gdshader")
const STONE_DETAIL: String = "res://art/environment/refuge/canal-flagstone.png"
const FALLBACK_DETAIL: Texture2D = preload("res://art/environment/waterworks/materials/floodplain-stone.png")
const CANAL: Shader = preload("res://game/refuge_canal.gdshader")
const LANTERN: PackedScene = preload("res://art/environment/waterworks/iron-lantern.glb")
const ROOTS: PackedScene = preload("res://art/environment/grove/roots/roots-fork.glb")
const TREELINE: PackedScene = preload("res://art/environment/grove/forest/quaternius-dead-trees.glb")
const FittedModel = preload("res://game/fitted_model.gd")
const WaterworksWater = preload("res://game/waterworks_water.gd")

const SPAWN: Vector3 = Vector3(3.0, 0.0, 15.6)
const DOOR: Vector2 = Vector2(3.20, 18.45)
const TABLE: Vector2 = Vector2(6.26, 16.25)
const WORKBENCH: Vector2 = Vector2(4.0, 5.55)
const ALTAR: Vector2 = Vector2(15.15, 6.28)
const DANCE: Vector2 = Vector2(25.78, 9.02)
const FOYER: Rect2 = Rect2(0.7, 10.5, 7.7, 8.0)
const LAB: Rect2 = Rect2(0.7, 1.0, 7.7, 9.5)
const GALLERY: Rect2 = Rect2(8.4, 4.0, 13.2, 13.2)
const HALL: Rect2 = Rect2(21.6, 2.7, 7.8, 12.7)
const LANDING: Rect2 = Rect2(1.72, 18.5, 2.96, 3.9)
const FLOOR: Array[Rect2] = [FOYER, LAB, GALLERY, HALL, LANDING]

var terrain: Node3D = Node3D.new()
var barriers: StaticBody3D = StaticBody3D.new()
var walk_obstacles: Array[Rect2] = []
var materials: Dictionary[Color, StandardMaterial3D] = {}
var stone: ShaderMaterial
var foundation: ShaderMaterial
var edge_stone: ShaderMaterial
var slate: ShaderMaterial
var boards: ShaderMaterial
var oak: ShaderMaterial
var wet_rock: ShaderMaterial
var bronze: StandardMaterial3D
var copper: StandardMaterial3D
var gilding: StandardMaterial3D
var glass: StandardMaterial3D
var amber: StandardMaterial3D
var box_mesh: BoxMesh = BoxMesh.new()
var shaft_mesh: CylinderMesh = CylinderMesh.new()


func _ready() -> void:
	terrain.name = "Architecture"
	barriers.name = "Boundaries"
	add_child(terrain)
	add_child(barriers)
	shaft_mesh.radial_segments = 8
	shaft_mesh.rings = 1
	shaft_mesh.height = 1.0
	stone = _masonry(Color("#6d5e51"))
	foundation = _masonry(Color("#4b5350"))
	edge_stone = _masonry(Color("#827361"))
	slate = _paving(Color("#6f6259"))
	boards = _paving(Color("#513126"), true)
	oak = _masonry(Color("#59402b"), true)
	wet_rock = _masonry(Color("#54534a"))
	wet_rock.set_shader_parameter("bank", true)
	bronze = _finish(Color("#78583c"), 0.58, 0.63)
	copper = _finish(Color("#3a5e55"), 0.53, 0.71)
	gilding = _finish(Color("#aa8053"), 0.52, 0.67)
	glass = _finish(Color("#65868e48"), 0.26, 0.32)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	amber = _finish(Color("#e8ab57"), 0.0, 0.42)
	amber.emission_enabled = true
	amber.emission = Color("#e6a14e")
	amber.emission_energy_multiplier = 0.8
	_lighting()
	_floors_and_canal()
	_build_wings()
	_gallery()
	_overgrowth()


func _finish(tint: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var surface: StandardMaterial3D = StandardMaterial3D.new()
	surface.albedo_color = tint
	surface.metallic = metallic
	surface.roughness = roughness
	return surface


func material(tint: Color) -> StandardMaterial3D:
	if not materials.has(tint):
		materials[tint] = _finish(tint, 0.0, 0.84)
	return materials[tint]


func _masonry(tint: Color, timber: bool = false) -> ShaderMaterial:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = Masonry
	surface.set_shader_parameter("tint", tint)
	surface.set_shader_parameter("timber", timber)
	return surface


func _paving(tint: Color, timber: bool = false) -> ShaderMaterial:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = PAVING
	surface.set_shader_parameter("tone", tint)
	surface.set_shader_parameter("timber", timber)
	if not timber:
		var detail: Texture2D = surface_texture(STONE_DETAIL)
		surface.set_shader_parameter("stone_detail", FALLBACK_DETAIL if detail == null else detail)
	return surface


static func surface_texture(path: String) -> Texture2D:
	var bitmap: Image
	if ResourceLoader.exists(path, "Texture2D"):
		var imported: Texture2D = load(path) as Texture2D
		if imported != null:
			bitmap = imported.get_image()
			if bitmap != null and bitmap.has_mipmaps():
				return imported
	elif FileAccess.file_exists(path):
		bitmap = Image.load_from_file(path)
	if bitmap == null or bitmap.is_empty():
		return null
	if bitmap.is_compressed() and bitmap.decompress() != OK:
		return null
	bitmap.generate_mipmaps()
	return ImageTexture.create_from_image(bitmap)


func _lighting() -> void:
	var environment: WorldEnvironment = WorldEnvironment.new()
	var atmosphere: Environment = Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#101d24")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#a3b4bd")
	atmosphere.ambient_light_energy = 0.46
	environment.environment = atmosphere
	add_child(environment)
	var dusk: DirectionalLight3D = DirectionalLight3D.new()
	dusk.rotation_degrees = Vector3(-46, 147, 0)
	dusk.light_color = Color("#a5c1e3")
	dusk.light_energy = 0.51
	dusk.shadow_enabled = true
	dusk.directional_shadow_max_distance = 63.0
	add_child(dusk)
	glow(Vector3(3.82, 3.05, 3.8), Color("#ffb870"), 2.14, 6.8, true)
	glow(Vector3(3.35, 2.85, 16.7), Color("#ffb779"), 1.73, 6.4)
	glow(Vector3(15.1, 2.25, 5.55), Color("#ffc183"), 1.14, 4.8)
	glow(Vector3(24.2, 3.15, 5.45), Color("#fbb677"), 2.18, 8.6, true)
	glow(Vector3(27.7, 2.35, 12.35), Color("#ffd08a"), 1.74, 6.0)
	glow(Vector3(15.0, 2.6, 13.0), Color("#a6c4d2"), 0.77, 9.0)


func glow(at: Vector3, tint: Color, energy: float, reach: float, casting: bool = false) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.12
	light.shadow_enabled = casting
	light.shadow_bias = 0.13
	terrain.add_child(light)


func _floors_and_canal() -> void:
	for area: Rect2 in FLOOR:
		var center: Vector2 = area.get_center()
		var timber: bool = area == HALL
		box(point(center, -0.75), Vector3(area.size.x, 1.45, area.size.y), foundation)
		box(point(center, -0.071), Vector3(area.size.x, 0.142, area.size.y), boards if timber else slate)
		box(point(center, -0.26), Vector3(area.size.x + 0.1, 0.18, area.size.y + 0.10), edge_stone)
	var grid_size: Vector2i = Vector2i(16, 13)
	var cells: PackedByteArray = PackedByteArray()
	cells.resize(grid_size.x * grid_size.y)
	for z: int in grid_size.y:
		for x: int in grid_size.x:
			if on_floor(Vector2(x * 2.0 + 1.0, z * 2.0 + 1.0), -0.45):
				cells[z * grid_size.x + x] = 1
	var channels: ShaderMaterial = WaterworksWater.canal(cells, grid_size, 2.0)
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = CANAL
	for parameter: StringName in [&"shore_depth", &"shore_origin", &"shore_size", &"shore_range"]:
		water.set_shader_parameter(parameter, channels.get_shader_parameter(parameter))
	var surface: PlaneMesh = PlaneMesh.new()
	surface.size = Vector2(112, 90)
	mesh(surface, Vector3(15.0, -1.60, 10.0), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_canal_bank()
	for edge: Vector2 in [Vector2(2.35, 17.12), Vector2(28.3, 14.56), Vector2(8.55, 17.0)]:
		FittedModel.add(terrain, ROOTS, point(edge, -1.27), Vector3(2.3, 1.4, 1.4)).rotation_degrees.z = -21.0


func _canal_bank() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3911
	var riverbank: ShaderMaterial = _masonry(Color("#343a32"))
	riverbank.set_shader_parameter("bank", true)
	box(Vector3(15.7, 0.02, -10.6), Vector3(80.0, 3.70, 14.76), riverbank)
	box(Vector3(15.7, -0.07, -2.72), Vector3(79.9, 4.1, 1.3), foundation)
	box(Vector3(15.7, 2.03, -2.72), Vector3(80.0, 0.21, 1.54), edge_stone)
	for index: int in 16:
		var x: float = index * 4.1 - 15.75
		box(Vector3(x, -0.07, -1.85), Vector3(0.82, 4.2, 0.59), foundation)
		box(Vector3(x, 1.69, -1.91), Vector3(1.05, 0.23, 0.70), stone)
		arch(Vector3(x + 2.05, -0.89, -1.95), 3.64, 2.26, 0.30, 0.36, stone)
		arch(Vector3(x + 2.05, -0.95, -2.13), 2.94, 1.99, 0.09, 0.09, foundation)
		for side: float in [-1, 1]:
			box(Vector3(x + 2.05 + side * 1.66, -1.21, -1.94), Vector3(0.36, 0.74, 0.36), stone)
	for index: int in 13:
		var x: float = index * 2.47 - 1.6
		if absf(x - DOOR.x) < 2.05:
			continue
		var edge: float = 18.5 if x < 8.4 else (17.2 if x < 21.6 else 15.4)
		var rock: Vector3 = Vector3(x, -2.10, edge + rng.randf_range(-0.02, 0.69))
		_ledge(rock, Vector3(rng.randf_range(1.04, 1.83), rng.randf_range(1.50, 2.15), rng.randf_range(0.94, 1.40)), rng)
		_ledge(rock + Vector3(rng.randf_range(0.47, 1.6), -0.36, 0.78), Vector3(0.87, 0.93, 0.87), rng)
	for x: float in [-0.5, 1.5, 7.2, 11.0, 17.3, 24.7, 29.4, 32.6]:
		_ledge(Vector3(x, -2.22, -1.40), Vector3(rng.randf_range(1.05, 2.12), rng.randf_range(1.5, 2.6), 1.43), rng)
	for z: float in [1.50, 4.8, 8.6, 12.4, 15.8]:
		_ledge(Vector3(0.25, -2.2, z), Vector3(1.05, 1.9, 1.75), rng)
		_ledge(Vector3(30.30, -2.2, z), Vector3(1.14, 1.62, 1.56), rng)
	var tree_set: Node3D = TREELINE.instantiate() as Node3D
	var trees: Array[Vector2] = [
		Vector2(-5.0, -5.2), Vector2(-1.6, -7.0), Vector2(1.3, -4.3),
		Vector2(5.2, -7.3), Vector2(8.7, -5.4), Vector2(20.3, -6.2),
		Vector2(22.8, -8.7), Vector2(26.9, -4.8), Vector2(31.3, -6.0), Vector2(33.9, -4.4),
	]
	for index: int in trees.size():
		var model: Node3D = tree_set.get_child(index % tree_set.get_child_count()).duplicate() as Node3D
		model.transform = Transform3D.IDENTITY
		var tree: Node3D = FittedModel.fit(terrain, model, point(trees[index], 1.83), Vector3(5.3, rng.randf_range(5.7, 8.3), 5.3), true)
		tree.rotation.y = rng.randf_range(-PI, PI)
		if model is MeshInstance3D:
			(model as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree_set.free()
	for at: Vector2 in [Vector2(-1.7, -4.1), Vector2(0.3, -5.3), Vector2(10.2, -7.2),
		Vector2(11.9, -7.0), Vector2(15.6, -3.6), Vector2(16.6, -4.72), Vector2(25.1, -5.4),
		Vector2(27.5, -7.4), Vector2(32.4, -5.18)]:
		_ledge(point(at, 1.37), Vector3(rng.randf_range(0.81, 2.8), rng.randf_range(0.76, 1.4), 1.48), rng)
	for x: float in [1.13, 7.95, 10.1, 13.42, 18.81, 23.55, 27.1, 29.05]:
		var edge: float = 18.47 if x < 8.4 else (17.23 if x < 21.6 else 15.43)
		box(Vector3(x, -0.85, edge + 0.13), Vector3(0.53, 1.65, 0.39), foundation)
		box(Vector3(x, -0.13, edge + 0.16), Vector3(0.68, 0.24, 0.49), edge_stone)


func _ledge(at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> void:
	var rock: SurfaceTool = SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	rock.set_smooth_group(0)
	const SIDES: int = 11
	const HEIGHTS: Array[float] = [0.0, 0.34, 0.70, 0.94, 1.0]
	const RADII: Array[float] = [0.63, 1.0, 0.86, 0.60, 0.19]
	var vertices: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var rotation: float = rng.randf_range(0, TAU)
	var slope: Vector2 = Vector2(rng.randf_range(-0.38, 0.38), rng.randf_range(-0.35, 0.30))
	for row: int in HEIGHTS.size():
		for side: int in SIDES:
			var angle: float = rotation + float(side) * TAU / SIDES + float(row % 2) * 0.11
			var r: float = RADII[row] * rng.randf_range(0.79, 1.21)
			var y: float = HEIGHTS[row] + rng.randf_range(-0.03, 0.035)
			vertices.append(Vector3(cos(angle) * r + slope.x * y, y, sin(angle) * r + slope.y * y) * size)
			var moss: float = rng.randf_range(0.0, 0.7) * smoothstep(0.37, 0.96, y)
			colors.append(Color(0.74, 0.76, 0.79).lerp(Color(1.0, 1.01, 0.59), moss) * rng.randf_range(0.83, 1.12))
	for row: int in HEIGHTS.size() - 1:
		for side: int in SIDES:
			var a: int = row * SIDES + side
			var b: int = row * SIDES + (side + 1) % SIDES
			for index: int in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
				rock.set_color(colors[index])
				rock.add_vertex(vertices[index])
	var cap: int = (HEIGHTS.size() - 1) * SIDES
	for side: int in range(1, SIDES - 1):
		for index: int in [cap, cap + side, cap + side + 1]:
			rock.set_color(colors[index])
			rock.add_vertex(vertices[index])
	rock.index()
	rock.generate_normals()
	mesh(rock.commit(), at, wet_rock)


func _build_wings() -> void:
	_wall(Vector2(0.7, 1.0), Vector2(8.4, 1.0), 1.3, true)
	_wall(Vector2(0.7, 1.0), Vector2(0.7, 10.5), 1.55, true)
	_wall(Vector2(8.4, 1.0), Vector2(8.4, 5.40), 2.85, true)
	_wall(Vector2(8.4, 8.65), Vector2(8.4, 12.20), 0.65, true)
	_wall(Vector2(8.4, 15.80), Vector2(8.4, 18.5), 0.65, true)
	_wall(Vector2(0.7, 10.5), Vector2(0.7, 18.5), 0.78, true)
	_wall(Vector2(0.7, 10.5), Vector2(2.6, 10.5), 0.63, true)
	_wall(Vector2(5.6, 10.5), Vector2(8.4, 10.5), 0.67, true)
	_wall(Vector2(0.7, 18.5), Vector2(1.72, 18.5), 0.72, true)
	_wall(Vector2(4.68, 18.5), Vector2(8.4, 18.5), 0.72, true)
	_wall(Vector2(21.6, 2.7), Vector2(29.4, 2.7), 3.62, true)
	_wall(Vector2(21.6, 2.7), Vector2(21.6, 8.42), 1.62, true)
	_wall(Vector2(21.6, 12.02), Vector2(21.6, 15.4), 0.70, true)
	_wall(Vector2(29.4, 2.7), Vector2(29.4, 15.4), 1.10, true)
	_wall(Vector2(21.6, 15.4), Vector2(29.4, 15.4), 0.66, true)
	for x: float in [1.01, 3.38, 5.68, 8.14]:
		_pier(Vector3(x, 0, 1.08), 4.05)
	for x: float in [2.18, 4.55, 6.88]:
		_window(Vector3(x, 1.37, 1.06), 2.13, 2.56, 0.0)
	for z: float in [2.3, 4.9, 7.55]:
		_window(Vector3(0.72, 1.5, z), 2.39, 2.37, PI * 0.5)
	for x: float in [21.78, 29.12]:
		_pier(Vector3(x, 0, 2.83), 4.15)
	for at: Vector3 in [Vector3(25.49, 3.62, 2.77), Vector3(4.52, 3.68, 1.11)]:
		arch(at, 7.34, 1.67, 0.30, 0.42, stone)
		arch(at + Vector3(0, -0.13, 0.25), 6.82, 1.54, 0.072, 0.084, copper)
		arch(at + Vector3(0, -0.20, 0.3), 6.54, 1.45, 0.027, 0.05, gilding)
		for side: float in [-1.0, 1.0]:
			arch(at + Vector3(1.65 * side, 0.035, 0.10), 3.18, 1.18, 0.063, 0.16, bronze)
	for z: float in [4.15, 6.82, 9.49, 12.16]:
		_window(Vector3(29.30, 1.16, z), 2.46, 2.61, -PI * 0.5)
	for z: float in [8.40, 12.03]:
		_pier(Vector3(21.60, 0, z), 3.56)
	var dance_arch: Node3D = Node3D.new()
	dance_arch.position = Vector3(21.60, 2.66, 10.22)
	dance_arch.rotation.y = PI * 0.5
	terrain.add_child(dance_arch)
	arch(Vector3.ZERO, 3.84, 0.99, 0.27, 0.43, edge_stone, dance_arch)
	for at: Vector3 in [Vector3(8.22, 1.72, 5.36), Vector3(21.40, 1.72, 8.45), Vector3(21.40, 1.72, 12.03),
		Vector3(0.91, 1.78, 13.3), Vector3(29.16, 1.8, 11.6), Vector3(21.80, 2.39, 3.25)]:
		lantern(at, 0.57)


func _gallery() -> void:
	_rail(Vector2(8.4, 4.0), Vector2(21.6, 4.0), 0.94)
	_rail(Vector2(8.4, 17.2), Vector2(21.6, 17.2), 0.65)
	_rail(Vector2(21.6, 15.4), Vector2(21.6, 17.2), 0.65)
	_rail(Vector2(1.72, 18.5), Vector2(1.72, 22.4), 0.65)
	_rail(Vector2(4.68, 18.5), Vector2(4.68, 22.4), 0.65)
	collision(Rect2(1.72, 22.33, 2.96, 0.18))
	collision(Rect2(8.28, 1.08, 0.24, 2.98))
	for x: float in [9.4, 12.8, 17.4, 20.6]:
		lantern(Vector3(x, 1.04, 4.03), 0.53)
	for radius: float in [4.57, 4.72]:
		var points: PackedVector3Array = PackedVector3Array()
		for index: int in 65:
			var angle: float = float(index) * TAU / 64.0
			var curve: float = 1.0 + cos(angle * 4.0) * 0.11
			points.append(Vector3(15.08 + cos(angle) * radius * curve, 0.012, 10.93 + sin(angle) * radius * curve * 0.88))
		inlay(points, 0.032, Color("#a88056"))
	var center: Vector2 = Vector2(15.08, 10.95)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		for side: float in [-1.0, 1.0]:
			var petal: PackedVector3Array = PackedVector3Array()
			for i: int in 25:
				var phase: float = float(i) / 24.0
				var offset: Vector2 = direction * (phase * 2.34) + direction.orthogonal() * side * pow(sin(phase * PI), 1.40) * 0.62
				petal.append(point(center + offset, 0.016))
			inlay(petal, 0.044, Color("#b59161"))


func _overgrowth() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 48517
	var leaves: SurfaceTool = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_smooth_group(-1)
	var stems: Array[Transform3D] = []
	for anchor: Vector3 in [Vector3(0.90, 3.19, 1.38), Vector3(7.78, 3.60, 1.24), Vector3(21.9, 3.89, 2.98),
		Vector3(29.21, 3.78, 3.02), Vector3(1.61, 2.74, 18.87), Vector3(8.56, 0.65, 17.35),
		Vector3(12.12, 0.67, 17.4), Vector3(16.88, 0.66, 17.37), Vector3(20.45, 0.67, 17.4),
		Vector3(29.46, 0.68, 15.56), Vector3(22.61, 0.75, 15.69), Vector3(25.89, 0.68, 15.62),
		Vector3(10.2, 2.02, -1.7), Vector3(15.13, 2.22, -1.77), Vector3(19.28, 2.19, -1.71)]:
		for branch: int in 5:
			var origin: Vector3 = anchor + Vector3(rng.randf_range(-0.60, 0.60), rng.randf_range(-0.1, 0.17), rng.randf_range(0.02, 0.26))
			var length: float = rng.randf_range(0.82, 2.48)
			var direction: float = rng.randf_range(-0.61, 0.61)
			var previous: Vector3 = origin
			for step: int in 9:
				var phase: float = float(step + 1) / 9.0
				var at: Vector3 = origin + Vector3(direction * phase + sin(phase * 5.7 + branch) * 0.18 * phase, -length * phase, sin(phase * 3.0) * 0.15)
				var segment: Vector3 = at - previous
				var width: float = lerpf(0.044, 0.016, phase)
				var joint: Basis = Basis(Quaternion(Vector3.UP, segment.normalized())).scaled_local(Vector3(width, segment.length(), width))
				stems.append(Transform3D(joint, previous.lerp(at, 0.5)))
				previous = at
				for side: float in [-1.0, 1.0]:
					var axis: Vector3 = Vector3(side * rng.randf_range(0.46, 0.91), rng.randf_range(-0.66, 0.14), rng.randf_range(0.35, 0.66)).normalized()
					var span: float = rng.randf_range(0.11, 0.32) * lerpf(1.15, 0.53, phase)
					var across: Vector3 = axis.cross(Vector3.BACK).normalized() * span * 0.35
					var ridge: Vector3 = at + axis * span * 0.46 + Vector3.BACK * 0.028
					var end: Vector3 = at + axis * span
					var tint: Color = Color("#40442f").lerp(Color("#793e36"), rng.randf_range(0.04, 0.98))
					leaves.set_color(tint)
					for vertex: Vector3 in [at, ridge - across, ridge, ridge, ridge - across, end]:
						leaves.add_vertex(vertex)
					leaves.set_color(tint.lightened(0.12))
					for vertex: Vector3 in [at, ridge, ridge + across, ridge, end, ridge + across]:
						leaves.add_vertex(vertex)
	leaves.generate_normals()
	var material_leaf: StandardMaterial3D = material(Color.WHITE).duplicate() as StandardMaterial3D
	material_leaf.vertex_color_use_as_albedo = true
	material_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh(leaves.commit(), Vector3.ZERO, material_leaf).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ivy: MultiMeshInstance3D = MultiMeshInstance3D.new()
	ivy.multimesh = MultiMesh.new()
	ivy.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	ivy.multimesh.mesh = shaft_mesh
	ivy.multimesh.instance_count = stems.size()
	for index: int in stems.size():
		ivy.multimesh.set_instance_transform(index, stems[index])
	ivy.material_override = material(Color("#3d3428"))
	ivy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(ivy)


func _window(at: Vector3, width: float, height: float, angle: float) -> void:
	var frame: Node3D = Node3D.new()
	frame.position = at
	frame.rotation.y = angle
	terrain.add_child(frame)
	var spring: float = height * 0.60
	var rise: float = height - spring
	box(Vector3(0, -0.03, 0), Vector3(width + 0.12, 0.15, 0.32), edge_stone, frame)
	box(Vector3(0, spring * 0.50, -0.046), Vector3(width, spring, 0.035), glass, frame)
	var panes: SurfaceTool = SurfaceTool.new()
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for radial: int in 16:
		var first: float = -PI * 0.5 + float(radial) * PI / 16.0
		var next: float = first + PI / 16.0
		panes.add_vertex(Vector3(0, spring, 0))
		panes.add_vertex(Vector3(sin(first) * width * 0.5, spring + cos(first) * rise, 0))
		panes.add_vertex(Vector3(sin(next) * width * 0.5, spring + cos(next) * rise, 0))
	panes.generate_normals()
	mesh(panes.commit(), Vector3.ZERO, glass, frame)
	arch(Vector3(0, spring, 0.025), width, rise, 0.085, 0.11, bronze, frame)
	for i: int in range(-2, 3):
		var offset: float = float(i) * width * 0.25
		var ceiling: float = spring + sqrt(maxf(0.0, 1.0 - pow(offset / (width * 0.5), 2.0))) * rise
		box(Vector3(offset, ceiling * 0.5, 0.045), Vector3(0.06, ceiling, 0.08), bronze, frame)
	box(Vector3(0, spring * 0.80, 0.045), Vector3(width, 0.050, 0.076), bronze, frame)
	arch(Vector3(0, spring * 0.72, 0.07), width * 0.49, rise * 0.86, 0.035, 0.05, copper, frame)


func _pier(at: Vector3, height: float) -> void:
	box(at + Vector3.UP * 0.15, Vector3(0.74, 0.30, 0.72), edge_stone)
	box(at + Vector3.UP * height * 0.5, Vector3(0.47, height, 0.48), stone)
	box(at + Vector3.UP * (height - 0.05), Vector3(0.67, 0.25, 0.62), edge_stone)


func _wall(start: Vector2, finish: Vector2, height: float, solid: bool) -> void:
	var offset: Vector2 = finish - start
	var from: Vector3 = point(start, height * 0.5)
	var to: Vector3 = point(finish, height * 0.5)
	var panel: MeshInstance3D = box(from.lerp(to, 0.5), Vector3(offset.length(), height, 0.48), stone)
	panel.rotation.y = -offset.angle()
	var trim: MeshInstance3D = box(point(start.lerp(finish, 0.5), height + 0.02), Vector3(offset.length() + 0.04, 0.17, 0.60), edge_stone)
	trim.rotation.y = panel.rotation.y
	if solid:
		collision(Rect2(start - Vector2.ONE * 0.24, offset + Vector2.ONE * 0.48))


func _rail(start: Vector2, finish: Vector2, height: float) -> void:
	var span: Vector2 = finish - start
	var sections: int = maxi(1, ceili(span.length() / 2.35))
	var width: float = span.length() / sections
	for index: int in sections:
		var first: Vector2 = start + span * float(index) / sections
		var last: Vector2 = start + span * float(index + 1) / sections
		var part: Node3D = Node3D.new()
		part.position = point(first.lerp(last, 0.5))
		part.rotation.y = -span.angle()
		terrain.add_child(part)
		box(Vector3(0, height, 0), Vector3(width, 0.082, 0.13), gilding, part)
		box(Vector3(0, 0.14, 0), Vector3(width, 0.084, 0.10), copper, part)
		for i: float in [-0.25, 0.25]:
			arch(Vector3(width * i, height * 0.42, 0), width * 0.48, height * 0.43, 0.037, 0.05, copper, part)
		for x: float in [-0.5, 0.0, 0.5]:
			box(Vector3(x * width, height * 0.52, 0), Vector3(0.065, height * 0.94, 0.065), bronze, part)
		box(point(first, height * 0.5), Vector3(0.26, height, 0.25), stone)
	box(point(finish, height * 0.5), Vector3(0.26, height, 0.25), stone)
	collision(Rect2(start - Vector2.ONE * 0.13, span + Vector2.ONE * 0.26))


func lantern(at: Vector3, height: float) -> void:
	var holder: Node3D = FittedModel.add(terrain, LANTERN, at, Vector3(height * 0.66, height, height * 0.70), true)
	for node: Node in holder.find_children("*Glass*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = amber
	glow(at + Vector3(0, height * 0.61, 0.24), Color("#ffb364"), 0.29, 1.85)


func collision(area: Rect2) -> void:
	walk_obstacles.append(area)
	var volume: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(area.size.x, 2.4, area.size.y)
	volume.shape = shape
	volume.position = point(area.get_center(), 1.05)
	barriers.add_child(volume)


func on_floor(at: Vector2, tolerance: float = 0.0) -> bool:
	for area: Rect2 in FLOOR:
		if area.grow(tolerance).has_point(at):
			return true
	return false


func point(at: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(at.x, height, at.y)


func box(at: Vector3, size: Vector3, surface: Material, parent: Node3D = null) -> MeshInstance3D:
	var node: MeshInstance3D = mesh(box_mesh, at, surface, parent)
	node.scale = size
	return node


func mesh(geometry: Mesh, at: Vector3, surface: Material, parent: Node3D = null) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = geometry
	node.position = at
	node.material_override = surface
	(terrain if parent == null else parent).add_child(node)
	return node


func beam(start: Vector3, end: Vector3, radius: float, surface: Material, parent: Node3D = null) -> void:
	var axis: Vector3 = end - start
	var shaft: MeshInstance3D = mesh(shaft_mesh, start.lerp(end, 0.5), surface, parent)
	shaft.scale = Vector3(radius * 2.0, axis.length(), radius * 2.0)
	shaft.quaternion = Quaternion(Vector3.UP, axis.normalized())


func arch(at: Vector3, width: float, rise: float, thickness: float, depth: float, surface: Material, parent: Node3D = null) -> void:
	var segment_count: int = 16
	var shape: SurfaceTool = SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_smooth_group(-1)
	for i: int in segment_count:
		var points: PackedVector3Array = PackedVector3Array()
		for step: int in [i, i + 1]:
			var angle: float = -PI * 0.5 + PI * float(step) / float(segment_count)
			var outer: Vector2 = Vector2(sin(angle) * width * 0.5, cos(angle) * rise)
			var inner: Vector2 = Vector2(sin(angle) * (width * 0.5 - thickness), cos(angle) * (rise - thickness))
			points.append(Vector3(outer.x, outer.y, depth * 0.5))
			points.append(Vector3(inner.x, inner.y, depth * 0.5))
			points.append(Vector3(outer.x, outer.y, -depth * 0.5))
			points.append(Vector3(inner.x, inner.y, -depth * 0.5))
		for v: int in [0, 4, 1, 4, 5, 1, 2, 3, 6, 6, 3, 7, 0, 2, 4, 4, 2, 6, 1, 5, 3, 5, 7, 3]:
			shape.add_vertex(points[v])
	shape.generate_normals()
	mesh(shape.commit(), at, surface, parent)


func inlay(points: PackedVector3Array, width: float, tint: Color) -> void:
	var ribbon: SurfaceTool = SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(1, points.size()):
		var a: Vector3 = points[index - 1]
		var b: Vector3 = points[index]
		var side: Vector3 = (b - a).normalized().cross(Vector3.UP) * width * 0.5
		for v: Vector3 in [a - side, b - side, b + side, a - side, b + side, a + side]:
			ribbon.add_vertex(v)
	ribbon.generate_normals()
	mesh(ribbon.commit(), Vector3.ZERO, material(tint)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
