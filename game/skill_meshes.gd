extends RefCounted

enum Form { CRESCENT, THORN, PIN, QUARTZ, POD, CHARGE, ROCK, BRAMBLE }

const BRASS: Color = Color("#a4653c")
const SUN: Color = Color("#d9c29b")
const IRON: Color = Color("#39363a")
const STEEL: Color = Color("#a7afb3")
const GARNET: Color = Color("#913943")
const JADE: Color = Color("#7d894c")
const LIME: Color = Color("#b7ae5d")
const MOSS: Color = Color("#394531")
const SHALE: Color = Color("#443931")

var tool: SurfaceTool = SurfaceTool.new()


func build(form: Form) -> ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match form:
		Form.CRESCENT:
			_blade()
		Form.THORN:
			_thorn()
		Form.PIN:
			_spire(Vector3(0, -0.5, 0), Vector3(0, 0.21, 0), 0.046, STEEL, 6)
			_spire(Vector3(0, 0.12, 0), Vector3(0, 0.50, 0), 0.10, GARNET, 5)
			for i: int in 3:
				var tip: Vector3 = Vector3(0.18, 0.35, 0.0).rotated(Vector3.UP, TAU * i / 3.0)
				_spire(Vector3(0, 0.08, 0), tip, 0.044, BRASS, 4)
		Form.QUARTZ:
			_spire(Vector3(0, -0.5, 0), Vector3(0, 0.5, 0), 0.16, Color("#98b4bd"), 5)
		Form.POD, Form.CHARGE:
			var charge: bool = form == Form.CHARGE
			_spire(Vector3(0, -0.43, 0), Vector3(0, 0.47, 0), 0.34 if charge else 0.30, JADE if charge else LIME, 8)
			for i: int in 6:
				var end: Vector3 = Vector3(0.31, 0.11 if charge else 0.28 + 0.09 * (i % 2), 0.0).rotated(Vector3.UP, TAU * i / 6.0)
				_spire(Vector3(0, -0.44, 0), end, 0.115, BRASS if charge else MOSS, 5)
				_spire(end * 0.74, end + Vector3.UP * 0.08, 0.037, SUN if charge else JADE, 4)
			if charge:
				_spire(Vector3(0, 0.13, 0), Vector3(0, 0.55, 0), 0.124, SUN, 6)
		Form.ROCK:
			_shale()
		Form.BRAMBLE:
			_bramble()
	var style: StandardMaterial3D = StandardMaterial3D.new()
	style.vertex_color_use_as_albedo = true
	style.vertex_color_is_srgb = true
	style.cull_mode = BaseMaterial3D.CULL_DISABLED
	style.metallic = 0.0 if form == Form.ROCK else 0.20
	style.roughness = 0.82 if form == Form.ROCK else 0.48
	style.rim_enabled = true
	style.rim = 0.12 if form == Form.ROCK else 0.34
	style.rim_tint = 0.84
	tool.set_material(style)
	tool.generate_normals()
	tool.index()
	return tool.commit()


func _bramble() -> void:
	var stem: PackedVector3Array = [Vector3(0, -0.07, 0), Vector3(0.18, 0.26, 0.03), Vector3(0.21, 0.56, 0.05), Vector3(0.05, 0.83, -0.02), Vector3(-0.19, 0.95, -0.04)]
	var radii: PackedFloat32Array = [0.115, 0.083, 0.061, 0.032, 0.002]
	for i: int in stem.size() - 1:
		var bark: Color = Color("#493226").lerp(Color("#9f9256"), i * 0.27)
		for side: int in 7:
			var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, side * TAU / 7.0)
			var b: Vector3 = a.rotated(Vector3.UP, TAU / 7.0)
			_panel(stem[i] + a * radii[i], stem[i] + b * radii[i], stem[i + 1] + b * radii[i + 1], stem[i + 1] + a * radii[i + 1], bark.lightened(0.09 if side == 1 else 0.0))
	_spire(stem[1], Vector3(-0.19, 0.53, 0.04), 0.058, MOSS, 6)
	_spire(stem[2], Vector3(0.48, 0.82, -0.03), 0.052, JADE, 6)
	_spire(stem[2], Vector3(0.11, 0.73, 0.28), 0.037, LIME, 5)
	for i: int in 3:
		var tip: Vector3 = stem[i + 1] + Vector3(0.24, 0.12, -0.14).rotated(Vector3.UP, i * 2.4)
		var vein: Vector3 = stem[i + 1].lerp(tip, 0.56)
		_face(stem[i + 1], vein + Vector3.UP * 0.071, tip, JADE)
		_face(stem[i + 1], vein - Vector3.UP * 0.057, tip, MOSS)


func _shale() -> void:
	var outline: PackedVector3Array = [
		Vector3(-0.49, 0.06, -0.15), Vector3(-0.23, 0.18, -0.35), Vector3(0.16, 0.13, -0.31),
		Vector3(0.50, 0.05, -0.04), Vector3(0.39, 0.11, 0.21), Vector3(0.04, 0.02, 0.38),
		Vector3(-0.16, 0.07, 0.34), Vector3(-0.46, 0.05, 0.19),
	]
	var crown: Vector3 = Vector3(-0.11, 0.28, -0.09)
	var base: Vector3 = Vector3(0.08, -0.27, 0.09)
	for i: int in outline.size():
		var a: Vector3 = outline[i]
		var b: Vector3 = outline[(i + 1) % outline.size()]
		var lip_a: Vector3 = a.lerp(crown, 0.27) + Vector3.UP * 0.048
		var lip_b: Vector3 = b.lerp(crown, 0.27) + Vector3.UP * 0.048
		var foot_a: Vector3 = a * Vector3(0.91, -0.48, 0.83) - Vector3.UP * 0.075
		var foot_b: Vector3 = b * Vector3(0.91, -0.48, 0.83) - Vector3.UP * 0.075
		var face: Color = SHALE.lightened(0.038 * ((i * 3) % 4))
		_face(lip_a, lip_b, crown, face.lightened(0.07))
		_panel(a, b, lip_b, lip_a, face.lightened(0.16))
		_face(foot_b, foot_a, base, face.darkened(0.29))
		if i in [1, 2, 5]:
			var vein_a: Vector3 = foot_a.lerp(a, 0.38)
			var vein_b: Vector3 = foot_b.lerp(b, 0.59)
			var rim_a: Vector3 = foot_a.lerp(a, 0.54)
			var rim_b: Vector3 = foot_b.lerp(b, 0.66)
			_panel(foot_a, foot_b, vein_b, vein_a, face.darkened(0.26))
			_panel(vein_a, vein_b, rim_b, rim_a, BRASS)
			_panel(rim_a, rim_b, b, a, face.darkened(0.16))
		else:
			_panel(foot_a, foot_b, b, a, face.darkened(0.20))


func _blade() -> void:
	for side: int in [-1, 1]:
		var last: Vector3 = Vector3.ZERO
		var edge: Vector3 = Vector3.ZERO
		var ridge: Vector3 = Vector3.ZERO
		for i: int in 10:
			var t: float = float(i) / 9.0
			var axis: Vector3 = Vector3(t * side * 0.55, 0.0, -0.16 * t * t * side)
			var width: float = (0.055 + 0.045 * sin(t * PI)) * (1.0 - pow(t, 3.0))
			var next: Vector3 = axis + Vector3(0.0, 0.0, width * side)
			var tip: Vector3 = axis - Vector3(0.0, 0.0, width * side)
			var crest: Vector3 = axis + Vector3.UP * width * 0.65
			if i > 0:
				_panel(last, next, crest, ridge, SUN if i > 6 else STEEL)
				_panel(edge, ridge, crest, tip, BRASS if i < 4 else IRON)
				_panel(last, edge, tip, next, IRON)
				_panel(lerp(edge, ridge, 0.28), lerp(edge, ridge, 0.49), lerp(tip, crest, 0.49), lerp(tip, crest, 0.28), SUN, 0.003)
			last = next
			edge = tip
			ridge = crest
		_spire(Vector3.ZERO, Vector3(0.13 * side, 0.02, 0.17 * side), 0.053, BRASS, 4)
	_spire(Vector3(0, -0.09, 0), Vector3(0, 0.13, 0), 0.113, SUN, 6)


func _thorn() -> void:
	for i: int in 4:
		var step: float = TAU * i / 4.0
		_spire(Vector3.ZERO, Vector3(0.43, 0.09, 0.15).rotated(Vector3.UP, step), 0.106, SUN, 5)
		_spire(Vector3.ZERO, Vector3(0.28, 0.23, -0.10).rotated(Vector3.UP, step), 0.073, MOSS, 4)
	_spire(Vector3(0, -0.32, 0), Vector3(0, 0.34, 0), 0.21, JADE, 6)


func _spire(start: Vector3, finish: Vector3, width: float, color: Color, count: int) -> void:
	var axis: Vector3 = (finish - start).normalized()
	var ortho: Vector3 = axis.cross(Vector3.FORWARD if absf(axis.z) < 0.95 else Vector3.RIGHT).normalized() * width
	var middle: Vector3 = start.lerp(finish, 0.41)
	for i: int in count:
		var left: Vector3 = middle + ortho.rotated(axis, TAU * i / count)
		var right: Vector3 = middle + ortho.rotated(axis, TAU * (i + 1) / count)
		_face(start, right, left, color.darkened(0.38))
		_face(finish, left, right, color.lightened(0.16 if i % 2 else 0.0))


func _panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, rise: float = 0.0) -> void:
	var lift: Vector3 = Vector3.UP * rise
	_face(a + lift, b + lift, c + lift, color)
	_face(a + lift, c + lift, d + lift, color)


func _face(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	tool.set_color(color)
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
