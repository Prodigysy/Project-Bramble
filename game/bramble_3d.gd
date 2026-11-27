extends "res://game/bramble.gd"

const PrototypeWorld = preload("res://game/bramble_3d_world.gd")
const WORLD_SCALE: float = PrototypeWorld.WORLD_SCALE
const CAMERA_PITCH_DEGREES: float = 50.0
const CAMERA_DISTANCE: float = 21.63
const STRESS_FOES: int = 65
const Garruk3DVisual = preload("res://game/garruk_3d_visual.gd")
const QuaterniusHeroVisual = preload("res://game/quaternius_hero_visual.gd")
const VESPER_MODEL: String = "res://art/prototype/quaternius-women/Vesper.glb"
const MIRA_MODEL: String = "res://art/prototype/quaternius-women/Mira.glb"
const FOE_COLORS: Array[Color] = [
	Color("#739653"), Color("#c17a95"), Color("#8e856e"), Color("#c585e0"),
	Color("#5a9f8b"), Color("#9c7046"), Color("#b59466"),
	Color("#c47c56"), Color("#62ceb0"),
]

var world: PrototypeWorld = PrototypeWorld.new()
var camera_3d: Camera3D = Camera3D.new()
var camera_offset: Vector3 = Vector3(0.0, sin(deg_to_rad(CAMERA_PITCH_DEGREES)), cos(deg_to_rad(CAMERA_PITCH_DEGREES))) * CAMERA_DISTANCE
var actor: Node3D = Node3D.new()
var placeholder_actor: Node3D = Node3D.new()
var garruk_actor: Garruk3DVisual = Garruk3DVisual.new()
var female_actors: Dictionary[Heroes.Kind, QuaterniusHeroVisual] = {}
var ranged_attack_started: bool = false
var screen_effects: Node2D = Node2D.new()
var metrics: Label = Label.new()
var capsule_mesh: CapsuleMesh = CapsuleMesh.new()
var enemy_visuals: Array[MeshInstance3D] = []
var shot_visuals: Array[MeshInstance3D] = []
var gem_visuals: Array[MeshInstance3D] = []
var actor_body: MeshInstance3D
var metrics_left: float = 0.0


func _ready() -> void:
	grove_map.modulate.a = 0.0
	garruk_visual.modulate.a = 0.0
	get_window().title = "Project Bramble — 3D-прототип"
	_setup_world()
	var interface: Node = hud.get_parent()
	interface.add_child(screen_effects)
	interface.move_child(screen_effects, 0)
	screen_effects.draw.connect(_draw_projected_combat)
	hud.add_child(metrics)
	metrics.position = Vector2(24.0, 98.0)
	metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics.add_theme_font_size_override("font_size", 14)
	metrics.add_theme_color_override("font_outline_color", INK)
	metrics.add_theme_constant_override("outline_size", 4)
	metrics.hide()
	run_history = RunHistory.new("user://run_history_3d.cfg")
	super()
	_sync_presentation()


func _setup_world() -> void:
	add_child(world)
	world.add_child(camera_3d)
	camera_3d.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_3d.current = true
	capsule_mesh.radius = 0.33
	capsule_mesh.height = 1.0
	capsule_mesh.radial_segments = 10
	capsule_mesh.rings = 4

	world.build(CENTER, THRONE_RADIUS, pillars)

	world.add_child(actor)
	world.add_prop(actor, world.disc_mesh, Vector3(0.0, 0.025, 0.0), Vector3(0.85, 0.04, 0.85), Color("#26323a"))
	actor.add_child(placeholder_actor)
	actor_body = world.add_prop(placeholder_actor, capsule_mesh, Vector3(0.0, 0.64, 0.0), Vector3(0.85, 1.04, 0.74), Color("#e8bf86"))
	world.add_prop(placeholder_actor, world.box_mesh, Vector3(0.0, 1.23, -0.04), Vector3(0.33, 0.32, 0.32), Color("#f2d5b1"))
	world.add_prop(placeholder_actor, world.box_mesh, Vector3(0.42, 0.70, -0.30), Vector3(0.10, 0.12, 0.83), Color("#cdd7e0"))
	actor.add_child(garruk_actor)


func _physics_process(delta: float) -> void:
	var was_playing: bool = menu == Menu.NONE
	super(delta)
	if was_playing:
		_sync_presentation()
		metrics_left -= delta
		if metrics_left <= 0.0:
			metrics_left = 0.35
			var count: int = 0
			for enemy: Enemy in enemies:
				if enemy.kind not in [Foe.BARREL, Foe.ROOT]:
					count += 1
			var load_hint: String = "   ·   F8: волна из %d врагов" % STRESS_FOES if stage == Stage.GROVE else ""
			metrics.text = "3D-проба  ·  %d FPS  ·  Врагов: %d%s" % [Engine.get_frames_per_second(), count, load_hint]
	metrics.visible = menu == Menu.NONE
	var animating: bool = menu == Menu.NONE or stage == Stage.LOST
	garruk_actor.set_animating(garruk_actor.visible and animating)
	for visual: QuaterniusHeroVisual in female_actors.values():
		if visual != null:
			visual.set_animating(visual.visible and animating)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		if menu == Menu.NONE and stage == Stage.GROVE:
			_spawn_stress_wave()
			return
	super(event)


func _spawn_stress_wave() -> void:
	var remaining: int = STRESS_FOES
	for enemy: Enemy in enemies:
		if enemy.kind not in [Foe.BARREL, Foe.ROOT]:
			remaining -= 1
	var bounds: Rect2 = GROVE.grow(-28.0)
	for index: int in maxi(remaining, 0):
		var angle: float = float(index) * 2.399963
		var distance: float = 182.0 + 167.0 * sqrt(float(index) / maxi(remaining, 1))
		var position: Vector2 = (player + Vector2.from_angle(angle) * distance).clamp(bounds.position, bounds.end)
		_spawn(Foe.SHOOTER if index % 7 == 0 else Foe.CRAWLER, position)


func _update_camera() -> void:
	super()
	var zoom: float = GROVE_ZOOM if queen == null else THRONE_ZOOM
	var angle_factor: float = camera_offset.y / CAMERA_DISTANCE
	var visible_half: Vector2 = Vector2(HALF_SCREEN.x / zoom, HALF_SCREEN.y / (zoom * angle_factor))
	var hud_offset: Vector2 = Vector2(0.0, HUD_MARGIN / (zoom * angle_factor))
	var focus: Vector2 = CENTER - hud_offset * 0.5
	if queen == null:
		focus = player.clamp(GROVE.position + visible_half - hud_offset, GROVE.end - visible_half)
	camera_3d.size = HALF_SCREEN.y * 2.0 * WORLD_SCALE / zoom
	camera_3d.position = PrototypeWorld.ground_point(focus) + camera_offset
	camera_3d.look_at(PrototypeWorld.ground_point(focus))


func _aim_position() -> Vector2:
	var cursor: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = camera_3d.project_ray_origin(cursor)
	var direction: Vector3 = camera_3d.project_ray_normal(cursor)
	var hit: Vector3 = origin + direction * (-origin.y / direction.y)
	return Vector2(hit.x, hit.z) / WORLD_SCALE


func _project_position(point: Vector2) -> Vector2:
	return camera_3d.unproject_position(PrototypeWorld.ground_point(point))


func _project_dart(point: Vector2) -> Vector2:
	return camera_3d.unproject_position(PrototypeWorld.ground_point(point, 0.37))


func _fire_darts() -> void:
	super()
	ranged_attack_started = true


func _throw_flask(target: Vector2) -> void:
	super(target)
	ranged_attack_started = true


func _draw() -> void:
	pass


func _draw_combat_foreground() -> void:
	if touch_controls or OS.has_feature("mobile"):
		_draw_touch()


func _sync_presentation() -> void:
	world.update_stage(queen != null, stage == Stage.PORTAL, pillar_hp)
	_sync_actor()
	_sync_enemies()
	_sync_pickups_and_shots()
	screen_effects.queue_redraw()


func _sync_actor() -> void:
	var next_position: Vector3 = PrototypeWorld.ground_point(player)
	var displacement: Vector3 = next_position - actor.position
	var moving: bool = displacement.length_squared() > 0.00001
	actor.position = next_position
	var using_garruk: bool = hero == Heroes.Kind.GARRUK
	var female_model: QuaterniusHeroVisual
	if not using_garruk:
		female_model = _female_visual(hero)
	garruk_actor.visible = using_garruk
	placeholder_actor.visible = not using_garruk and female_model == null
	for visual: QuaterniusHeroVisual in female_actors.values():
		if visual != null:
			visual.visible = visual == female_model
	var facing: Vector2 = aim
	if dash_time > 0.0:
		facing = dash_direction
	elif using_garruk and slash_time > 0.0:
		facing = slash_aim
	elif moving and not ranged_attack_started:
		facing = Vector2(displacement.x, displacement.z)
	if using_garruk:
		garruk_actor.sync_pose(moving, slash_time > 0.0, dash_time > 0.0, stage == Stage.LOST)
	elif female_model != null:
		female_model.sync_pose(moving, ranged_attack_started, dash_time > 0.0, stage == Stage.LOST)
	else:
		actor_body.material_override = world.material_for(Color("#fff5d9") if invulnerable > 0.0 else hero_data.color)
	actor.rotation.y = atan2(-facing.x, -facing.y)
	ranged_attack_started = false


func _female_visual(kind: Heroes.Kind) -> QuaterniusHeroVisual:
	if female_actors.has(kind):
		return female_actors[kind]
	var visual: QuaterniusHeroVisual = QuaterniusHeroVisual.new()
	actor.add_child(visual)
	var path: String = VESPER_MODEL if kind == Heroes.Kind.VESPER else MIRA_MODEL
	if not visual.load_model(path):
		push_warning("Не удалось загрузить модель прототипа: " + path)
		actor.remove_child(visual)
		visual.free()
		female_actors[kind] = null
		return null
	female_actors[kind] = visual
	return visual


func _sync_enemies() -> void:
	_resize_pool(enemy_visuals, enemies.size())
	for index: int in enemies.size():
		var enemy: Enemy = enemies[index]
		var visual: MeshInstance3D = enemy_visuals[index]
		var diameter: float = enemy.radius * WORLD_SCALE * 2.0
		var is_prop: bool = enemy.kind in [Foe.BARREL, Foe.ROOT]
		var height: float = diameter * (0.84 if is_prop else 1.34)
		visual.mesh = world.box_mesh if is_prop or enemy.kind == Foe.GOLEM else capsule_mesh
		visual.scale = Vector3(diameter, height, diameter)
		visual.rotation.y = 0.0
		if enemy.kind == Foe.HEALER:
			visual.mesh = world.gem_mesh
		elif enemy.kind == Foe.ROGACH:
			visual.mesh = world.box_mesh
			visual.scale.z *= 1.4
			visual.rotation.y = atan2(enemy.attack_direction.x, enemy.attack_direction.y)
		visual.position = PrototypeWorld.ground_point(enemy.pos, height * 0.5)
		var color: Color = FOE_COLORS[enemy.kind]
		if enemy.flash > 0.0:
			color = Color("#f4e8d8")
		elif _is_protected(enemy):
			color = Color("#9e9ddd")
		visual.material_override = world.material_for(color)


func _sync_pickups_and_shots() -> void:
	_resize_pool(gem_visuals, gems.size())
	for index: int in gems.size():
		var gem: Gem = gems[index]
		var visual: MeshInstance3D = gem_visuals[index]
		visual.mesh = world.gem_mesh
		visual.position = PrototypeWorld.ground_point(gem.pos, 0.19)
		visual.scale = Vector3(0.18, 0.26, 0.18)
		visual.material_override = world.material_for(Color("#79dda5") if gem.healing > 0.0 else Color("#70cad9"))
	_resize_pool(shot_visuals, shots.size())
	for index: int in shots.size():
		var shot: Shot = shots[index]
		var visual: MeshInstance3D = shot_visuals[index]
		if shot.dart_effect:
			visual.hide()
			continue
		visual.mesh = world.gem_mesh
		visual.position = PrototypeWorld.ground_point(shot.pos, 0.37)
		visual.scale = Vector3(0.16, 0.16, 0.26) if shot.hostile else Vector3(0.09, 0.08, 0.30)
		if shot.hostile and shot.source == SHOOTER_HIT_SOURCE:
			visual.scale = Vector3(0.08, 0.09, 0.40)
		visual.rotation.y = atan2(-shot.velocity.x, -shot.velocity.y)
		visual.material_override = world.material_for(DANGER if shot.hostile else hero_data.color)


func _resize_pool(pool: Array[MeshInstance3D], count: int) -> void:
	while pool.size() < count:
		var item: MeshInstance3D = MeshInstance3D.new()
		world.add_child(item)
		pool.append(item)
	for index: int in pool.size():
		pool[index].visible = index < count


func _draw_projected_combat() -> void:
	if menu in [Menu.HOME, Menu.HERO_SELECT, Menu.GLOSSARY, Menu.SETTINGS, Menu.HISTORY, Menu.HISTORY_RESULT]:
		return
	if stage == Stage.PORTAL:
		_ring(PORTAL, 40.0, WARD, 2.5)
	elif stage == Stage.GROVE and time >= ALTAR_START and not altar_done:
		_ring(ALTAR, ALTAR_RADIUS, GOLD, 2.5)
	if seal_available:
		_ring(seal_position, 24.0, GOLD, 3.0)
	if slash_time > 0.0:
		AttackEffects.draw_glaive(screen_effects, slash_origin, slash_aim, slash_radius, slash_angle, slash_time / SLASH_DURATION, _project_position)
	_draw_attack_feedback(screen_effects, _project_position, _project_dart)
	_draw_enemy_support(screen_effects, true)
	for pool: AcidPool in acid_pools:
		_ring(pool.pos, pool.radius, Color(MINT, 0.67), 2.0)
		if pool.strip:
			screen_effects.draw_line(_project_position(pool.pos), _project_position(pool.end), Color(MINT, 0.52), 15.0, true)
	for enemy: Enemy in enemies:
		if enemy.windup <= 0.0:
			continue
		if enemy.kind == Foe.GOLEM:
			var strength: float = 1.0 - enemy.windup / GOLEM_WINDUP
			_draw_golem_sector(screen_effects, enemy.pos, enemy.attack_direction, 0.46 + strength * 0.54, true)
		elif enemy.kind == Foe.SHOOTER:
			var strength: float = 1.0 - enemy.windup / SHOOTER_WINDUP
			var endpoint: Vector2 = enemy.pos + enemy.attack_direction * SHOOTER_RANGE
			screen_effects.draw_line(_project_position(enemy.pos), _project_position(endpoint), Color(DANGER, 0.54 + strength * 0.38), 1.5 + strength * 2.0, true)
		elif enemy.kind == Foe.ROGACH:
			_draw_rogach_lane(screen_effects, enemy, true)
	if sweep_flash > 0.0:
		_draw_golem_sector(screen_effects, sweep_pos, sweep_direction, sweep_flash / GOLEM_IMPACT_TIME, true)
	for index: int in run_skills.ranks[RunSkills.Kind.ORBIT]:
		screen_effects.draw_circle(_project_position(_orbit_point(index)), 4.0, GOLD)
	if combat_stats.sword_radius > 0.0:
		for index: int in 2:
			var direction: Vector2 = _sword_direction(index)
			var tip: Vector2 = player + direction * combat_stats.sword_radius
			screen_effects.draw_line(_project_position(tip - direction * 14.0), _project_position(tip + direction * 18.0), SWORD_EDGE, 4.0, true)
	if mine_left > 0.0:
		_ring(mine_pos, 27.0, MINT, 2.5)
	if stage == Stage.THRONE:
		if queen != null:
			_draw_queen_health(screen_effects, Vector2(432.0, 104.0))
		if phase == 3:
			_ring(CENTER, 232.0, DANGER, 3.0)
		if queen != null and (beam_charge > 0.0 or beam_flash > 0.0):
			var length: float = beam_length if beam_flash > 0.0 else THRONE_RADIUS
			var endpoint: Vector2 = queen.pos + beam_direction * length
			screen_effects.draw_line(_project_position(queen.pos), _project_position(endpoint), Color(DANGER, 0.85), 12.0 if beam_flash > 0.0 else 3.0, true)


func _ring(origin: Vector2, radius: float, color: Color, width: float, start: float = 0.0, sweep: float = TAU) -> void:
	var path: PackedVector2Array = []
	for index: int in 25:
		var angle: float = start + sweep * float(index) / 24.0
		path.append(_project_position(origin + Vector2.from_angle(angle) * radius))
	screen_effects.draw_polyline(path, color, width, true)
