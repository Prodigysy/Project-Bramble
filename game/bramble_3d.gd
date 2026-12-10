extends "res://game/bramble.gd"

const PrototypeWorld = preload("res://game/bramble_3d_world.gd")
const WATERWORKS_PREVIEW: PackedScene = preload("res://game/waterworks_preview.tscn")
const WaterworksRun = preload("res://game/waterworks_run.gd")
const WaterworksCheckpoint = preload("res://game/waterworks_checkpoint.gd")
const RESUME_WATERWORKS: StringName = &"bramble_resume_waterworks"
const WORLD_SCALE: float = PrototypeWorld.WORLD_SCALE
const CAMERA_PITCH_DEGREES: float = 50.0
const THRONE_CAMERA_PITCH_DEGREES: float = 44.0
const CAMERA_DISTANCE: float = 21.63
const GARRUK_HALF_TURN_TIME: float = 0.25
const GARRUK_TURN_SPEED: float = PI / GARRUK_HALF_TURN_TIME
const THRONE_CAMERA_LEAD: float = 36.0
const THRONE_INTRO_CAMERA_LEAD: float = 52.0
const THRONE_PORTAL_FADE: float = 1.05
const STRESS_FOES: int = 65
const Garruk3DVisual = preload("res://game/garruk_3d_visual.gd")
const QuaterniusHeroVisual = preload("res://game/quaternius_hero_visual.gd")
const BrambleEnemyVisual = preload("res://game/bramble_enemy_visual.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const SYLVARIA_MODEL: PackedScene = preload("res://art/enemies/sylvaria/sylvaria.glb")
const HEALER_MODEL: PackedScene = preload("res://art/enemies/sylvaria/grove-healer.glb")
const VESPER_MODEL: String = "res://art/heroes/vesper/vesper.glb"
const VESPER_FALLBACK_MODEL: String = "res://art/prototype/quaternius-women/Vesper.glb"
const HERO_MODEL_SCALE: float = 0.81
const HERO_CLIPS: Dictionary[String, String] = {
	QuaterniusHeroVisual.IDLE: "idle",
	QuaterniusHeroVisual.RUN: "run",
	QuaterniusHeroVisual.CAST: "throw",
	QuaterniusHeroVisual.DASH: "dash",
	QuaterniusHeroVisual.DEATH: "death",
}
const MIRA_MODEL: String = "res://art/heroes/mira/mira.glb"
const MIRA_FALLBACK_MODEL: String = "res://art/prototype/quaternius-women/Mira.glb"
const ENEMY_MODELS: Dictionary[int, PackedScene] = {
	Foe.CRAWLER: preload("res://art/enemies/crawler/crawler.glb"),
	Foe.SHOOTER: preload("res://art/enemies/shooter/shooter.glb"),
	Foe.ROGACH: preload("res://art/enemies/rogach/rogach.glb"),
	Foe.GOLEM: preload("res://art/enemies/golem/golem.glb"),
	Foe.GUARDIAN: preload("res://art/enemies/guardian/guardian.glb"),
}
const ENEMY_MODEL_SCALE: Dictionary[int, float] = {
	Foe.CRAWLER: 1.0, Foe.SHOOTER: 0.92, Foe.ROGACH: 0.94, Foe.GOLEM: 0.88,
	Foe.GUARDIAN: 1.12,
}
const ENEMY_ATTACK_CLIP: Dictionary[int, StringName] = {
	Foe.CRAWLER: &"bite", Foe.SHOOTER: &"attack", Foe.ROGACH: &"charge_windup", Foe.GOLEM: &"sweep",
	Foe.GUARDIAN: &"guard_pulse",
}
const ENEMY_ATTACK_CONTACT: Dictionary[int, float] = {
	Foe.CRAWLER: 0.12, Foe.SHOOTER: 0.20, Foe.ROGACH: ROGACH_WINDUP, Foe.GOLEM: 0.89,
	Foe.GUARDIAN: 0.0,
}
const FOE_COLORS: Array[Color] = [
	Color("#739653"), Color("#c17a95"), Color("#8e856e"), Color("#c585e0"),
	Color("#5a9f8b"), Color("#9c7046"), Color("#b59466"),
	Color("#c47c56"), Color("#62ceb0"),
]

const SporeVisuals = preload("res://game/spore_visuals.gd")
const MiraAlchemyVisuals = preload("res://game/mira_alchemy_visuals.gd")

var world: PrototypeWorld = PrototypeWorld.new()
var spore_visuals: SporeVisuals = SporeVisuals.new()
var mira_alchemy_visuals: MiraAlchemyVisuals = MiraAlchemyVisuals.new()
var waterworks: WaterworksRun
var checkpoint: WaterworksCheckpoint = WaterworksCheckpoint.new()
var checkpoint_id: String = ""
var suspended_run: bool = false
var camera_3d: Camera3D = Camera3D.new()
var actor: Node3D = Node3D.new()
var placeholder_actor: Node3D = Node3D.new()
var garruk_actor: Garruk3DVisual = Garruk3DVisual.new()
var garruk_slash_turn_left: float = 0.0
var female_actors: Dictionary[Heroes.Kind, QuaterniusHeroVisual] = {}
var ranged_attack_started: bool = false
var screen_effects: Node2D = Node2D.new()
var metrics: Label = Label.new()
var capsule_mesh: CapsuleMesh = CapsuleMesh.new()
var enemy_visuals: Array[MeshInstance3D] = []
var animated_enemy_root: Node3D = Node3D.new()
var sylvaria: Node3D
var sylvaria_scale: Vector3
var sylvaria_surfaces: Array[Node] = []
var throne_healer_models: Array[Node3D] = []
var animated_enemies: Dictionary[Enemy, BrambleEnemyVisual] = {}
var enemy_model_pool: Dictionary[int, Array] = {}
var unavailable_enemy_models: Array[Foe] = []
var enemy_hit_overlay: StandardMaterial3D
var enemy_ward_overlay: StandardMaterial3D
var crawler_pack_overlay: ShaderMaterial = ShaderMaterial.new()
var shot_visuals: Array[MeshInstance3D] = []
var gem_visuals: Array[MeshInstance3D] = []
var actor_body: MeshInstance3D
var metrics_left: float = 0.0


func _ready() -> void:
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
	if get_tree().root.has_meta(RESUME_WATERWORKS):
		get_tree().root.remove_meta(RESUME_WATERWORKS)
		if checkpoint.read():
			checkpoint_id = checkpoint.restore(self)
			_enter_waterworks(false)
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

	world.build(CENTER, THRONE_RADIUS, THRONE_SAFE_RADIUS, pillars, THRONE_SEAT)
	world.grove_3d.add_child(spore_visuals)
	spore_visuals.setup(spore_traps, WORLD_SCALE)
	world.add_child(mira_alchemy_visuals)
	grove_trunks = world.trunk_circles
	grove_walls = world.grove_walls
	_refresh_grove_navigation()
	world.add_child(animated_enemy_root)
	enemy_hit_overlay = _enemy_overlay(Color(1.0, 0.95, 0.78, 0.58))
	enemy_ward_overlay = _enemy_overlay(Color(0.62, 0.58, 0.91, 0.28))
	crawler_pack_overlay.shader = preload("res://game/crawler_pack_glow.gdshader")

	world.add_child(actor)
	world.add_prop(actor, world.disc_mesh, Vector3(0.0, 0.025, 0.0), Vector3(0.85, 0.04, 0.85), Color("#26323a"))
	actor.add_child(placeholder_actor)
	actor_body = world.add_prop(placeholder_actor, capsule_mesh, Vector3(0.0, 0.64, 0.0), Vector3(0.85, 1.04, 0.74), Color("#e8bf86"))
	world.add_prop(placeholder_actor, world.box_mesh, Vector3(0.0, 1.23, -0.04), Vector3(0.33, 0.32, 0.32), Color("#f2d5b1"))
	world.add_prop(placeholder_actor, world.box_mesh, Vector3(0.42, 0.70, -0.30), Vector3(0.10, 0.12, 0.83), Color("#cdd7e0"))
	actor.add_child(garruk_actor)


func _choose(index: int) -> void:
	if menu == Menu.HOME and index == HUD.HOME_WATERWORKS:
		get_tree().change_scene_to_packed(WATERWORKS_PREVIEW)
		return
	if menu == Menu.HOME and index == HUD.HOME_CONTINUE:
		if suspended_run:
			suspended_run = false
			_resume_play()
		elif checkpoint.read():
			get_tree().root.set_meta(RESUME_WATERWORKS, true)
			if get_tree().reload_current_scene() != OK:
				get_tree().root.remove_meta(RESUME_WATERWORKS)
		else:
			_show_home()
		return
	super(index)


func _show_home() -> void:
	if menu == Menu.PAUSE and run_started and hp > 0.0:
		suspended_run = true
	if suspended_run:
		hud.checkpoint_caption = "Продолжить · " + hero_data.name
	else:
		hud.checkpoint_caption = checkpoint.caption() if checkpoint.read() else ""
	super()


func _physics_process(delta: float) -> void:
	var was_playing: bool = menu == Menu.NONE
	super(delta)
	if was_playing:
		_sync_presentation(delta)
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
	if waterworks != null:
		waterworks.level.navigation.visible = menu == Menu.NONE
		waterworks.set_animating(menu == Menu.NONE)
	var animating: bool = menu == Menu.NONE or stage == Stage.LOST
	var enemy_process: Node.ProcessMode = Node.PROCESS_MODE_INHERIT if menu == Menu.NONE else Node.PROCESS_MODE_DISABLED
	if animated_enemy_root.process_mode != enemy_process:
		animated_enemy_root.process_mode = enemy_process
	garruk_actor.set_animating(garruk_actor.visible and animating)
	for visual: QuaterniusHeroVisual in female_actors.values():
		if visual != null:
			visual.set_animating(visual.visible and animating)


func _show_run_result(record: RunHistory.Record) -> void:
	if not record.won and hp <= 0.0:
		if hero == Heroes.Kind.GARRUK:
			await garruk_actor.play_death()
		elif female_actors.get(hero) != null:
			var visual: QuaterniusHeroVisual = female_actors[hero]
			await visual.play_defeat()
	super(record)


func _unhandled_input(event: InputEvent) -> void:
	if stage == Stage.WATERWORKS and menu == Menu.NONE and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			waterworks.interact(self)
			if waterworks.level.route.completed:
				_finish(true)
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_M:
			waterworks.level.navigation.toggle()
			get_viewport().set_input_as_handled()
			return
		if waterworks.level.navigation.expanded and event.is_action_pressed("ui_cancel"):
			waterworks.level.navigation.toggle()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		if menu == Menu.NONE and stage == Stage.GROVE:
			_spawn_stress_wave()
			return
	super(event)


func _finish(won: bool) -> void:
	if waterworks != null:
		var cause: String = defeat_cause if not defeat_cause.is_empty() else "Потеряно всё здоровье"
		_complete_run(won, "Смотритель повержен · реактив Миры найден" if won else cause, "Корневые водоводы")
		checkpoint.clear_if_current(checkpoint_id)
		checkpoint_id = ""
		return
	if won and queen != null:
		_enter_waterworks()
		return
	super(won)


func _enter_waterworks(save_checkpoint: bool = true) -> void:
	_clear_arena_effects()
	enemies.clear()
	gems.clear()
	queen = null
	seal_available = false
	dash_time = 0.0
	slash_time = 0.0
	stage = Stage.WATERWORKS
	waterworks = WaterworksRun.new()
	waterworks.enter(self)
	waterworks.level.apply_lighting(world.world_key, world.world_environment.environment)
	_release_enemy_models()
	if sylvaria != null:
		sylvaria.hide()
	for healer: Node3D in throne_healer_models:
		healer.hide()
	_resize_pool(enemy_visuals, 0)
	world.grove_3d.hide()
	world.throne_3d.hide()
	hud.minimap.hide()
	hud.map_overlay.hide()
	hud.map_hint.hide()
	if save_checkpoint:
		checkpoint_id = checkpoint.save(self)
		var saved: String = " Забег сохранён." if not checkpoint_id.is_empty() else " Сохранение не удалось."
		waterworks.level._announce("Сильвария повержена. Решётка под Чертогом открылась." + saved)
	else:
		waterworks.level._announce("Забег продолжен. Открой учебный затвор.")
	_update_camera()


func _move_across_field(origin: Vector2, target: Vector2, delta: float) -> Vector2:
	if stage == Stage.WATERWORKS:
		return waterworks.move_player(origin, target, delta)
	return super(origin, target, delta)


func _update_enemies(delta: float) -> void:
	if stage == Stage.WATERWORKS:
		waterworks.advance(self, delta)
	else:
		super(delta)


func _damage_enemy(index: int, damage: float, source: String, primary: bool = true, upgrade_power: float = 0.0, upgrade_name: String = "") -> void:
	var target: Enemy = enemies[index]
	super(index, damage, source, primary, upgrade_power, upgrade_name)
	if stage == Stage.WATERWORKS:
		waterworks.sync_health(target)


func _field_damage_factor(enemy: Enemy) -> float:
	return waterworks.damage_factor(enemy, player) if stage == Stage.WATERWORKS else 1.0


func _push_small_foe(enemy: Enemy, motion: Vector2) -> void:
	if stage == Stage.WATERWORKS:
		waterworks.push(enemy, motion)
	else:
		super(enemy, motion)


func _reward(enemy: Enemy) -> void:
	if stage == Stage.WATERWORKS:
		waterworks.reward(self, enemy)
	else:
		super(enemy)


func _refresh_hud(snap: bool = false) -> void:
	super(snap)
	if waterworks != null and stage == Stage.WATERWORKS:
		var aim_mode: String = "Автоприцел" if auto_aim or touch_controls else "Прицел мышью"
		hud.update_run(int(time + throne_time), waterworks.level.route.objective(), waterworks.notice(), aim_mode)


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
	if waterworks != null:
		var focus_point: Vector3 = PrototypeWorld.ground_point(player)
		if waterworks.warden_target != null and waterworks.warden_target.hp > 0.0:
			focus_point.z -= clampf((focus_point.z - waterworks.level.warden.position.z) * 0.26, 0.0, 2.4)
		camera_3d.size = HALF_SCREEN.y * 2.0 * WORLD_SCALE / GROVE_ZOOM
		camera_3d.position = focus_point + Vector3(0.0, 16.57, 13.90)
		camera_3d.look_at(focus_point)
		return
	var in_throne: bool = queen != null
	var zoom: float = THRONE_ZOOM if in_throne else GROVE_ZOOM
	var pitch: float = deg_to_rad(THRONE_CAMERA_PITCH_DEGREES if in_throne else CAMERA_PITCH_DEGREES)
	var angle_factor: float = sin(pitch)
	var camera_offset: Vector3 = Vector3(0.0, angle_factor, cos(pitch)) * CAMERA_DISTANCE
	var visible_half: Vector2 = Vector2(HALF_SCREEN.x / zoom, HALF_SCREEN.y / (zoom * angle_factor))
	var hud_offset: Vector2 = Vector2(0.0, HUD_MARGIN / (zoom * angle_factor))
	var focus: Vector2
	if in_throne:
		var elapsed: float = QUEEN_INTRO_DURATION - queen_intro_left
		var intro_focus: float = 1.0 - smoothstep(QUEEN_RISE_START, QUEEN_INTRO_DURATION - 0.35, elapsed)
		var lead: float = THRONE_CAMERA_LEAD + THRONE_INTRO_CAMERA_LEAD * intro_focus
		focus = CENTER - hud_offset * 0.5 + Vector2.UP * lead
	else:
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


func _queue_combat_redraw() -> void:
	screen_effects.queue_redraw()


func _sync_presentation(delta: float = 0.0) -> void:
	if waterworks != null:
		mira_alchemy_visuals.sync(acid_pools)
		_sync_actor(delta)
		_sync_pickups_and_shots()
		screen_effects.queue_redraw()
		return
	world.update_stage(
		queen != null,
		stage == Stage.PORTAL,
		pillar_hp,
		stage == Stage.THRONE and phase == 3,
		_throne_hazard_active(),
	)
	if queen == null and world.capture_visuals != null:
		world.capture_visuals.sync(
			altar_charge / ALTAR_HOLD_TIME,
			stage == Stage.GROVE and time >= ALTAR_START,
			clampf(grove_encounters.garden_hold / GroveEncounters.GARDEN_DURATION, 0.0, 1.0),
			grove_encounters.remaining[GroveEncounters.District.GARDEN] > 0,
		)
	if queen == null and world.grove_trees != null:
		world.grove_trees.update_hero(PrototypeWorld.ground_point(player))
	if queen == null:
		spore_visuals.sync(spore_traps, grove_encounters, GroveMap.NESTS[GroveEncounters.District.GARDEN].position, stage == Stage.GROVE)
	mira_alchemy_visuals.sync(acid_pools)
	_sync_actor(delta)
	_sync_enemies()
	_sync_pickups_and_shots()
	screen_effects.queue_redraw()


func _sync_actor(delta: float) -> void:
	var next_position: Vector3 = PrototypeWorld.ground_point(player)
	var displacement: Vector3 = next_position - actor.position
	var moving: bool = displacement.length_squared() > 0.00001
	actor.position = next_position
	var using_garruk: bool = hero == Heroes.Kind.GARRUK
	var smooth_turn: bool = using_garruk and garruk_actor.visible and delta > 0.0
	garruk_slash_turn_left = maxf(0.0, garruk_slash_turn_left - delta)
	if using_garruk and slash_time > 0.0:
		garruk_slash_turn_left = slash_time + maxf(0.0, GARRUK_HALF_TURN_TIME - SLASH_DURATION)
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
	elif using_garruk and garruk_slash_turn_left > 0.0:
		facing = slash_aim
	elif moving and not ranged_attack_started:
		facing = Vector2(displacement.x, displacement.z)
	if using_garruk:
		garruk_actor.sync_pose(moving, slash_time > 0.0, dash_time > 0.0, stage == Stage.LOST)
	elif female_model != null:
		female_model.sync_pose(moving, ranged_attack_started, dash_time > 0.0, stage == Stage.LOST)
	else:
		actor_body.material_override = world.material_for(Color("#fff5d9") if invulnerable > 0.0 else hero_data.color)
	var target_yaw: float = atan2(-facing.x, -facing.y)
	if smooth_turn:
		actor.rotation.y = rotate_toward(actor.rotation.y, target_yaw, GARRUK_TURN_SPEED * delta)
	else:
		actor.rotation.y = target_yaw
	ranged_attack_started = false


func _female_visual(kind: Heroes.Kind) -> QuaterniusHeroVisual:
	if female_actors.has(kind):
		return female_actors[kind]
	var visual: QuaterniusHeroVisual = QuaterniusHeroVisual.new()
	actor.add_child(visual)
	var model_path: String = VESPER_MODEL if kind == Heroes.Kind.VESPER else MIRA_MODEL
	var fallback_path: String = VESPER_FALLBACK_MODEL if kind == Heroes.Kind.VESPER else MIRA_FALLBACK_MODEL
	var cast_contact: float = 0.09 if kind == Heroes.Kind.MIRA else 0.0
	var loaded: bool = visual.load_model(model_path, HERO_CLIPS, HERO_MODEL_SCALE, cast_contact)
	if not loaded:
		push_warning("Не удалось загрузить новую модель: " + model_path)
		loaded = visual.load_model(fallback_path)
	if loaded:
		female_actors[kind] = visual
		return visual
	push_warning("Не удалось загрузить модель героя: " + hero_data.name)
	actor.remove_child(visual)
	visual.free()
	female_actors[kind] = null
	return null


func _sync_enemies() -> void:
	_release_enemy_models()
	if sylvaria != null:
		sylvaria.hide()
	for healer: Node3D in throne_healer_models:
		healer.hide()
	var healer_index: int = 0
	_resize_pool(enemy_visuals, enemies.size())
	for barrel: Node3D in world.barrel_models.values():
		barrel.hide()
	for barrel: Node3D in world.root_models.values():
		barrel.hide()
	for index: int in enemies.size():
		var enemy: Enemy = enemies[index]
		var visual: MeshInstance3D = enemy_visuals[index]
		if enemy.kind == Foe.BARREL and world.barrel_models.has(enemy.pos):
			world.barrel_models[enemy.pos].show()
			visual.hide()
			continue
		if enemy.kind == Foe.ROOT and world.root_models.has(enemy.pos):
			world.root_models[enemy.pos].show()
			visual.hide()
			continue
		if enemy.kind == Foe.QUEEN:
			_sync_sylvaria(enemy)
			visual.hide()
			continue
		if enemy.kind == Foe.HEALER:
			_sync_throne_healer(enemy, healer_index)
			healer_index += 1
			visual.hide()
			continue
		var pack_guard: bool = enemy.kind == Foe.CRAWLER and _crawler_in_pack(enemy)
		if _sync_enemy_model(enemy, pack_guard):
			visual.hide()
			continue
		var diameter: float = enemy.radius * WORLD_SCALE * 2.0
		var is_prop: bool = enemy.kind in [Foe.BARREL, Foe.ROOT]
		var height: float = diameter * (0.84 if is_prop else 1.34)
		visual.mesh = world.box_mesh if is_prop or enemy.kind == Foe.GOLEM else capsule_mesh
		visual.scale = Vector3(diameter, height, diameter)
		visual.rotation = Vector3.ZERO
		if enemy.kind == Foe.ROGACH:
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
		visual.material_overlay = crawler_pack_overlay if pack_guard and enemy.flash <= 0.0 else null


func _sync_sylvaria(enemy: Enemy) -> void:
	if sylvaria == null:
		sylvaria = FittedModel.add(animated_enemy_root, SYLVARIA_MODEL, Vector3.ZERO, Vector3(2.42, 2.85, 2.20), true)
		sylvaria_scale = sylvaria.scale
		sylvaria_surfaces = sylvaria.find_children("*", "MeshInstance3D", true, false)
	sylvaria.show()
	var elapsed: float = QUEEN_INTRO_DURATION - queen_intro_left
	var rise: float = smoothstep(QUEEN_RISE_START, QUEEN_APPROACH_START, elapsed)
	var steps: float = smoothstep(QUEEN_APPROACH_START, QUEEN_APPROACH_START + 0.52, elapsed)
	var ground_height: float = lerpf(lerpf(0.68, 0.28, rise), 0.0, steps)
	sylvaria.position = PrototypeWorld.ground_point(enemy.pos, ground_height)
	sylvaria.scale = sylvaria_scale
	sylvaria.scale.y *= lerpf(0.78, 1.0, rise)
	var facing: Vector2 = enemy.pos.direction_to(player)
	var cast: float = clampf((0.55 - enemy.attack) / 0.55, 0.0, 1.0)
	sylvaria.rotation = Vector3(lerpf(-0.14, -0.08 * cast, rise), atan2(facing.x, facing.y), 0.0)
	var overlay: StandardMaterial3D = enemy_hit_overlay if enemy.flash > 0.0 else null
	for node: Node in sylvaria_surfaces:
		var surface: MeshInstance3D = node as MeshInstance3D
		surface.material_overlay = overlay


func _sync_throne_healer(enemy: Enemy, index: int) -> void:
	if index == throne_healer_models.size():
		throne_healer_models.append(FittedModel.add(animated_enemy_root, HEALER_MODEL, Vector3.ZERO, Vector3(1.05, 1.64, 1.05), true))
	var healer: Node3D = throne_healer_models[index]
	healer.position = PrototypeWorld.ground_point(enemy.pos, 0.0)
	var facing: Vector2 = enemy.pos.direction_to(queen.pos if queen != null else player)
	var pulse: float = enemy.heal_pulse_left / HEALER_PULSE_TIME
	healer.rotation = Vector3(-0.15 * pulse, atan2(facing.x, facing.y), 0.0)
	healer.show()


func _sync_enemy_model(enemy: Enemy, pack_guard: bool) -> bool:
	if not ENEMY_MODELS.has(enemy.kind) or enemy.kind in unavailable_enemy_models:
		return false
	var spot: Vector3 = PrototypeWorld.ground_point(enemy.pos)
	var model: BrambleEnemyVisual = animated_enemies.get(enemy)
	if model == null:
		var pool: Array = enemy_model_pool.get_or_add(enemy.kind, [])
		if not pool.is_empty():
			model = pool.pop_back() as BrambleEnemyVisual
		else:
			model = BrambleEnemyVisual.new()
			var movement: StringName = &"run" if enemy.kind == Foe.CRAWLER else &"walk"
			if not model.setup(ENEMY_MODELS[enemy.kind], ENEMY_MODEL_SCALE[enemy.kind], movement, ENEMY_ATTACK_CLIP[enemy.kind], ENEMY_ATTACK_CONTACT[enemy.kind]):
				model.free()
				unavailable_enemy_models.append(enemy.kind)
				push_warning("Не удалось загрузить анимации врага: %s" % Foe.find_key(enemy.kind))
				return false
			animated_enemy_root.add_child(model)
		model.spawn_at(spot)
		animated_enemies[enemy] = model
	var facing: Vector2 = enemy.pos.direction_to(player)
	if enemy.windup > 0.0 or enemy.charge_left > 0.0 or model.is_attacking() or (
		enemy.kind in [Foe.CRAWLER, Foe.GUARDIAN] and enemy.bite_sequence != model.last_bite
	):
		facing = enemy.attack_direction
	model.sync_pose(spot, facing, enemy.windup, enemy.charge_left, enemy.bite_sequence)
	var overlay_material: Material = null
	if enemy.flash > 0.0:
		overlay_material = enemy_hit_overlay
	elif pack_guard:
		overlay_material = crawler_pack_overlay
	elif _is_protected(enemy):
		overlay_material = enemy_ward_overlay
	model.set_overlay(overlay_material)
	return true


func _release_enemy_models() -> void:
	for key: Enemy in animated_enemies.keys():
		if key in enemies:
			continue
		var model: BrambleEnemyVisual = animated_enemies[key]
		model.release()
		var pool: Array = enemy_model_pool[key.kind]
		pool.append(model)
		animated_enemies.erase(key)


func _enemy_overlay(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material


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
	if menu in [Menu.HOME, Menu.HERO_SELECT, Menu.MIRA_PROLOGUE, Menu.GLOSSARY, Menu.GLOSSARY_BUILD, Menu.SETTINGS, Menu.HISTORY, Menu.HISTORY_RESULT]:
		return
	if stage == Stage.THRONE and queen_intro_left > 0.0:
		_draw_throne_arrival(QUEEN_INTRO_DURATION - queen_intro_left)
	if stage == Stage.GROVE and time >= ALTAR_START and not altar_done and world.capture_visuals == null:
		_ring(ALTAR, GroveMap.ALTAR_RADIUS, INK, 7.0)
		_ring(ALTAR, GroveMap.ALTAR_RADIUS, Color(GOLD, 0.6), 2.5)
		if altar_charge > 0.0:
			_ring(ALTAR, GroveMap.ALTAR_RADIUS, GOLD, 5.0, -PI / 2.0, TAU * altar_charge / ALTAR_HOLD_TIME)
	if stage == Stage.GROVE:
		_draw_district_progress()
	if seal_available:
		_ring(seal_position, 24.0, GOLD, 3.0)
	if slash_time > 0.0:
		AttackEffects.draw_glaive(screen_effects, slash_origin, slash_aim, slash_radius, slash_angle, slash_time / SLASH_DURATION, _project_position)
	if dash_time > 0.0:
		AttackEffects.draw_dash(screen_effects, class_effects.dash_origin, player, clampf(dash_time / 0.19, 0.0, 1.0), hero_data.color, hero == Heroes.Kind.GARRUK, _project_position)
	_draw_attack_feedback(screen_effects, _project_position, _project_dart)
	_draw_enemy_support(screen_effects)
	_draw_ram_feedback(screen_effects)
	_draw_heal_feedback(screen_effects)
	mira_alchemy_visuals.draw_flasks(screen_effects, camera_3d, flasks)
	if stage == Stage.WATERWORKS and waterworks.warden_target != null and waterworks.warden_target.hp > 0.0:
		var target: Enemy = waterworks.warden_target
		var meter: Vector2 = Vector2(screen_effects.get_viewport_rect().size.x * 0.5 - 144.0, 84.0)
		screen_effects.draw_rect(Rect2(meter, Vector2(288.0, 7.0)), INK)
		screen_effects.draw_rect(Rect2(meter, Vector2(288.0 * target.hp / target.max_hp, 7.0)), DANGER)
	for enemy: Enemy in enemies:
		if enemy.healing_barrel:
			var marker: Vector2 = _project_position(enemy.pos) - Vector2(0.0, 23.0)
			screen_effects.draw_circle(marker, 9.0, INK, true, -1.0, true)
			screen_effects.draw_line(marker - Vector2(5, 0), marker + Vector2(5, 0), MINT, 3.0, true)
			screen_effects.draw_line(marker - Vector2(0, 5), marker + Vector2(0, 5), MINT, 3.0, true)
		if enemy.windup <= 0.0:
			continue
		if enemy.kind == Foe.GOLEM:
			var strength: float = 1.0 - enemy.windup / GOLEM_WINDUP
			_draw_golem_sector(screen_effects, enemy.pos, enemy.attack_direction, 0.46 + strength * 0.54)
		elif enemy.kind == Foe.SHOOTER:
			var strength: float = 1.0 - enemy.windup / SHOOTER_WINDUP
			var endpoint: Vector2 = enemy.pos + enemy.attack_direction * SHOOTER_RANGE
			screen_effects.draw_line(_project_position(enemy.pos), _project_position(endpoint), Color(DANGER, 0.54 + strength * 0.38), 1.5 + strength * 2.0, true)
		elif enemy.kind == Foe.ROGACH:
			_draw_rogach_lane(screen_effects, enemy)
	if sweep_flash > 0.0:
		_draw_golem_sector(screen_effects, sweep_pos, sweep_direction, sweep_flash / GOLEM_IMPACT_TIME)
	for index: int in run_skills.ranks[RunSkills.Kind.ORBIT]:
		screen_effects.draw_circle(_project_position(_orbit_point(index)), 4.0, GOLD)
	if combat_stats.sword_radius > 0.0:
		for index: int in 2:
			var direction: Vector2 = _sword_direction(index)
			var tip: Vector2 = _sword_origin() + direction * _sword_radius()
			screen_effects.draw_line(_project_position(tip - direction * 14.0), _project_position(tip + direction * 18.0), SWORD_EDGE, 4.0, true)
	if mine_left > 0.0:
		_ring(mine_pos, 27.0, MINT, 2.5)
	if stage == Stage.THRONE:
		if queen != null and queen_intro_left <= 0.0:
			_draw_queen_health(screen_effects, Vector2(432.0, 96.0))
		if queen_opening_left > 0.0:
			var strength: float = 1.0 - queen_opening_left / QUEEN_OPENING_WINDUP
			var origin: Vector2 = _project_position(queen.pos)
			for index: int in QUEEN_OPENING_SHOTS:
				var angle: float = queen_opening_angle + (float(index) - float(QUEEN_OPENING_SHOTS - 1) * 0.5) * QUEEN_OPENING_SPREAD
				var endpoint: Vector2 = queen.pos + Vector2.from_angle(angle) * 250.0
				screen_effects.draw_line(origin, _project_position(endpoint), Color(DANGER, 0.24 + strength * 0.56), 1.5 + strength, true)
		if phase == 3:
			_ring(CENTER, THRONE_SAFE_RADIUS, DANGER, 3.0, 0.0, TAU, PrototypeWorld.THRONE_CIRCLE_SEGMENTS)
		if queen != null and (beam_charge > 0.0 or beam_flash > 0.0):
			var length: float = beam_length if beam_flash > 0.0 else THRONE_RADIUS
			var endpoint: Vector2 = queen.pos + beam_direction * length
			screen_effects.draw_line(_project_position(queen.pos), _project_position(endpoint), Color(DANGER, 0.85), 12.0 if beam_flash > 0.0 else 3.0, true)
	if touch_controls or OS.has_feature("mobile"):
		_draw_touch(screen_effects)


func _draw_throne_arrival(elapsed: float) -> void:
	if elapsed >= THRONE_PORTAL_FADE:
		return
	var progress: float = elapsed / THRONE_PORTAL_FADE
	var fade: float = 1.0 - smoothstep(0.04, 1.0, progress)
	var radius: float = lerpf(21.0, 75.0, smoothstep(0.0, 1.0, progress))
	var wash: float = 0.34 * (1.0 - smoothstep(0.0, 0.33, elapsed))
	if wash > 0.0:
		screen_effects.draw_rect(get_viewport().get_visible_rect(), Color(0.08, 0.04, 0.14, wash))
	_ring(THRONE_ENTRY, radius, Color(WARD, 0.72 * fade), 2.5)
	_ring(THRONE_ENTRY, radius * 0.64, Color(WARD, 0.38 * fade), 1.6)
	for index: int in 9:
		var direction: Vector2 = Vector2.from_angle((float(index) + 0.3) * TAU / 9.0 + 0.52 * progress)
		var ground: Vector2 = THRONE_ENTRY + direction * radius * (0.50 + 0.13 * float(index % 3))
		var rise: float = progress * (9.0 + 3.0 * float(index % 4))
		var point: Vector2 = _project_position(ground) + Vector2.UP * rise
		screen_effects.draw_circle(point, 1.1 + fade, Color(WARD, 0.82 * fade), true, -1.0, true)


func _draw_district_progress() -> void:
	var roots_remaining: int = grove_encounters.remaining[GroveEncounters.District.ROOTS]
	if roots_remaining != 0:
		var center: Vector2 = GroveMap.NESTS[GroveEncounters.District.ROOTS].position
		var total: int = GroveEncounters.ROOT_NODES.size()
		_draw_progress_label(center, "Узлы: %d / %d" % [total - maxi(0, roots_remaining), total])
		for root: Vector2 in GroveEncounters.ROOT_NODES:
			if not grove_encounters.pending_roots.has(root):
				var marker: Vector2 = _project_position(root) - Vector2(0.0, 24.0)
				screen_effects.draw_circle(marker, 10.0, INK, true, -1.0, true)
				screen_effects.draw_polyline(PackedVector2Array([
					marker + Vector2(-5, 0), marker + Vector2(-2, 4), marker + Vector2(5, -4),
				]), MINT, 2.5, true)
	if grove_encounters.remaining[GroveEncounters.District.GARDEN] <= 0:
		return
	var garden: Vector2 = GroveMap.NESTS[GroveEncounters.District.GARDEN].position
	if world.capture_visuals == null:
		_ring(garden, GroveEncounters.RADIUS, Color("#a585a5"), 3.0)


func _draw_progress_label(point: Vector2, label: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x
	var origin: Vector2 = _project_position(point) - Vector2(width * 0.5, 34.0)
	screen_effects.draw_string_outline(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, 5, INK)
	screen_effects.draw_string(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MINT)


func _ring(origin: Vector2, radius: float, color: Color, width: float, start: float = 0.0, sweep: float = TAU, segments: int = 24) -> void:
	var path: PackedVector2Array = []
	for index: int in segments + 1:
		var angle: float = start + sweep * float(index) / float(segments)
		path.append(_project_position(origin + Vector2.from_angle(angle) * radius))
	screen_effects.draw_polyline(path, color, width, true)
