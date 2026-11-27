extends Node3D

const GroveMap = preload("res://game/grove_map.gd")
const WORLD_SCALE: float = 0.02

var box_mesh: BoxMesh = BoxMesh.new()
var disc_mesh: CylinderMesh = CylinderMesh.new()
var gem_mesh: PrismMesh = PrismMesh.new()
var grove_3d: Node3D = Node3D.new()
var throne_3d: Node3D = Node3D.new()
var materials: Dictionary[Color, StandardMaterial3D] = {}
var pillar_visuals: Array[MeshInstance3D] = []
var portal_light: MeshInstance3D


func build(arena_center: Vector2, arena_radius: float, pillars: Array[Vector2]) -> void:
	add_child(grove_3d)
	add_child(throne_3d)
	disc_mesh.top_radius = 0.5
	disc_mesh.bottom_radius = 0.5
	disc_mesh.height = 1.0
	disc_mesh.radial_segments = 36

	var lighting: WorldEnvironment = WorldEnvironment.new()
	lighting.environment = Environment.new()
	lighting.environment.background_mode = Environment.BG_COLOR
	lighting.environment.background_color = Color("#121822")
	lighting.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.environment.ambient_light_color = Color("#b9d6e1")
	lighting.environment.ambient_light_energy = 0.65
	add_child(lighting)
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-58.0, -32.0, 0.0)
	key_light.light_color = Color("#fff0d2")
	key_light.light_energy = 1.1
	add_child(key_light)

	_ground_box(grove_3d, GroveMap.BOUNDS, -0.22, 0.4, Color("#344740"))
	_ground_box(grove_3d, GroveMap.CHANNEL, -0.07, 0.16, Color("#365e69"))
	for bridge: Rect2 in GroveMap.BRIDGES:
		_ground_box(grove_3d, bridge, 0.0, 0.19, Color("#83694f"))
	for site: Dictionary in GroveMap.NESTS:
		add_prop(grove_3d, disc_mesh, ground_point(site.position), Vector3(2.5, 0.08, 2.5), Color("#4e6755"))
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.12), Vector3(1.6, 0.30, 1.6), Color("#b39761"))
	add_prop(grove_3d, box_mesh, ground_point(GroveMap.ALTAR, 0.42), Vector3(0.75, 0.55, 0.54), Color("#8d6779"))
	for side: float in [-1.0, 1.0]:
		add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL + Vector2(side * 26.0, 0.0), 1.0), Vector3(0.24, 2.0, 0.44), Color("#58556f"))
	portal_light = add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL, 0.93), Vector3(0.80, 1.6, 0.13), Color("#a379da"))
	_make_scenery()

	var diameter: float = arena_radius * WORLD_SCALE * 2.0
	add_prop(throne_3d, disc_mesh, ground_point(arena_center, -0.19), Vector3(diameter, 0.34, diameter), Color("#454156"))
	for pillar_position: Vector2 in pillars:
		pillar_visuals.append(add_prop(throne_3d, box_mesh, ground_point(pillar_position, 0.9), Vector3(0.85, 1.85, 0.85), Color("#746788")))


func update_stage(in_throne: bool, portal_open: bool, pillar_health: Array[int]) -> void:
	grove_3d.visible = not in_throne
	throne_3d.visible = in_throne
	portal_light.visible = portal_open
	for index: int in pillar_visuals.size():
		pillar_visuals[index].visible = pillar_health[index] > 0


func _make_scenery() -> void:
	var scenery_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	scenery_rng.seed = 731
	for index: int in 38:
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var row: int = floori(float(index) * 0.5)
		var spot: Vector2 = Vector2(GroveMap.BOUNDS.position.x + 55.0 + row * 127.0, GroveMap.BOUNDS.get_center().y + side * 640.0)
		spot += Vector2(scenery_rng.randf_range(-25.0, 25.0), scenery_rng.randf_range(-20.0, 10.0))
		var height: float = scenery_rng.randf_range(0.95, 1.6)
		add_prop(grove_3d, box_mesh, ground_point(spot, 0.50), Vector3(0.20, 1.2, 0.20), Color("#5d4840"))
		add_prop(grove_3d, gem_mesh, ground_point(spot, 1.50), Vector3(0.85, height, 0.85), Color("#435c50"))


func _ground_box(parent: Node3D, area: Rect2, elevation: float, thickness: float, color: Color) -> void:
	add_prop(parent, box_mesh, ground_point(area.get_center(), elevation), Vector3(area.size.x * WORLD_SCALE, thickness, area.size.y * WORLD_SCALE), color)


func add_prop(parent: Node3D, mesh: Mesh, location: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material_for(color)
	item.position = location
	item.scale = dimensions
	parent.add_child(item)
	return item


func material_for(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.85
		materials[color] = material
	return materials[color]


static func ground_point(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x * WORLD_SCALE, height, point.y * WORLD_SCALE)
