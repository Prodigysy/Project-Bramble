extends Node3D

const WaterworksRoute = preload("res://game/waterworks_route.gd")
const CanalFittings = preload("res://game/canal_fittings.gd")
const Warden = preload("res://game/waterworks_warden.gd")
const Foe = preload("res://game/waterworks_foe.gd")
const WaterworksMap = preload("res://game/waterworks_map.gd")
const WaterworksArchitecture = preload("res://game/waterworks_architecture.gd")
const WaterworksShore = preload("res://game/waterworks_shore.gd")
const WaterworksWater = preload("res://game/waterworks_water.gd")
const GarrukVisual = preload("res://game/garruk_3d_visual.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const PUMP_WHEEL: PackedScene = preload("res://art/environment/waterworks/pump-wheel.glb")
const BELL_MODEL: PackedScene = preload("res://art/environment/waterworks/bell.glb")
const SURFACE_SHADER: Shader = preload("res://game/waterworks_surface.gdshader")
const FLOODPLAIN_SILT: String = "res://art/environment/waterworks/materials/floodplain-silt.png"
const FLOODPLAIN_STONE: String = "res://art/environment/waterworks/materials/floodplain-stone.png"
const MASONRY_SHADER: Shader = preload("res://game/waterworks_masonry.gdshader")

enum Surface { WATER, STONE, SILT, TIMBER, ARENA }

const MAP_SIZE: Vector2i = Vector2i(6400, 3900)
const CELL_SIZE: int = 100
const GRID_SIZE: Vector2i = Vector2i(64, 39)
const WORLD_SCALE: float = 0.02
const CELL_SCALE: float = CELL_SIZE * WORLD_SCALE
const WALK_SPEED: float = 228.0 * WORLD_SCALE
const START_CELL: Vector2 = Vector2(5.5, 21.5)
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 16.57, 13.90)
const PLAYER_HEALTH: float = 120.0
const ATTACK_REACH: float = 8.5
const LEVERS: Array[Vector3] = [Vector3(99.6, 0, 25.8), Vector3(123.3, 0, 25.8)]
const SURFACE_COLORS: Array[Color] = [
	Color("#23434e"), Color("#806750"), Color("#614a36"), Color("#785d46"),
]
const STONE_AREAS: Array[Rect2i] = [
	Rect2i(2, 17, 9, 10),
	Rect2i(6, 15, 11, 6),
	Rect2i(11, 10, 9, 10),
	Rect2i(20, 9, 10, 10),
	Rect2i(30, 10, 6, 8),
	Rect2i(32, 14, 8, 6),
	Rect2i(12, 3, 18, 5),
	Rect2i(13, 7, 5, 4),
	Rect2i(25, 7, 5, 4),
	Rect2i(34, 15, 11, 12),
	Rect2i(33, 17, 13, 8),
	Rect2i(49, 10, 14, 22),
	Rect2i(53, 7, 6, 4),
]
const SILT_AREAS: Array[Rect2i] = [
	Rect2i(8, 22, 8, 8),
	Rect2i(10, 24, 17, 11),
	Rect2i(16, 23, 16, 10),
	Rect2i(27, 21, 9, 8),
	Rect2i(31, 26, 13, 3),
	Rect2i(28, 29, 4, 8),
	Rect2i(30, 35, 17, 3),
	Rect2i(44, 26, 3, 12),
	Rect2i(37, 6, 9, 5),
	Rect2i(39, 11, 4, 5),
]
const FERRY: Rect2i = Rect2i(45, 20, 5, 4)
const GROOVES: Array[Rect2] = [
	Rect2(51.5, 11.5, 0.35, 18.0),
	Rect2(55.8, 11.5, 0.35, 18.0),
	Rect2(60.1, 11.5, 0.35, 18.0),
]

var grid: PackedByteArray = PackedByteArray()
var embedded: bool = false
var terrain: Node3D = Node3D.new()
var barriers: StaticBody3D = StaticBody3D.new()
var walker: CharacterBody3D = CharacterBody3D.new()
var walker_visual: GarrukVisual
var camera: Camera3D
var materials: Dictionary[Color, StandardMaterial3D] = {}
var rafters_material: ShaderMaterial = ShaderMaterial.new()
var canal_material: ShaderMaterial
static var ground_textures: Dictionary[String, Texture2D] = {}
var pump_wheels: Array[Node3D] = []
var lever_handles: Array[Node3D] = []
var route: WaterworksRoute = WaterworksRoute.new()
var warden: Warden = Warden.new()
var foes: Array[Foe] = []
var pump_guards: Array[Foe] = []
var matriarch: Foe
var shoal_guard: Foe
var player_hp: float = PLAYER_HEALTH
var attack_left: float = 0.0
var attack_trail: MeshInstance3D
var attack_cursor: Vector2 = Vector2.ZERO
var attack_queued: bool = false
var dash_left: float = 0.0
var dash_cooldown: float = 0.0
var facing: Vector3 = Vector3.BACK
var dash_direction: Vector3 = Vector3.ZERO
var notice: String = ""
var notice_left: float = 0.0
var status: Label
var hint: Label
var health: ProgressBar
var boss_health: ProgressBar
var retry: Button
var navigation: WaterworksMap
var interaction_hint: PanelContainer
var interaction_caption: Label


func _ready() -> void:
	terrain.name = "Terrain"
	barriers.name = "Barriers"
	walker.name = "Walker"
	add_child(terrain)
	terrain.add_child(barriers)
	var water: MeshInstance3D = _build_terrain()
	_build_landmarks()
	var architecture: WaterworksArchitecture = WaterworksArchitecture.new()
	terrain.add_child(architecture)
	var rocks: Array[Node] = get_tree().get_nodes_in_group(WaterworksShore.ROCK_GROUP).filter(terrain.is_ancestor_of)
	canal_material = WaterworksWater.canal(grid, GRID_SIZE, CELL_SCALE, rocks)
	water.material_override = canal_material
	route.fruit_cluster = architecture.fruit_cluster
	route.training_wheel = architecture.training_wheel
	route.branch_wheel = architecture.branch_wheel
	add_child(route)
	_update_water_motion()
	route.healing_requested.connect(_heal)
	route.cargo_dropped.connect(_on_cargo_dropped)
	route.hive_flushed.connect(_on_hive_flushed)
	route.ward_found.connect(func() -> void: _announce("Угри открыли тайник. Оберег поглотит один сброс."))
	route.shoal_lost.connect(func() -> void: _announce("Угри погибли. Тайник остался закрыт."))
	add_child(warden)
	warden.damage_requested.connect(_hurt)
	warden.defeated.connect(_on_warden_defeated)
	_build_foes()
	_build_walker()
	_build_interaction_hint()
	CanalFittings.new().dress(terrain)
	if embedded:
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	add_child(preload("res://game/level_resolution.gd").new())
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	add_child(sun)
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = Environment.new()
	apply_lighting(sun, environment.environment)
	add_child(environment)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 720.0 * WORLD_SCALE / 1.15
	add_child(camera)
	camera.make_current()
	_update_camera()
	_build_interface()
	_sync_interface()


func apply_lighting(light: DirectionalLight3D, environment: Environment) -> void:
	light.rotation_degrees = Vector3(-49.0, -35.0, 0.0)
	light.light_color = Color("#ffddaa")
	light.light_energy = 0.77
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 36.0
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#151e21")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a1aabc")
	environment.ambient_light_energy = 0.51


func _physics_process(delta: float) -> void:
	advance_landmarks(delta)
	if player_hp <= 0.0 or route.completed:
		return
	attack_left = maxf(0.0, attack_left - delta)
	attack_trail.visible = attack_left > 0.25
	dash_left = maxf(0.0, dash_left - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	notice_left = maxf(0.0, notice_left - delta)
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var motion: Vector3 = Vector3(direction.x, 0.0, direction.y)
	if motion.length_squared() > 0.01:
		facing = motion.normalized()
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		dash_cooldown = 1.65
		dash_left = 0.20
		dash_direction = facing
	walker.velocity = dash_direction * 14.0 if dash_left > 0.0 else motion * WALK_SPEED
	walker.move_and_slide()
	if route.ferry_hooks == 2 and walker.position.x >= 99.0:
		warden.start()
	warden.advance(delta, walker.position)
	for foe: Foe in foes:
		foe.advance(delta, walker.position, route.shoal_target() if foe == shoal_guard else Vector3.INF)
	if attack_queued:
		attack_queued = false
		_attack(attack_cursor)
	walker_visual.rotation.y = rotate_toward(walker_visual.rotation.y, atan2(-facing.x, -facing.z), delta * 15.0)
	walker_visual.sync_pose(walker.get_position_delta().length_squared() > 0.00001, attack_left > 0.25, dash_left > 0.0, false)
	_update_camera()
	_sync_interface()


func advance_landmarks(delta: float) -> void:
	route.advance(delta)
	_update_water_motion()
	for wheel: Node3D in pump_wheels:
		wheel.rotate_z(-0.19 * delta)
	for index: int in lever_handles.size():
		var handle: Node3D = lever_handles[index]
		var angle: float = -0.75 if warden.used_levers[index] else 0.30
		handle.rotation.x = move_toward(handle.rotation.x, angle, delta * 4.8)


func _update_water_motion() -> void:
	var shoal: Vector3 = route.eels.position
	canal_material.set_shader_parameter("shoal_center", Vector2(shoal.x + 0.48, shoal.z + 1.15))
	canal_material.set_shader_parameter("shoal_strength", float(route.eel_survivors) / 7.0 if not route.shoal_arrived else 0.0)
	canal_material.set_shader_parameter("ferry_angle", route.ferry_deck.rotation.y)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if navigation.expanded:
			navigation.toggle()
			return
		_return_to_menu()
		return
	if player_hp <= 0.0 or route.completed:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		navigation.toggle()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		attack_cursor = event.position
		attack_queued = true


func _interact() -> void:
	var lever: int = _near_lever()
	if lever >= 0:
		warden.use_lever(lever)
		_announce("Давление ушло в паз. Створка заклинила.")
		return
	var station: WaterworksRoute.Station = route.nearby(walker.position)
	if station != null:
		_announce(route.interact(station))
		if route.bells_complete and not route.pump_secure:
			for guard: Foe in pump_guards:
				guard.dismiss()
			route.pump_secure = true
		if not embedded:
			_sync_interface()


func _attack(cursor: Vector2) -> void:
	if attack_left > 0.0:
		return
	var origin: Vector3 = camera.project_ray_origin(cursor)
	var ray: Vector3 = camera.project_ray_normal(cursor)
	var target: Vector3 = origin - ray * (origin.y / ray.y)
	var offset: Vector3 = target - walker.position
	if offset.length_squared() < 0.001:
		return
	attack_left = 0.36
	facing = offset.normalized()
	var damage: float = 19.0 + (3.0 if route.resin else 0.0) + (4.0 if route.hive_cleared else 0.0)
	var reach: float = ATTACK_REACH
	var cast_origin: Vector3 = walker.position + Vector3.UP * 0.54
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cast_origin, cast_origin + facing * reach, 1, [walker.get_rid()])
	var obstruction: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not obstruction.is_empty() and obstruction["collider"] != warden.body:
		var contact: Vector3 = obstruction["position"]
		reach = cast_origin.distance_to(contact)
	var struck: Foe
	for foe: Foe in foes:
		if foe.state == Foe.State.DEAD:
			continue
		var displacement: Vector3 = foe.position - walker.position
		var distance: float = displacement.dot(facing)
		if distance >= 0.0 and distance < reach and (displacement - distance * facing).length_squared() < 0.9 * 0.9:
			struck = foe
			reach = distance
	var hit: bool = struck != null
	if struck != null:
		struck.damage(damage, walker.position)
	else:
		hit = warden.attack_from(walker.position, facing, reach, damage)
	attack_trail.scale.z = maxf(0.02, reach / ATTACK_REACH)
	attack_trail.position = walker.position + facing * reach * 0.5 + Vector3.UP * 0.54
	attack_trail.rotation.y = atan2(facing.x, facing.z)
	attack_trail.material_override = materials[Color("#f0c882")] if hit else materials[Color("#fff1cc")]
	attack_trail.show()


func _near_lever() -> int:
	for index: int in LEVERS.size():
		if warden.can_use_lever(index) and LEVERS[index].distance_squared_to(walker.position) < 1.85 * 1.85:
			return index
	return -1


func _hurt(amount: float, flood: bool) -> void:
	if embedded or dash_left > 0.0 or player_hp <= 0.0:
		return
	if flood and route.ward:
		route.ward = false
		_announce("Речной оберег поглотил волну.")
		return
	player_hp = maxf(0.0, player_hp - amount)
	if player_hp <= 0.0:
		attack_trail.hide()
		retry.show()


func _on_warden_defeated() -> void:
	route.open_descent()
	_announce("Смотритель повержен. Вода уходит из русел.")


func _heal(amount: float) -> void:
	if not embedded:
		player_hp = minf(PLAYER_HEALTH, player_hp + amount)


func _on_cargo_dropped(at: Vector3) -> void:
	if embedded:
		return
	for foe: Foe in foes:
		if foe.position.distance_squared_to(at) <= 3.0 * 3.0:
			foe.damage(48.0, at)


func _on_hive_flushed() -> void:
	matriarch.exposure = 3.8


func _on_foe_defeated(kind: Foe.Kind) -> void:
	if kind == Foe.Kind.MATRIARCH:
		route.hive_cleared = true
		_announce("Матриарх повержен. Печать усиливает атаку.")
	for foe: Foe in pump_guards:
		if foe.state != Foe.State.DEAD:
			return
	route.pump_secure = true


func _build_foes() -> void:
	_spawn_foe(Foe.Kind.CLAW, Vector2(23.4, 14.8))
	_spawn_foe(Foe.Kind.SPITTER, Vector2(28.3, 12.0))
	_spawn_foe(Foe.Kind.CLAW, Vector2(20.3, 29.0))
	_spawn_foe(Foe.Kind.CRAWLER, Vector2(13.0, 27.1))
	_spawn_foe(Foe.Kind.CRAWLER, Vector2(16.0, 24.7))
	_spawn_foe(Foe.Kind.CRAWLER, Vector2(35.6, 25.3))
	shoal_guard = _spawn_foe(Foe.Kind.SPITTER, Vector2(39.8, 27.6))
	shoal_guard.shoal_hit.connect(route.damage_shoal)
	pump_guards.append(_spawn_foe(Foe.Kind.CLAW, Vector2(37.8, 20.25)))
	pump_guards.append(_spawn_foe(Foe.Kind.SPITTER, Vector2(42.4, 19.0)))
	matriarch = _spawn_foe(Foe.Kind.MATRIARCH, Vector2(42.9, 8.0))


func _spawn_foe(kind: Foe.Kind, location: Vector2) -> Foe:
	var foe: Foe = Foe.new()
	add_child(foe)
	foe.setup(kind, _point(location, 0.0))
	foe.damage_requested.connect(_hurt)
	foe.defeated.connect(_on_foe_defeated)
	foes.append(foe)
	return foe


func _announce(message: String) -> void:
	notice = message
	notice_left = 4.5


func _return_to_menu() -> void:
	var main_scene: String = str(ProjectSettings.get_setting("application/run/main_scene"))
	get_tree().change_scene_to_file(main_scene)


func _update_camera() -> void:
	camera.position = walker.position + CAMERA_OFFSET
	camera.look_at(walker.position)


func _build_terrain() -> MeshInstance3D:
	grid.resize(GRID_SIZE.x * GRID_SIZE.y)
	for area: Rect2i in STONE_AREAS:
		_paint(area, Surface.STONE)
	for area: Rect2i in SILT_AREAS:
		_paint(area, Surface.SILT)
	_paint(FERRY, Surface.TIMBER)
	var paving: ShaderMaterial = _floor_material(Surface.STONE, SURFACE_COLORS[Surface.STONE])
	paving.set_shader_parameter("ground_mask", _ground_mask())
	paving.set_shader_parameter("map_size", Vector2(GRID_SIZE) * CELL_SCALE)
	var silt: Texture2D = _ground_texture(FLOODPLAIN_SILT)
	var slate: Texture2D = _ground_texture(FLOODPLAIN_STONE)
	paving.set_shader_parameter("floodplain_silt", silt)
	paving.set_shader_parameter("floodplain_stone", slate)
	var timber: ShaderMaterial = _floor_material(Surface.TIMBER, SURFACE_COLORS[Surface.TIMBER])
	var arena_stone: ShaderMaterial = _floor_material(Surface.ARENA, Color("#766d5d"))
	var water_bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(MAP_SIZE) / CELL_SIZE).grow(12.0)
	var water: MeshInstance3D = _box(terrain, water_bounds, WaterworksWater.WATER_HEIGHT, 0.13, SURFACE_COLORS[Surface.WATER])
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row: int in GRID_SIZE.y:
		var start: int = 0
		while start < GRID_SIZE.x:
			var surface: int = grid[row * GRID_SIZE.x + start]
			var finish: int = start + 1
			while finish < GRID_SIZE.x and grid[row * GRID_SIZE.x + finish] == surface:
				finish += 1
			var strip: Rect2 = Rect2(start, row, finish - start, 1)
			if surface == Surface.WATER:
				_add_barrier(strip)
			else:
				var floor_strip: MeshInstance3D = _box(terrain, strip, 0.0, 0.42, SURFACE_COLORS[surface])
				floor_strip.material_override = paving
				if surface == Surface.TIMBER:
					floor_strip.material_override = timber
				elif start >= 49 and surface == Surface.STONE:
					floor_strip.material_override = arena_stone
				floor_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			start = finish
	var shore: WaterworksShore = WaterworksShore.new()
	terrain.add_child(shore)
	shore.build(grid, GRID_SIZE, CELL_SCALE, silt, slate)
	return water


func _paint(area: Rect2i, surface: Surface) -> void:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			grid[row * GRID_SIZE.x + column] = surface


func _ground_mask() -> ImageTexture:
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(grid.size() * 2)
	var bounds: Rect2i = Rect2i(Vector2i.ZERO, GRID_SIZE)
	for y: int in GRID_SIZE.y:
		for x: int in GRID_SIZE.x:
			var index: int = y * GRID_SIZE.x + x
			mask[index * 2] = 255 if grid[index] == Surface.SILT else 0
			var banks: int = 0
			for offset: Vector2i in WaterworksShore.ADJACENT:
				var cell: Vector2i = Vector2i(x, y) + offset
				if not bounds.has_point(cell) or grid[cell.y * GRID_SIZE.x + cell.x] == Surface.WATER:
					banks += 1
			mask[index * 2 + 1] = mini(255, banks * 98)
	var image: Image = Image.create_from_data(GRID_SIZE.x, GRID_SIZE.y, false, Image.FORMAT_RG8, mask)
	return ImageTexture.create_from_image(image)


static func _ground_texture(path: String) -> Texture2D:
	if not ground_textures.has(path):
		var texture: Texture2D = load(path) as Texture2D
		var image: Image = texture.get_image()
		if not image.has_mipmaps():
			if image.is_compressed():
				image.decompress()
			image.generate_mipmaps()
			texture = ImageTexture.create_from_image(image)
		ground_textures[path] = texture
	return ground_textures[path]


func _build_landmarks() -> void:
	rafters_material.shader = MASONRY_SHADER
	rafters_material.set_shader_parameter("tint", Color("#574532"))
	rafters_material.set_shader_parameter("timber", true)
	_add_barrier(Rect2(18.5, 13.0, 2.25, 1.4))
	_add_barrier(Rect2(16.0, 27.0, 3.2, 2.0))
	var fallen_bell: Node3D = FittedModel.add(terrain, BELL_MODEL, Vector3(32.55, 1.51, 56.0), Vector3(2.52, 5.52, 3.05))
	fallen_bell.rotation.z = -1.59
	fallen_bell.rotate_y(0.29)
	_bell(WaterworksRoute.Action.BELL_HIGH, Vector2(16.6, 5.65), 0.63)
	_bell(WaterworksRoute.Action.BELL_LOW, Vector2(20.85, 5.65), 1.05)
	_bell(WaterworksRoute.Action.BELL_MID, Vector2(25.1, 5.65), 0.79)
	for x: float in [36.5, 41.5]:
		_pump_wheel(Vector2(x + 0.8, 16.5))
	_add_barrier(Rect2(41, 8.6, 1.8, 1.0))
	WaterworksShore.add_rock(terrain, Vector3(83.8, -0.02, 18.2), Vector3(3.55, 0.67, 1.96))
	var stump: MeshInstance3D = MeshInstance3D.new()
	stump.mesh = preload("res://art/environment/grove/roots/hollow-stump.res")
	stump.position = Vector3(83.7, 0.29, 18.20)
	stump.scale = Vector3(0.75, 0.52, 0.56)
	terrain.add_child(stump)
	for x: float in [68.05, 75.95, 83.85]:
		_eel_pool_border(Vector2(x, 64.0))
	var channel_water: ShaderMaterial = WaterworksWater.channel()
	for groove: Rect2 in GROOVES:
		_box(terrain, groove, 0.014, 0.032, Color("#29362f"))
		var water: MeshInstance3D = MeshInstance3D.new()
		var channel: PlaneMesh = PlaneMesh.new()
		channel.size = Vector2((groove.size.x - 0.144) * CELL_SCALE, groove.size.y * CELL_SCALE)
		water.mesh = channel
		water.position = _point(groove.get_center(), 0.019)
		water.material_override = channel_water
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terrain.add_child(water)
		for x: float in [groove.position.x, groove.end.x - 0.055]:
			_box(terrain, Rect2(x, groove.position.y, 0.055, groove.size.y), 0.07, 0.09, Color("#57544a"))
	for lever: Vector3 in LEVERS:
		_build_lever(lever)
	_arena_buttress_collisions()


func _eel_pool_border(center: Vector2) -> void:
	for step: int in 8:
		var angle: float = float(step) * TAU / 8.0
		var cut: float = 1.0 + sin(angle * 4.0 + center.x) * 0.08 + sin(angle * 7.0) * 0.04
		var edge: Vector2 = center + Vector2(cos(angle) * 3.56, sin(angle) * 5.13) * cut
		WaterworksShore.add_rock(terrain, Vector3(edge.x, -0.736, edge.y), Vector3(1.35, 0.56, 0.84), angle)


func _bell(note: WaterworksRoute.Action, cell: Vector2, width: float) -> void:
	var hanger: Node3D = Node3D.new()
	hanger.position = _point(cell, 3.40)
	terrain.add_child(hanger)
	var drop: float = width * 2.07
	FittedModel.add(hanger, BELL_MODEL, Vector3(0, -drop, 0), Vector3(width * 2.17, drop, width * 2.17))
	var clapper: MeshInstance3D = MeshInstance3D.new()
	var tip: SphereMesh = SphereMesh.new()
	tip.radius = width * 0.14
	tip.height = width * 0.42
	clapper.mesh = tip
	clapper.material_override = _material(Color("#624938"))
	clapper.position.y = -drop + width * 0.09
	hanger.add_child(clapper)
	route.bell_visuals[note] = hanger
	var rafters: Rect2 = Rect2(cell - Vector2(0.88, 0.17), Vector2(1.76, 0.32))
	_box(terrain, rafters, 3.65, 0.28, Color("#574532")).material_override = rafters_material
	for side: float in [-0.88, 0.73]:
		var post: Rect2 = Rect2(cell + Vector2(side, -0.17), Vector2(0.15, 0.32))
		_box(terrain, post, 3.44, 3.44, Color("#574532")).material_override = rafters_material
		_add_barrier(post)
		_box(terrain, post.grow(0.03), 3.32, 0.16, Color("#635947"))


func _pump_wheel(cell: Vector2) -> void:
	var axle: Node3D = Node3D.new()
	axle.position = _point(cell, 2.22)
	terrain.add_child(axle)
	FittedModel.add(axle, PUMP_WHEEL, Vector3(0.0, -2.05, 0.0), Vector3(4.10, 4.10, 1.60))
	pump_wheels.append(axle)
	_obstacle(Rect2(cell - Vector2(0.71, 0.30), Vector2(1.42, 0.60)), 0.67, Color("#6a6d61"))


func _build_lever(at: Vector3) -> void:
	var footing: Node3D = Node3D.new()
	terrain.add_child(footing)
	footing.position = at
	_box(footing, Rect2(-0.25, -0.22, 0.50, 0.44), 0.20, 0.20, Color("#585247"))
	_box(footing, Rect2(-0.14, -0.11, 0.28, 0.22), 0.58, 0.43, Color("#474b45"))
	var handle: Node3D = Node3D.new()
	handle.position.y = 0.51
	handle.rotation.x = 0.30
	footing.add_child(handle)
	_box(handle, Rect2(-0.035, -0.035, 0.07, 0.07), 0.58, 0.64, Color("#886846"))
	_box(handle, Rect2(-0.12, -0.043, 0.24, 0.086), 0.61, 0.14, Color("#c18b51"))
	lever_handles.append(handle)


func _arena_buttress_collisions() -> void:
	for x: float in [52.7, 58.95]:
		_add_barrier(Rect2(x, 9.63, 0.31, 1.03))


func _obstacle(area: Rect2, height: float, color: Color) -> void:
	_box(terrain, area, height, height, color)
	_add_barrier(area)


func _add_barrier(area: Rect2) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(area.size.x * CELL_SCALE, 3.0, area.size.y * CELL_SCALE)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = _point(area.get_center(), 0.75)
	barriers.add_child(collider)


func _build_walker() -> void:
	walker.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	walker.position = _point(START_CELL, 0.0)
	add_child(walker)
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 13.0 * WORLD_SCALE
	shape.height = 1.18
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.59
	walker.add_child(collider)
	if embedded:
		return
	walker_visual = GarrukVisual.new()
	walker_visual.rotation.y = PI
	walker.add_child(walker_visual)
	attack_trail = _box(self, Rect2(0.0, 0.0, 0.085, ATTACK_REACH / CELL_SCALE), 0.55, 0.06, Color("#fff1cc"))
	attack_trail.hide()


func _box(parent: Node3D, area: Rect2, top: float, height: float, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(area.size.x * CELL_SCALE, height, area.size.y * CELL_SCALE)
	var block: MeshInstance3D = MeshInstance3D.new()
	block.mesh = mesh
	block.material_override = _material(color)
	block.position = _point(area.get_center(), top - height * 0.5)
	parent.add_child(block)
	return block


func _material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		materials[color] = material
	return materials[color]


func _floor_material(surface: int, color: Color) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("stone_tint", color)
	material.set_shader_parameter("silt_tint", SURFACE_COLORS[Surface.SILT])
	material.set_shader_parameter("surface_kind", surface)
	return material


func _build_interface() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	attach_map(layer)
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(20, 20)
	layer.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	panel.add_child(content)
	var title: Label = Label.new()
	title.text = "Корневые водоводы"
	title.add_theme_color_override("font_color", Color("#f3ddae"))
	content.add_child(title)
	health = ProgressBar.new()
	health.max_value = PLAYER_HEALTH
	health.custom_minimum_size = Vector2(340, 16)
	content.add_child(health)
	boss_health = ProgressBar.new()
	boss_health.max_value = Warden.HEALTH
	boss_health.custom_minimum_size = Vector2(340, 16)
	content.add_child(boss_health)
	status = Label.new()
	status.custom_minimum_size.x = 340
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status)
	hint = Label.new()
	hint.custom_minimum_size.x = 340
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(hint)
	var back: Button = Button.new()
	back.text = "Главное меню [Esc]"
	back.pressed.connect(_return_to_menu)
	content.add_child(back)
	retry = Button.new()
	retry.text = "Начать Водоводы заново"
	retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	content.add_child(retry)
	retry.hide()


func _sync_interface() -> void:
	update_map()
	health.value = player_hp
	boss_health.visible = warden.state not in [Warden.State.DORMANT, Warden.State.DEFEATED]
	boss_health.value = warden.hp
	status.text = route.objective() if player_hp > 0.0 else "Герой пал."
	if route.ward:
		status.text += "\nРечной оберег готов."
	var prompt: String = "WASD — движение · ЛКМ — атака · Пробел — рывок"
	hint.text = notice + "\n" + prompt if notice_left > 0.0 else prompt


func _build_interaction_hint() -> void:
	var overlay: CanvasLayer = CanvasLayer.new()
	overlay.layer = 2
	add_child(overlay)
	interaction_hint = PanelContainer.new()
	interaction_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_hint.add_theme_stylebox_override("panel", _hint_plate(Color("#171a20eb"), Color("#827157"), 8.0, 5.0))
	interaction_hint.hide()
	overlay.add_child(interaction_hint)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	interaction_hint.add_child(row)
	var keycap: Label = Label.new()
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.text = "E"
	keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keycap.add_theme_font_size_override("font_size", 15)
	keycap.add_theme_color_override("font_color", Color("#f1cea0"))
	keycap.add_theme_stylebox_override("normal", _hint_plate(Color("#3a3026"), Color("#987d58"), 7.0, 1.0))
	row.add_child(keycap)
	interaction_caption = Label.new()
	interaction_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_caption.add_theme_font_size_override("font_size", 16)
	interaction_caption.add_theme_color_override("font_color", Color("#f2e7d8"))
	row.add_child(interaction_caption)


func _hint_plate(fill: Color, edge: Color, padding_x: float, padding_y: float) -> StyleBoxFlat:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = fill
	plate.border_color = edge
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(4)
	plate.content_margin_left = padding_x
	plate.content_margin_right = padding_x
	plate.content_margin_top = padding_y
	plate.content_margin_bottom = padding_y
	return plate


func _process(_delta: float) -> void:
	if navigation == null or not navigation.visible or navigation.expanded or player_hp <= 0.0 or route.completed:
		interaction_hint.hide()
		return
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null:
		interaction_hint.hide()
		return
	var target: Vector3
	var label: String
	var lever: int = _near_lever()
	if lever >= 0:
		target = lever_handles[lever].global_position + Vector3.UP * 0.66
		label = "Дёрнуть аварийный рычаг"
	else:
		var station: WaterworksRoute.Station = route.nearby(walker.position)
		if station == null:
			interaction_hint.hide()
			return
		target = route.hint_anchor(station)
		label = station.caption
	var point: Vector2 = view.unproject_position(target)
	var screen: Rect2 = get_viewport().get_visible_rect().grow(-9.0)
	if view.is_position_behind(target) or not screen.has_point(point):
		interaction_hint.hide()
		return
	if interaction_caption.text != label:
		interaction_caption.text = label
		interaction_hint.reset_size()
	var size: Vector2 = interaction_hint.get_combined_minimum_size()
	var offset: Vector2 = Vector2(size.x * 0.5, size.y + 7.0)
	var location: Vector2 = (point - offset).clamp(screen.position, screen.end - size)
	var feet: Vector2 = view.unproject_position(walker.position)
	var crown: Vector2 = view.unproject_position(walker.position + Vector3.UP * 1.95)
	var hero_space: Rect2 = Rect2(crown - Vector2(35.0, 12.0), Vector2(70.0, feet.y - crown.y + 25.0))
	if Rect2(location, size).intersects(hero_space):
		location.y = hero_space.position.y - size.y
	if location.y < 124.0:
		location.y = maxf(point.y + 14.0, hero_space.end.y)
	interaction_hint.position = location.clamp(screen.position, screen.end - size).round()
	interaction_hint.show()


func attach_map(parent: Node) -> void:
	navigation = WaterworksMap.new()
	navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(navigation)
	navigation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	navigation.setup(grid, GRID_SIZE, GROOVES)
	route.crossings_changed.connect(_update_map_barriers)
	_update_map_barriers()
	update_map()


func update_map() -> void:
	var at: Vector3 = walker.position / CELL_SCALE
	navigation.track(Vector2(at.x, at.z), route.waypoint())


func _update_map_barriers() -> void:
	navigation.show_barriers(route.map_barriers())


func _point(cell: Vector2, height: float) -> Vector3:
	return Vector3(cell.x * CELL_SCALE, height, cell.y * CELL_SCALE)
