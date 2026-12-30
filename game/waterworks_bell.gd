extends Node3D

const METAL: Shader = preload("res://game/waterworks_bronze.gdshader")
const PROFILE: Array[Vector2] = [
	Vector2(0, 1.64), Vector2(0.33, 1.61), Vector2(0.45, 1.56), Vector2(0.50, 1.49),
	Vector2(0.51, 1.43), Vector2(0.55, 1.41), Vector2(0.55, 1.37), Vector2(0.52, 1.35),
	Vector2(0.53, 1.27), Vector2(0.56, 1.25), Vector2(0.56, 1.22), Vector2(0.54, 1.20),
	Vector2(0.57, 0.94), Vector2(0.61, 0.74), Vector2(0.67, 0.54), Vector2(0.72, 0.43),
	Vector2(0.76, 0.42), Vector2(0.77, 0.38), Vector2(0.75, 0.36), Vector2(0.82, 0.25),
	Vector2(0.91, 0.17), Vector2(1.0, 0.12), Vector2(1.015, 0.06), Vector2(1.0, 0.01),
	Vector2(0.89, 0), Vector2(0.78, 0.11), Vector2(0.62, 0.32), Vector2(0.50, 0.65),
	Vector2(0.41, 1.32), Vector2(0.31, 1.45), Vector2(0, 1.50)
]
static var shell: ArrayMesh


func _init() -> void:
	if shell == null:
		shell = _cast()
	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = shell
	add_child(body)
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color("#715039")
	iron.metallic = 0.44
	iron.roughness = 0.54
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 0.078
	rod.bottom_radius = 0.049
	rod.height = 1.52
	_part(rod, Vector3.UP * 0.72, iron)
	var tip: SphereMesh = SphereMesh.new()
	tip.radius = 0.16
	tip.height = 0.42
	_part(tip, Vector3.DOWN * 0.04, iron)
	var crown: TorusMesh = TorusMesh.new()
	crown.inner_radius = 0.118
	crown.outer_radius = 0.213
	for x: float in [-0.14, 0.14]:
		_part(crown, Vector3(x, 1.71, 0), iron).rotation.z = PI * 0.5


func _part(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	add_child(part)
	return part


func _cast() -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bronze: ShaderMaterial = ShaderMaterial.new()
	bronze.shader = METAL
	surface.set_material(bronze)
	const SIDES: int = 96
	for row: int in PROFILE.size():
		var p: Vector2 = PROFILE[row]
		var slope: Vector2 = (PROFILE[mini(row + 1, PROFILE.size() - 1)] - PROFILE[maxi(0, row - 1)]).normalized()
		for i: int in SIDES + 1:
			var u: float = float(i) / SIDES
			var axis: Vector3 = Vector3(cos(u * TAU), 0, sin(u * TAU))
			var rib: float = pow(maxf(0, cos(u * TAU * 12)), 4.0) * 0.021 if row in range(11, 16) else 0.0
			surface.set_normal(Vector3.UP * slope.x - axis * slope.y)
			surface.set_uv(Vector2(u, p.y))
			surface.set_color(Color(1.0 if row < 25 else 0.0, 0, 0))
			surface.add_vertex(axis * (p.x + rib) + Vector3.UP * p.y)
			if row > 0 and i > 0:
				var k: int = row * (SIDES + 1) + i
				for index: int in [k - SIDES - 2, k - 1, k, k, k - SIDES - 1, k - SIDES - 2]:
					surface.add_index(index)
	return surface.commit()
