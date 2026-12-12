extends Node3D

var patrol: float = -1.0
var home: Vector3
var flight: float = -1.0
var wings: Array[MeshInstance3D] = []
var plumage: StandardMaterial3D = StandardMaterial3D.new()


func setup(perch: Vector3, yaw: float) -> void:
	home = perch
	position = home
	rotation.y = yaw
	plumage.albedo_color = Color("#181828")
	plumage.roughness = 0.53
	plumage.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(Vector3(0, 0.135, 0), Vector3(0.083, 0.108, 0.175))
	_part(Vector3(0, 0.244, -0.104), Vector3.ONE * 0.072)
	_part(Vector3(0, 0.225, -0.187), Vector3(0.034, 0.029, 0.09))
	_part(Vector3(0, 0.122, 0.177), Vector3(0.071, 0.028, 0.149))
	for side: float in [-1.0, 1.0]:
		var surface: SurfaceTool = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index: int in 6:
			var end: Vector3 = Vector3(side * (0.44 - index * 0.024), -0.08, index * 0.069 - 0.12)
			for vertex: Vector3 in [Vector3(0, 0, -0.1), end, Vector3(0, 0, 0.16), end, end + Vector3(0, 0, 0.05), Vector3(0, 0, 0.16)]:
				surface.add_vertex(vertex)
		surface.generate_normals()
		var wing: MeshInstance3D = MeshInstance3D.new()
		wing.mesh = surface.commit()
		wing.material_override = plumage
		wing.position = Vector3(side * 0.043, 0.18, 0)
		wing.hide()
		add_child(wing)
		wings.append(wing)


func _part(at: Vector3, size: Vector3) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	var shape: SphereMesh = SphereMesh.new()
	shape.radial_segments = 8
	shape.rings = 4
	part.mesh = shape
	part.material_override = plumage
	part.position = at
	part.scale = size * 2.0
	add_child(part)


func advance(hero: Vector2, delta: float) -> void:
	if patrol >= 0.0:
		patrol = fmod(patrol + delta, 34.0)
		visible = patrol < 9.0
		if visible:
			position = home + Vector3(6.0 * patrol, sin(patrol * 3.8) * 0.23, -0.75 * sin(patrol))
			_flap(patrol)
		return
	var distance: float = hero.distance_squared_to(Vector2(home.x, home.z))
	if flight < 0.0:
		if distance > 6.25:
			return
		flight = 0.0
	flight += delta
	if flight > 2.4:
		hide()
		if distance > 155.0:
			flight = -1.0
			position = home
			for wing: MeshInstance3D in wings:
				wing.hide()
			show()
		return
	position = home - basis.z * flight * 3.28 + Vector3.UP * (flight * 3.51 + sin(flight * 17.0) * 0.057)
	_flap(flight)


func _flap(elapsed: float) -> void:
	wings[0].show()
	wings[1].show()
	wings[0].rotation.z = sin(elapsed * 22.0) * 0.96
	wings[1].rotation.z = -wings[0].rotation.z
