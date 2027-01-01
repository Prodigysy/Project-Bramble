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
const GROVE_OAK: PackedScene = preload("res://art/environment/grove/forest/tree_oak_dark.glb")
const GROVE_TREE: PackedScene = preload("res://art/environment/grove/forest/tree_detailed_dark.glb")
const OLD_STUMP: PackedScene = preload("res://art/environment/grove/forest/stump_old.glb")
const MOSSY_ROCK: PackedScene = preload("res://art/environment/grove/forest/rock_largeA.glb")
const GLASS_LANTERN: PackedScene = preload("res://art/environment/grove/greenhouse/lantern-glass.glb")
const GROVE_MAP_SCENE: PackedScene = preload("res://art/environment/grove/scenes/bramble-grove-v2.glb")
const SPLIT_TRUNK: PackedScene = preload("res://art/environment/grove/roots/roots-split-stump.glb")
const ROOT_FORK: PackedScene = preload("res://art/environment/grove/roots/roots-fork.glb")
const SPORE_CLUSTER: PackedScene = preload("res://art/environment/grove/spore-garden/spore-plum-cap.glb")
const MYCELIUM_LOG: PackedScene = preload("res://art/environment/grove/spore-garden/spore-mycelium-log.glb")
const GREENHOUSE_RIB: PackedScene = preload("res://art/environment/grove/greenhouse/greenhouse-rib.glb")
const GREENHOUSE_PIER: PackedScene = preload("res://art/environment/grove/greenhouse/greenhouse-pier.glb")
const PLANTER: PackedScene = preload("res://art/environment/grove/greenhouse/greenhouse-planter.glb")
const STONE_ALTAR: PackedScene = preload("res://art/environment/grove/altar/harvest-altar.glb")
const ALTAR_RING: PackedScene = preload("res://art/environment/grove/altar/harvest-ring.glb")
const ARCADE_BAY: PackedScene = preload("res://art/environment/throne/architecture/arcade-bay.glb")
const THRONE_HALL: PackedScene = preload("res://art/environment/throne/scenes/throne-hall.glb")
const GroveCaptureVisuals = preload("res://game/grove_capture_visuals.gd")
const GroveTerrain = preload("res://game/grove_terrain.gd")
const StaticProps = preload("res://game/static_props.gd")
const GroveBatches = preload("res://game/grove_batches.gd")
const GroveWaylights = preload("res://game/grove_waylights.gd")
const ThroneCourt = preload("res://game/throne_court.gd")
const GroveTrees = preload("res://game/grove_trees.gd")
const ROOT_BARREL: PackedScene = preload("res://art/environment/grove/roots/barrel-body.glb")
const ROOT_LID: PackedScene = preload("res://art/environment/grove/roots/barrel-plain-lid.glb")
const ASCENSION_SEAL: PackedScene = preload("res://art/environment/grove/roots/ascension-seal.glb")
const ROYAL_DAIS = preload("res://art/environment/throne/architecture/royal_dais.glb")
const BRIAR_THRONE = preload("res://art/environment/throne/architecture/briar_throne.glb")
const ROSE_WINDOW = preload("res://art/environment/throne/architecture/rose_window.glb")
const BRIAR_STANDARD = preload("res://art/environment/throne/decoration/briar_standard.glb")
const SLATE_CANDLES = preload("res://art/environment/throne/decoration/slate_candles.glb")
const PILLAR_STATES: Array[PackedScene] = [
	preload("res://art/environment/throne/cover/pillar_0.glb"),
	preload("res://art/environment/throne/cover/pillar_1.glb"),
	preload("res://art/environment/throne/cover/pillar_2.glb"),
	preload("res://art/environment/throne/cover/pillar_3.glb"),
]
const THRONE_CIRCLE_SEGMENTS: int = 96
const THRONE_STONE: Color = Color("#414650")
const THRONE_BRONZE: Color = Color("#75634e")
const WRATH: Shader = preload("res://game/sylvaria_wrath.gdshader")
const PORTAL_SHADER: Shader = preload("res://game/models/props/portal_field-v2.gdshader")
const PORTAL_ARCH_PATH: String = "res://game/models/props/portal-arch-v2.glb"
const PORTAL_FIELD_PATH: String = "res://game/models/props/portal_field-v2.tscn"
const PORTAL_FIELD_MESH_PATH: String = "res://game/models/props/portal_field-v2.glb"

static var portal_arch_scene: PackedScene
static var portal_field_scene: PackedScene

var trunk_circles: Array[Vector3] = []
var grove_walls: Array[Rect2] = GroveMap.river_obstacles()
var grove_terrain: GroveTerrain
var capture_visuals: GroveCaptureVisuals
var greenhouse_floor_height: float = 0.02
var greenhouse_floor: Rect2
var barrel_models: Dictionary[Vector2, Node3D] = {}
var root_models: Dictionary[Vector2, Node3D] = {}
var grove_river: AnimationPlayer
var grove_trees: GroveTrees
var box_mesh: BoxMesh = BoxMesh.new()
var disc_mesh: CylinderMesh = CylinderMesh.new()
var gem_mesh: PrismMesh = PrismMesh.new()
var branch_mesh: CylinderMesh = CylinderMesh.new()
var grove_3d: Node3D = Node3D.new()
var throne_3d: Node3D = Node3D.new()
var grove_mounts: Node3D = Node3D.new()
var throne_mounts: Node3D = Node3D.new()
var materials: Dictionary[Color, StandardMaterial3D] = {}
var pillar_visuals: Array[Node3D] = []
var thorn_floor: MeshInstance3D
var thorn_veins: MeshInstance3D
var wrath_floor_material: ShaderMaterial
var wrath_thorn_material: ShaderMaterial
var throne_portal: Node3D
var throne_portal_material: ShaderMaterial
var throne_portal_light: OmniLight3D
var portal_light: Node3D
var grove_portal_frame: Node3D
var world_environment: WorldEnvironment
var world_key: DirectionalLight3D
var throne_lighting: bool = false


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

	var lighting: WorldEnvironment = WorldEnvironment.new()
	world_environment = lighting
	lighting.environment = Environment.new()
	lighting.environment.background_mode = Environment.BG_COLOR
	lighting.environment.background_color = Color("#121822")
	lighting.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.environment.ambient_light_color = Color("#a8bcd4")
	lighting.environment.ambient_light_energy = 0.58
	add_child(lighting)
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	world_key = key_light
	key_light.rotation_degrees = Vector3(-53.0, -40.0, 0.0)
	key_light.light_color = Color("#c3dbf2")
	key_light.light_energy = 0.92
	key_light.shadow_enabled = true
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key_light.directional_shadow_max_distance = 31.0
	add_child(key_light)

	if not _build_imported_grove():
		_build_procedural_grove()
		_setup_capture_visuals(null, null, [])
	_add_altar_spawn_markers()
	GroveWaylights.new().dress(grove_3d, greenhouse_floor_height)

	_build_throne(arena_center, arena_radius, safe_radius, pillars, throne_seat)


func _build_imported_grove() -> bool:
	var map_model: Node3D = GROVE_MAP_SCENE.instantiate() as Node3D
	grove_3d.add_child(map_model)
	var spawn_marker: Node3D = map_model.find_child("Player_Spawn", true, false) as Node3D
	var frame: Node3D = map_model.find_child("East_Throne_Portal", true, false) as Node3D
	portal_light = map_model.find_child("portal_field-v2*", true, false) as Node3D
	if portal_light == null:
		portal_light = map_model.find_child("portal_field_v2*", true, false) as Node3D
	if spawn_marker == null or frame == null or portal_light == null:
		map_model.free()
		return false
	map_model.global_position += ground_point(GroveMap.SPAWN) - spawn_marker.global_position
	frame.rotation_degrees.y = -25.0
	_register_grove_portal(frame, 0.94, 0.16, 0.37)
	var portal_plinth: Node3D = frame.find_child("Violet portal plinth*", true, false) as Node3D
	if portal_plinth != null:
		portal_plinth.hide()
	if portal_field_scene == null and ResourceLoader.exists(PORTAL_FIELD_MESH_PATH, "PackedScene"):
		portal_field_scene = load(PORTAL_FIELD_PATH) as PackedScene
	if portal_field_scene != null:
		var animated_field: Node3D = portal_field_scene.instantiate() as Node3D
		animated_field.transform = portal_light.transform
		portal_light.get_parent().add_child(animated_field)
		portal_light.free()
		portal_light = animated_field
	portal_light.hide()
	var seal_preview: Node3D = map_model.find_child("Ascension_Seal_Preview", true, false) as Node3D
	if seal_preview != null:
		seal_preview.hide()
	for index: int in GroveMap.BARRELS.size():
		var barrel: Node3D = map_model.find_child("Barrel_%02d" % (index + 1), true, false) as Node3D
		if barrel != null:
			barrel_models[GroveMap.BARRELS[index]] = barrel
	grove_trees = GroveTrees.new()
	grove_3d.add_child(grove_trees)
	trunk_circles.append_array(grove_trees.replace_trees(
		map_model,
		ground_point(GroveMap.NESTS[GroveEncounters.District.ROOTS].position),
		ground_point(GroveMap.NESTS[GroveEncounters.District.GARDEN].position),
		WORLD_SCALE,
	))
	_setup_grove_landmarks(map_model)
	for barrel: Node3D in barrel_models.values():
		StaticProps.combine(barrel, barrel.find_children("Wet wood*", "MeshInstance3D", true, false))
	var terrain: GroveTerrain = GroveTerrain.new()
	grove_terrain = terrain
	grove_3d.add_child(terrain)
	var crossings: Array[Rect2] = []
	for bridge: Rect2 in GroveMap.BRIDGES:
		crossings.append(Rect2(bridge.position * WORLD_SCALE, bridge.size * WORLD_SCALE))
	terrain.setup(map_model, GroveMap.ALTAR * WORLD_SCALE, GroveMap.NESTS[GroveEncounters.District.GARDEN].position * WORLD_SCALE, GroveMap.PORTAL * WORLD_SCALE,
		GroveMap.NESTS[GroveEncounters.District.ROOTS].position * WORLD_SCALE,
		Rect2(GroveMap.CHANNEL.position * WORLD_SCALE, GroveMap.CHANNEL.size * WORLD_SCALE).grow(0.16), [
		Rect2(GroveMap.ALTAR * WORLD_SCALE - Vector2.ONE * 2.45, Vector2.ONE * 4.9),
		Rect2(GroveMap.NESTS[GroveEncounters.District.GREENHOUSE].position * WORLD_SCALE - Vector2(4.3, 3.9), Vector2(8.65, 6.5)),
		Rect2(GroveMap.NESTS[GroveEncounters.District.GARDEN].position * WORLD_SCALE - Vector2(3.9, 3.4), Vector2(8.4, 7.7)),
	], crossings)
	var water: MeshInstance3D = map_model.find_child("River water surface*", true, false) as MeshInstance3D
	if water != null:
		var bounds: AABB = water.global_transform * water.get_aabb()
		var surface: ShaderMaterial = ShaderMaterial.new()
		surface.shader = preload("res://game/grove_river.gdshader")
		surface.set_shader_parameter("banks", Vector2(bounds.position.x, bounds.end.x))
		water.material_override = surface
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var timber: ShaderMaterial = ShaderMaterial.new()
	timber.shader = preload("res://game/waterworks_masonry.gdshader")
	timber.set_shader_parameter("tint", Color("#766456"))
	timber.set_shader_parameter("timber", true)
	for node: Node in map_model.find_children("Deck planks*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = timber
	var bank: ShaderMaterial = ShaderMaterial.new()
	bank.shader = timber.shader
	bank.set_shader_parameter("tint", Color("#566355"))
	bank.set_shader_parameter("bank", true)
	for node: Node in map_model.find_children("Wet bank edge*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = bank
	for pattern: String in ["Current_Streak*", "Bank_Eddy*"]:
		for ripple: MeshInstance3D in map_model.find_children(pattern, "MeshInstance3D", true, false):
			ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grove_river = map_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if grove_river != null and grove_river.has_animation("river_flow"):
		grove_river.get_animation("river_flow").loop_mode = Animation.LOOP_LINEAR
		grove_river.play("river_flow")
	GroveBatches.bake(map_model)
	StaticProps.combine(map_model, map_model.find_children("Grove detail*", "MeshInstance3D", true, false), 6.0, true)
	return true


func _register_trunk(trunk: Node3D, radius: float) -> void:
	var pivot: Vector3 = trunk.global_position / WORLD_SCALE
	var width: float = trunk.global_basis.x.length()
	trunk_circles.append(Vector3(pivot.x, pivot.z, radius * width / WORLD_SCALE))


func _replace_sculpture(anchor: Node3D, geometry: Mesh, label: String) -> MeshInstance3D:
	for child: Node in anchor.get_children():
		if child is Node3D:
			(child as Node3D).hide()
	var sculpture: MeshInstance3D = MeshInstance3D.new()
	sculpture.name = label
	sculpture.mesh = geometry
	anchor.add_child(sculpture)
	return sculpture


func _install_grove_sculptures(model: Node3D) -> void:
	var stump: Node3D = model.find_child("roots-split-stump", true, false) as Node3D
	if stump != null:
		var trunk: MeshInstance3D = _replace_sculpture(stump, preload("res://art/environment/grove/roots/hollow-stump.res"), "Hollow stump")
		trunk.rotation.y = -stump.rotation.y
		trunk.scale.y = 1.35
		_register_trunk(trunk, 0.77)
		var branches: Array[Vector2] = [
			Vector2(-1.7, 0.84), Vector2(1.56, -0.6), Vector2(1.92, 0.98),
			Vector2(-0.94, -1.28), Vector2(-0.6, 0.84), Vector2(0.76, -1.64),
			Vector2(-0.22, -1.65), Vector2(-1.84, -0.24), Vector2(1.32, 1.52),
		]
		for branch: Vector2 in branches:
			for reach: float in [0.54, 0.81]:
				var foot: Vector3 = trunk.to_global(Vector3(branch.x, 0.0, branch.y) * reach)
				trunk_circles.append(Vector3(foot.x, foot.z, 0.39 - reach * 0.28) / WORLD_SCALE)
		for fork: Node in model.find_children("roots-fork*", "Node3D", true, false):
			(fork as Node3D).hide()
	for shelf: Node in model.find_children("spore-shelf-fan*", "Node3D", true, false):
		(shelf as Node3D).hide()
	var colonies: Array[Mesh] = [
		preload("res://art/environment/grove/spore-garden/plum-0.res"),
		preload("res://art/environment/grove/spore-garden/plum-1.res"),
		preload("res://art/environment/grove/spore-garden/plum-2.res"),
	]
	var index: int = 0
	for node: Node in model.find_children("spore-plum-cap*", "Node3D", true, false):
		var anchor: Node3D = node as Node3D
		var colony: MeshInstance3D = _replace_sculpture(anchor, colonies[index % colonies.size()], "Fluted colony")
		colony.rotation.y = -anchor.rotation.y + sin(float(index) * 2.4) * 0.58
		index += 1
	var parts: Dictionary[String, Mesh] = {
		"*Bridge_Section_*": preload("res://art/environment/grove/roots/bridge-deck.res"),
		"North_Stone_Bollard*": preload("res://art/environment/grove/greenhouse/buttress.res"),
		"Side_rib_*": preload("res://art/environment/grove/greenhouse/tracery.res"),
		"greenhouse-pier*": preload("res://art/environment/grove/greenhouse/buttress.res"),
		"greenhouse-planter*": preload("res://art/environment/grove/greenhouse/planter.res"),
		"greenhouse-rib*": preload("res://art/environment/grove/greenhouse/tracery.res"),
		"greenhouse-lantern*": preload("res://art/environment/grove/greenhouse/lantern-cage.res"),
	}
	for pattern: String in parts:
		for node: Node in model.find_children(pattern, "Node3D", true, false):
			var anchor: Node3D = node as Node3D
			var sculpture: MeshInstance3D = _replace_sculpture(anchor, parts[pattern], "Grove detail")
			if pattern == "North_Stone_Bollard*":
				sculpture.scale = Vector3(0.73, 0.53, 0.73)
			elif pattern == "Side_rib_*":
				sculpture.position.y = 0.38
				sculpture.scale.y = 0.65
			elif pattern == "greenhouse-rib*":
				sculpture.position.y = 0.37
			elif pattern == "greenhouse-lantern*":
				sculpture.position.z = 0.36
				var glass: MeshInstance3D = MeshInstance3D.new()
				glass.mesh = preload("res://art/environment/grove/greenhouse/lantern-glass.res")
				sculpture.add_child(glass)


func _setup_grove_landmarks(map_model: Node3D) -> void:
	var ring: Node3D = map_model.find_child("harvest-ring", true, false) as Node3D
	var altar: Node3D = map_model.find_child("harvest-altar", true, false) as Node3D
	var bowl: Node3D
	if altar != null:
		bowl = altar.find_child("Bowl*", true, false) as Node3D
		_register_trunk(altar, 0.57)
	var caps: Array[MeshInstance3D] = []
	for pattern: String in ["Raised mushroom bed*", "Dark slate spore clearing*"]:
		for node: Node in map_model.find_children(pattern, "Node3D", true, false):
			(node as Node3D).hide()
	for pattern: String in ["spore-plum-cap*", "spore-shelf-fan*", "spore-pale-bells*"]:
		for node: Node in map_model.find_children(pattern, "Node3D", true, false):
			(node as Node3D).position.y -= 0.09
	var paving: ShaderMaterial = ShaderMaterial.new()
	paving.shader = preload("res://game/grove_stone.gdshader")
	paving.set_shader_parameter("rock", preload("res://art/environment/refuge/canal-bank-schist.png"))
	paving.set_shader_parameter("slabs", preload("res://art/environment/waterworks/materials/floodplain-stone.png"))
	paving.set_shader_parameter("tint", Color("#333b41"))
	var rubble: ShaderMaterial = paving.duplicate() as ShaderMaterial
	rubble.set_shader_parameter("tint", Color("#353832"))
	for pattern: String in ["Rough stone*", "Stone*", "Greenhouse platform*", "Raised edge*", "Foot*", "Upper plinth*"]:
		for item: Node in map_model.find_children(pattern, "MeshInstance3D", true, false):
			(item as MeshInstance3D).material_override = rubble
	var wood: ShaderMaterial = paving.duplicate() as ShaderMaterial
	wood.set_shader_parameter("tint", Color("#43352d"))
	wood.set_shader_parameter("wood", true)
	for pattern: String in ["Wet braided root*", "Split heartwood*", "Wet wood*"]:
		for item: Node in map_model.find_children(pattern, "MeshInstance3D", true, false):
			(item as MeshInstance3D).material_override = wood
	if bowl != null:
		var bronze: MeshInstance3D = bowl.find_child("Bronze bowl*", true, false) as MeshInstance3D
		if bronze != null:
			var metal: ShaderMaterial = ShaderMaterial.new()
			metal.shader = preload("res://game/harvest_bronze.gdshader")
			metal.set_shader_parameter(&"flecks", preload("res://art/environment/refuge/canal-bank-schist.png"))
			bronze.material_override = metal
			var rim: MeshInstance3D = MeshInstance3D.new()
			rim.mesh = preload("res://art/environment/grove/altar/harvest-rim.res")
			var trim: ShaderMaterial = ShaderMaterial.new()
			trim.shader = preload("res://game/burnished_trim.gdshader")
			rim.material_override = trim
			bowl.add_child(rim)
	if ring != null:
		var slate: ShaderMaterial = paving.duplicate() as ShaderMaterial
		slate.set_shader_parameter("tint", Color("#484037"))
		for node: Node in ring.find_children("Slate*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_override = slate
	for node: Node in map_model.find_children("Cool paving*", "MeshInstance3D", true, false):
		var tile: MeshInstance3D = node as MeshInstance3D
		tile.material_override = paving
		var bounds: AABB = tile.global_transform * tile.get_aabb()
		greenhouse_floor_height = maxf(greenhouse_floor_height, bounds.end.y)
		var floor_tile: Rect2 = Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		greenhouse_floor = greenhouse_floor.merge(floor_tile) if greenhouse_floor.has_area() else floor_tile
	_tint_grove_meshes(map_model, "Sedge*", Color("#363d25"), 0.91)
	_tint_grove_meshes(map_model, "Briar foliage*", Color("#492937"), 0.95)
	_install_grove_sculptures(map_model)
	for node: Node in map_model.find_children("spore-plum-cap*", "Node3D", true, false):
		var mushroom: Node3D = node as Node3D
		_register_trunk(mushroom, 0.27)
		caps.append(mushroom.get_node("Fluted colony") as MeshInstance3D)
	for node: Node in map_model.find_children("greenhouse-pier*", "Node3D", true, false):
		_register_trunk(node as Node3D, 0.26)
	for node: Node in map_model.find_children("greenhouse-lantern*", "Node3D", true, false):
		var lantern: Node3D = node as Node3D
		_register_trunk(lantern, 0.18)
		var glow: OmniLight3D = OmniLight3D.new()
		glow.position = Vector3(0.0, 0.27, 0.58)
		glow.light_color = Color("#ffc17d")
		glow.light_energy = 2.15
		glow.omni_range = 3.1
		lantern.add_child(glow)
	for node: Node in map_model.find_children("*Bollard*", "Node3D", true, false):
		_register_trunk(node as Node3D, 0.18)
	for node: Node in map_model.find_children("South timber post*", "Node3D", true, false):
		_register_trunk(node as Node3D, 0.17)
	for node: Node in map_model.find_children("greenhouse-planter*", "Node3D", true, false):
		_register_grove_wall(node as Node3D, Vector2(0.58, 0.23))
	for node: Node in map_model.find_children("spore-mycelium-log*", "Node3D", true, false):
		var log_model: Node3D = node as Node3D
		for offset: float in [-0.62, 0.0, 0.62]:
			var spot: Vector3 = log_model.to_global(Vector3(offset, 0, 0)) / WORLD_SCALE
			trunk_circles.append(Vector3(spot.x, spot.z, 0.30 / WORLD_SCALE))
	var greenhouse: Vector2 = GroveMap.NESTS[GroveEncounters.District.GREENHOUSE].position
	for side: float in [-1.0, 1.0]:
		var edge: Vector2 = greenhouse + Vector2(180.0 * side, -37.0)
		grove_walls.append(Rect2(edge - Vector2(9.0, 87.0), Vector2(18.0, 174.0)))
		var back: Vector2 = greenhouse + Vector2(121.0 * side, -177.0)
		grove_walls.append(Rect2(back - Vector2(66.0, 9.0), Vector2(132.0, 18.0)))
	_setup_capture_visuals(ring, bowl, caps)
	for point: Vector2 in GroveEncounters.ROOT_NODES:
		var barrel: Node3D = _add_throne_model(ROOT_BARREL, grove_3d, ground_point(point))
		barrel.scale = Vector3.ONE * 1.36
		_add_throne_model(ROOT_LID, barrel, Vector3.UP * 0.59)
		var seal: Node3D = _add_throne_model(ASCENSION_SEAL, barrel, Vector3.UP * 0.64)
		seal.scale = Vector3.ONE * 1.32
		barrel.hide()
		root_models[point] = barrel


func _setup_capture_visuals(ring: Node3D, bowl: Node3D, caps: Array[MeshInstance3D]) -> void:
	capture_visuals = GroveCaptureVisuals.new()
	grove_3d.add_child(capture_visuals)
	capture_visuals.setup(ring, bowl, caps, ground_point(GroveMap.NESTS[GroveEncounters.District.GARDEN].position))


func _tint_grove_meshes(map_model: Node3D, pattern: String, tint: Color, strength: float) -> void:
	var palette: Dictionary[Material, StandardMaterial3D] = {}
	for item: Node in map_model.find_children(pattern, "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = item as MeshInstance3D
		for index: int in mesh.mesh.get_surface_count():
			var source: StandardMaterial3D = mesh.get_active_material(index) as StandardMaterial3D
			if source == null:
				continue
			if not palette.has(source):
				var grade: StandardMaterial3D = source.duplicate() as StandardMaterial3D
				grade.albedo_color = grade.albedo_color.lerp(tint, strength)
				palette[source] = grade
			mesh.set_surface_override_material(index, palette[source])


func _register_grove_wall(node: Node3D, half_size: Vector2) -> void:
	var center: Vector3 = node.global_position / WORLD_SCALE
	var basis: Basis = node.global_basis
	var extent: Vector2 = (Vector2(basis.x.x, basis.x.z).abs() * half_size.x
		+ Vector2(basis.z.x, basis.z.z).abs() * half_size.y) / WORLD_SCALE
	grove_walls.append(Rect2(Vector2(center.x, center.z) - extent, extent * 2.0))


func _build_procedural_grove() -> void:
	_ground_box(grove_3d, GroveMap.BOUNDS, -0.22, 0.4, Color("#344740"))
	var roots: Vector2 = GroveMap.NESTS[GroveEncounters.District.ROOTS].position
	_build_channel(roots)
	_build_roots(roots)
	_build_greenhouse(GroveMap.NESTS[GroveEncounters.District.GREENHOUSE].position)
	_build_spore_garden(GroveMap.NESTS[GroveEncounters.District.GARDEN].position)
	_build_altar_plaza()
	_build_portal()
	_add_portal_approach()
	_make_scenery()


func _build_portal() -> void:
	var mount: Marker3D = _add_marker(grove_mounts, "PortalFrame", ground_point(GroveMap.PORTAL, -0.02))
	if ResourceLoader.exists(PORTAL_ARCH_PATH, "PackedScene") and ResourceLoader.exists(PORTAL_FIELD_MESH_PATH, "PackedScene"):
		if portal_arch_scene == null:
			portal_arch_scene = load(PORTAL_ARCH_PATH) as PackedScene
		if portal_field_scene == null:
			portal_field_scene = load(PORTAL_FIELD_PATH) as PackedScene
		if portal_arch_scene != null and portal_field_scene != null:
			var assembly: Node3D = Node3D.new()
			assembly.name = "PortalModel"
			assembly.rotation_degrees.y = -25.0
			assembly.scale = Vector3.ONE * 0.8
			mount.add_child(assembly)
			assembly.add_child(portal_arch_scene.instantiate())
			portal_light = portal_field_scene.instantiate() as Node3D
			portal_light.hide()
			assembly.add_child(portal_light)
			_register_grove_portal(assembly, 0.94, 0.16, 0.37)
			return

	_register_grove_portal(mount, 0.52, 0.11, 0.16)
	for side: float in [-1.0, 1.0]:
		add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL + Vector2(side * 26.0, 0.0), 1.0), Vector3(0.24, 2.0, 0.44), Color("#58556f"))
	portal_light = add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL, 0.93), Vector3(0.80, 1.6, 0.13), Color("#a379da"))
	portal_light.hide()
	add_prop(grove_3d, box_mesh, ground_point(GroveMap.PORTAL, 0.03), Vector3(1.5, 0.10, 0.88), Color("#74637a"))


func _register_grove_portal(frame: Node3D, post_x: float, post_depth: float, post_radius: float) -> void:
	grove_portal_frame = frame
	var radius: float = post_radius * frame.global_basis.x.length() / WORLD_SCALE
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var spot: Vector3 = frame.to_global(Vector3(side * post_x, 0.0, end * post_depth)) / WORLD_SCALE
			trunk_circles.append(Vector3(spot.x, spot.z, radius))


func inside_grove_portal(point: Vector2) -> bool:
	var local_point: Vector3 = grove_portal_frame.to_local(ground_point(point))
	return absf(local_point.x) < 0.30 and absf(local_point.z) < 0.62


func _build_throne(center: Vector2, radius: float, safe_radius: float, pillars: Array[Vector2], throne_seat: Vector2) -> void:
	var hall: Node3D = THRONE_HALL.instantiate() as Node3D
	hall.position = ground_point(center)
	throne_3d.add_child(hall)
	var static_cover: Node3D = hall.find_child("Four_Cover_Mounts", true, false) as Node3D
	if static_cover != null:
		static_cover.hide()
		_finish_imported_hall(hall, center)
		throne_portal = hall.find_child("Portal_Field", true, false) as Node3D
	else:
		hall.free()
		_build_procedural_throne(center, radius, pillars, throne_seat)
	_build_throne_exit(center, radius)
	_build_conservatory(center, radius, hall if static_cover != null else null)
	for index: int in pillars.size():
		var point: Vector2 = pillars[index]
		var mount: Marker3D = _add_marker(throne_mounts, "Pillar%d" % (index + 1), ground_point(point, -0.021))
		_build_throne_pillar(mount, center.direction_to(point))
	if static_cover != null:
		var court: ThroneCourt = ThroneCourt.new()
		court.position = ground_point(center)
		throne_3d.add_child(court)
		court.dress(hall, pillar_visuals)
	_build_thorn_floor(center, safe_radius, radius)


func _build_procedural_throne(center: Vector2, radius: float, pillars: Array[Vector2], throne_seat: Vector2) -> void:
	var floor_mesh: CylinderMesh = CylinderMesh.new()
	floor_mesh.top_radius = 0.5
	floor_mesh.bottom_radius = 0.5
	floor_mesh.height = 1.0
	floor_mesh.radial_segments = THRONE_CIRCLE_SEGMENTS
	var diameter: float = radius * WORLD_SCALE * 2.0
	var pavement: MeshInstance3D = add_prop(throne_3d, floor_mesh, ground_point(center, -0.19), Vector3(diameter, 0.34, diameter), Color("#28262b"))
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = preload("res://game/throne_stone.gdshader")
	pavement.material_override = stone
	_add_throne_band(center, radius - 11.0, radius, 0.025, THRONE_STONE)
	_add_throne_band(center, radius - 7.0, radius - 5.0, 0.027, Color("#5a514a"))
	_detail_throne_floor(center, radius, pillars)
	_build_throne_perimeter(center, radius)
	_build_royal_dais(throne_seat)


func _build_conservatory(center: Vector2, radius: float, hall: Node3D) -> void:
	var imported_hall: bool = hall != null
	var plate: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(38.0, 22.0)
	var painted: StandardMaterial3D = StandardMaterial3D.new()
	painted.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	painted.albedo_texture = preload("res://art/environment/throne/backdrop/conservatory.webp")
	painted.albedo_color = Color("#d0bcca")
	quad.material = painted
	plate.mesh = quad
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.rotation_degrees.x = -44.0
	plate.position = ground_point(center + Vector2.UP * 150.0) - plate.basis.z * 22.0
	throne_3d.add_child(plate)
	if imported_hall:
		_open_gallery_bay(hall, "West_Bay_06")
		_open_gallery_bay(hall, "East_Bay_06")
	_build_throne_ground(center, radius, plate, quad.size, painted.albedo_texture, imported_hall)
	var sunlight: SpotLight3D = SpotLight3D.new()
	throne_3d.add_child(sunlight)
	sunlight.position = ground_point(center + Vector2(18, -415), 7.8)
	sunlight.look_at(ground_point(center + Vector2(0, -235)), Vector3.UP)
	sunlight.light_color = Color("#ff9d99")
	sunlight.light_energy = 3.32
	sunlight.spot_range = 22.0
	sunlight.spot_angle = 47.0
	sunlight.spot_attenuation = 0.8
	_add_candle_light(ground_point(center + Vector2(0, -422), 3.40), 5.2, 8.4)
	for side: float in [-1.0, 1.0]:
		if imported_hall:
			for degrees: float in [46.0, 81.0, 118.0, 150.0]:
				var angle: float = deg_to_rad(degrees) * side
				var rim: Vector2 = center + Vector2(sin(angle), -cos(angle)) * (radius - 15.0)
				_add_candle_light(ground_point(rim, 0.91), 2.32, 4.6)
		for i: int in (0 if imported_hall else 3):
			var angle: float = side * (0.50 + i * 0.30)
			var radial: Vector2 = Vector2(sin(angle), -cos(angle))
			var footing: Vector2 = center + radial * (radius + 86.0)
			var bay: Node3D = _add_throne_model(ARCADE_BAY, throne_3d, ground_point(footing, -0.28))
			bay.rotation.y = -angle
			bay.scale = Vector3.ONE * 1.25
			var support: MeshInstance3D = add_prop(throne_3d, box_mesh, ground_point(footing, -0.52), Vector3(3.2, 0.5, 1.28), Color("#424b40"))
			support.rotation.y = bay.rotation.y
		var root: Node3D = _add_throne_model(ROOT_FORK, throne_3d, ground_point(center + Vector2(side * 177.0, -radius - 85.0), 0.15))
		root.rotation_degrees = Vector3(0, side * 34, side * 48)
		root.scale = Vector3.ONE * 2.4


func _build_throne_ground(center: Vector2, radius: float, backdrop: Node3D, backdrop_size: Vector2, texture: Texture2D, imported_hall: bool) -> void:
	var ground: PlaneMesh = PlaneMesh.new()
	ground.size = Vector2.ONE * (radius * WORLD_SCALE * 2.0 + 10.0)
	var surface: ShaderMaterial = ShaderMaterial.new()
	surface.shader = preload("res://game/throne_ground.gdshader")
	surface.set_shader_parameter("conservatory", texture)
	surface.set_shader_parameter("backdrop_center", backdrop.global_position)
	surface.set_shader_parameter("backdrop_up", backdrop.global_basis.y)
	surface.set_shader_parameter("backdrop_size", backdrop_size)
	surface.set_shader_parameter("arena_radius", radius * WORLD_SCALE)
	var foundation: MeshInstance3D = MeshInstance3D.new()
	foundation.mesh = ground
	foundation.material_override = surface
	foundation.position = ground_point(center, -0.13 if imported_hall else -0.20)
	foundation.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	throne_3d.add_child(foundation)

	var entrance: Vector2 = center + Vector2.DOWN * radius
	for index: int in (0 if imported_hall else 4):
		var distance: float = float(index)
		var step: Vector2 = entrance + Vector2.DOWN * (16.0 + distance * 19.0)
		var color: Color = Color("#544944").lerp(Color("#3d4739"), distance / 3.0)
		add_prop(throne_3d, box_mesh, ground_point(step, -0.15 - distance * 0.035), Vector3(2.6 + distance * 0.16, 0.22, 0.44), color)
	for side: float in [-1.0, 1.0]:
		for index: int in (0 if imported_hall else 5):
			var angle: float = side * (0.25 + float(index) * 0.19)
			var radial: Vector2 = Vector2(sin(angle), cos(angle))
			var edge: Vector2 = center + radial * (radius + 18.0 + 29.0 * sin(float(index) * 6.8))
			var stone: MeshInstance3D = add_prop(throne_3d, box_mesh, ground_point(edge, -0.16), Vector3(0.46, 0.19, 0.39), Color("#535447"))
			stone.rotation.y = angle + float(index) * 0.21
		if imported_hall:
			continue
		var moss: Color = Color("#404633")
		var root_tip: Vector3 = ground_point(center + Vector2(side * 226.0, radius - 64.0), -0.13)
		var root_knee: Vector3 = ground_point(center + Vector2(side * 271.0, radius - 48.0), -0.06)
		var root_base: Vector3 = ground_point(center + Vector2(side * 343.0, radius + 16.0), -0.28)
		_add_beam(branch_mesh, root_base, root_knee, 0.37, moss, throne_3d)
		_add_beam(branch_mesh, root_knee, root_tip, 0.25, moss, throne_3d)
		for offset: Vector2 in [Vector2(318.0, -257.0), Vector2(405.0, -58.0), Vector2(332.0, 245.0)]:
			_add_candle_light(ground_point(center + Vector2(side * offset.x, offset.y), 0.85))


func _add_candle_light(at: Vector3, energy: float = 1.85, reach: float = 5.2) -> void:
	var candle: OmniLight3D = OmniLight3D.new()
	candle.position = at
	candle.light_color = Color("#ffc082")
	candle.light_energy = energy
	candle.omni_range = reach
	candle.omni_attenuation = 1.1
	throne_3d.add_child(candle)


func _finish_imported_hall(hall: Node3D, center: Vector2) -> void:
	var floor: Node3D = hall.find_child("Slate_Arena_Floor", true, false) as Node3D
	if floor != null:
		var marble: Dictionary[Color, ShaderMaterial] = {}
		for node: Node in floor.find_children("*", "MeshInstance3D", true, false):
			var tile: MeshInstance3D = node as MeshInstance3D
			if not String(tile.name).begins_with("Curved Slate Slab") and not String(tile.name).begins_with("Octagon Medallion"):
				continue
			for index: int in tile.mesh.get_surface_count():
				var stone: StandardMaterial3D = tile.get_active_material(index) as StandardMaterial3D
				if stone == null:
					continue
				var color: Color = stone.albedo_color
				if not marble.has(color):
					var surface: ShaderMaterial = ShaderMaterial.new()
					surface.shader = preload("res://game/throne_marble.gdshader")
					surface.set_shader_parameter("stone_color", color)
					surface.set_shader_parameter("slate", preload("res://art/environment/refuge/canal-bank-schist.png"))
					surface.set_shader_parameter("arena_center", center * WORLD_SCALE)
					marble[color] = surface
				tile.set_surface_override_material(index, marble[color])


func _open_gallery_bay(hall: Node3D, bay_name: String) -> void:
	var bay: Node3D = hall.find_child(bay_name, true, false) as Node3D
	if bay == null:
		return
	for pattern: String in ["Niche Backing Course*", "Recess", "Briar_Sweep*", "Briar_Leaf*", "Thorn*", "briar_standard*", "Balustrade*"]:
		for piece: Node in bay.find_children(pattern, "Node3D", false, false):
			(piece as Node3D).hide()
	var threshold: MeshInstance3D = add_prop(bay, box_mesh, Vector3(0, -0.07, 0), Vector3(1.48, 0.18, 1.65), Color("#5d5145"))
	threshold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
		_build_throne_arch(center + radial * (radius + 25.0), radial.orthogonal())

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
		var banner: Node3D = _add_throne_model(BRIAR_STANDARD, throne_3d, ground_point(cloth, 2.13))
		banner.rotation.y = -side * PI / 2.0
		banner.scale = Vector3.ONE * 1.30


func _build_royal_dais(point: Vector2) -> void:
	var dais: Marker3D = _add_marker(throne_mounts, "Dais", ground_point(point, -0.02))
	var throne: Marker3D = _add_marker(throne_mounts, "Throne", ground_point(point, 0.34))
	_add_throne_model(ROYAL_DAIS, dais)
	_add_throne_model(BRIAR_THRONE, throne)
	var window: Vector2 = point + Vector2.UP * 49.0
	_add_throne_model(ROSE_WINDOW, throne_mounts, ground_point(window, 0.31))
	for side: float in [-1.0, 1.0]:
		var wing: Vector2 = window + Vector2(side * 104.0, -3.0)
		var side_window: Node3D = _add_throne_model(ROSE_WINDOW, throne_mounts, ground_point(wing, 0.06))
		side_window.scale = Vector3.ONE * 0.76
		var banner: Vector2 = point + Vector2(side * 89.0, -31.0)
		_add_throne_model(BRIAR_STANDARD, throne_mounts, ground_point(banner, 1.98))
		var candles: Vector2 = point + Vector2(side * 68.0, 28.0)
		_add_throne_model(SLATE_CANDLES, throne_mounts, ground_point(candles, 0.31))


func _add_throne_model(scene: PackedScene, parent: Node3D, position_3d: Vector3 = Vector3.ZERO) -> Node3D:
	var model: Node3D = scene.instantiate() as Node3D
	model.position = position_3d
	parent.add_child(model)
	return model


func _build_throne_arch(point: Vector2, tangent: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var side_point: Vector2 = point + tangent * side * 41.0
		var footing: Vector3 = ground_point(side_point, -0.06)
		var shoulder: Vector3 = ground_point(side_point, 1.47)
		var bend: Vector3 = ground_point(point + tangent * side * 27.0, 2.20)
		var reach: float = 11.0 if side < 0.0 else 21.0
		var tip_height: float = 2.65 if side < 0.0 else 2.37
		var tip: Vector3 = ground_point(point + tangent * side * reach, tip_height)
		var trim_offset: Vector3 = ground_point(tangent.orthogonal() * 7.7)
		add_prop(throne_3d, disc_mesh, footing, Vector3(0.68, 0.18, 0.68), THRONE_STONE)
		_add_beam(box_mesh, footing, shoulder, 0.36, THRONE_STONE, throne_3d)
		_add_beam(box_mesh, shoulder, bend, 0.29, THRONE_STONE, throne_3d)
		_add_beam(box_mesh, bend, tip, 0.21, THRONE_STONE, throne_3d)
		_add_beam(box_mesh, shoulder + trim_offset, bend + trim_offset, 0.07, THRONE_BRONZE, throne_3d)
		var fragment: Vector2 = point + tangent * side * 27.0
		var glass: MeshInstance3D = add_prop(throne_3d, gem_mesh, ground_point(fragment, 0.49), Vector3(0.43, 1.18, 0.09), Color("#514959"))
		glass.rotation.y = -tangent.angle()
		glass.rotation.z = side * 0.17


func _build_throne_pillar(mount: Marker3D, outward: Vector2) -> void:
	pillar_visuals.append(mount)
	mount.rotation.y = atan2(outward.x, outward.y)
	for health: int in PILLAR_STATES.size():
		var state: Node3D = _add_throne_model(PILLAR_STATES[health], mount)
		state.visible = health == PILLAR_STATES.size() - 1


func _build_thorn_floor(center: Vector2, safe_radius: float, radius: float) -> void:
	thorn_floor = _add_throne_band(center, safe_radius, radius, 0.014, Color("#302932"))
	wrath_floor_material = ShaderMaterial.new()
	wrath_floor_material.shader = WRATH
	wrath_floor_material.set_shader_parameter("safe_radius", safe_radius * WORLD_SCALE)
	wrath_floor_material.set_shader_parameter("outer_radius", radius * WORLD_SCALE)
	thorn_floor.material_override = wrath_floor_material
	thorn_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wrath_thorn_material = wrath_floor_material.duplicate() as ShaderMaterial
	wrath_thorn_material.set_shader_parameter("thorns", true)
	var roots: SurfaceTool = SurfaceTool.new()
	roots.begin(Mesh.PRIMITIVE_TRIANGLES)
	roots.set_smooth_group(-1)
	for index: int in 62:
		var angle: float = float(index) * TAU / 62.0 + sin(float(index) * 9.43) * 0.036
		var direction: Vector2 = Vector2.from_angle(angle)
		var tangent: Vector2 = direction.orthogonal()
		var base: Vector2 = direction * (safe_radius + 8.0 + float(index % 5) * 5.6)
		var tip: Vector3 = ground_point(base - direction * (7.0 + float(index % 3) * 3.0) + tangent * (float(index % 4) - 1.5) * 4.0, 0.19 + float(index % 6) * 0.097)
		var footprint: PackedVector2Array = PackedVector2Array([base + tangent * 3.4, base - direction * 6.0, base - tangent * 3.4, base + direction * 4.7])
		for side: int in footprint.size():
			roots.set_color(Color(0.06, 0.0, 0.0))
			roots.add_vertex(ground_point(footprint[side]))
			roots.add_vertex(ground_point(footprint[(side + 1) % footprint.size()]))
			roots.set_color(Color(1.0, 0.0, 0.0))
			roots.add_vertex(tip)
	roots.generate_normals()
	thorn_veins = add_prop(throne_3d, roots.commit(), ground_point(center, 0.024), Vector3.ONE, Color.WHITE)
	thorn_veins.material_override = wrath_thorn_material
	thorn_veins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thorn_floor.hide()
	thorn_veins.hide()


func _build_throne_exit(center: Vector2, radius: float) -> void:
	var arch: Vector2 = center + Vector2.DOWN * (radius + 22.0)
	if throne_portal == null and ResourceLoader.exists(PORTAL_FIELD_MESH_PATH, "PackedScene"):
		var field: PackedScene = load(PORTAL_FIELD_MESH_PATH) as PackedScene
		throne_portal = _add_throne_model(field, throne_3d, ground_point(arch, -0.57))
	if throne_portal == null:
		return
	throne_portal_material = ShaderMaterial.new()
	throne_portal_material.shader = PORTAL_SHADER
	throne_portal_material.set_shader_parameter("flow_speed", 0.78)
	throne_portal_material.set_shader_parameter("energy_color", Color("#7d54aa"))
	for node: Node in throne_portal.find_children("*", "MeshInstance3D", true, false):
		var surface: MeshInstance3D = node as MeshInstance3D
		surface.material_override = throne_portal_material
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	throne_portal_light = OmniLight3D.new()
	throne_portal_light.position = ground_point(arch - Vector2.DOWN * 17.0, 0.86)
	throne_portal_light.light_color = Color("#b998ff")
	throne_portal_light.omni_range = 4.45
	throne_3d.add_child(throne_portal_light)
	throne_portal.hide()
	throne_portal_light.hide()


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
	_add_grove_model(SPLIT_TRUNK, stump, 1.8, -0.5)

	var spreads: Array[Vector2] = [Vector2(-85.0, 42.0), Vector2(78.0, -30.0), Vector2(96.0, 49.0), Vector2(-47.0, -64.0)]
	for offset: Vector2 in spreads:
		var joint: Vector3 = ground_point(stump + offset * 0.46, 0.16)
		_add_beam(branch_mesh, ground_point(stump, 0.58), joint, 0.42, bark)
		_add_beam(branch_mesh, joint, ground_point(stump + offset), 0.24, wet_bark)
		_add_beam(branch_mesh, joint, ground_point(stump + offset * 0.76 + offset.orthogonal() * 0.27), 0.14, bark)
	var gravel: Vector2 = center + Vector2(-155.0, 102.0)
	_add_rubble(gravel)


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
			_add_grove_model(GREENHOUSE_PIER, pier, 1.1, 0.0)
			if index < 2:
				_add_grove_model(GREENHOUSE_RIB, pier, 1.15, PI if side > 0 else 0.0, 0.35)
		_add_rubble(center + Vector2(side * 203.0, 80.0))
		var bed: Vector2 = center + Vector2(side * 109.0, -161.0)
		_add_grove_model(PLANTER, bed, 1.25, side * 0.13)
	_add_greenhouse_entrance(center)


func _add_greenhouse_entrance(center: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var point: Vector2 = center + Vector2(side * 50.0, 108.0)
		var mount_name: String = "LanternWest" if side < 0.0 else "LanternEast"
		_add_marker(grove_mounts, mount_name, ground_point(point, 0.45) + Vector3(0.0, 0.0, 0.15))
		add_prop(grove_3d, box_mesh, ground_point(point, 0.21), Vector3(0.34, 0.42, 0.34), Color("#62635c"))
		_add_grove_model(GLASS_LANTERN, point, 0.95, side * 0.25, 0.42)


func _build_spore_garden(center: Vector2) -> void:
	_add_trail([GroveMap.PORTAL, Vector2(2067.0, 990.0), center], 48.0, GROVE_PATH)
	_add_trail([PORTAL_PATH_BEND, Vector2(1655.0, 914.0), Vector2(1818.0, 1010.0), Vector2(1975.0, 1058.0), center], 40.0, GROVE_PATH)
	add_prop(grove_3d, disc_mesh, ground_point(center, -0.008), Vector3(5.7, 0.034, 5.4), Color("#49514d"))
	var groves: Array[Vector2] = [Vector2(-185.0, -15.0), Vector2(165.0, -104.0), Vector2(182.0, 107.0), Vector2(-78.0, 174.0)]
	for offset: Vector2 in groves:
		var clump: Vector2 = center + offset
		add_prop(grove_3d, disc_mesh, ground_point(clump, -0.009), Vector3(1.74, 0.036, 1.06), Color("#474c4b"))
		_add_grove_model(MYCELIUM_LOG, clump, 1.15, offset.angle())
		_add_grove_model(SPORE_CLUSTER, clump + Vector2(-30, 18), 1.6, offset.angle())
		_add_grove_model(SPORE_CLUSTER, clump + Vector2(29.0, 10.0), 1.75, -offset.angle())
		_add_rubble(clump + Vector2(21.0, -26.0))


func _add_rubble(point: Vector2) -> void:
	_add_grove_model(MOSSY_ROCK, point, 0.78, point.angle())
	_add_grove_model(MOSSY_ROCK, point + Vector2(24.0, 11.0), 0.42, 1.4)


func _add_beam(mesh: Mesh, start: Vector3, finish: Vector3, width: float, color: Color, parent: Node3D = null) -> MeshInstance3D:
	var direction: Vector3 = finish - start
	var beam: MeshInstance3D = add_prop(parent if parent != null else grove_3d, mesh, start.lerp(finish, 0.5), Vector3(width, direction.length(), width), color)
	beam.quaternion = Quaternion(Vector3.UP, direction.normalized())
	return beam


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
	_add_marker(grove_mounts, "HarvestAltarBowl", ground_point(GroveMap.ALTAR, 0.70))
	_add_grove_model(STONE_ALTAR, GroveMap.ALTAR, 1.35, 0.0, 0.046)
	_add_grove_model(ALTAR_RING, GroveMap.ALTAR, 1.35, 0.0, 0.046)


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


func update_stage(in_throne: bool, portal_open: bool, pillar_health: Array[int], wrath_state: float, exit_state: float) -> void:
	grove_3d.visible = not in_throne
	throne_3d.visible = in_throne
	portal_light.visible = portal_open
	if in_throne != throne_lighting:
		throne_lighting = in_throne
		world_environment.environment.ambient_light_color = Color("#a3a1c8") if in_throne else Color("#a8bcd4")
		world_environment.environment.ambient_light_energy = 0.45 if in_throne else 0.58
		world_key.light_color = Color("#e2d7ee") if in_throne else Color("#c3dbf2")
		world_key.light_energy = 0.82 if in_throne else 0.92
		world_key.shadow_enabled = not in_throne
	if grove_river != null:
		grove_river.active = not in_throne
	if not in_throne:
		return
	for index: int in pillar_visuals.size():
		var pillar: Node3D = pillar_visuals[index]
		for health: int in pillar.get_child_count():
			var state: Node3D = pillar.get_child(health) as Node3D
			state.visible = health == pillar_health[index]
	thorn_floor.visible = wrath_state >= 0.0
	thorn_veins.visible = wrath_state >= 0.52
	if thorn_floor.visible:
		wrath_floor_material.set_shader_parameter("state", wrath_state)
		wrath_thorn_material.set_shader_parameter("state", wrath_state)
	if throne_portal != null:
		throne_portal.visible = exit_state >= 0.0
		throne_portal_light.visible = throne_portal.visible
		if throne_portal.visible:
			throne_portal_material.set_shader_parameter("opacity", exit_state * 0.86)
			throne_portal_material.set_shader_parameter("glow_strength", exit_state * 2.6)
			throne_portal_light.light_energy = exit_state * 1.55


func _make_scenery() -> void:
	var scenery_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	scenery_rng.seed = 731
	var bounds: Rect2 = GroveMap.BOUNDS
	for side: float in [-1.0, 1.0]:
		for column: int in 10:
			var spot: Vector2 = Vector2(bounds.position.x + 114.0 + float(column) * 247.0, bounds.get_center().y + side * 623.0)
			spot += Vector2(scenery_rng.randf_range(-27.0, 27.0), scenery_rng.randf_range(-26.0, 22.0))
			if spot.x > GroveMap.CHANNEL.position.x - 76.0 and spot.x < GroveMap.CHANNEL.end.x + 76.0:
				continue
			_add_tree_group(spot, side, column)
		for row: int in 5:
			var spot: Vector2 = Vector2(bounds.get_center().x + side * 1140.0, bounds.position.y + 205.0 + float(row) * 231.0)
			spot.x += scenery_rng.randf_range(-26.0, 26.0)
			_add_tree_group(spot, -side, row)


func _add_tree_group(point: Vector2, side: float, index: int) -> void:
	add_prop(grove_3d, disc_mesh, ground_point(point, -0.019), Vector3(2.7, 0.025, 2.2), Color("#3c5147"))
	var yaw: float = side * float(index) * 0.83
	_add_grove_model(GROVE_OAK, point + Vector2(-29.0, side * 8.0), 1.7, yaw)
	var second: Vector2 = point + Vector2(26.0, -side * 21.0)
	if index % 4 == 2:
		_add_grove_model(OLD_STUMP, second, 1.9, yaw)
	else:
		_add_grove_model(GROVE_TREE, second, 1.12, yaw + 1.2)


func _add_grove_model(scene: PackedScene, point: Vector2, size: float, yaw: float, elevation: float = 0.0) -> void:
	var trunk_radius: float = 0.0
	if scene == GROVE_OAK or scene == GROVE_TREE:
		trunk_radius = 0.105
	elif scene == OLD_STUMP or scene == SPLIT_TRUNK:
		trunk_radius = 0.28
	if trunk_radius > 0.0:
		trunk_circles.append(Vector3(point.x, point.y, trunk_radius * size / WORLD_SCALE))
	var model: Node3D = scene.instantiate() as Node3D
	model.position = ground_point(point, elevation)
	model.rotation.y = yaw
	model.scale = Vector3.ONE * size
	grove_3d.add_child(model)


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
