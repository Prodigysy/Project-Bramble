extends Node3D

const Masonry: Shader = preload("res://game/waterworks_masonry.gdshader")
const PAVING: Shader = preload("res://game/refuge_paving.gdshader")
const RefugeCourt = preload("res://game/refuge_court.gd")
const STONE_DETAIL: String = "res://art/environment/refuge/canal-flagstone.png"
const WOOD_DETAIL: String = "res://art/environment/refuge/aged-oak-boards.png"
const FALLBACK_DETAIL: Texture2D = preload("res://art/environment/waterworks/materials/floodplain-stone.png")
const BANK_STONE: Shader = preload("res://game/refuge_bank_stone.gdshader")
const SCHIST_DETAIL: String = "res://art/environment/refuge/canal-bank-schist.png"
const Stonework = preload("res://game/refuge_stonework.gd")
const FOLIAGE: Shader = preload("res://game/refuge_foliage.gdshader")
const StaticProps = preload("res://game/static_props.gd")
const CANAL: Shader = preload("res://game/refuge_canal.gdshader")
const LANTERN: PackedScene = preload("res://art/environment/waterworks/iron-lantern.glb")
const ELIXIR: Mesh = preload("res://art/heroes/mira/elixir.res")
const MAPLES: Array[Mesh] = [
	preload("res://art/environment/refuge/canal-maple-0.res"),
	preload("res://art/environment/refuge/canal-maple-1.res"),
]
const FittedModel = preload("res://game/fitted_model.gd")
const WaterworksWater = preload("res://game/waterworks_water.gd")

const SPAWN: Vector3 = Vector3(3.2, 0.0, 13.55)
const DOOR: Vector2 = Vector2(3.20, 18.45)
const TABLE: Vector2 = Vector2(6.26, 16.25)
const WORKBENCH: Vector2 = Vector2(4.0, 5.55)
const WORKBENCH_LIGHT: Vector3 = Vector3(3.82, 3.05, 3.8)
const ALTAR: Vector2 = Vector2(15.15, 6.28)
const DANCE: Vector2 = Vector2(25.78, 9.02)
const FOYER: Rect2 = Rect2(0.7, 10.5, 7.7, 8.0)
const LAB: Rect2 = Rect2(0.7, 1.0, 7.7, 9.5)
const GALLERY: Rect2 = Rect2(8.4, 4.0, 13.2, 13.2)
const HALL: Rect2 = Rect2(21.6, 2.7, 7.8, 12.7)
const LANDING: Rect2 = Rect2(1.72, 18.5, 2.96, 3.9)
const FLOOR: Array[Rect2] = [FOYER, LAB, GALLERY, HALL, LANDING]
const FAR_BANK: Array[Vector2] = [
	Vector2(11.9, -12.6), Vector2(18.5, -8.0), Vector2(27.5, -4.65),
	Vector2(35.9, -3.48), Vector2(46.0, -3.55),
]
const WATER_LEVEL: float = -1.60

var architectural_trim: Array[Node] = []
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
var bank_masonry: ShaderMaterial
var dressed_stone: ShaderMaterial
var ivy_anchors: Array[Vector4] = []
var fern_anchors: Array[Vector3] = []
var bronze: StandardMaterial3D
var copper: StandardMaterial3D
var gilding: StandardMaterial3D
var glass: StandardMaterial3D
var amber: StandardMaterial3D
var aura: QuadMesh
var canal_surface: ShaderMaterial
var wicks: PackedVector4Array = PackedVector4Array()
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
	var rough_stone: Texture2D = surface_texture(STONE_DETAIL)
	slate = _paving(Color("#846e61"), rough_stone)
	boards = _paving(Color("#513126"), surface_texture(WOOD_DETAIL), true)
	oak = _masonry(Color("#59402b"), true)
	var schist: Texture2D = surface_texture(SCHIST_DETAIL)
	wet_rock = _bank_material(FALLBACK_DETAIL if schist == null else schist, Color("#d5d4cb"), false)
	bank_masonry = _bank_material(FALLBACK_DETAIL if rough_stone == null else rough_stone, Color("#c6c3b9"), true)
	dressed_stone = _bank_material(FALLBACK_DETAIL if schist == null else schist, Color("#dcd3c6"), true)
	dressed_stone.set_shader_parameter("dressed", true)
	bronze = _finish(Color("#78583c"), 0.58, 0.63)
	copper = _finish(Color("#3a5e55"), 0.53, 0.71)
	gilding = _finish(Color("#aa8053"), 0.52, 0.67)
	glass = _finish(Color("#578a928a"), 0.26, 0.32)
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
	wicks = RefugeCourt.new().dress(terrain, ALTAR, WATER_LEVEL)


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


func _paving(tint: Color, detail: Texture2D, timber: bool = false) -> ShaderMaterial:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = PAVING
	surface.set_shader_parameter("tone", tint)
	surface.set_shader_parameter("timber", timber)
	surface.set_shader_parameter("textured_timber", timber and detail != null)
	surface.set_shader_parameter("surface_detail", FALLBACK_DETAIL if detail == null else detail)
	return surface


func _bank_material(detail: Texture2D, tint: Color, bedding: bool) -> ShaderMaterial:
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = BANK_STONE
	surface.set_shader_parameter("rock", detail)
	surface.set_shader_parameter("tone", tint)
	surface.set_shader_parameter("bedding", bedding)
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
	atmosphere.ambient_light_color = Color("#9daec6")
	atmosphere.ambient_light_energy = 0.36
	environment.environment = atmosphere
	add_child(environment)
	var dusk: DirectionalLight3D = DirectionalLight3D.new()
	dusk.rotation_degrees = Vector3(-53, 144, 0)
	dusk.light_color = Color("#9dc8ef")
	dusk.light_energy = 0.39
	dusk.shadow_opacity = 0.66
	dusk.shadow_enabled = true
	dusk.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	dusk.directional_shadow_max_distance = 63.0
	add_child(dusk)
	glow(WORKBENCH_LIGHT, Color("#ffc488"), 2.92, 6.8)
	glow(Vector3(3.35, 2.85, 16.7), Color("#ffb779"), 1.73, 6.4)
	glow(Vector3(15.1, 2.25, 5.55), Color("#ffb061"), 2.18, 5.42)
	glow(Vector3(24.2, 3.15, 5.45), Color("#ffb467"), 1.82, 8.6)
	glow(Vector3(27.7, 2.35, 12.35), Color("#ffbb74"), 1.83, 5.6)
	glow(Vector3(15.0, 2.6, 13.0), Color("#ffd5a1"), 0.86, 8.1)
	glow(Vector3(24.78, 3.42, 10.97), Color("#ffe1c1"), 3.85, 6.05)
	glow(Vector3(18.89, 2.07, 6.17), Color("#ffbe75"), 0.88, 3.50)
	glow(Vector3(4.44, 2.45, 11.13), Color("#ffc183"), 1.23, 5.21)


func _fanlight(at: Vector3) -> void:
	var panes: SurfaceTool = SurfaceTool.new()
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 24:
		var a: float = PI * float(i) / 24.0
		var b: float = PI * float(i + 1) / 24.0
		var start: Vector3 = Vector3(cos(a) * 3.39, sin(a) * 1.47, 0)
		var end: Vector3 = Vector3(cos(b) * 3.39, sin(b) * 1.47, 0)
		panes.add_vertex(Vector3.ZERO)
		panes.add_vertex(start)
		panes.add_vertex(end)
		if i % 4 == 0:
			beam(at, at + start, 0.031, copper)
	panes.generate_normals()
	mesh(panes.commit(), at, glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam(at + Vector3.LEFT * 3.4, at + Vector3.RIGHT * 3.4, 0.055, gilding)


func glow(at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.12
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
	canal_surface = water
	for parameter: StringName in [&"shore_depth", &"shore_origin", &"shore_size", &"shore_range"]:
		water.set_shader_parameter(parameter, channels.get_shader_parameter(parameter))
	var reaches: PackedVector4Array = PackedVector4Array()
	for index: int in FAR_BANK.size() - 1:
		var first: Vector2 = FAR_BANK[index]
		var last: Vector2 = FAR_BANK[index + 1]
		reaches.append(Vector4(first.x, first.y, last.x, last.y))
	water.set_shader_parameter("far_bank", reaches)
	var surface: PlaneMesh = PlaneMesh.new()
	surface.size = Vector2(112, 90)
	mesh(surface, Vector3(15.0, WATER_LEVEL, 10.0), water).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_canal_bank(water)


func _canal_bank(water: ShaderMaterial) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3911
	for index: int in FAR_BANK.size() - 1:
		var start: Vector2 = FAR_BANK[index]
		var finish: Vector2 = FAR_BANK[index + 1]
		var span: Vector2 = finish - start
		var inward: Vector2 = Vector2(span.y, -span.x).normalized()
		var top: float = 2.45 + float(index % 3) * 0.21
		_retaining_wall(start, finish, top, 3.65, true)
		for along: float in [0.16, 0.49, 0.84]:
			var at: Vector2 = start.lerp(finish, along) + inward * (6.7 + rng.randf() * 0.98)
			_ledge(point(at, top - 2.88), Vector3(rng.randf_range(2.85, 3.96), rng.randf_range(3.21, 4.5), rng.randf_range(2.75, 4.10)), rng)
	_retaining_wall(Vector2(0.7, 18.45), Vector2(1.66, 18.45), -0.06, 3.28, false)
	_retaining_wall(Vector2(4.75, 18.45), Vector2(8.43, 18.45), -0.06, 3.28, false)
	_retaining_wall(Vector2(8.42, 17.23), Vector2(21.60, 17.23), -0.07, 3.45, false)
	_retaining_wall(Vector2(21.62, 15.45), Vector2(29.42, 15.45), -0.06, 3.37, false)
	_retaining_wall(Vector2(0.64, 1.16), Vector2(0.64, 18.39), -0.11, 3.55, false)
	_retaining_wall(Vector2(29.45, 15.4), Vector2(29.45, 2.77), -0.12, 3.43, false)

	var ledges: Array[Vector3] = [
		Vector3(-0.54, -2.28, 19.56), Vector3(6.88, -2.24, 19.50),
		Vector3(11.78, -2.27, 18.88), Vector3(13.45, -2.28, 18.72),
		Vector3(19.98, -2.18, 19.27), Vector3(24.34, -2.18, 16.78),
		Vector3(28.16, -2.43, 16.14), Vector3(30.98, -2.38, 17.88),
		Vector3(-0.54, -2.15, 5.74), Vector3(-1.03, -2.21, 2.23),
		Vector3(31.1, -2.25, 7.48), Vector3(30.49, -2.16, 11.23),
	]
	var sizes: Array[Vector3] = [
		Vector3(1.78, 2.28, 1.66), Vector3(1.37, 1.58, 1.29),
		Vector3(1.72, 2.12, 1.34), Vector3(1.23, 1.49, 1.02),
		Vector3(1.65, 1.69, 1.28), Vector3(1.19, 1.84, 0.93),
		Vector3(1.68, 2.30, 1.33), Vector3(2.02, 1.75, 1.41),
		Vector3(1.14, 1.80, 1.86), Vector3(1.52, 2.71, 1.49),
		Vector3(1.39, 2.03, 1.87), Vector3(1.31, 1.37, 1.47),
	]
	var around_rocks: PackedVector4Array = PackedVector4Array()
	for index: int in [0, 2, 4, 6]:
		var at: Vector3 = ledges[index]
		var size: Vector3 = sizes[index]
		around_rocks.append(Vector4(at.x, at.z, size.x * 0.79, size.z * 0.79))
	water.set_shader_parameter("shore_boulders", around_rocks)
	for index: int in ledges.size():
		var at: Vector3 = ledges[index]
		var size: Vector3 = sizes[index]
		var planted: Vector3 = _ledge(at, size, rng)
		if index % 3 != 1:
			_ledge(at + Vector3(size.x * -0.80, -0.32, size.z * 0.43), size * Vector3(0.64, 0.71, 0.71), rng)
		if index % 3 != 0:
			fern_anchors.append(planted - Vector3.UP * 0.06)

	var trees: Array[Vector4] = [
		Vector4(-2.78, -0.29, 1.77, 1.14), Vector4(-2.38, -0.23, 8.86, 0.94),
		Vector4(32.38, -0.15, 2.71, 1.13), Vector4(32.06, -0.37, 11.71, 0.89),
		Vector4(22.8, 2.36, -9.34, 1.05), Vector4(30.43, 2.41, -6.68, 0.99),
		Vector4(32.97, -0.47, 19.59, 0.64), Vector4(-2.23, -0.48, 20.85, 0.62),
	]
	for index: int in trees.size():
		var at: Vector4 = trees[index]
		var base: Vector3 = Vector3(at.x, at.y, at.z)
		_ledge(base - Vector3.UP * 1.66, Vector3(2.05, 1.79, 2.16), rng)
		var tree: MeshInstance3D = mesh(MAPLES[index % 2], base - Vector3.UP * 0.25, null)
		tree.scale = Vector3.ONE * at.w
		tree.rotation.y = float(index) * 2.47
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 18:
		var x: float = 5.68 + float(i) * 1.37
		var z: float = 18.45 if x < 8.4 else (17.25 if x < 21.6 else 15.55)
		var at: Vector3 = Vector3(x, -2.40, z + rng.randf_range(0.35, 0.93))
		var top: Vector3 = _ledge(at, Vector3(rng.randf_range(0.96, 1.71), rng.randf_range(1.13, 1.84), rng.randf_range(0.88, 1.59)), rng)
		if i % 2 == 0:
			fern_anchors.append(top - Vector3.UP * 0.065)

	ivy_anchors.append_array([
		Vector4(1.18, 2.61, 18.77, 1.25), Vector4(1.80, 3.26, 18.48, 0.26), Vector4(6.82, 0.81, 18.72, 1.15),
		Vector4(9.58, 0.64, 17.34, 1.15), Vector4(11.37, 0.37, 17.54, 1.26),
		Vector4(14.86, 0.66, 17.37, 1.12), Vector4(18.86, 0.62, 17.53, 1.26),
		Vector4(23.05, 0.78, 15.76, 1.24), Vector4(27.67, 0.72, 15.71, 1.32),
		Vector4(-0.35, 2.83, 0.63, 1.38), Vector4(31.0, 3.36, 1.44, 1.45),
		Vector4(24.28, 2.86, -5.72, 1.55), Vector4(31.94, 2.93, -3.76, 1.48),
	])
	glow(Vector3(13.7, 0.72, 18.76), Color("#93c1cf"), 0.64, 6.7)
	glow(Vector3(28.2, 1.04, 16.86), Color("#f0af78"), 0.82, 4.7)
	glow(Vector3(19.1, 1.8, -4.4), Color("#8ab9cb"), 0.79, 10.2)
	glow(Vector3(27.5, 1.25, -0.5), Color("#a8b7b0"), 0.78, 8.3)


func _retaining_wall(start: Vector2, finish: Vector2, top: float, bay_width: float, far_side: bool) -> void:
	var center: Vector2 = start.lerp(finish, 0.5)
	var span: Vector2 = finish - start
	var face: Node3D = Node3D.new()
	face.position = point(center)
	face.rotation.y = -span.angle()
	terrain.add_child(face)
	var width: float = span.length()
	var bottom: float = WATER_LEVEL - 0.29
	var bays: int = maxi(1, roundi(width / bay_width))
	var bay: float = width / float(bays)
	var height: float = top - bottom
	box(Vector3(0, bottom + height * 0.5, -0.59), Vector3(width + 0.22, height, 0.36), bank_masonry, face)
	box(Vector3(0, top - 0.04, -0.25), Vector3(width + 0.27, 0.12, 0.69), bank_masonry, face)
	box(Vector3(0, bottom + 0.13, -0.04), Vector3(width + 0.17, 0.27, 0.62), bank_masonry, face)
	if far_side:
		box(Vector3(0, top - 1.21, -2.95), Vector3(width + 0.75, 2.12, 4.65), wet_rock, face)
	if bay < 1.65:
		box(Vector3(0, bottom + height * 0.5, -0.13), Vector3(width, height, 0.55), bank_masonry, face)
		return
	var jamb: float = 0.46 if far_side else 0.29
	var opening: float = bay - jamb * 2.0
	var rise: float = height * (0.32 if far_side else 0.41)
	var spring: float = bottom + height * 0.41
	var upper_stone: SurfaceTool = SurfaceTool.new()
	upper_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	upper_stone.set_smooth_group(-1)
	var facing: SurfaceTool = SurfaceTool.new()
	facing.begin(Mesh.PRIMITIVE_TRIANGLES)
	facing.set_smooth_group(-1)
	for index: int in bays:
		var x: float = (float(index) + 0.5) * bay - width * 0.50
		for side: float in [-1.0, 1.0]:
			box(Vector3(x + side * (bay - jamb) * 0.50, bottom + height * 0.50, -0.23), Vector3(jamb + 0.04, height, 0.48), bank_masonry, face)
			box(Vector3(x + side * opening * 0.50, lerpf(bottom, spring, 0.50), -0.05), Vector3(0.17, spring - bottom, 0.47), bank_masonry, face)
		if far_side:
			_sluice(face, x, spring, bottom, opening, rise, index)
			arch(Vector3(x, spring, 0.19), opening, rise, 0.16, 0.19, dressed_stone, face)
			for side: float in [-1.0, 1.0]:
				box(Vector3(x + side * (opening * 0.5 - 0.08), (spring + bottom) * 0.5, 0.19), Vector3(0.16, spring - bottom, 0.19), dressed_stone, face)
		Stonework.arch_course(facing, Vector3(x, spring, 0.10), opening * 0.49, rise, 0.30 if far_side else 0.19, 13 if far_side else 10, x)
		for i: int in 18:
			var a: float = PI * float(i) / 18.0 - PI * 0.50
			var b: float = PI * float(i + 1) / 18.0 - PI * 0.50
			var left: Vector3 = Vector3(x + sin(a) * opening * 0.5, spring + cos(a) * rise, 0.025)
			var right: Vector3 = Vector3(x + sin(b) * opening * 0.5, spring + cos(b) * rise, 0.025)
			var left_top: Vector3 = Vector3(left.x, top, 0.025)
			var right_top: Vector3 = Vector3(right.x, top, 0.025)
			for vertex: Vector3 in [left, left_top, right, right, left_top, right_top]:
				upper_stone.add_vertex(vertex)
		var above: float = spring + rise + (0.25 if far_side else 0.16)
		_ashlar(facing, x, above, top, bay, index)
	upper_stone.generate_normals()
	mesh(upper_stone.commit(), Vector3.ZERO, bank_masonry, face)
	var caps: int = maxi(1, roundi(width / 0.72))
	var span_per_cap: float = width / float(caps)
	for index: int in caps:
		var x: float = (float(index) + 0.5) * span_per_cap - width * 0.50
		var wear: float = sin(x * 3.19 + top * 2.71)
		Stonework.block(facing, Vector3(x, top + wear * 0.018, -0.24), Vector3(span_per_cap - 0.023, 0.20, 0.82), 0.045,
			Color(0.24, 0.85 + wear * 0.18, 0.99))
	for index: int in bays + 1:
		var x: float = float(index) * bay - width * 0.50
		var pier_width: float = 0.59 if far_side else 0.39
		var courses: int = maxi(3, roundi(height / 0.42))
		var course: float = (height - 0.15) / float(courses)
		for row: int in courses:
			var y: float = bottom + (float(row) + 0.5) * course
			var spread: float = 1.0 - smoothstep(bottom, top - 0.5, y)
			var chip: float = cos(float(row) * 4.92 + x * 2.31)
			Stonework.block(facing, Vector3(x + chip * 0.018, y, 0.115 + spread * 0.15),
				Vector3(pier_width + spread * 0.15 + chip * 0.025, course - 0.017, 0.53 + spread * 0.27), 0.043,
				Color(0.21 + spread * 0.15, 0.82 + chip * 0.25, 0.97))
		Stonework.block(facing, Vector3(x, top - 0.12, 0.125), Vector3(pier_width + 0.16, 0.22, 0.68), 0.035, Color(0.13, 1.04, 0.96))
		if far_side and index % 2 == 0:
			var sprout: Vector3 = face.to_global(Vector3(x + 0.24, top + 0.11, 0.14))
			ivy_anchors.append(Vector4(sprout.x, sprout.y, sprout.z, 1.35))
	facing.generate_normals()
	facing.index()
	mesh(facing.commit(), Vector3.ZERO, dressed_stone, face)


func _sluice(face: Node3D, x: float, spring: float, bottom: float, opening: float, rise: float, index: int) -> void:
	var shadow: StandardMaterial3D = material(Color("#1a2931"))
	box(Vector3(x, (spring + rise + bottom) * 0.5, -0.29), Vector3(opening, spring + rise - bottom, 0.08), shadow, face)
	for bar: int in range(-4, 5):
		var fraction: float = bar * 0.20
		var height: float = spring - bottom + rise * sqrt(1.0 - fraction * fraction)
		var center: Vector3 = face.to_global(Vector3(x + fraction * opening * 0.5, bottom + height * 0.5, -0.08))
		box(center, Vector3(0.046, height, 0.046), bronze)
	for y: float in [spring, bottom + 0.55]:
		box(face.to_global(Vector3(x, y, -0.025)), Vector3(opening, 0.075, 0.072), bronze).rotation.y = face.rotation.y
	for side: float in [-1.0, 1.0]:
		var pin: Vector3 = face.to_global(Vector3(x + side * opening * 0.30, spring, 0.028))
		box(pin, Vector3(0.15, 0.15, 0.07), bronze).rotation = Vector3(0.0, face.rotation.y, PI * 0.25)
	if index % 2 == 0:
		var lamp: Vector3 = face.to_global(Vector3(x, spring + rise - 0.82, 0.19))
		beam(lamp, lamp + Vector3.UP * 0.87, 0.026, bronze)
		lantern(lamp, 0.62)


func _ashlar(surface: SurfaceTool, center: float, bottom: float, top: float, width: float, seed: int) -> void:
	var height: float = top - bottom - 0.065
	if height < 0.13:
		return
	var rows: int = maxi(1, roundi(height / 0.41))
	var row_height: float = height / float(rows)
	var count: int = maxi(1, roundi(width / 0.78))
	var stride: float = width / float(count)
	for row: int in rows:
		var left: float = -width * 0.50
		for index: int in count:
			var jitter: float = sin(float(seed * 27 + row * 37 + index * 13)) * 0.13
			var right: float = width * 0.50 if index == count - 1 else -width * 0.50 + (float(index) + 1.0) * stride + jitter
			Stonework.block(surface, Vector3(center + (left + right) * 0.50, bottom + (float(row) + 0.5) * row_height, 0.005),
				Vector3(right - left - 0.018, row_height - 0.023, 0.16 + jitter * 0.27), 0.025, Color(0.22, 0.78 + jitter, 0.95))
			left = right


func _ledge(at: Vector3, size: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var rock: SurfaceTool = SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES: int = 14
	const HEIGHTS: Array[float] = [0.0, 0.21, 0.39, 0.51, 0.66, 0.84, 0.96, 1.0]
	const RADII: Array[float] = [0.78, 0.97, 1.0, 0.94, 0.86, 0.79, 0.67, 0.52]
	var vertices: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var rotation: float = rng.randf_range(0, TAU)
	var slope: Vector2 = Vector2(rng.randf_range(-0.51, 0.51), rng.randf_range(-0.31, 0.31))
	for row: int in HEIGHTS.size():
		for side: int in SIDES:
			var angle: float = rotation + float(side) * TAU / SIDES + sin(float(side) * 4.15 + rotation) * 0.068
			var r: float = RADII[row] * (1.0 + cos(angle * 3.0 + rotation) * 0.16 + rng.randf_range(-0.062, 0.061))
			var shear: float = 0.27 * sin(rotation) + 0.18
			var shelf: float = (cos(angle) * shear + sin(angle * 2.0 + rotation) * 0.072) * RADII[row]
			var edge: Vector2 = Vector2(cos(angle), sin(angle))
			edge /= pow(pow(absf(edge.x), 3.8) + pow(absf(edge.y), 3.8), 1.0 / 3.8)
			edge = edge.rotated(rotation * 0.22)
			var y: float = HEIGHTS[row] + shelf + rng.randf_range(-0.028, 0.028)
			vertices.append(Vector3(edge.x * r + slope.x * y, y, edge.y * r + slope.y * y) * size)
			colors.append(Color(smoothstep(0.37, 0.96, y), rng.randf_range(0.44, 0.85), 1.0))
	for row: int in HEIGHTS.size() - 1:
		for side: int in SIDES:
			rock.set_smooth_group(floori(row * 0.5) * SIDES + floori(float(side) * 0.5))
			var a: int = row * SIDES + side
			var b: int = row * SIDES + (side + 1) % SIDES
			for index: int in [a, b, a + SIDES, b, b + SIDES, a + SIDES]:
				rock.set_color(colors[index])
				rock.add_vertex(vertices[index])
	var cap: int = (HEIGHTS.size() - 1) * SIDES
	rock.set_smooth_group(55)
	for side: int in range(1, SIDES - 1):
		for index: int in [cap, cap + side, cap + side + 1]:
			rock.set_color(colors[index])
			rock.add_vertex(vertices[index])
	rock.generate_normals()
	rock.index()
	mesh(rock.commit(), at, wet_rock)
	return at + vertices[cap + 3]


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
	for side: float in [-1.0, 1.0]:
		var post: Vector3 = Vector3(4.10 + side * 1.73, 0.0, 10.50)
		_pier(post, 1.24)
		box(post + Vector3(0, 0.87, 0.25), Vector3(0.33, 0.05, 0.042), gilding)
		var inset: Vector3 = post + Vector3(side * 0.59, 0.24, 0.21)
		arch(inset, 0.69, 0.39, 0.041, 0.08, gilding)
		for edge: float in [-0.32, 0.32]:
			beam(inset + Vector3(edge, -0.21, 0), inset + Vector3(edge, 0, 0), 0.024, bronze)
		var band: Vector3 = post + Vector3(side * 0.65, 0.76, 0)
		box(band, Vector3(0.86, 0.055, 0.32), edge_stone)
		beam(band + Vector3(-0.43, 0.024, 0.15), band + Vector3(0.43, 0.024, 0.15), 0.023, gilding)
	lantern(Vector3(5.83, 1.36, 10.5), 0.47)
	for x: float in [1.01, 3.38, 5.68, 8.14]:
		_pier(Vector3(x, 0, 1.08), 4.05)
	for x: float in [2.18, 4.55, 6.88]:
		_window(Vector3(x, 1.37, 1.06), 2.13, 2.56, 0.0)
	for z: float in [2.3, 4.9, 7.55]:
		_window(Vector3(0.72, 1.5, z), 2.39, 2.37, PI * 0.5)
	for x: float in [21.78, 29.12]:
		_pier(Vector3(x, 0, 2.83), 4.15)
	for at: Vector3 in [Vector3(25.49, 3.62, 2.77), Vector3(4.52, 3.68, 1.11)]:
		_fanlight(at)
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
	for x: float in [22.42, 28.58]:
		lantern(Vector3(x, 1.85, 3.39), 0.66)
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
	for spot: Vector2 in [Vector2(12.8, 3.88), Vector2(17.4, 3.88)]:
		box(point(spot, 0.10), Vector3(0.54, 0.20, 0.49), edge_stone)
		box(point(spot, 0.54), Vector3(0.42, 0.88, 0.36), stone)
		box(point(spot, 1.01), Vector3(0.54, 0.12, 0.46), edge_stone)
	_canal_crest()
	for x: float in [8.52, 11.74, 15.0, 18.30, 21.49]:
		box(Vector3(x, 0.33, 17.19), Vector3(0.42, 0.73, 0.41), stone)
		box(Vector3(x, 0.735, 17.19), Vector3(0.55, 0.12, 0.51), edge_stone)


func _canal_crest() -> void:
	var at: Vector3 = Vector3(15.15, 0.86, 4.065)
	arch(at, 3.50, 1.15, 0.087, 0.115, gilding)
	arch(at + Vector3.UP * 0.018, 3.16, 1.00, 0.034, 0.083, bronze)
	for direction: float in [-1.0, 1.0]:
		arch(at + Vector3.RIGHT * direction * 1.84, 1.44, 0.637, 0.060, 0.088, gilding)
	var crest: SurfaceTool = SurfaceTool.new()
	crest.begin(Mesh.PRIMITIVE_TRIANGLES)
	crest.set_smooth_group(0)
	for branch: int in range(-4, 5):
		var from: float = float(branch) * 0.33
		var slant: float = float(branch) * 0.18
		var height: float = 1.055 - absf(float(branch)) * 0.103
		for side: float in [-1.0, 1.0]:
			var previous: Vector3 = Vector3(from, -0.02, 0.018)
			for index: int in range(1, 15):
				var phase: float = float(index) / 14.0
				var bow: float = sin(PI * phase) * side * (0.18 + height * 0.077)
				var next: Vector3 = Vector3(lerpf(from, slant, phase) + bow, phase * height, 0.018)
				_iron_strip(crest, previous, next)
				previous = next
	crest.generate_normals()
	crest.index()
	var loops: MeshInstance3D = mesh(crest.commit(), at, gilding)
	loops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _iron_strip(surface: SurfaceTool, start: Vector3, finish: Vector3) -> void:
	var side: Vector3 = (finish - start).normalized().cross(Vector3.BACK) * 0.018
	var ridge: Vector3 = Vector3.BACK * 0.023
	for vertex: Vector3 in [start - side, finish - side, finish + ridge, start - side, finish + ridge, start + ridge,
		start + ridge, finish + ridge, finish + side, start + ridge, finish + side, start + side]:
		surface.add_vertex(vertex)


func _overgrowth() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 48517
	var leaves: SurfaceTool = SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_smooth_group(-1)
	var stems: Array[Transform3D] = []
	ivy_anchors.append_array([
		Vector4(5.95, 4.67, 1.21, 0.57), Vector4(22.58, 4.34, 2.77, 0.39),
		Vector4(1.28, 0.74, 10.51, 0.31), Vector4(9.26, 0.61, 17.31, 0.69),
		Vector4(0.93, 3.30, 1.21, 1.02), Vector4(7.77, 3.62, 1.26, 1.22),
		Vector4(21.85, 3.78, 2.91, 0.90), Vector4(29.18, 3.83, 3.12, 1.06),
	])
	for root: Vector4 in ivy_anchors:
		var anchor: Vector3 = Vector3(root.x, root.y, root.z)
		for branch: int in 7:
			var origin: Vector3 = anchor + Vector3(rng.randf_range(-0.71, 0.71), rng.randf_range(-0.14, 0.22), rng.randf_range(0.06, 0.32))
			var length: float = rng.randf_range(0.76, 2.80) * root.w
			var direction: float = rng.randf_range(-0.83, 0.83)
			var red: bool = rng.randf() > 0.23
			var previous: Vector3 = origin
			for step: int in 11:
				var phase: float = float(step + 1) / 11.0
				var at: Vector3 = origin + Vector3(direction * phase + sin(phase * 5.7 + branch) * 0.18 * phase, -length * phase, sin(phase * 3.0) * 0.15)
				var segment: Vector3 = at - previous
				var width: float = lerpf(0.044, 0.016, phase)
				var joint: Basis = Basis(Quaternion(Vector3.UP, segment.normalized())).scaled_local(Vector3(width, segment.length(), width))
				stems.append(Transform3D(joint, previous.lerp(at, 0.5)))
				previous = at
				for side: float in [-1.0, 1.0]:
					var axis: Vector3 = Vector3(side * rng.randf_range(0.27, 0.91), rng.randf_range(-0.83, 0.09), rng.randf_range(0.14, 0.67)).normalized()
					var span: float = rng.randf_range(0.16, 0.43) * lerpf(1.12, 0.61, phase)
					var tint: Color = Color("#5d252c").lerp(Color("#ae4b3b"), rng.randf_range(0.15, 0.99))
					if not red:
						tint = Color("#485335").lerp(Color("#90914c"), rng.randf_range(0.19, 0.85))
					_leaf(leaves, at, axis * span, Vector3(0.0, 0.32, 1.0), tint, 0.38, true)
	for index: int in fern_anchors.size():
		_fern(leaves, fern_anchors[index], rng)
		if index % 3 != 0:
			_shore_flowers(leaves, fern_anchors[index], rng)
	leaves.generate_normals()
	var material_leaf: ShaderMaterial = ShaderMaterial.new()
	material_leaf.shader = FOLIAGE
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


func _leaf(surface: SurfaceTool, at: Vector3, axis: Vector3, normal: Vector3, tint: Color, width: float, lobed: bool) -> void:
	var cross: Vector3 = axis.cross(normal).normalized() * axis.length() * width
	var ridge: Vector3 = at + axis * 0.45 + normal * axis.length() * 0.08
	var rim: PackedVector3Array = PackedVector3Array()
	rim.append(at)
	rim.append(at + axis * 0.22 + cross)
	if lobed:
		rim.append(at + axis * 0.48 + cross * 0.61)
	rim.append(at + axis * 0.63 + cross * 0.77)
	rim.append(at + axis)
	rim.append(at + axis * 0.64 - cross * 0.77)
	if lobed:
		rim.append(at + axis * 0.47 - cross * 0.60)
	rim.append(at + axis * 0.21 - cross)
	for index: int in rim.size():
		surface.set_color(tint.lightened(0.11))
		surface.set_uv(Vector2(0.5, 0.45))
		surface.add_vertex(ridge)
		surface.set_color(tint.darkened(0.12))
		for vertex: Vector3 in [rim[index], rim[(index + 1) % rim.size()]]:
			var offset: Vector3 = vertex - at
			surface.set_uv(Vector2(0.5 + offset.dot(cross) * 0.49 / cross.length_squared(), offset.dot(axis) / axis.length_squared()))
			surface.add_vertex(vertex)


func _fern(surface: SurfaceTool, root: Vector3, rng: RandomNumberGenerator) -> void:
	for index: int in 5:
		var yaw: float = (float(index) / 5.0) * TAU + rng.randf_range(-0.48, 0.48)
		var axis: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		var width: Vector3 = axis.rotated(Vector3.UP, PI * 0.5)
		var reach: float = rng.randf_range(0.41, 0.85)
		var height: float = rng.randf_range(0.32, 0.50)
		var tint: Color = Color("#4b6034").lerp(Color("#8d9852"), rng.randf())
		var previous: Vector3 = root
		for part: int in range(1, 8):
			var t: float = float(part) / 7.0
			var next: Vector3 = root + axis * (t * reach) + Vector3.UP * (sin(t * PI * 0.70) * height)
			surface.set_color(tint.darkened(0.24))
			surface.set_uv(Vector2(0.0, -1.0))
			for vertex: Vector3 in [previous - width * 0.010, previous + width * 0.010, next, next, previous + width * 0.010, next + width * 0.009]:
				surface.add_vertex(vertex)
			previous = next
			for side: float in [-1.0, 1.0]:
				var leaflet: Vector3 = (axis * 0.43 + width * side * 0.91) * (1.0 - t * 0.75) * reach * 0.37
				_leaf(surface, next, leaflet, Vector3.UP, tint, 0.21, false)


func _shore_flowers(surface: SurfaceTool, root: Vector3, rng: RandomNumberGenerator) -> void:
	for index: int in 10:
		var yaw: float = float(index) * 2.399
		var radial: Vector3 = Vector3(cos(yaw), 0.0, sin(yaw))
		var stem: Vector3 = root - Vector3.UP * 0.10 + radial * rng.randf_range(0.035, 0.285)
		var height: float = rng.randf_range(0.20, 0.52)
		var head: Vector3 = stem + radial * rng.randf_range(0.036, 0.112) + Vector3.UP * height
		_leaf(surface, stem, head - stem, Vector3.BACK, Color("#536337"), 0.028, false)
		var size: float = rng.randf_range(0.038, 0.075)
		for petal: int in 5:
			var angle: float = float(petal) * TAU / 5.0 + yaw
			var blade: Vector3 = Vector3(cos(angle), 0.15, sin(angle)) * size
			_leaf(surface, head, blade, Vector3.UP, Color("#d4cdad"), 0.31, false)
		surface.set_uv(Vector2(0.0, -1.0))
		surface.set_color(Color("#b49356"))
		for i: int in 5:
			var a: Vector3 = Vector3(cos(float(i) * TAU / 5.0), 0, sin(float(i) * TAU / 5.0)) * size * 0.34
			var b: Vector3 = a.rotated(Vector3.UP, -TAU / 5.0)
			for vertex: Vector3 in [head + Vector3.UP * 0.012, head + a, head + b]:
				surface.add_vertex(vertex)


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
	for y: float in [0.34, height - 0.25]:
		box(at + Vector3.UP * y, Vector3(0.56, 0.095, 0.56), edge_stone)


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
		if height > 0.8:
			arch(Vector3(0.0, 0.23, 0.022), width * 0.40, height * 0.43, 0.032, 0.048, gilding, part)
			for i: float in [-1.0, 1.0]:
				beam(Vector3(0, 0.24, 0.028), Vector3(i * width * 0.16, height * 0.53, 0.028), 0.022, bronze, part)
		for x: float in [-0.5, 0.0, 0.5]:
			box(Vector3(x * width, height * 0.52, 0), Vector3(0.065, height * 0.94, 0.065), bronze, part)
		box(point(first, height * 0.5), Vector3(0.26, height, 0.25), stone)
	box(point(finish, height * 0.5), Vector3(0.26, height, 0.25), stone)
	collision(Rect2(start - Vector2.ONE * 0.13, span + Vector2.ONE * 0.26))


func halo(at: Vector3, diameter: float) -> void:
	if aura == null:
		var light: ShaderMaterial = ShaderMaterial.new()
		light.shader = preload("res://game/refuge_flame.gdshader")
		aura = QuadMesh.new()
		aura.material = light
	var sprite: MeshInstance3D = mesh(aura, at + Vector3(0.0, 0.12, 0.15), null)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.scale = Vector3.ONE * diameter


func lantern(at: Vector3, height: float) -> void:
	var holder: Node3D = FittedModel.add(terrain, LANTERN, at, Vector3(height * 0.66, height, height * 0.70), true)
	architectural_trim.append_array(holder.find_children("*", "MeshInstance3D", true, false))
	for node: Node in holder.find_children("*Glass*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = amber
	halo(at + Vector3(0, height * 0.53, 0.08), height * 3.35)
	glow(at + Vector3(0, height * 0.61, 0.24), Color("#ffad54"), 1.09, 2.85)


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


func _bake_floor_shade() -> void:
	var mask: Image = Image.create(512, 384, false, Image.FORMAT_R8)
	var footprints: Array[Rect2] = walk_obstacles.duplicate()
	for obstacle: Rect2 in walk_obstacles:
		if obstacle.has_point(WORKBENCH):
			var source: Vector2 = Vector2(WORKBENCH_LIGHT.x, WORKBENCH_LIGHT.z)
			var projection: float = WORKBENCH_LIGHT.y / (WORKBENCH_LIGHT.y - 0.94)
			footprints.append(Rect2(source + (obstacle.position - source) * projection, obstacle.size * projection))
	for obstacle: Rect2 in footprints:
		var area: Rect2 = Rect2(obstacle.position * 16.0, obstacle.size * 16.0)
		var bounds: Rect2i = Rect2i(area.grow(17.0)).intersection(Rect2i(Vector2i.ZERO, mask.get_size()))
		for y: int in range(bounds.position.y, bounds.end.y):
			for x: int in range(bounds.position.x, bounds.end.x):
				var point_xy: Vector2 = Vector2(x, y)
				var d: float = point_xy.distance_to(point_xy.clamp(area.position, area.end))
				var weight: float = 0.45 * (1.0 - smoothstep(0.0, 4.5, d)) + 0.55 * (1.0 - smoothstep(0.0, 16.0, d))
				mask.set_pixel(x, y, Color(maxf(weight, mask.get_pixel(x, y).r), 0.0, 0.0))
	var shade: Texture2D = ImageTexture.create_from_image(mask)
	slate.set_shader_parameter("occlusion", shade)
	boards.set_shader_parameter("occlusion", shade)


func batch_static_primitives() -> void:
	_bake_floor_shade()
	StaticProps.combine(terrain, architectural_trim, 7.0)
	architectural_trim.clear()
	for child: Node in terrain.get_children():
		if child.get_class() == &"Node3D":
			_batch_props(child as Node3D)
	_batch_props(terrain)


func _batch_props(parent: Node3D) -> void:
	var groups: Dictionary[String, Array] = {}
	for child: Node in parent.get_children():
		var prop: MeshInstance3D = child as MeshInstance3D
		if prop == null or not prop.visible or prop.get_child_count() != 0:
			continue
		if prop.mesh != box_mesh and prop.mesh != shaft_mesh and not prop.mesh is SphereMesh and not prop.mesh is CylinderMesh and prop.mesh != ELIXIR:
			continue
		var surface: Material = prop.get_active_material(0)
		if surface == null:
			continue
		var standard: BaseMaterial3D = surface as BaseMaterial3D
		if standard != null and standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var key: String = "%d/%d/%d/%d" % [surface.get_instance_id(), prop.cast_shadow, prop.mesh.get_instance_id(), prop.layers]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(prop)
	for group: Array in groups.values():
		if group.size() < 2:
			continue
		var first: MeshInstance3D = group[0]
		var instances: MultiMesh = MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = first.mesh
		instances.instance_count = group.size()
		var collection: MultiMeshInstance3D = MultiMeshInstance3D.new()
		collection.multimesh = instances
		collection.material_override = first.get_active_material(0)
		collection.cast_shadow = first.cast_shadow
		collection.layers = first.layers
		for i: int in group.size():
			var prop: MeshInstance3D = group[i]
			instances.set_instance_transform(i, prop.transform)
			parent.remove_child(prop)
			prop.queue_free()
		parent.add_child(collection)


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
	architectural_trim.append(mesh(shape.commit(), at, surface, parent))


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
