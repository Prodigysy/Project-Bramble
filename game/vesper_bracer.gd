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
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.metallic = 0.32
	mat.roughness = 0.73
	var drawn: Array = _geometry(0.0)
	var loose: Array = _geometry(1.0)
	loose[Mesh.ARRAY_COLOR] = null
	cached = ArrayMesh.new()
	cached.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	cached.add_blend_shape(&"Release")
	cached.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, drawn, [loose])
	cached.surface_set_material(0, mat)
	return cached


func _geometry(release: float) -> Array:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(-0.15, 0.008, 0.054, 0.036, LEATHER)
	for z: float in [-0.133, -0.024]:
		var radius: float = 0.039 - z * 0.125
		_band(z - 0.011, z + 0.011, radius, radius - 0.002, STEEL)
		for edge: float in [-0.01, 0.01]:
			_band(z + edge - 0.0015, z + edge + 0.0015, radius + 0.001, radius + 0.001, GOLD)
		for side: int in [-1, 1]:
			var p: Vector3 = Vector3(side * radius, 0.0, z)
			_line(p, p + Vector3.RIGHT * side * 0.005, 0.007, EDGE)
	_line(Vector3(0, 0.058, -0.148), Vector3(0, 0.052, 0.138), 0.019, STEEL)
	_line(Vector3(0, 0.076, -0.14), Vector3(0, 0.071, 0.137), 0.004, EDGE)
	for side: int in [-1, 1]:
		var at: Vector3 = Vector3(0, 0.058, 0.11)
		for i: int in range(1, 11):
			var t: float = i / 10.0
			var next: Vector3 = Vector3(side * (0.134 + 0.012 * release) * t, 0.058 + t * 0.006, 0.11 - (0.08 - 0.031 * release) * t * t)
			_line(at, next, 0.013 - t * 0.006, STEEL)
			_line(at + Vector3.UP * 0.009, next + Vector3.UP * 0.009, 0.0028, GOLD)
			at = next
		_line(at, Vector3(0, 0.076, -0.062 + 0.123 * release), 0.002, LEATHER)
		_line(at, at + Vector3.UP * 0.013, 0.009, EDGE)
		var crest: Vector3 = Vector3(side * 0.016, 0.063, -0.115)
		_line(crest, Vector3(side * 0.015, 0.06, 0.094), 0.004, GOLD)
		_line(Vector3(side * 0.04, 0.022, -0.14), Vector3(side * 0.029, 0.018, 0.001), 0.006, STEEL)
		for i: int in 3:
			var leaf: Vector3 = crest + Vector3.BACK * (0.032 * i)
			_line(leaf, leaf + Vector3(side * 0.023, -0.04, 0.024), 0.004, GOLD)
	_line(Vector3(0, 0.045, 0.108), Vector3(0, 0.073, 0.108), 0.022, GOLD)
	_line(Vector3(0, 0.073, 0.108), Vector3(0, 0.081, 0.108), 0.013, STEEL)
	tool.generate_normals()
	return tool.commit_to_arrays()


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
