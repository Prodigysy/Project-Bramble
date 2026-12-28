extends RefCounted

const LEATHER: Color = Color("#251f22")
const STEEL: Color = Color("#36353b")
const GOLD: Color = Color("#64503e")
const EDGE: Color = Color("#89745a")
static var cached: ArrayMesh
var tool: SurfaceTool = SurfaceTool.new()


func mesh() -> ArrayMesh:
	if cached != null:
		return cached
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(-0.175, 0.012, 0.064, 0.048, LEATHER)
	for z: float in [-0.153, -0.035]:
		var radius: float = 0.054 - z * 0.086
		_band(z - 0.009, z + 0.009, radius, radius, GOLD)
	_line(Vector3(0, 0.061, -0.181), Vector3(0, 0.061, 0.149), 0.026, STEEL)
	_line(Vector3(0, 0.085, -0.142), Vector3(0, 0.085, 0.143), 0.005, EDGE)
	for side: int in [-1, 1]:
		var at: Vector3 = Vector3(0, 0.064, 0.119)
		for i: int in range(1, 10):
			var t: float = i / 9.0
			var next: Vector3 = Vector3(side * 0.204 * t, 0.064 + t * 0.009, 0.119 - 0.109 * t * t)
			_line(at, next, 0.019 - t * 0.008, STEEL)
			_line(at + Vector3.UP * 0.014, next + Vector3.UP * 0.014, 0.005, GOLD)
			at = next
		_line(at, Vector3(0, 0.076, -0.067), 0.003, LEATHER)
		_line(at, at + Vector3.UP * 0.018, 0.015, EDGE)
		var crest: Vector3 = Vector3(side * 0.022, 0.081, -0.108)
		_line(crest, Vector3(side * 0.017, 0.081, 0.093), 0.006, GOLD)
		for i: int in 3:
			var leaf: Vector3 = crest + Vector3.BACK * (0.036 * i)
			_line(leaf, leaf + Vector3(side * 0.029, -0.016, 0.031), 0.008, GOLD)
	_line(Vector3(0, 0.051, 0.111), Vector3(0, 0.095, 0.111), 0.032, GOLD)
	_line(Vector3(0, 0.095, 0.111), Vector3(0, 0.107, 0.111), 0.019, Color("#812b35"))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.metallic = 0.32
	mat.roughness = 0.73
	tool.set_material(mat)
	tool.generate_normals()
	tool.index()
	cached = tool.commit()
	return cached


func _band(a: float, b: float, ra: float, rb: float, tint: Color) -> void:
	for i: int in 12:
		var x: Vector3 = Vector3.UP.rotated(Vector3.BACK, i * TAU / 12.0)
		var y: Vector3 = Vector3.UP.rotated(Vector3.BACK, (i + 1) * TAU / 12.0)
		_quad(Vector3.BACK * a + x * ra, Vector3.BACK * a + y * ra, Vector3.BACK * b + y * rb, Vector3.BACK * b + x * rb, tint)


func _line(a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
	var axis: Vector3 = a.direction_to(b)
	var edge: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized() * radius
	for i: int in 6:
		var next: Vector3 = edge.rotated(axis, TAU / 6.0)
		_quad(a + edge, a + next, b + next, b + edge, tint)
		for v: Vector3 in [a, a + edge, a + next, b, b + next, b + edge]:
			tool.add_vertex(v)
		edge = next


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	tool.set_color(tint)
	for v: Vector3 in [a, d, c, a, c, b]:
		tool.add_vertex(v)
