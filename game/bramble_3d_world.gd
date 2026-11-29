extends Node3D

const GroveMap = preload("res://game/grove_map.gd")
const GroveEncounters = preload("res://game/grove_encounters.gd")
const WORLD_SCALE: float = 0.02
const ALTAR_PLAZA_RADIUS: float = 132.0
const PORTAL_PATH_BEND: Vector2 = Vector2(1530.0, 805.0)
const GROVE_PATH: Color = Color("#4a584d")
const WET_PATH: Color = Color("#51584b")
const ALTAR_PATH: Color = Color("#5a5546")
const GREENHOUSE_PATH: Color = Color("#505b56")
const PORTAL_PATH: Color = Color("#514d58")
const THRONE_CIRCLE_SEGMENTS: int = 96
const THRONE_STONE: Color = Color("#414650")
const THRONE_BRONZE: Color = Color("#75634e")
const THORNS_WARNING: Color = Color("#3a2f39")
const THORNS_ACTIVE: Color = Color("#5a3a47")
const PORTAL_ARCH_PATH: String = "res://game/models/props/portal-arch-v2.glb"
const PORTAL_FIELD_PATH: String = "res://game/models/props/portal_field-v2.tscn"
const PORTAL_FIELD_MESH_PATH: String = "res://game/models/props/portal_field-v2.glb"

var box_mesh: BoxMesh = BoxMesh.new()
var disc_mesh: CylinderMesh = CylinderMesh.new()
var gem_mesh: PrismMesh = PrismMesh.new()
var branch_mesh: CylinderMesh = CylinderMesh.new()
var cap_mesh: CylinderMesh = CylinderMesh.new()
var grove_3d: Node3D = Node3D.new()
var throne_3d: Node3D = Node3D.new()
var grove_mounts: Node3D = Node3D.new()
var throne_mounts: Node3D = Node3D.new()
var materials: Dictionary[Color, StandardMaterial3D] = {}
var pillar_visuals: Array[Node3D] = []
var thorn_floor: MeshInstance3D
var thorn_veins: MeshInstance3D
var portal_light: Node3D
var portal_ring: MeshInstance3D


func build(arena_center: Vector2, arena_radius: float, safe_radius: float, pillars: Array[Vector2], throne_seat: Vector2) -> void:
	add_child(grove_3d)
	add_child(throne_3d)
	grove_mounts.name = "GroveModelMounts"
	throne_mounts.name = "ThroneModelMounts"
	grove_3d.add_child(grove_mounts)
	throne_3d.add_child(throne_mounts)
	disc_mesh.top_radius = 0.5
	disc_mesh.bottom_radius = 0.5
	disc_mesh.height = 1.0
	disc_mesh.radial_segments = 36
	branch_mesh.top_radius = 0.22
	branch_mesh.bottom_radius = 0.5
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 7
	cap_mesh.top_radius = 0.28
	cap_mesh.bottom_radius = 0.5
	cap_mesh.height = 1.0
	cap_mesh.radial_segments = 10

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
	var roots: Vector2 = GroveMap.NESTS[GroveEncounters.District.ROOTS].position
	var greenhouse: Vector2 = GroveMap.NESTS[GroveEncounters.District.GREENHOUSE].position
	var garden: Vector2 = GroveMap.NESTS[GroveEncounters.District.GARDEN].position
	_build_channel(roots)
	_build_roots(roots)
	_build_greenhouse(greenhouse)
	_build_spore_garden(garden)
	_build_altar_plaza()
	_add_altar_spawn_markers()
	_build_portal()
	_add_portal_approach()
	_make_scenery()

	_build_throne(arena_center, arena_radius, safe_radius, pillars, throne_seat)


func _build_portal() -> void:
	var mount: Marker3D = _add_marker(grove_mounts, "PortalFrame", ground_point(GroveMap.PORTAL, -0.02))
	var ring_mesh: TorusMesh = TorusMesh.new()
	var ring_radius: float = 40.0 * WORLD_SCALE
	ring_mesh.inner_radius = ring_radius - 0.025
	ring_mesh.outer_radius = ring_radius + 0.025
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 8
	var ring_color: Color = Color("#b7a1ef")
	var ring_material: StandardMaterial3D = StandardMaterial3D.new()
	ring_material.albedo_color = ring_color
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	portal_ring = add_prop(mount, ring_mesh, Vector3(0.0, 0.04, 0.0), Vector3.ONE, ring_color)
	portal_ring.material_override = ring_material
	portal_ring.hide()
	if ResourceLoader.exists(PORTAL_ARCH_PATH, "PackedScene") and ResourceLoader.exists(PORTAL_FIELD_MESH_PATH, "PackedScene"):
		var arch: PackedScene = load(PORTAL_ARCH_PATH) as PackedScene
		var field: PackedScene = load(PORTAL_FIELD_PATH) as PackedScene
		if arch != null and field != null:
			var assembly: Node3D = Node3D.new()
			assembly.name = "PortalModel"
			assembly.scale = Vector3.ONE * 0.8
			mount.add_child(assembly)
			assembly.add_child(arch.instantiate())
			portal_light = field.instantiate() as Node3D
			portal_light.hide()
			assembly.add_child(portal_light)
			return

	for side: float in [-1.0, 1.0]:
		add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL + Vector2(side * 26.0, 0.0), 1.0), Vector3(0.24, 2.0, 0.44), Color("#58556f"))
	portal_light = add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL, 0.93), Vector3(0.80, 1.6, 0.13), Color("#a379da"))
	portal_light.hide()
	add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL, 0.03), Vector3(1.5, 0.10, 0.88), Color("#74637a"))


func _build_throne(center: Vector2, radius: float, safe_radius: float, pillars: Array[Vector2], throne_seat: Vector2) -> void:
	var floor_mesh: CylinderMesh = CylinderMesh.new()
	floor_mesh.top_radius = 0.5
	floor_mesh.bottom_radius = 0.5
	floor_mesh.height = 1.0
	floor_mesh.radial_segments = THRONE_CIRCLE_SEGMENTS
	var diameter: float = radius * WORLD_SCALE * 2.0
	var plinth_diameter: float = (radius + 45.0) * WORLD_SCALE * 2.0
	add_prop(throne_3d, floor_mesh, ground_point(center, -0.34), Vector3(plinth_diameter, 0.36, plinth_diameter), Color("#252a34"))
	add_prop(throne_3d, floor_mesh, ground_point(center, -0.19), Vector3(diameter, 0.34, diameter), Color("#28262b"))
	_add_throne_band(center, radius - 11.0, radius, 0.025, THRONE_STONE)
	_add_throne_band(center, radius - 7.0, radius - 5.0, 0.027, Color("#5a514a"))
	_detail_throne_floor(center, radius, pillars)
	_build_throne_perimeter(center, radius)
	_build_royal_dais(throne_seat)

	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 0.43
	shaft.bottom_radius = 0.5
	shaft.height = 1.0
	shaft.radial_segments = 8
	for index: int in pillars.size():
		var pillar_position: Vector2 = pillars[index]
		_add_marker(throne_mounts, "Pillar%d" % (index + 1), ground_point(pillar_position, -0.021))
		_build_throne_pillar(pillar_position, center.direction_to(pillar_position), shaft)
	_build_thorn_floor(center, safe_radius, radius)


func _detail_throne_floor(center: Vector2, radius: float, pillars: Array[Vector2]) -> void:
	var slate: Color = Color("#353038")
	_add_throne_band(center, 63.0, 68.0, -0.006, Color("#49433f"))
	_add_throne_band(center, 91.0, 93.0, -0.008, slate)
	_add_throne_band(center, radius - 39.0, radius - 37.0, -0.008, slate)
	add_prop(throne_3d, disc_mesh, ground_point(center, -0.014), Vector3(2.38, 0.018, 2.38), Color("#26323a"))

	var petals: SurfaceTool = SurfaceTool.new()
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in 8:
		var direction: Vector2 = Vector2.from_angle(float(index) * TAU / 8.0)
		var flank: Vector2 = direction.orthogonal() * 29.0
		var tip: Vector2 = direction * (radius - 47.0 if index % 2 == 0 else radius * 0.54)
		var shoulder: Vector2 = direction * (tip.length() * 0.61)
		_throne_floor_triangle(petals, direction * 20.0, tip, shoulder + flank)
		_throne_floor_triangle(petals, direction * 20.0, shoulder - flank, tip)
	add_prop(throne_3d, petals.commit(), ground_point(center, -0.003), Vector3.ONE, slate)

	for pillar: Vector2 in pillars:
		var direction: Vector2 = center.direction_to(pillar)
		for row: int in 4:
			var point: Vector2 = center + direction * (101.0 + float(row) * 17.0)
			var tile: MeshInstance3D = add_prop(throne_3d, box_mesh, ground_point(point, -0.007), Vector3(0.49, 0.018, 0.27), Color("#3a4048"))
			tile.rotation.y = atan2(direction.x, direction.y)

	var crest: Vector2 = center + Vector2.DOWN * (radius - 45.0)
	var brass: Color = Color("#4b4543")
	for side: float in [-1.0, 1.0]:
		var wing: MeshInstance3D = add_prop(throne_3d, box_mesh, ground_point(crest + Vector2(side * 12.0, 2.0), 0.003), Vector3(0.09, 0.008, 0.49), brass)
		wing.rotation.y = side * 0.75
	add_prop(throne_3d, box_mesh, ground_point(crest + Vector2(0.0, 6.0), 0.004), Vector3(0.10, 0.009, 0.66), brass)
	for side: float in [-1.0, 1.0]:
		var aisle: Vector2 = center + Vector2(side * 43.0, -radius * 0.5)
		add_prop(throne_3d, box_mesh, ground_point(aisle, -0.010), Vector3(0.065, 0.006, (radius - 25.0) * WORLD_SCALE), Color("#50373c"))


func _build_throne_perimeter(center: Vector2, radius: float) -> void:
	for degrees: float in [-162.0, -124.0, -56.0, -18.0]:
		var radial: Vector2 = Vector2.from_angle(deg_to_rad(degrees))
		_build_throne_arch(center + radial * (radius + 25.0), radial.orthogonal(), false)

	var roots: Color = Color("#504247")
	for side: float in [-1.0, 1.0]:
		_build_throne_gallery(center, radius, side)
		var foot: Vector2 = center + Vector2(side * (radius + 25.0), 17.0)
		var pier: MeshInstance3D = add_prop(throne_3d, box_mesh, ground_point(foot, 0.47), Vector3(0.57, 1.15, 0.67), THRONE_STONE)
		pier.rotation.z = side * 0.20
		var joint: Vector3 = ground_point(foot + Vector2(side * 5.0, 11.0), 0.52)
		_add_beam(branch_mesh, ground_point(foot + Vector2(side * 4.0, -32.0), -0.10), joint, 0.28, roots, throne_3d)
		_add_beam(branch_mesh, joint, ground_point(foot + Vector2(side * 4.0, 62.0), -0.12), 0.19, roots, throne_3d)
		_add_beam(branch_mesh, joint, ground_point(foot + Vector2(-side * 9.0, 39.0), -0.10), 0.13, roots, throne_3d)


func _build_throne_gallery(center: Vector2, radius: float, side: float) -> void:
	var gallery: Vector2 = center + Vector2(side * (radius + 40.0), -6.0)
	var dark_stone: Color = Color("#36343d")
	add_prop(throne_3d, box_mesh, ground_point(gallery, -0.11), Vector3(1.22, 0.26, 4.70), dark_stone)
	add_prop(throne_3d, box_mesh, ground_point(gallery, 0.16), Vector3(1.13, 0.30, 4.26), THRONE_STONE)
	for offset: float in [-77.0, 61.0]:
		var foot: Vector2 = gallery + Vector2(side * 13.0, offset)
		add_prop(throne_3d, box_mesh, ground_point(foot, 1.26), Vector3(0.46, 2.18, 0.63), dark_stone)
		add_prop(throne_3d, box_mesh, ground_point(foot, 2.33), Vector3(0.60, 0.14, 0.77), THRONE_STONE)
		var cloth: Vector2 = foot + Vector2.LEFT * side * 13.0
		add_prop(throne_3d, box_mesh, ground_point(cloth, 1.54), Vector3(0.045, 1.17, 0.51), Color("#532832"))
		add_prop(throne_3d, box_mesh, ground_point(cloth, 2.13), Vector3(0.10, 0.045, 0.64), THRONE_BRONZE)
		add_prop(throne_3d, box_mesh, ground_point(cloth + Vector2.LEFT * side, 1.27), Vector3(0.018, 0.15, 0.03), THRONE_BRONZE)


func _build_royal_dais(point: Vector2) -> void:
	_add_marker(throne_mounts, "Dais", ground_point(point, -0.02))
	_add_marker(throne_mounts, "Throne", ground_point(point, 0.34))
	var stone: Color = Color("#493e42")
	var seat_stone: Color = Color("#32292d")
	var velvet: Color = Color("#6c313d")
	var bark: Color = Color("#492c34")
	var window: Vector2 = point + Vector2.UP * 28.0
	add_prop(throne_3d, box_mesh, ground_point(window + Vector2.DOWN * 16.0, -0.29), Vector3(4.60, 0.28, 2.85), seat_stone)
	_build_throne_arch(window, Vector2.RIGHT, true)
	for lane: int in range(-1, 2):
		var pane: Vector2 = window + Vector2(float(lane) * 19.0, -3.0)
		var glass_height: float = 2.40 - absf(float(lane)) * 0.55
		add_prop(throne_3d, box_mesh, ground_point(pane, glass_height * 0.39), Vector3(0.35, glass_height * 0.78, 0.08), Color("#8b5f70"))
		add_prop(throne_3d, gem_mesh, ground_point(pane, glass_height * 0.83), Vector3(0.35, glass_height * 0.24, 0.08), Color("#a17481"))

	for step: int in 4:
		var stair: Vector2 = point + Vector2.DOWN * (35.0 - float(step) * 8.0)
		var height: float = 0.125 + float(step) * 0.11
		add_prop(throne_3d, box_mesh, ground_point(stair, -0.15 + height * 0.5), Vector3(3.18 - float(step) * 0.18, height, 0.38), stone)
	add_prop(throne_3d, box_mesh, ground_point(point, 0.095), Vector3(2.64, 0.49, 0.87), stone)
	add_prop(throne_3d, box_mesh, ground_point(point, 0.48), Vector3(1.08, 0.28, 0.71), seat_stone)
	add_prop(throne_3d, box_mesh, ground_point(point + Vector2.DOWN * 3.0, 0.64), Vector3(0.78, 0.07, 0.53), velvet)
	var back: Vector2 = point + Vector2.UP * 5.0
	add_prop(throne_3d, box_mesh, ground_point(back, 1.17), Vector3(0.95, 1.34, 0.24), seat_stone)
	add_prop(throne_3d, gem_mesh, ground_point(back, 1.88), Vector3(0.95, 0.40, 0.28), seat_stone)
	add_prop(throne_3d, box_mesh, ground_point(back + Vector2.DOWN * 7.0, 1.21), Vector3(0.55, 1.08, 0.046), velvet)
	for side: float in [-1.0, 1.0]:
		var arm: Vector2 = point + Vector2(side * 24.0, 3.0)
		add_prop(throne_3d, box_mesh, ground_point(arm, 0.58), Vector3(0.22, 0.51, 0.52), seat_stone)
		add_prop(throne_3d, box_mesh, ground_point(arm, 0.85), Vector3(0.25, 0.06, 0.56), THRONE_BRONZE)
		var root: Vector3 = ground_point(back + Vector2(side * 52.0, 9.0), 0.38)
		var joint: Vector3 = ground_point(back + Vector2(side * 33.0, 0.0), 1.28)
		var prong: Vector3 = ground_point(back + Vector2(side * 29.0, 4.0), 2.04)
		_add_beam(branch_mesh, root, joint, 0.34, bark, throne_3d)
		_add_beam(branch_mesh, joint, prong, 0.24, bark, throne_3d)
		_add_beam(branch_mesh, joint, ground_point(back + Vector2(side * 56.0, 8.0), 1.68), 0.13, bark, throne_3d)
		var standard: Vector2 = window + Vector2(side * 92.0, 16.0)
		add_prop(throne_3d, box_mesh, ground_point(standard, 0.88), Vector3(0.47, 2.04, 0.48), stone)
		var banner: Vector2 = standard + Vector2.DOWN * 13.0
		add_prop(throne_3d, box_mesh, ground_point(banner, 1.43), Vector3(0.44, 0.76, 0.045), velvet)
		add_prop(throne_3d, box_mesh, ground_point(banner, 1.82), Vector3(0.50, 0.05, 0.07), THRONE_BRONZE)
		var shelf: Vector2 = point + Vector2(side * 59.0, 26.0)
		add_prop(throne_3d, box_mesh, ground_point(shelf, 0.025), Vector3(0.50, 0.35, 0.32), stone)
		for index: int in 3:
			var candle: Vector2 = point + Vector2(side * (51.0 + float(index) * 8.0), 24.0 + float(index % 2) * 6.0)
			var height: float = 0.10 + float(index) * 0.035
			add_prop(throne_3d, disc_mesh, ground_point(candle, 0.20 + height * 0.5), Vector3(0.075, height, 0.075), Color("#a98b71"))
			add_prop(throne_3d, gem_mesh, ground_point(candle, 0.22 + height), Vector3(0.051, 0.071, 0.047), Color("#c69768"))


func _build_throne_arch(point: Vector2, tangent: Vector2, central: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var side_point: Vector2 = point + tangent * side * 41.0
		var footing: Vector3 = ground_point(side_point, -0.06)
		var shoulder: Vector3 = ground_point(side_point, 1.47)
		var bend: Vector3 = ground_point(point + tangent * side * 27.0, 2.20)
		var reach: float = 0.0 if central else (11.0 if side < 0.0 else 21.0)
		var tip_height: float = 2.82 if central else (2.65 if side < 0.0 else 2.37)
		var tip: Vector3 = ground_point(point + tangent * side * reach, tip_height)
		var trim_offset: Vector3 = ground_point(tangent.orthogonal() * 7.7)
		add_prop(throne_3d, disc_mesh, footing, Vector3(0.68, 0.18, 0.68), THRONE_STONE)
		_add_beam(box_mesh, footing, shoulder, 0.36, THRONE_STONE, throne_3d)
		_add_beam(box_mesh, shoulder, bend, 0.29, THRONE_STONE, throne_3d)
		_add_beam(box_mesh, bend, tip, 0.21, THRONE_STONE, throne_3d)
		_add_beam(box_mesh, shoulder + trim_offset, bend + trim_offset, 0.07, THRONE_BRONZE, throne_3d)
		var fragment: Vector2 = point + tangent * side * 27.0
		var glass: MeshInstance3D = add_prop(throne_3d, gem_mesh, ground_point(fragment, 0.49), Vector3(0.43, 1.18, 0.09), Color("#425c63") if central else Color("#514959"))
		glass.rotation.y = -tangent.angle()
		glass.rotation.z = side * 0.17


func _build_throne_pillar(point: Vector2, outward: Vector2, shaft: CylinderMesh) -> void:
	var pillar: Node3D = Node3D.new()
	throne_3d.add_child(pillar)
	pillar_visuals.append(pillar)
	var stone: Color = Color("#666773")
	var roots: Color = Color("#74515b")
	for health: int in 4:
		var state: Node3D = Node3D.new()
		pillar.add_child(state)
		state.visible = health == 3
		if health == 0:
			for index: int in 3:
				var offset: Vector2 = Vector2.from_angle(float(index) * TAU / 3.0) * 13.0
				var shard: MeshInstance3D = add_prop(state, gem_mesh, ground_point(point + offset, 0.013), Vector3(0.29, 0.067, 0.22), THRONE_STONE)
				shard.rotation.y = float(index)
			continue

		var height: float = 1.02 if health == 1 else (2.15 if health == 2 else 3.10)
		add_prop(state, shaft, ground_point(point, 0.069), Vector3(1.20, 0.18, 1.20), THRONE_STONE)
		add_prop(state, shaft, ground_point(point, 0.15 + height * 0.5), Vector3(0.95, height, 0.95), stone)
		if health == 3:
			add_prop(state, shaft, ground_point(point, 0.11 + height), Vector3(1.02, 0.13, 1.02), THRONE_STONE)
			add_prop(state, shaft, ground_point(point, 0.22 + height), Vector3(1.12, 0.18, 1.12), THRONE_BRONZE)
			var spring: Vector3 = ground_point(point, height + 0.28)
			var bend: Vector3 = ground_point(point + outward * 9.0, height + 0.55)
			var fracture_tip: Vector3 = ground_point(point + outward * 21.0, height + 0.67)
			_add_beam(box_mesh, spring, bend, 0.31, stone, state)
			_add_beam(box_mesh, bend, fracture_tip, 0.25, THRONE_STONE, state)
		else:
			var fracture: MeshInstance3D = add_prop(state, gem_mesh, ground_point(point + Vector2(-10.0, 3.0), 0.19 + height), Vector3(0.52, 0.33, 0.52), stone)
			fracture.rotation.y = 0.48
			_add_beam(branch_mesh, ground_point(point + Vector2(15.0, 12.0), 0.19), ground_point(point + Vector2(8.0, 16.0), height + 0.26), 0.14, roots, state)
			_add_beam(branch_mesh, ground_point(point + Vector2(8.0, 16.0), height * 0.64), ground_point(point + Vector2(-9.0, 22.0), height + 0.13), 0.09, roots, state)


func _build_thorn_floor(center: Vector2, safe_radius: float, radius: float) -> void:
	thorn_floor = _add_throne_band(center, safe_radius, radius, 0.014, Color("#302932"))
	var veins: SurfaceTool = SurfaceTool.new()
	veins.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in 32:
		var direction: Vector2 = Vector2.from_angle((float(index) + 0.5) * TAU / 32.0)
		var tangent: Vector2 = direction.orthogonal()
		var base: Vector2 = direction * (radius - 14.0)
		var tip: Vector2 = direction * (safe_radius + 4.0 + float(index % 3) * 9.0) + tangent * 9.0
		_throne_floor_triangle(veins, base + tangent * 4.0, tip, base - tangent * 4.0)
		var fork: Vector2 = base.lerp(tip, 0.38)
		_throne_floor_triangle(veins, fork + tangent * 1.7, fork - direction * 31.0 - tangent * 17.0, fork - tangent * 2.2)
	thorn_veins = add_prop(throne_3d, veins.commit(), ground_point(center, 0.017), Vector3.ONE, THORNS_WARNING)
	thorn_floor.hide()
	thorn_veins.hide()


func _add_throne_band(center: Vector2, inner: float, outer: float, height: float, color: Color) -> MeshInstance3D:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in THRONE_CIRCLE_SEGMENTS:
		var start: Vector2 = Vector2.from_angle(TAU * float(index) / float(THRONE_CIRCLE_SEGMENTS))
		var finish: Vector2 = Vector2.from_angle(TAU * float(index + 1) / float(THRONE_CIRCLE_SEGMENTS))
		_throne_floor_triangle(surface, start * inner, start * outer, finish * outer)
		_throne_floor_triangle(surface, start * inner, finish * outer, finish * inner)
	return add_prop(throne_3d, surface.commit(), ground_point(center, height), Vector3.ONE, color)


func _throne_floor_triangle(surface: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	for point: Vector2 in [a, b, c]:
		surface.set_normal(Vector3.UP)
		surface.add_vertex(ground_point(point))


func _build_channel(roots: Vector2) -> void:
	var channel: Rect2 = GroveMap.CHANNEL
	_ground_box(grove_3d, channel, -0.07, 0.16, Color("#355864"))
	var flow: Rect2 = Rect2(channel.position + Vector2(36.0, 0.0), Vector2(channel.size.x - 72.0, channel.size.y))
	_ground_box(grove_3d, flow, -0.037, 0.10, Color("#2e4c5a"))

	var lower_fork: Vector2 = Vector2(556.0, 755.0)
	_add_trail([roots, Vector2(515.0, 595.0), lower_fork], 48.0, WET_PATH)
	for index: int in GroveMap.BRIDGES.size():
		var bridge: Rect2 = GroveMap.BRIDGES[index]
		var bridge_y: float = bridge.get_center().y
		var west_mouth: Vector2 = Vector2(bridge.position.x, bridge_y)
		var east_mouth: Vector2 = Vector2(bridge.end.x, bridge_y)
		_build_bridge(bridge, index == 0)
		if index == 0:
			_add_trail([roots, Vector2(566.0, bridge_y - 22.0), west_mouth], 48.0, WET_PATH)
			_add_trail([east_mouth, Vector2(927.0, bridge_y + 20.0), Vector2(981.0, 639.0), GroveMap.ALTAR], 48.0, WET_PATH)
		else:
			_add_trail([lower_fork, Vector2(577.0, bridge_y - 42.0), west_mouth], 48.0, WET_PATH)
			_add_trail([east_mouth, Vector2(927.0, bridge_y - 20.0), Vector2(974.0, 849.0), GroveMap.ALTAR], 48.0, WET_PATH)
	_detail_channel_banks(channel)


func _build_bridge(bridge: Rect2, stone_mouths: bool) -> void:
	var boards: Array[Color] = [Color("#826a50"), Color("#76604b"), Color("#8c7357")]
	var frame: Color = Color("#51473c")
	var stone: Color = Color("#5f6560")
	_ground_box(grove_3d, bridge, -0.018, 0.12, frame)
	var board_width: float = bridge.size.x / 13.0
	for index: int in 13:
		var point: Vector2 = Vector2(bridge.position.x + (float(index) + 0.5) * board_width, bridge.get_center().y)
		add_prop(grove_3d, box_mesh, ground_point(point, 0.049), Vector3((board_width - 1.0) * WORLD_SCALE, 0.034, bridge.size.y * WORLD_SCALE), boards[index % boards.size()])

	for side: float in [-1.0, 1.0]:
		var edge: float = bridge.get_center().y + side * (bridge.size.y * 0.5 - 5.0)
		add_prop(grove_3d, box_mesh, ground_point(Vector2(bridge.get_center().x, edge), 0.063), Vector3(bridge.size.x * WORLD_SCALE, 0.06, 0.12), frame)
		for bank: float in [-1.0, 1.0]:
			var shoulder: Vector2 = bridge.get_center() + Vector2(bank * (bridge.size.x * 0.5 + 5.0), side * (bridge.size.y * 0.5 + 7.0))
			if stone_mouths:
				add_prop(grove_3d, box_mesh, ground_point(shoulder, 0.12), Vector3(0.48, 0.26, 0.41), stone)
				add_prop(grove_3d, box_mesh, ground_point(shoulder, 0.27), Vector3(0.40, 0.08, 0.36), Color("#74776b"))
			else:
				var post: MeshInstance3D = add_prop(grove_3d, box_mesh, ground_point(shoulder, 0.24), Vector3(0.18, 0.48, 0.18), frame)
				post.rotation.z = bank * 0.12
				add_prop(grove_3d, box_mesh, ground_point(shoulder, 0.31), Vector3(0.21, 0.05, 0.21), boards[0])


func _detail_channel_banks(channel: Rect2) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 147
	var ripples: Array[Transform3D] = []
	var silt: Color = Color("#495c54")
	var reed: Color = Color("#65684e")
	for row: int in 24:
		var y: float = channel.position.y + 28.0 + float(row) * 58.0
		if absf(y - GroveMap.BRIDGES[0].get_center().y) < 84.0 or absf(y - GroveMap.BRIDGES[1].get_center().y) < 84.0:
			continue
		var surface: Vector2 = Vector2(channel.get_center().x + rng.randf_range(-31.0, 31.0), y)
		var ripple_size: Vector3 = Vector3(rng.randf_range(0.08, 0.18), 0.006, rng.randf_range(0.4, 1.25))
		ripples.append(Transform3D(Basis.from_scale(ripple_size), ground_point(surface, 0.016)))
		var side: float = -1.0 if row % 2 == 0 else 1.0
		var bank: Vector2 = Vector2(channel.get_center().x + side * (channel.size.x * 0.5 + 5.0), y)
		add_prop(grove_3d, disc_mesh, ground_point(bank, -0.006), Vector3(0.56, 0.035, rng.randf_range(0.60, 1.4)), silt)
		if row % 3 == 0:
			for index: int in 3:
				var base: Vector3 = ground_point(bank + Vector2(side * float(index) * 5.0, float(index - 1) * 7.0))
				var tip: Vector3 = base + Vector3(side * 0.08, rng.randf_range(0.18, 0.44), rng.randf_range(-0.09, 0.09))
				_add_beam(branch_mesh, base, tip, 0.055, reed)
	_add_instances(disc_mesh, ripples, Color("#46636b"))


func _build_roots(center: Vector2) -> void:
	add_prop(grove_3d, disc_mesh, ground_point(center + Vector2(-76.0, 15.0), -0.013), Vector3(6.6, 0.035, 4.2), Color("#3c5047"))
	add_prop(grove_3d, disc_mesh, ground_point(center + Vector2(-72.0, -60.0), -0.009), Vector3(4.1, 0.028, 2.1), Color("#425851"))
	var stump: Vector2 = center + Vector2(-66.0, -148.0)
	var bark: Color = Color("#594c42")
	var wet_bark: Color = Color("#45463b")
	var crown: Vector3 = ground_point(stump + Vector2(-9.0, -11.0), 1.96)
	_add_beam(branch_mesh, ground_point(stump), crown, 0.96, bark)
	_add_beam(branch_mesh, crown - Vector3(0.0, 0.47, 0.0), crown + Vector3(0.49, 0.48, 0.16), 0.21, bark)
	_add_beam(branch_mesh, crown - Vector3(0.0, 0.66, 0.0), crown + Vector3(-0.58, 0.08, -0.42), 0.29, wet_bark)

	var spreads: Array[Vector2] = [Vector2(-85.0, 42.0), Vector2(78.0, -30.0), Vector2(96.0, 49.0), Vector2(-47.0, -64.0)]
	for offset: Vector2 in spreads:
		var joint: Vector3 = ground_point(stump + offset * 0.46, 0.16)
		_add_beam(branch_mesh, ground_point(stump, 0.58), joint, 0.42, bark)
		_add_beam(branch_mesh, joint, ground_point(stump + offset), 0.24, wet_bark)
		_add_beam(branch_mesh, joint, ground_point(stump + offset * 0.76 + offset.orthogonal() * 0.27), 0.14, bark)
	var gravel: Vector2 = center + Vector2(-155.0, 102.0)
	_add_rubble(gravel, Color("#56655b"))


func _build_greenhouse(center: Vector2) -> void:
	var turn: Vector2 = Vector2(1458.0, 650.0)
	var east_edge: Vector2 = center + Vector2(115.0, 44.0)
	var ruins: Vector2 = Vector2(1716.0, 506.0)
	var portal_turn: Vector2 = Vector2(1852.0, 667.0)
	_add_trail([PORTAL_PATH_BEND, turn, center], 46.0, GREENHOUSE_PATH)
	_add_trail([east_edge, ruins, portal_turn], 42.0, GREENHOUSE_PATH)
	_add_path_gradient(portal_turn, GroveMap.PORTAL, 42.0, GREENHOUSE_PATH, PORTAL_PATH)
	add_prop(grove_3d, disc_mesh, ground_point(portal_turn, -0.006), Vector3(0.84, 0.035, 0.84), GREENHOUSE_PATH)
	_add_path_inlays(turn, center + Vector2.DOWN * 115.0, 5, Color("#60665f"))
	_add_path_inlays(east_edge, ruins, 3, Color("#61655f"))
	_add_path_inlays(portal_turn, GroveMap.PORTAL, 6, Color("#645b69"))
	var stone: Color = Color("#5a625e")
	var metal: Color = Color("#756a54")
	var foundation: Rect2 = Rect2(center - Vector2(213.0, 192.0), Vector2(418.0, 315.0))
	_ground_box(grove_3d, foundation, -0.023, 0.045, Color("#414d4a"))
	var slabs: Array[Transform3D] = []
	for row: int in 5:
		for column: int in 7:
			var point: Vector2 = center + Vector2(float(column - 3) * 53.0 + float(row % 2) * 13.0, float(row - 3) * 42.0)
			var slab_width: float = 0.62 if (column + row * 2) % 4 == 0 else 1.0
			var slab_basis: Basis = Basis.from_scale(Vector3(slab_width, 0.012, 0.79))
			slabs.append(Transform3D(slab_basis, ground_point(point, 0.003)))
	_add_instances(box_mesh, slabs, Color("#4a5752"))

	for side: float in [-1.0, 1.0]:
		var footing: Vector2 = center + Vector2(side * 180.0, -124.0)
		for index: int in 3:
			var pier: Vector2 = footing + Vector2(0.0, float(index) * 58.0)
			var height: float = 0.39 if index == 2 else 0.67 - float(index) * 0.12
			add_prop(grove_3d, box_mesh, ground_point(pier, height * 0.5), Vector3(0.48, height, 1.04), stone)
			if index < 2:
				var foot: Vector3 = ground_point(pier, height)
				var shoulder: Vector3 = foot + Vector3(-side * 0.14, 0.97, 0.0)
				_add_beam(box_mesh, foot, shoulder, 0.12, metal)
				_add_beam(box_mesh, shoulder, shoulder + Vector3(-side * 0.57, 0.52, 0.0), 0.10, metal)
		_add_rubble(center + Vector2(side * 203.0, 80.0), stone)
		var bed: Vector2 = center + Vector2(side * 109.0, -161.0)
		add_prop(grove_3d, box_mesh, ground_point(bed, 0.049), Vector3(1.50, 0.13, 0.59), stone)
		add_prop(grove_3d, box_mesh, ground_point(bed, 0.108), Vector3(1.26, 0.032, 0.44), Color("#445848"))
		_add_beam(branch_mesh, ground_point(bed + Vector2(-27.0, -4.0), 0.14), ground_point(bed + Vector2(42.0, 9.0), 0.03), 0.15, Color("#505444"))
	_add_greenhouse_entrance(center)


func _add_greenhouse_entrance(center: Vector2) -> void:
	var amber: StandardMaterial3D = StandardMaterial3D.new()
	amber.albedo_color = Color("#c78243")
	amber.emission_enabled = true
	amber.emission = Color("#e6a85d")
	amber.emission_energy_multiplier = 0.26
	for side: float in [-1.0, 1.0]:
		var point: Vector2 = center + Vector2(side * 50.0, 108.0)
		var mount_name: String = "LanternWest" if side < 0.0 else "LanternEast"
		_add_marker(grove_mounts, mount_name, ground_point(point, 0.45) + Vector3(0.0, 0.0, 0.15))
		add_prop(grove_3d, box_mesh, ground_point(point, 0.21), Vector3(0.34, 0.42, 0.34), Color("#62635c"))
		add_prop(grove_3d, box_mesh, ground_point(point, 0.45), Vector3(0.30, 0.10, 0.30), Color("#514a40"))
		var glass: MeshInstance3D = add_prop(grove_3d, box_mesh, ground_point(point, 0.56), Vector3(0.20, 0.14, 0.20), amber.albedo_color)
		glass.material_override = amber
		add_prop(grove_3d, box_mesh, ground_point(point, 0.67), Vector3(0.25, 0.08, 0.25), Color("#514a40"))


func _build_spore_garden(center: Vector2) -> void:
	_add_trail([GroveMap.PORTAL, Vector2(2067.0, 990.0), center], 48.0, GROVE_PATH)
	_add_trail([PORTAL_PATH_BEND, Vector2(1655.0, 914.0), Vector2(1818.0, 1010.0), Vector2(1975.0, 1058.0), center], 40.0, GROVE_PATH)
	add_prop(grove_3d, disc_mesh, ground_point(center, -0.008), Vector3(5.7, 0.034, 5.4), Color("#49514d"))
	var groves: Array[Vector2] = [Vector2(-185.0, -15.0), Vector2(165.0, -104.0), Vector2(182.0, 107.0), Vector2(-78.0, 174.0)]
	for offset: Vector2 in groves:
		var clump: Vector2 = center + offset
		add_prop(grove_3d, disc_mesh, ground_point(clump, -0.009), Vector3(1.74, 0.036, 1.06), Color("#474c4b"))
		_add_mushroom(clump, 0.74, 0.89, Color("#675667"))
		_add_mushroom(clump + Vector2(29.0, 10.0), 0.39, 0.53, Color("#746176"))
		_add_mushroom(clump + Vector2(-26.0, 16.0), 0.28, 0.43, Color("#5c515f"))
		_add_rubble(clump + Vector2(21.0, -26.0), Color("#555a53"))


func _add_mushroom(point: Vector2, height: float, width: float, color: Color) -> void:
	var stem: Color = Color("#666051")
	_add_beam(branch_mesh, ground_point(point), ground_point(point + Vector2(5.0, 0.0), height), width * 0.26, stem)
	add_prop(grove_3d, cap_mesh, ground_point(point + Vector2(5.0, 0.0), height), Vector3(width, width * 0.34, width), color)


func _add_rubble(point: Vector2, color: Color) -> void:
	for index: int in 3:
		var size: float = 0.46 - float(index) * 0.10
		var piece: Vector2 = point + Vector2(float(index - 1) * 21.0, float(index % 2) * 11.0)
		var rock: MeshInstance3D = add_prop(grove_3d, gem_mesh, ground_point(piece, size * 0.16), Vector3(size, size * 0.42, size * 0.78), color)
		rock.rotation.y = float(index) * 1.4


func _add_beam(mesh: Mesh, start: Vector3, finish: Vector3, width: float, color: Color, parent: Node3D = null) -> void:
	var direction: Vector3 = finish - start
	var beam: MeshInstance3D = add_prop(parent if parent != null else grove_3d, mesh, start.lerp(finish, 0.5), Vector3(width, direction.length(), width), color)
	beam.quaternion = Quaternion(Vector3.UP, direction.normalized())


func _add_instances(mesh: Mesh, transforms: Array[Transform3D], color: Color) -> void:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for index: int in transforms.size():
		batch.set_instance_transform(index, transforms[index])
	var instances: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instances.multimesh = batch
	instances.material_override = material_for(color)
	grove_3d.add_child(instances)


func _build_altar_plaza() -> void:
	_add_path_gradient(GroveMap.ALTAR, GroveMap.SPAWN, 54.0, ALTAR_PATH, GROVE_PATH)
	_add_trail([GroveMap.SPAWN, PORTAL_PATH_BEND, GroveMap.PORTAL], 44.0, GROVE_PATH)
	var plaza_edge: Vector2 = GroveMap.ALTAR + GroveMap.ALTAR.direction_to(GroveMap.SPAWN) * ALTAR_PLAZA_RADIUS
	_add_path_inlays(plaza_edge, GroveMap.SPAWN, 4, Color("#726854"))

	var plaza_diameter: float = 2.0 * ALTAR_PLAZA_RADIUS * WORLD_SCALE
	var circle_diameter: float = 2.0 * GroveMap.ALTAR_RADIUS * WORLD_SCALE
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.01), Vector3(plaza_diameter, 0.045, plaza_diameter), Color("#575b51"))
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.036), Vector3(circle_diameter, 0.02, circle_diameter), Color("#696653"))
	for index: int in 4:
		var angle: float = PI * 0.25 + TAU * float(index) / 4.0
		var point: Vector2 = GroveMap.ALTAR + Vector2.from_angle(angle) * (ALTAR_PLAZA_RADIUS - 17.0)
		var stone: MeshInstance3D = add_prop(grove_3d, box_mesh, ground_point(point, 0.07), Vector3(0.66, 0.14, 0.20), Color("#8b8168"))
		stone.rotation.y = -angle - PI * 0.5
	_detail_harvest_altar()


func _detail_harvest_altar() -> void:
	_add_marker(grove_mounts, "HarvestAltar", ground_point(GroveMap.ALTAR, 0.02))
	_add_marker(grove_mounts, "HarvestAltarBowl", ground_point(GroveMap.ALTAR, 0.28))
	var stone: Color = Color("#71695c")
	var bronze: Color = Color("#998464")
	var basin: Color = Color("#4e3c4e")
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.10), Vector3(1.55, 0.16, 1.55), stone)
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.23), Vector3(0.83, 0.18, 0.83), stone)
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.36), Vector3(1.18, 0.16, 1.18), basin)
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.44), Vector3(1.28, 0.06, 1.28), bronze)
	add_prop(grove_3d, disc_mesh, ground_point(GroveMap.ALTAR, 0.474), Vector3(0.98, 0.015, 0.98), basin)

	for index: int in 8:
		var angle: float = PI * 0.125 + TAU * float(index) / 8.0
		var point: Vector2 = GroveMap.ALTAR + Vector2.from_angle(angle) * 91.0
		var width: float = 0.56 if index % 2 == 0 else 0.4
		var tile: MeshInstance3D = add_prop(grove_3d, box_mesh, ground_point(point, 0.039), Vector3(width, 0.015, 0.18), Color("#67675a"))
		tile.rotation.y = -angle - PI * 0.5


func _add_portal_approach() -> void:
	var direction: Vector2 = PORTAL_PATH_BEND.direction_to(GroveMap.PORTAL)
	var rim: Vector2 = direction.orthogonal()
	var path_length: float = PORTAL_PATH_BEND.distance_to(GroveMap.PORTAL)
	var paving: Color = Color("#657060")
	var moss: Color = Color("#495e51")
	for distance: float in [42.0, 79.0, 124.0]:
		var point: Vector2 = GroveMap.PORTAL - direction * distance
		var slab: MeshInstance3D = add_prop(grove_3d, box_mesh, ground_point(point, 0.019), Vector3(0.73, 0.025, 0.32), paving)
		slab.rotation.y = atan2(direction.x, direction.y)

	for side: float in [-1.0, 1.0]:
		var distance: float = path_length * (0.37 if side < 0.0 else 0.72)
		var edge: Vector2 = PORTAL_PATH_BEND + direction * distance + rim * side * 38.0
		add_prop(grove_3d, disc_mesh, ground_point(edge, 0.002), Vector3(0.72, 0.04, 0.48), moss)
		var stone: MeshInstance3D = add_prop(grove_3d, box_mesh, ground_point(edge + direction * 9.0, 0.05), Vector3(0.30, 0.12, 0.26), paving)
		stone.rotation.y = side * 0.48


func _add_trail(points: Array[Vector2], width: float, color: Color) -> void:
	var diameter: float = width * WORLD_SCALE
	for index: int in points.size() - 1:
		_add_path(points[index], points[index + 1], width, color)
		if index > 0:
			add_prop(grove_3d, disc_mesh, ground_point(points[index], -0.006), Vector3(diameter, 0.035, diameter), color)


func _add_path_inlays(start: Vector2, finish: Vector2, count: int, color: Color) -> void:
	var direction: Vector2 = start.direction_to(finish)
	var side: Vector2 = direction.orthogonal()
	var rotation: Basis = Basis(Vector3.UP, atan2(direction.x, direction.y))
	var tiles: Array[Transform3D] = []
	for index: int in count:
		var progress: float = float(index + 1) / float(count + 1)
		var offset: float = -6.0 if index % 2 == 0 else 6.0
		var point: Vector2 = start.lerp(finish, progress) + side * offset
		var dimensions: Vector3 = Vector3(0.59 + 0.07 * float(index % 3), 0.026, 0.22)
		tiles.append(Transform3D(rotation.scaled_local(dimensions), ground_point(point, 0.013)))
	_add_instances(box_mesh, tiles, color)


func _add_path_gradient(start: Vector2, finish: Vector2, width: float, from_color: Color, to_color: Color) -> void:
	var side: Vector2 = start.direction_to(finish).orthogonal() * width * 0.5
	var corners: Array[Vector2] = [start - side, start + side, finish + side, finish - side]
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in [0, 1, 2, 0, 2, 3]:
		surface.set_color(from_color if index < 2 else to_color)
		surface.set_normal(Vector3.UP)
		surface.add_vertex(ground_point(corners[index], 0.012))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.85
	var strip: MeshInstance3D = add_prop(grove_3d, surface.commit(), Vector3.ZERO, Vector3.ONE, Color.WHITE)
	strip.material_override = material


func _add_path(start: Vector2, finish: Vector2, width: float, color: Color) -> void:
	var direction: Vector2 = finish - start
	var floor_position: Vector3 = ground_point(start.lerp(finish, 0.5), -0.006)
	var dimensions: Vector3 = Vector3(width * WORLD_SCALE, 0.035, direction.length() * WORLD_SCALE)
	var strip: MeshInstance3D = add_prop(grove_3d, box_mesh, floor_position, dimensions, color)
	strip.rotation.y = atan2(direction.x, direction.y)


func _add_altar_spawn_markers() -> void:
	var markers: Node3D = Node3D.new()
	markers.name = "AltarSpawnPoints"
	grove_3d.add_child(markers)
	_add_spawn_markers(markers, "Shooter", GroveMap.ALTAR_SHOOTER_SPAWNS)
	_add_spawn_markers(markers, "Crawler", GroveMap.ALTAR_CRAWLER_SPAWNS)


func _add_spawn_markers(parent: Node3D, prefix: String, points: Array[Vector2]) -> void:
	for index: int in points.size():
		_add_marker(parent, "%s%d" % [prefix, index + 1], ground_point(points[index]))


func _add_marker(parent: Node3D, marker_name: String, position_3d: Vector3) -> Marker3D:
	var marker: Marker3D = Marker3D.new()
	marker.name = marker_name
	marker.position = position_3d
	parent.add_child(marker)
	return marker


func update_stage(in_throne: bool, portal_open: bool, pillar_health: Array[int], thorns_visible: bool, thorns_active: bool) -> void:
	grove_3d.visible = not in_throne
	throne_3d.visible = in_throne
	portal_light.visible = portal_open
	portal_ring.visible = portal_open
	if not in_throne:
		return
	for index: int in pillar_visuals.size():
		var pillar: Node3D = pillar_visuals[index]
		for health: int in pillar.get_child_count():
			var state: Node3D = pillar.get_child(health) as Node3D
			state.visible = health == pillar_health[index]
	thorn_floor.visible = thorns_visible
	thorn_veins.visible = thorns_visible
	if thorns_visible:
		thorn_veins.material_override = material_for(THORNS_ACTIVE if thorns_active else THORNS_WARNING)


func _make_scenery() -> void:
	var scenery_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	scenery_rng.seed = 731
	var bounds: Rect2 = GroveMap.BOUNDS
	var foliage: Array[Color] = [Color("#40534a"), Color("#485f53"), Color("#3c514a")]
	var bark: Color = Color("#4c4540")
	var undergrowth: Color = Color("#3c5147")
	for side: float in [-1.0, 1.0]:
		for column: int in 10:
			var spot: Vector2 = Vector2(bounds.position.x + 114.0 + float(column) * 247.0, bounds.get_center().y + side * 623.0)
			spot += Vector2(scenery_rng.randf_range(-27.0, 27.0), scenery_rng.randf_range(-26.0, 22.0))
			if spot.x > GroveMap.CHANNEL.position.x - 76.0 and spot.x < GroveMap.CHANNEL.end.x + 76.0:
				continue
			_add_tree_group(spot, side, foliage[column % foliage.size()], bark, undergrowth)
		for row: int in 5:
			var spot: Vector2 = Vector2(bounds.get_center().x + side * 1140.0, bounds.position.y + 205.0 + float(row) * 231.0)
			spot.x += scenery_rng.randf_range(-26.0, 26.0)
			_add_tree_group(spot, -side, foliage[row % foliage.size()], bark, undergrowth)


func _add_tree_group(point: Vector2, side: float, foliage: Color, bark: Color, undergrowth: Color) -> void:
	add_prop(grove_3d, disc_mesh, ground_point(point, -0.019), Vector3(2.7, 0.025, 2.2), undergrowth)
	for index: int in 2:
		var offset: Vector2 = Vector2(-29.0, 8.0) if index == 0 else Vector2(26.0, -21.0)
		var base: Vector2 = point + offset * Vector2(1.0, side)
		var height: float = 1.28 if index == 0 else 0.91
		var crown: Vector3 = ground_point(base + offset * 0.12, height)
		_add_beam(branch_mesh, ground_point(base), crown, 0.25, bark)
		var tree_top: MeshInstance3D = add_prop(grove_3d, gem_mesh, crown + Vector3(0.0, 0.16, 0.0), Vector3(0.9, height, 0.83), foliage)
		tree_top.rotation.y = side * (0.5 + float(index))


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
