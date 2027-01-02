extends "res://game/bramble.gd"

const PrototypeWorld = preload("res://game/bramble_3d_world.gd")
const WayfarerSigil = preload("res://game/wayfarer_sigil.gd")
const EncounterMeter = preload("res://game/encounter_meter.gd")
const WakeRun = preload("res://game/wake_run.gd")
const WakeMap = WakeRun.Map
const Journey = WakeRun.Journey
const Prep = preload("res://game/biome_preparation.gd")
const Moves = preload("res://game/refuge_moves.gd")
const Haven = preload("res://game/biome_haven.gd")
const BiomePages = preload("res://game/biome_pages.gd")
const Training = BiomePages.Training
const BiomeCrossing = preload("res://game/biome_crossing.gd")
const FRESH_BIOME: StringName = &"bramble_new_biome"
const WakeRelics = WakeRun.Relics
const CradleRun = preload("res://game/cradle_run.gd")
const WaterworksRun = preload("res://game/waterworks_run.gd")
const WaterworksCheckpoint = preload("res://game/waterworks_checkpoint.gd")
const RESUME_WATERWORKS: StringName = &"bramble_resume_waterworks"
const WORLD_SCALE: float = PrototypeWorld.WORLD_SCALE
const LevelResolution = preload("res://game/level_resolution.gd")
const CAMERA_PITCH_DEGREES: float = 50.0
const THRONE_CAMERA_PITCH_DEGREES: float = 44.0
const CAMERA_DISTANCE: float = 21.63
const Gestures = preload("res://game/hero_gestures.gd")
const Steering = preload("res://game/hero_steering.gd")
const THRONE_CAMERA_LEAD: float = 36.0
const THRONE_INTRO_CAMERA_LEAD: float = 272.0
const THRONE_PORTAL_FADE: float = 1.05
const STRESS_FOES: int = 65
const HIT_FADE_LEVELS: int = 6
const ImpactPivot = preload("res://game/impact_pivot.gd")
const CombatFeedback = preload("res://game/combat_feedback.gd")
const SkillMarks = preload("res://game/witness_marks.gd")
const Garruk3DVisual = preload("res://game/garruk_3d_visual.gd")
const QuaterniusHeroVisual = preload("res://game/quaternius_hero_visual.gd")
const WitnessVisual = preload("res://game/witness_visual.gd")
const BrambleEnemyVisual = preload("res://game/bramble_enemy_visual.gd")
const FittedModel = preload("res://game/fitted_model.gd")
const SylvariaVisual = preload("res://game/sylvaria_visual.gd")
const SylvariaHealerVisual = preload("res://game/sylvaria_healer_visual.gd")
const SYLVARIA_THORN: Shader = preload("res://game/sylvaria_thorn.gdshader")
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
const SkillStage = preload("res://game/skill_stage.gd")
const SkillTraces = preload("res://game/skill_traces.gd")

var world: PrototypeWorld = PrototypeWorld.new()
var spore_visuals: SporeVisuals = SporeVisuals.new()
var mira_alchemy_visuals: MiraAlchemyVisuals = MiraAlchemyVisuals.new()
var skill_stage: SkillStage = SkillStage.new()
var skill_traces: SkillTraces = SkillTraces.new()
var waterworks: WaterworksRun
var cradle: CradleRun
var wake: WakeRun
var journey: Journey
var haven: Haven = Haven.new()
var moves: Moves = Moves.new()
var charting: Journey
var preparing: Prep
var biome_pages: BiomePages
var mastery_draft_level: int = -1
var training: Training
var wake_relics: WakeRelics = WakeRelics.new()
var checkpoint: WaterworksCheckpoint = WaterworksCheckpoint.new()
var checkpoint_id: String = ""
var throne_exit_open: float = 0.0
var throne_exit_armed: bool = false
var suspended_run: bool = false
var camera_3d: Camera3D = Camera3D.new()
var actor: Node3D = Node3D.new()
var wayfarer: Node3D
var placeholder_actor: Node3D = Node3D.new()
var garruk_actor: Garruk3DVisual = Garruk3DVisual.new()
var steering: Steering = Steering.new()
var gestures: Gestures = Gestures.new()
var female_actors: Dictionary[Heroes.Kind, QuaterniusHeroVisual] = {}
var witness_actor: WitnessVisual
var lynx: WitnessVisual
var ranged_attack_started: bool = false
var visual_serial: int = 0
var screen_effects: Node2D = Node2D.new()
var feedback: CombatFeedback = CombatFeedback.new()
var skill_marks: SkillMarks = SkillMarks.new()
var metrics: Label = Label.new()
var capsule_mesh: CapsuleMesh = CapsuleMesh.new()
var enemy_visuals: Array[MeshInstance3D] = []
var animated_enemy_root: Node3D = Node3D.new()
var sylvaria: SylvariaVisual
var throne_healer_models: Array[SylvariaHealerVisual] = []
var queen_thorn_mesh: ArrayMesh
var hostile_thorn_material: ShaderMaterial = ShaderMaterial.new()
var queen_thorn_material: ShaderMaterial = ShaderMaterial.new()
var animated_enemies: Dictionary[Enemy, BrambleEnemyVisual] = {}
var enemy_model_pool: Dictionary[int, Array] = {}
var unavailable_enemy_models: Array[Foe] = []
var enemy_hit_overlays: Array[StandardMaterial3D] = []
var enemy_ward_overlay: StandardMaterial3D
var crawler_pack_overlay: ShaderMaterial = ShaderMaterial.new()
var shot_visuals: Array[MeshInstance3D] = []
var gem_visuals: Array[MeshInstance3D] = []
var floor_projection: Transform2D
var height_projection: Vector2
var actor_body: MeshInstance3D
var resolution: LevelResolution = LevelResolution.new()
var metrics_enabled: bool = false
var metrics_left: float = 0.0


func _ready() -> void:
	get_window().title = "Project Bramble — 3D-прототип"
	add_child(resolution)
	_setup_world()
	var interface: Node = hud.get_parent()
	interface.add_child(screen_effects)
	interface.move_child(screen_effects, 0)
	screen_effects.draw.connect(_draw_projected_combat)
	hud.overlay.visibility_changed.connect(func() -> void:
		if is_instance_valid(screen_effects):
			screen_effects.visible = not hud.overlay.visible
		if is_instance_valid(wake) and is_instance_valid(wake.navigation):
			wake.navigation.visible = not hud.overlay.visible
	)
	hud.home_screen.visibility_changed.connect(_sync_menu_camera)
	hud.submenu_art.visibility_changed.connect(_sync_menu_camera)
	hud.throne.project = _project_position
	hud.waterworks_button.pressed.connect(_travel_from_grove)
	hud.expedition_button.pressed.connect(_show_expedition)
	hud.add_child(metrics)
	metrics.position = Vector2(24.0, 98.0)
	metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics.add_theme_font_size_override("font_size", 14)
	metrics.add_theme_color_override("font_outline_color", INK)
	metrics.add_theme_constant_override("outline_size", 4)
	metrics.hide()
	run_history = RunHistory.new("user://run_history_3d.cfg")
	super()
	biome_pages = BiomePages.new(hud)
	if get_tree().root.has_meta(FRESH_BIOME):
		preparing = get_tree().root.get_meta(FRESH_BIOME) as Prep
		get_tree().root.remove_meta(FRESH_BIOME)
		_depart_prepared()
	elif get_tree().root.has_meta(RESUME_WATERWORKS):
		get_tree().root.remove_meta(RESUME_WATERWORKS)
		if checkpoint.read():
			checkpoint_id = checkpoint.restore(self)
			var chapter: int = checkpoint.wake_region()
			journey = checkpoint.journey
			if journey != null or chapter >= 0:
				refuge_progress.unlock_biomes()
				wake_relics.gifts = checkpoint.data["relics"].duplicate()
				wake_relics.restore_timers(checkpoint.data.get("relic_timers", PackedFloat64Array()))
			if journey != null and journey.crossroads:
				_crossroads(true)
			elif chapter >= 0:
				_enter_wake(chapter as WakeMap.Region, false, true)
			elif checkpoint.in_cradle():
				_enter_cradle(false)
			else:
				_enter_waterworks(false)
	_sync_presentation()


func _sync_menu_camera() -> void:
	if not camera_3d.is_inside_tree():
		return
	if hud.home_screen.is_visible_in_tree() or hud.submenu_art.is_visible_in_tree():
		camera_3d.clear_current(false)
	else:
		camera_3d.make_current()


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
	world.add_child(feedback)
	world.add_child(skill_marks)
	world.add_child(skill_stage)
	skill_stage.fit_floors(world.greenhouse_floor)
	mira_alchemy_visuals.ground = skill_stage
	grove_trunks = world.trunk_circles
	grove_walls = world.grove_walls
	_refresh_grove_navigation()
	world.add_child(animated_enemy_root)
	for step: int in HIT_FADE_LEVELS:
		var strength: float = float(step + 1) / HIT_FADE_LEVELS
		enemy_hit_overlays.append(_enemy_overlay(Color(0.88, 0.82, 0.74, strength * 0.12)))
	enemy_ward_overlay = _enemy_overlay(Color(0.62, 0.58, 0.91, 0.28))
	crawler_pack_overlay.shader = preload("res://game/crawler_pack_glow.gdshader")

	world.add_child(actor)
	wayfarer = WayfarerSigil.attach(world)
	actor.add_child(placeholder_actor)
	actor_body = world.add_prop(placeholder_actor, capsule_mesh, Vector3(0.0, 0.64, 0.0), Vector3(0.85, 1.04, 0.74), Color("#e8bf86"))
	world.add_prop(placeholder_actor, world.box_mesh, Vector3(0.0, 1.23, -0.04), Vector3(0.33, 0.32, 0.32), Color("#f2d5b1"))
	world.add_prop(placeholder_actor, world.box_mesh, Vector3(0.42, 0.70, -0.30), Vector3(0.10, 0.12, 0.83), Color("#cdd7e0"))
	actor.add_child(garruk_actor)


func _pause() -> void:
	super()
	if wake != null:
		hud.show_wake_loadout(wake_relics, journey.summary() if journey != null else "", journey.details() if journey != null else "")
		if journey != null:
			var loot: Vector2i = root_run.earned - root_run.banked
			hud.show_hauled_loot(loot, RootProfile.Bonds.GIFTS[journey.region], journey.cargo)
	if root_run.step >= 0:
		hud.show_step(root_run.step, root_run.lesson, root_run.inspired)


func _show_refuge() -> void:
	var returning: bool = menu == Menu.WAKE_PATH
	preparing = null
	charting = null
	super()
	var view: HUD.RefugeView = hud.refuge_view
	view.open_atlas(refuge_progress.biomes_open, haven.expedition != null, returning)
	if not view.story_answered.is_connected(_answer_shadow):
		view.story_answered.connect(_answer_shadow)
	if haven.expedition != null:
		view.set_party(hero_data.name, level, haven.expedition.completed, haven.saved)
	elif not haven.message.is_empty():
		view.set_notice(haven.message)


func _answer_shadow(command: bool) -> void:
	if menu != Menu.REFUGE or haven.expedition == null or not refuge_progress.ending.is_empty():
		return
	refuge_progress.complete_story(command)
	var view: HUD.RefugeView = hud.refuge_view
	view.ending = refuge_progress.ending
	view.reagent = true
	view.show_return(-1, haven.message, haven.saved)


func _open_atlas(new_hero: bool = false) -> void:
	if haven.expedition != null and not haven.saved:
		_save_home()
		if not haven.saved:
			hud.refuge_view.show_return(journey.region, haven.message, false)
			return
	var current: bool = haven.expedition != null and not new_hero
	charting = haven.expedition if current else haven.prepare(rng.randi_range(1, Journey.MAX_SEED), root_profile.bonds)
	var caption: String = "%s   ·   Уровень %d" % [hero_data.name, level] if current else "Новый герой   ·   Уровень %d" % Growth.LEVEL_CAP
	menu = Menu.WAKE_PATH
	if not root_profile.chart_paths(charting.run_seed, charting.options()):
		_show_refuge()
		hud.refuge_view.show_return(-1, root_profile.problem, false)
		return
	charting.atlas = root_profile.atlas
	biome_pages.path(charting, caption, current, haven.expedition != null, root_profile)


func _choose_route(index: int) -> void:
	if index == Prep.BACK:
		_show_refuge()
	elif index == Training.OPEN and charting != null and charting == haven.expedition and charting.allocated() > 0:
		menu = Menu.RETRAIN
		training = Training.new(charting)
		training.open(hud)
	elif index == Prep.FINISH and haven.expedition != null:
		_end_journey()
	elif index == Prep.CHANGE and haven.expedition != null:
		_open_atlas(charting == haven.expedition)
	elif charting != null and index >= 0 and index < charting.options().size():
		if charting == haven.expedition:
			var before: int = root_run.bonus(RootKind.VITALITY)
			root_run.prepare(root_profile, hero)
			max_hp += root_run.bonus(RootKind.VITALITY) - before
			hp = max_hp
			journey.choose(index)
			haven = Haven.new()
			charting = null
			_enter_wake(journey.region as WakeMap.Region)
		else:
			preparing = Prep.new()
			preparing.route.start(charting.run_seed, charting.skip_first)
			preparing.route.atlas = charting.atlas
			preparing.route.choose(index)
			_prepare_hero()


func _retrain(index: int) -> void:
	if index == Training.APPLY:
		if not training.ready():
			return
		var previous: PackedInt32Array = journey.ranks
		journey.ranks = training.preview.ranks.duplicate()
		if not _write_home_checkpoint():
			journey.ranks = previous
			training.save_failed()
			return
	elif index != Training.BACK:
		training.change(index)
		return
	training = null
	_open_atlas()


func _leave_hero_selection() -> void:
	if preparing != null:
		preparing = null
		_open_atlas(true)
	else:
		super()


func _prepare_hero() -> void:
	_show_hero_selection(true)
	hud.subtitle.text = "Поход в биомы   ·   Выбери героя для подготовки на %d-м уровне" % Growth.LEVEL_CAP


func _prepare_branch() -> void:
	menu = Menu.BIOME_BRANCH
	biome_pages.branches(preparing)


func _prepare_skills() -> void:
	if preparing.manual:
		menu = Menu.BIOME_MANUAL
		biome_pages.manual(preparing)
	else:
		menu = Menu.BIOME_KIT
		biome_pages.kits(preparing)


func _prepare_path() -> void:
	if preparing.chosen.size() != RunSkills.SLOT_COUNT:
		return
	menu = Menu.WAKE_PATH
	biome_pages.confirm(preparing, suspended_run or haven.expedition != null or checkpoint.read())


func _prepare_choice(index: int) -> void:
	if menu == Menu.HERO_SELECT:
		if index < 0 or index >= hero_choices.size():
			_leave_hero_selection()
			return
		preparing.hero = hero_choices[index]
		_prepare_branch()
	elif menu == Menu.BIOME_BRANCH:
		var options: Array[Branch] = preparing.available()
		if index == Prep.BACK:
			if preparing.branches.is_empty():
				_prepare_hero()
			else:
				preparing.branches.clear()
				_prepare_branch()
		elif index >= 0 and index < options.size():
			preparing.branches.append(options[index])
			if preparing.branches.size() == 2:
				_prepare_skills()
			else:
				_prepare_branch()
	elif menu == Menu.BIOME_KIT:
		if index == Prep.BACK:
			preparing.branches.pop_back()
			_prepare_branch()
		elif index == Prep.MANUAL:
			preparing.manual = true
			_prepare_skills()
		elif index >= 0 and index < Prep.KITS.size():
			preparing.chosen = Prep.kit(index)
			_prepare_path()
	elif menu == Menu.BIOME_MANUAL:
		if index == Prep.BACK:
			preparing.manual = false
			_prepare_skills()
		elif index == Prep.ACCEPT:
			_prepare_path()
		elif index in RunSkills.Kind.values():
			preparing.toggle(index as RunSkills.Kind)
			biome_pages.manual(preparing, index)
	elif menu == Menu.WAKE_PATH:
		if index == Prep.BACK:
			_prepare_skills()
		elif index == Prep.ACCEPT:
			if run_started:
				get_tree().root.set_meta(FRESH_BIOME, preparing)
				if get_tree().reload_current_scene() != OK:
					get_tree().root.remove_meta(FRESH_BIOME)
					_prepare_path()
			else:
				_depart_prepared()


func _depart_prepared() -> void:
	haven = Haven.new()
	charting = null
	journey = preparing.route
	hero = preparing.hero
	hero_data = Heroes.profile(hero)
	run_started = true
	root_run.start(root_profile, hero)
	max_hp = hero_data.health + root_run.bonus(RootKind.VITALITY)
	hp = max_hp
	level = Growth.LEVEL_CAP
	xp = 0
	mutated = true
	run_skills.set_level(level)
	for rank: int in ClassBuild.MAX_RANK:
		for branch: Branch in preparing.branches:
			class_build.add_rank(hero, branch)
		for skill: RunSkills.Kind in preparing.chosen:
			_equip_common(skill)
	preparing = null
	_enter_wake(journey.region as WakeMap.Region)


func _save_home() -> void:
	if not haven.store(root_run, root_profile):
		return
	haven.saved = _write_home_checkpoint()


func _write_home_checkpoint() -> bool:
	var key: String = "cradle" if journey.region < 0 else WakeMap.CHAPTERS[journey.region]
	var next: String = checkpoint.save(self, key, wake_relics.gifts, journey, wake_relics.timers())
	if next.is_empty():
		return false
	checkpoint_id = next
	return true


func _crossroads(restored: bool = false) -> void:
	haven.arrive(journey, restored)
	suspended_run = false
	hp = max_hp
	dash_cooldown = 0.0
	fire_cooldown = 0.0
	if not restored:
		_save_home()
	_show_refuge()
	if not restored or not haven.saved or (journey.region < 0 and refuge_progress.ending.is_empty()):
		hud.refuge_view.show_return(journey.region, haven.message, haven.saved)
	screen_effects.queue_redraw()


func _advance_biome() -> void:
	wake.gems_into_hero(self)
	journey.advance(WakeRun.Site.ARENA in wake.route.complete and journey.leg < Journey.MAPS)
	if journey.crossroads:
		_crossroads()
	else:
		hp = minf(max_hp, hp + max_hp * 0.15)
		_enter_wake(wake.region)


func _end_journey() -> void:
	var completed_region: int = journey.region
	if journey.completed == 0:
		var ending: String = "Командование принято" if refuge_progress.ending == "command" else "Отказ от власти"
		_complete_run(true, "Сердце повержено" if refuge_progress.ending.is_empty() else "Сердце повержено · " + ending, "Колыбель семени")
	else:
		_complete_run(true, "Пройдено биомов · %d" % journey.completed, WakeMap.TITLES[journey.region], _biome_summary())
	checkpoint.clear_if_current(checkpoint_id)
	checkpoint_id = ""
	journey = null
	charting = null
	haven = Haven.new()
	haven.fresh = Journey.new()
	haven.fresh.start(rng.randi_range(1, Journey.MAX_SEED), completed_region)


func _biome_summary() -> String:
	var info: PackedStringArray = PackedStringArray()
	if not wake_relics.gifts.is_empty():
		info.append("Реликвии · " + wake_relics.description())
	if root_run.step >= 0:
		info.append("Приём · %s %s" % [RootProfile.Bonds.MOVES[root_run.step], ["I", "II", "III"][root_run.lesson - 1]])
	var mastery: String = journey.summary()
	if not mastery.is_empty():
		info.append(mastery)
	return "\n".join(info)


func _biome_input(event: InputEventKey) -> bool:
	if menu == Menu.RETRAIN:
		if event.is_action_pressed("ui_cancel"):
			_choose(Training.BACK)
			return true
		var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		var path: int = int(key) - (KEY_KP_1 if key >= KEY_KP_1 and key <= KEY_KP_3 else KEY_1)
		if path in [0, 1, 2]:
			_choose(path + (Training.DECREASE if event.shift_pressed else 0))
			return true
		return false
	if menu == Menu.UPGRADE and level == mastery_draft_level and event.is_action_pressed("ui_cancel"):
		_choose(HUD.MASTERY_BACK)
		return true
	if menu not in [Menu.BIOME_BRANCH, Menu.BIOME_KIT, Menu.BIOME_MANUAL, Menu.MASTERY, Menu.WAKE_PATH]:
		return false
	if event.is_action_pressed("ui_cancel"):
		if preparing != null or menu == Menu.WAKE_PATH:
			_choose(Prep.BACK)
		return true
	if menu == Menu.BIOME_MANUAL:
		return false
	var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	var digit: int = int(code) - (KEY_KP_1 if code >= KEY_KP_1 and code <= KEY_KP_5 else KEY_1)
	if menu == Menu.WAKE_PATH and preparing != null:
		return false
	if menu == Menu.WAKE_PATH:
		return biome_pages.select_site(digit)
	var count: int = 2
	if menu == Menu.BIOME_BRANCH:
		count = preparing.available().size()
	elif menu == Menu.BIOME_KIT:
		count = Prep.KITS.size()
	elif menu == Menu.MASTERY:
		count = 4
	if digit < 0 or digit >= count:
		return false
	_choose(digit)
	return true


func _level_limit() -> int:
	if stage == Stage.WAKE and journey != null:
		return journey.level_limit()
	return super()


func _surplus_map() -> int:
	if stage == Stage.WAKE:
		return Growth.LEVEL_CAP + journey.depth() if journey != null and not journey.crossroads else 0
	return super()


func _xp_goal() -> int:
	if stage == Stage.WAKE and journey != null:
		return Growth.biome_goal(level) if level < _level_limit() else 0
	return super()


func _offer_upgrade() -> void:
	if stage == Stage.WAKE and journey != null and level > Growth.LEVEL_CAP:
		move_finger = -1
		touch_axis = Vector2.ZERO
		menu = Menu.MASTERY
		biome_pages.mastery(journey, level)
		return
	super()


func _choose(index: int) -> void:
	if menu == Menu.BIOME_TRAVEL:
		return
	if menu == Menu.HOME and index == HUD.HOME_REFUGE and not suspended_run and haven.expedition == null:
		if checkpoint.read() and checkpoint.journey != null and checkpoint.journey.crossroads:
			_choose(HUD.HOME_CONTINUE)
			return
	if menu == Menu.REFUGE and index == HUD.REFUGE_BIOMES:
		if refuge_progress.biomes_open:
			_open_atlas()
		return
	if preparing != null:
		_prepare_choice(index)
		return
	if menu == Menu.RETRAIN:
		_retrain(index)
		return
	if menu == Menu.WAKE_PATH:
		_choose_route(index)
		return
	if menu == Menu.UPGRADE and level == mastery_draft_level and index == HUD.MASTERY_BACK:
		_offer_upgrade()
		return
	if menu == Menu.MASTERY:
		if index == 3:
			if mastery_draft_level == level:
				_show_upgrade_cards()
			else:
				mastery_draft_level = level
				super._offer_upgrade()
		elif index in [0, 1, 2]:
			journey.ranks[index] += 1
			_resume_play()
		return
	if menu == Menu.EXPEDITION:
		if index in [0, 1, 2]:
			_quick_wake(index as WakeMap.Region)
		else:
			_resume_play()
		return
	if menu == Menu.WAKE_RELIC:
		if index in [0, 1] and wake != null:
			wake.route.take(self, index)
			_resume_play()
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
	var last_player: Vector2 = player
	if was_playing:
		feedback.advance(delta)
	super(delta)
	if was_playing:
		if stage == Stage.THRONE_EXIT:
			throne_exit_open = minf(1.0, throne_exit_open + delta / 0.85)
			if throne_exit_open >= 1.0 and throne_exit_armed and _hit_segment(THRONE_EXIT_POINT, last_player, player, THRONE_EXIT_RADIUS):
				_enter_waterworks()
			elif player.distance_squared_to(THRONE_EXIT_POINT) > THRONE_EXIT_RADIUS * THRONE_EXIT_RADIUS:
				throne_exit_armed = true
		_sync_presentation(delta)
		metrics_left -= delta
		if metrics_enabled and metrics_left <= 0.0:
			metrics_left = 0.35
			var count: int = 0
			for enemy: Enemy in enemies:
				if enemy.kind not in [Foe.BARREL, Foe.ROOT]:
					count += 1
			var load_hint: String = "   ·   F8: волна из %d врагов" % STRESS_FOES if stage == Stage.GROVE else ""
			metrics.text = "3D-проба  ·  %d FPS  ·  Врагов: %d%s" % [Engine.get_frames_per_second(), count, load_hint]
	metrics.visible = metrics_enabled and menu == Menu.NONE
	if waterworks != null:
		waterworks.level.navigation.visible = menu == Menu.NONE
		hud.build_panel.visible = not waterworks.level.navigation.expanded
		waterworks.set_animating(menu == Menu.NONE)
	if cradle != null:
		if cradle.victory and menu == Menu.NONE and stage == Stage.CRADLE:
			refuge_progress.unlock_biomes()
			journey = Journey.new()
			journey.start(rng.randi_range(1, Journey.MAX_SEED))
			_crossroads()
		cradle.navigation.visible = menu == Menu.NONE
		hud.build_panel.visible = not cradle.navigation.expanded
		cradle.world.dust.speed_scale = 1.0 if menu == Menu.NONE else 0.0
	if wake != null:
		if journey != null and not journey.crossroads and wake.route.victory and menu == Menu.NONE and stage == Stage.WAKE:
			_advance_biome()
		wake.navigation.visible = menu == Menu.NONE
		hud.build_panel.visible = not wake.navigation.expanded
		wake.world.breeze.speed_scale = 1.0 if menu == Menu.NONE else 0.0
	var animating: bool = menu == Menu.NONE or stage == Stage.LOST
	var enemy_process: Node.ProcessMode = Node.PROCESS_MODE_INHERIT if menu == Menu.NONE else Node.PROCESS_MODE_DISABLED
	if animated_enemy_root.process_mode != enemy_process:
		animated_enemy_root.process_mode = enemy_process
	skill_stage.set_animating(animating)
	garruk_actor.set_animating(garruk_actor.visible and animating)
	if witness_actor != null:
		witness_actor.process_mode = Node.PROCESS_MODE_INHERIT if animating and witness_actor.visible else Node.PROCESS_MODE_DISABLED
	if lynx != null:
		lynx.process_mode = Node.PROCESS_MODE_INHERIT if animating and lynx.visible else Node.PROCESS_MODE_DISABLED
	for visual: QuaterniusHeroVisual in female_actors.values():
		if visual != null:
			visual.set_animating(visual.visible and animating)


func _show_run_result(record: RunHistory.Record) -> void:
	if not record.won and hp <= 0.0:
		if hero == Heroes.Kind.GARRUK:
			await garruk_actor.play_death()
		elif hero >= Heroes.Kind.LON and witness_actor != null:
			await witness_actor.play_defeat()
		elif female_actors.get(hero) != null:
			var visual: QuaterniusHeroVisual = female_actors[hero]
			await visual.play_defeat()
	super(record)


func _can_travel_from_grove() -> bool:
	return run_started and menu == Menu.NONE and stage in [Stage.GROVE, Stage.PORTAL] and hp > 0.0 and waterworks == null


func _travel_from_grove() -> void:
	if not _can_travel_from_grove():
		return
	checkpoint_id = ""
	barrel_count = 0
	move_finger = -1
	touch_axis = Vector2.ZERO
	touch_dash = false
	_enter_waterworks(false)
	_refresh_hud(true)


func _show_expedition() -> void:
	if not _can_travel_from_grove():
		return
	move_finger = -1
	touch_axis = Vector2.ZERO
	touch_dash = false
	menu = Menu.EXPEDITION
	hud.map_overlay.hide()
	hud.show_expedition()


func _wake_input(event: InputEventKey) -> bool:
	if (event.keycode == KEY_F10 or event.physical_keycode == KEY_F10) and _can_travel_from_grove():
		_show_expedition()
		return true
	if _biome_input(event):
		return true
	if menu in [Menu.EXPEDITION, Menu.WAKE_RELIC]:
		if event.is_action_pressed("ui_cancel") and menu != Menu.WAKE_RELIC:
			_choose(3 if menu == Menu.EXPEDITION else 2)
			return true
		var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		var digit: int = int(code) - (KEY_KP_1 if code >= KEY_KP_1 and code <= KEY_KP_3 else KEY_1)
		if digit >= 0 and digit < (3 if menu == Menu.EXPEDITION else 2):
			_choose(digit)
			return true
		return false
	if stage != Stage.WAKE or menu != Menu.NONE:
		return false
	if event.physical_keycode in [KEY_M, KEY_BACKSLASH] or event.keycode in [KEY_M, KEY_BACKSLASH] or (wake.navigation.expanded and event.is_action_pressed("ui_cancel")):
		wake.toggle_chart()
		hud.build_panel.visible = not wake.navigation.expanded
		return true
	if event.physical_keycode != KEY_E and event.keycode != KEY_E:
		return false
	wake.route.interact(self)
	if wake.route.choosing:
		menu = Menu.WAKE_RELIC
		var owned: int = -1
		if journey != null and wake_relics.has_region(wake.region):
			owned = 0 if wake.region * 2 in wake_relics.gifts else 1
		hud.show_wake_choice(wake.region, wake.route.orbit_pending, owned)
	elif wake.route.finished:
		if journey != null:
			_advance_biome()
		elif wake.region == WakeMap.Region.ARCHIVE:
			_finish(true)
		else:
			_enter_wake((wake.region + 1) as WakeMap.Region, wake.practice)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _wake_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F9 or event.physical_keycode == KEY_F9) and _can_travel_from_grove():
		get_viewport().set_input_as_handled()
		_travel_from_grove()
		return
	if stage == Stage.CRADLE and menu == Menu.NONE and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E or event.keycode == KEY_E:
			cradle.interact(self)
		elif event.physical_keycode in [KEY_M, KEY_BACKSLASH] or event.keycode in [KEY_M, KEY_BACKSLASH] or (cradle.navigation.expanded and event.is_action_pressed("ui_cancel")):
			cradle.navigation.toggle()
		else:
			super(event)
			return
		get_viewport().set_input_as_handled()
		return
	if stage == Stage.WATERWORKS and menu == Menu.NONE and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E:
			waterworks.interact(self)
			if waterworks.level.route.completed:
				_enter_cradle()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode in [KEY_M, KEY_BACKSLASH] or event.keycode in [KEY_M, KEY_BACKSLASH]:
			waterworks.level.navigation.toggle()
			get_viewport().set_input_as_handled()
			return
		if waterworks.level.navigation.expanded and event.is_action_pressed("ui_cancel"):
			waterworks.level.navigation.toggle()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and menu == Menu.NONE and event.keycode == KEY_F3:
		metrics_enabled = not metrics_enabled
		metrics_left = 0.0
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		if menu == Menu.NONE and stage == Stage.GROVE:
			_spawn_stress_wave()
			return
	super(event)


func _finish(won: bool) -> void:
	if wake != null:
		var result: String = "Печать снята · путь домой открыт" if won else defeat_cause
		if result.is_empty():
			result = "Потеряно всё здоровье"
		var summary: String = "Реликвии · " + wake_relics.description() if not wake_relics.gifts.is_empty() else ""
		if wake.practice:
			result = "Пробный переход · " + result
		if journey != null:
			summary = _biome_summary()
			if not won:
				var roll: int = rng.randi_range(1, Journey.MAX_SEED)
				if roll == journey.run_seed:
					roll = roll % Journey.MAX_SEED + 1
				var loss: String = haven.lose(journey, root_run, root_profile, roll)
				summary = loss + ("\n" + summary if not summary.is_empty() else "")
				result += "   ·   Добыча биома потеряна"
		_complete_run(won, result, wake.map.campaign_title(), summary, wake.practice)
		if not wake.practice:
			checkpoint.clear_if_current(checkpoint_id)
			checkpoint_id = ""
		return
	if cradle != null:
		var result: String = "Командование принято" if refuge_progress.ending == "command" else "Отказ от власти"
		var reason: String = "Сердце повержено · " + result if won else defeat_cause
		_complete_run(won, reason, "Колыбель семени")
		checkpoint.clear_if_current(checkpoint_id)
		checkpoint_id = ""
		return
	if waterworks != null:
		var cause: String = defeat_cause if not defeat_cause.is_empty() else "Потеряно всё здоровье"
		_complete_run(won, "Смотритель повержен · реактив Миры найден" if won else cause, "Корневые водоводы")
		checkpoint.clear_if_current(checkpoint_id)
		checkpoint_id = ""
		return
	if won and queen != null:
		if stage != Stage.THRONE_EXIT:
			_open_throne_exit()
		return
	super(won)


func _open_throne_exit() -> void:
	root_run.reward("sylvaria", 12, 2)
	root_run.settle(root_profile, "grove")
	refuge_progress.reveal_amulet_trace()
	_clear_arena_effects()
	_heal_with_feedback((max_hp - hp) * 0.5)
	enemies.clear()
	gems.clear()
	queen_cast = QueenCast.NONE
	queen_cast_left = 0.0
	beam_charge = 0.0
	beam_flash = 0.0
	throne_exit_armed = player.distance_squared_to(THRONE_EXIT_POINT) > THRONE_EXIT_RADIUS * THRONE_EXIT_RADIUS
	throne_exit_open = 0.0
	stage = Stage.THRONE_EXIT
	_announce("Половина потерянного HP восстановлена · портал на юге")


func _quick_wake(area: WakeMap.Region) -> void:
	checkpoint_id = ""
	root_run = RootRun.new()
	level = LEVEL_CAP
	xp = 0
	drill_rank = 1
	mutated = true
	altar_blessing = true
	class_build = ClassBuild.new()
	var branches: Array[Branch] = ClassBuild.branches(hero)
	run_skills = RunSkills.new()
	run_skills.set_level(level)
	skill_damage.clear()
	for rank: int in ClassBuild.MAX_RANK:
		class_build.add_rank(hero, branches[0])
		class_build.add_rank(hero, branches[1])
		for skill: RunSkills.Kind in [RunSkills.Kind.LEECH, RunSkills.Kind.ORBIT, RunSkills.Kind.CHAIN, RunSkills.Kind.SPORES]:
			_equip_common(skill)
	max_hp = hero_data.health
	hp = max_hp
	time = 0.0
	throne_time = 0.0
	barrel_count = 0
	dash_cooldown = 0.0
	fire_cooldown = 0.0
	_enter_wake(area, true)


func _enter_wake(area: WakeMap.Region, quick: bool = false, restored: bool = false) -> void:
	var cover: BiomeCrossing
	if journey != null:
		menu = Menu.BIOME_TRAVEL
		hud.overlay.hide()
		if hud.refuge_view != null:
			hud.refuge_view.hide()
		cover = BiomeCrossing.new(hud.throne_font, area, journey.leg)
		hud.add_child(cover)
		cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await get_tree().process_frame
		await get_tree().process_frame
	if cradle != null:
		if journey == null:
			root_run.settle(root_profile, "cradle")
		cradle.navigation.hide()
		cradle.navigation.queue_free()
		cradle.hide()
		cradle.queue_free()
		cradle = null
	if wake != null:
		if not quick and journey == null:
			root_run.settle(root_profile, wake.map.chapter_key())
		wake.leave()
		wake = null
	if mira_prologue != null:
		hud.overlay.visibility_changed.disconnect(_sync_prologue_visibility)
		mira_prologue.hide()
		mira_prologue.queue_free()
		mira_prologue = null
	resolution.set_throne(false)
	_clear_arena_effects()
	_release_enemy_models()
	_resize_pool(enemy_visuals, 0)
	enemies.clear()
	gems.clear()
	flasks.clear()
	queen = null
	seal_available = false
	dash_time = 0.0
	slash_time = 0.0
	move_finger = -1
	touch_axis = Vector2.ZERO
	touch_dash = false
	stage = Stage.WAKE
	world.grove_3d.hide()
	world.throne_3d.hide()
	hud.map_hint.hide()
	hud.map_overlay.hide()
	hud.minimap.hide()
	hud.build_panel.show()
	wake = WakeRun.new()
	wake.enter(self, world.world_key, world.world_environment.environment, area, wake_relics, quick, journey)
	_resume_play()
	if restored:
		wake.announce(wake.map.campaign_title() + " · забег продолжен")
	elif not quick and (journey != null or not checkpoint_id.is_empty()):
		var saved: String = checkpoint.save(self, WakeMap.CHAPTERS[area], wake_relics.gifts, journey, wake_relics.timers())
		if saved.is_empty():
			wake.announce("Не удалось сохранить вход. Доступно предыдущее сохранение.")
		else:
			checkpoint_id = saved
			if journey != null and journey.property >= 0 and journey.leg == 1:
				wake.announce("%s   ·   %s" % [Journey.Atlas.TRAITS[journey.property], Journey.Atlas.DETAILS[journey.property]])
			elif journey != null and journey.leg > 1:
				wake.announce("%d/3   ·   %s × %d   ·   Привал +15%% HP" % [journey.leg, RootProfile.Bonds.GIFTS[area], journey.cargo])
			else:
				wake.announce(wake.map.campaign_title() + " · забег сохранён")
	_update_camera()
	_refresh_hud(true)
	_sync_presentation()
	if cover != null:
		cover.fade()


func _enter_cradle(from_waterworks: bool = true) -> void:
	var keep_checkpoint: bool = not checkpoint_id.is_empty()
	if from_waterworks:
		root_run.settle(root_profile, "waterworks")
		refuge_progress.recover_reagent()
	if waterworks != null:
		waterworks.level.navigation.hide()
		waterworks.level.navigation.queue_free()
		waterworks.level.hide()
		waterworks.level.queue_free()
		waterworks = null
	resolution.set_throne(false)
	_clear_arena_effects()
	enemies.clear()
	gems.clear()
	queen = null
	seal_available = false
	dash_time = 0.0
	slash_time = 0.0
	stage = Stage.CRADLE
	world.grove_3d.hide()
	world.throne_3d.hide()
	hud.map_hint.hide()
	hud.map_overlay.hide()
	hud.minimap.hide()
	hud.build_panel.show()
	cradle = CradleRun.new()
	cradle.enter(self, world.world_key, world.world_environment.environment)
	if keep_checkpoint and from_waterworks:
		var saved: String = checkpoint.save(self, "cradle")
		if not saved.is_empty():
			checkpoint_id = saved
			cradle.announce("Колыбель семени · забег сохранён")
		else:
			cradle.announce("Не удалось сохранить вход в Колыбель.")
	elif keep_checkpoint:
		cradle.announce("Забег продолжен в Колыбели семени.")
	else:
		cradle.announce("Колыбель семени · переход без сохранения")
	_update_camera()
	_refresh_hud(true)
	_sync_presentation()


func _enter_waterworks(save_checkpoint: bool = true) -> void:
	resolution.set_throne(false)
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
		sylvaria.reset()
	for healer: SylvariaHealerVisual in throne_healer_models:
		healer.hide()
	_resize_pool(enemy_visuals, 0)
	world.grove_3d.hide()
	world.throne_3d.hide()
	hud.map_hint.hide()
	hud.map_overlay.hide()
	hud.minimap.hide()
	if save_checkpoint:
		checkpoint_id = checkpoint.save(self)
		var saved: String = " Забег сохранён." if not checkpoint_id.is_empty() else " Сохранение не удалось."
		waterworks.level._announce("Ты вошёл в Корневые водоводы. Открой затвор." + saved)
	elif not checkpoint_id.is_empty():
		waterworks.level._announce("Забег продолжен. Открой затвор.")
	else:
		waterworks.level._announce("Переход из рощи без сохранения. Открой затвор.")
	_update_camera()


func _companion_walk(origin: Vector2, target: Vector2) -> Vector2:
	if stage == Stage.WAKE:
		return wake.map.walk(origin, target)
	if stage == Stage.CRADLE:
		return cradle.map.walk(origin, target)
	if stage != Stage.WATERWORKS:
		return super(origin, target)
	var walker: CharacterBody3D = waterworks.level.walker
	var frame: Transform3D = walker.global_transform
	frame.origin.x = origin.x * WORLD_SCALE
	frame.origin.z = origin.y * WORLD_SCALE
	var step: Vector2 = target - origin
	if not walker.test_move(frame, Vector3(step.x, 0.0, step.y) * WORLD_SCALE):
		return target
	if not is_zero_approx(step.x) and not walker.test_move(frame, Vector3(step.x * WORLD_SCALE, 0.0, 0.0)):
		return Vector2(target.x, origin.y)
	if not is_zero_approx(step.y) and not walker.test_move(frame, Vector3(0.0, 0.0, step.y * WORLD_SCALE)):
		return Vector2(origin.x, target.y)
	return origin


func _move_across_field(origin: Vector2, target: Vector2, delta: float) -> Vector2:
	if stage == Stage.WAKE:
		return wake.move_player(origin, target)
	if stage == Stage.CRADLE:
		return cradle.move_player(origin, target)
	if stage == Stage.WATERWORKS:
		return waterworks.move_player(origin, target, delta)
	return super(origin, target, delta)


func _start_dash(direction: Vector2) -> void:
	super(direction)
	if wake != null and wake.mastery != null and journey.grade(Journey.Path.TEMPO) > 0:
		class_effects.dash_tracked = true
	if root_run.step >= 0:
		moves.leave(self)
		class_effects.dash_tracked = true


func _finish_class_dash() -> void:
	if not class_build.selected.is_empty():
		super()
	if root_run.step >= 0:
		moves.land(self)
	if wake != null and wake.mastery != null:
		wake.mastery.land(self)


func _update_enemies(delta: float) -> void:
	if root_run.step >= 0:
		moves.advance(self, delta)
	if stage == Stage.WAKE:
		wake.advance(self, delta)
		return
	if stage == Stage.CRADLE:
		cradle.advance(self, delta)
		return
	if stage == Stage.WATERWORKS:
		waterworks.advance(self, delta)
	else:
		super(delta)


func _enemy_impact(enemy: Enemy, amount: float, direction: Vector2, critical: bool, direct: bool, guarded: bool) -> void:
	if stage == Stage.WAKE and wake.mastery != null:
		wake.mastery.impact(self, enemy)
	if stage == Stage.WATERWORKS:
		waterworks.sync_health(enemy)
	if direction.is_zero_approx():
		direction = enemy.pos - player
	var origin: Vector3 = skill_stage.surface_point(enemy.pos)
	if enemy.district == GroveEncounters.District.GREENHOUSE:
		origin.y += world.greenhouse_floor_height
	feedback.hit(enemy, origin, direction, amount, critical, direct, guarded, time + throne_time)
	if direct and hero in [Heroes.Kind.GARRUK, Heroes.Kind.SWORDSMAN, Heroes.Kind.ASSASSIN]:
		gestures.connect_hit(primary_serial, critical or enemy.hp <= 0.0)
	if enemy.hp <= 0.0:
		var model: BrambleEnemyVisual = animated_enemies.get(enemy)
		if model != null and feedback.deaths_this_step <= 8:
			model.collapse()
			feedback.react(model.recoil, enemy, direction, amount, critical, guarded)
	elif direct or critical:
		feedback.react(_hit_pivot(enemy), enemy, direction, amount, critical, guarded)


func _hit_pivot(enemy: Enemy) -> ImpactPivot:
	if stage == Stage.WATERWORKS:
		if enemy == waterworks.warden_target:
			return waterworks.level.warden.recoil
		var foe: WaterworksRun.Foe = waterworks.targets.get(enemy)
		if foe == null:
			return null
		return foe.crawler.recoil if foe.crawler != null else foe.recoil
	if stage == Stage.CRADLE:
		var unit: CradleRun.Unit = cradle.units.get(enemy)
		if cradle.heart != null:
			if cradle.heart.body.target == enemy:
				unit = cradle.heart.body
			elif cradle.heart.link != null and cradle.heart.link.target == enemy:
				unit = cradle.heart.link
		return unit.model.recoil if unit != null else null
	if stage == Stage.WAKE:
		var target: WakeRun.Unit = wake.units.get(enemy)
		if wake.chief != null and wake.chief.body.target == enemy:
			target = wake.chief.body
		return target.model.recoil if target != null else null
	if enemy == queen and sylvaria != null:
		return sylvaria.recoil
	if enemy.kind == Foe.HEALER:
		for healer: SylvariaHealerVisual in throne_healer_models:
			if healer.visible and healer.subject == enemy.get_instance_id():
				return healer.recoil
	var model: BrambleEnemyVisual = animated_enemies.get(enemy)
	return model.recoil if model != null else null


func _update_combat_stats() -> void:
	super()
	if root_run.inspired:
		combat_stats.dash *= 0.88
	if stage == Stage.WAKE and journey != null:
		var cooldown: float = 1.0 - journey.tempo(journey.ranks[1])
		combat_stats.interval *= cooldown
		combat_stats.dash *= cooldown
	if stage == Stage.WAKE and WakeRelics.Gift.SHELTER in wake_relics.gifts:
		combat_stats.dash *= 0.74


func _hurt(damage: float, source: String = "") -> void:
	if moves.parry(self):
		return
	if stage == Stage.WAKE and _can_take_damage():
		if journey != null:
			damage *= journey.danger_scale() * (1.0 - journey.armor(journey.ranks[2]))
		if wake_relics.block():
			invulnerable = 0.7
			wake.announce("Узел спасателя · удар отражён")
			return
		if wake.route.finds == WakeRun.Route.STASHES.size():
			damage *= 0.85
		if WakeRelics.Gift.QUENCH in wake_relics.gifts:
			damage *= 0.83
		if wake.mastery != null and wake.mastery.guarded:
			damage *= 1.0 - Journey.SHIELD_REDUCTION
	var before: float = hp
	super(damage, source)
	if hp < before:
		if stage == Stage.WAKE and wake.mastery != null:
			wake.mastery.hurt(self)
		feedback.hurt(skill_stage.surface_point(player), before - hp)
		gestures.flinch = 0.28


func _clear_arena_effects() -> void:
	gestures.clear()
	moves.clear()
	super()
	if stage != Stage.WON:
		feedback.clear()


func _limit_field_damage(enemy: Enemy, amount: float) -> float:
	if stage == Stage.WAKE:
		return wake.limit(enemy, amount)
	if stage == Stage.CRADLE and enemy == cradle.heart.body.target:
		return cradle.heart.limit(amount)
	return amount


func _field_damage_factor(enemy: Enemy) -> float:
	if stage == Stage.WAKE:
		var scale_bonus: float = 1.0 + journey.power(journey.ranks[0]) if journey != null else 1.0
		return wake.multiplier(self, enemy) * scale_bonus
	return waterworks.damage_factor(enemy, player) if stage == Stage.WATERWORKS else 1.0


func _push_small_foe(enemy: Enemy, motion: Vector2) -> void:
	if stage == Stage.WAKE:
		wake.push(enemy, motion)
		return
	if stage == Stage.CRADLE:
		cradle.push(enemy, motion)
		return
	if stage == Stage.WATERWORKS:
		waterworks.push(enemy, motion)
	else:
		super(enemy, motion)


func _reward(enemy: Enemy) -> void:
	if stage == Stage.WAKE:
		wake.reward(self, enemy)
		return
	if stage == Stage.CRADLE:
		cradle.reward(self, enemy)
		return
	if stage == Stage.WATERWORKS:
		waterworks.reward(self, enemy)
	else:
		super(enemy)


func _refresh_hud(snap: bool = false) -> void:
	super(snap)
	hud.set_waterworks_available(_can_travel_from_grove())
	if wake != null and stage == Stage.WAKE:
		var aim_mode: String = "Автоприцел" if auto_aim or touch_controls else "Прицел мышью"
		if wake.mastery != null and wake.mastery.guarded:
			aim_mode = "Панцирь  ·  " + aim_mode
		hud.update_run(int(time + throne_time), wake.route.objective(), wake.notice(), aim_mode)
		if journey != null and level == _level_limit() and level < Growth.BIOME_CAP and not hud.refining:
			hud.xp_text.text = "До перехода"
	if cradle != null and stage == Stage.CRADLE:
		var aim_mode: String = "Автоприцел" if auto_aim or touch_controls else "Прицел мышью"
		hud.update_run(int(time + throne_time), cradle.objective(), cradle.notice(), aim_mode)
	if waterworks != null and stage == Stage.WATERWORKS:
		var aim_mode: String = "Автоприцел" if auto_aim or touch_controls else "Прицел мышью"
		hud.update_run(int(time + throne_time), waterworks.level.objective(), waterworks.notice(), aim_mode)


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
	if waterworks != null or cradle != null or wake != null:
		var lead: Vector3 = wake.lead if wake != null else (cradle.lead if cradle != null else waterworks.lead)
		var span: float = wake.extra_span if wake != null else (cradle.extra_span if cradle != null else waterworks.extra_span)
		var focus_point: Vector3 = PrototypeWorld.ground_point(player) + lead
		camera_3d.size = HALF_SCREEN.y * 2.0 * WORLD_SCALE / GROVE_ZOOM + span
		camera_3d.position = focus_point + Vector3(0.0, 16.57, 13.90)
		camera_3d.look_at(focus_point)
		_cache_projection()
		return
	var in_throne: bool = queen != null
	var elapsed: float = QUEEN_INTRO_DURATION - queen_intro_left
	var intro_focus: float = 1.0 - smoothstep(QUEEN_APPROACH_START, QUEEN_INTRO_DURATION - 0.32, elapsed) if in_throne else 0.0
	var zoom: float = lerpf(THRONE_ZOOM, 1.18, intro_focus) if in_throne else GROVE_ZOOM
	var pitch: float = deg_to_rad(THRONE_CAMERA_PITCH_DEGREES if in_throne else CAMERA_PITCH_DEGREES)
	var angle_factor: float = sin(pitch)
	var camera_offset: Vector3 = Vector3(0.0, angle_factor, cos(pitch)) * CAMERA_DISTANCE
	var visible_half: Vector2 = Vector2(HALF_SCREEN.x / zoom, HALF_SCREEN.y / (zoom * angle_factor))
	var hud_offset: Vector2 = Vector2(0.0, HUD_MARGIN / (zoom * angle_factor))
	var focus: Vector2
	if in_throne:
		var lead: float = THRONE_CAMERA_LEAD + THRONE_INTRO_CAMERA_LEAD * intro_focus
		focus = CENTER - hud_offset * 0.5 + Vector2.UP * lead
	else:
		focus = player.clamp(GROVE.position + visible_half - hud_offset, GROVE.end - visible_half)
	camera_3d.size = HALF_SCREEN.y * 2.0 * WORLD_SCALE / zoom
	camera_3d.position = PrototypeWorld.ground_point(focus) + camera_offset
	camera_3d.look_at(PrototypeWorld.ground_point(focus))
	_cache_projection()


func _cache_projection() -> void:
	var origin: Vector2 = camera_3d.unproject_position(Vector3.ZERO)
	var right: Vector2 = camera_3d.unproject_position(Vector3.RIGHT * 32.0) - origin
	var down: Vector2 = camera_3d.unproject_position(Vector3.BACK * 32.0) - origin
	floor_projection = Transform2D(right * (WORLD_SCALE / 32.0), down * (WORLD_SCALE / 32.0), origin)
	height_projection = camera_3d.unproject_position(Vector3.UP) - origin


func _aim_position() -> Vector2:
	var cursor: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = camera_3d.project_ray_origin(cursor)
	var direction: Vector3 = camera_3d.project_ray_normal(cursor)
	var hit: Vector3 = origin + direction * (-origin.y / direction.y)
	return Vector2(hit.x, hit.z) / WORLD_SCALE


func _project_position(point: Vector2) -> Vector2:
	var projected: Vector2 = floor_projection * point
	if skill_stage.route != null:
		projected += height_projection * skill_stage.surface_point(point).y
	return projected


func _inside_grove_portal(point: Vector2) -> bool:
	return world.inside_grove_portal(point)


func _fire_darts() -> void:
	var first: int = shots.size()
	super()
	ranged_attack_started = primary_windup <= 0.0
	var model: QuaterniusHeroVisual = female_actors.get(Heroes.Kind.VESPER)
	skill_stage.volley_offset = Vector3.ZERO
	if model == null or model.motion == null or model.motion.accessory == null:
		return
	model.motion.release_bolt()
	skill_stage.volley_offset = model.motion.cast_point() - skill_stage.surface_point(player, 0.37)
	for i: int in range(first, shots.size()):
		var shot: Shot = shots[i]
		if shot.dart_effect and shot.source_position == player:
			shot.cast_offset = skill_stage.volley_offset


func _throw_flask(target: Vector2) -> void:
	super(target)
	ranged_attack_started = primary_windup <= 0.0
	var model: QuaterniusHeroVisual = female_actors.get(Heroes.Kind.MIRA)
	if model == null or model.motion == null or model.motion.accessory == null or not model.motion.accessory.is_visible_in_tree():
		return
	var flask: Flask = flasks.back()
	flask.release_pose = model.motion.accessory.global_transform
	model.motion.flask_released = true
	model.motion.accessory.hide()


func _queue_combat_redraw() -> void:
	screen_effects.queue_redraw()


func _sync_presentation(delta: float = 0.0) -> void:
	resolution.set_throne(queen != null and waterworks == null)
	if hero == Heroes.Kind.VESPER and class_build.active_rank(Branch.SHADOW) > 0 and skill_stage.shade == null:
		skill_stage.bind_shadow(VESPER_MODEL, HERO_CLIPS, HERO_MODEL_SCALE)
	skill_stage.sync(self, delta, waterworks.level.route if waterworks != null else null)
	skill_marks.sync(class_effects.cues, skill_stage.surface_point, WORLD_SCALE)
	mira_alchemy_visuals.sync(acid_pools, flasks)
	if waterworks != null or cradle != null or wake != null:
		if wake != null:
			wake.world.reflect_scene(camera_3d, delta)
		_sync_actor(delta)
		_sync_pickups_and_shots()
		screen_effects.queue_redraw()
		return
	world.update_stage(
		queen != null,
		_grove_portal_open(),
		pillar_hp,
		1.0 + (throne_time - phase_three_safe_until) / QUEEN_WRATH_WARNING if stage == Stage.THRONE and phase == 3 else -1.0,
		throne_exit_open if stage == Stage.THRONE_EXIT else -1.0,
	)
	if queen == null:
		world.capture_visuals.sync(
			altar_charge / ALTAR_HOLD_TIME,
			stage == Stage.GROVE and time >= ALTAR_START,
			clampf(grove_encounters.garden_hold / GroveEncounters.GARDEN_DURATION, 0.0, 1.0),
			grove_encounters.remaining[GroveEncounters.District.GARDEN],
			delta,
		)
	if queen == null and world.grove_trees != null:
		var hero_at: Vector3 = PrototypeWorld.ground_point(player)
		world.grove_terrain.sync(hero_at, grove_encounters.remaining, altar_done, _grove_portal_open(), delta)
		world.grove_trees.update_hero(hero_at, world.grove_terrain.restored)
	if queen == null:
		spore_visuals.sync(spore_traps, grove_encounters, GroveMap.NESTS[GroveEncounters.District.GARDEN].position, stage == Stage.GROVE)
	_sync_actor(delta)
	_sync_enemies(delta)
	_sync_pickups_and_shots()
	screen_effects.queue_redraw()


func _sync_actor(delta: float) -> void:
	gestures.advance(class_effects.cues, delta)
	var next_position: Vector3 = skill_stage.surface_point(player)
	var displacement: Vector3 = next_position - actor.position
	displacement.y = 0.0
	var moving: bool = displacement.length_squared() > 0.00001
	actor.position = next_position
	wayfarer.position = next_position
	if stage in [Stage.GROVE, Stage.PORTAL]:
		wayfarer.position.y += WayfarerSigil.grove_lift(player, ALTAR, GroveMap.BRIDGES)
	wayfarer.visible = run_started and hp > 0.0
	var using_garruk: bool = hero == Heroes.Kind.GARRUK
	var using_witness: bool = hero >= Heroes.Kind.LON
	var swing_started: bool = using_garruk and visual_serial != primary_serial and primary_windup > 0.0
	if visual_serial != primary_serial:
		ranged_attack_started = not using_garruk and primary_windup > 0.0
		visual_serial = primary_serial
	actor.rotation.y = steering.advance(self, actor.rotation.y, displacement, delta)
	var pace: float = displacement.length() / (delta * hero_data.speed * WORLD_SCALE) if moving and delta > 0.0 else 1.0
	var female_model: QuaterniusHeroVisual
	if using_witness:
		_sync_witness(delta, moving, pace)
	elif not using_garruk:
		female_model = _female_visual(hero)
	if witness_actor != null:
		witness_actor.visible = using_witness
	if lynx != null:
		lynx.visible = hero == Heroes.Kind.LON
	garruk_actor.visible = using_garruk
	placeholder_actor.visible = not using_witness and not using_garruk and female_model == null
	for visual: QuaterniusHeroVisual in female_actors.values():
		if visual != null:
			visual.visible = visual == female_model
	if using_garruk:
		if garruk_actor.motion != null:
			garruk_actor.motion.steering = steering
			garruk_actor.motion.gestures = gestures
			garruk_actor.motion.technique = class_build.active_rank(Branch.HOOK) > 0
			garruk_actor.motion.guard = class_effects.charge / _stance_threshold()
			garruk_actor.motion.accent = class_build.active_rank(Branch.RIFT) > 0
		garruk_actor.sync_pose(moving, primary_windup > 0.0 or slash_time > 0.0, dash_time > 0.0, stage == Stage.LOST, pace, swing_started)
	elif female_model != null:
		if female_model.motion != null:
			female_model.motion.steering = steering
			female_model.motion.gestures = gestures
			female_model.motion.technique = class_build.active_rank(Branch.FEATHER) > 0 if hero == Heroes.Kind.VESPER else class_build.active_rank(Branch.RETORT) > 0
			female_model.motion.accent = primary_serial % 2 == 1
		female_model.sync_pose(moving, ranged_attack_started, dash_time > 0.0, stage == Stage.LOST, pace)
		if hero == Heroes.Kind.VESPER and female_model.motion != null:
			female_model.motion.sync_trigger(primary_windup > 0.0)
	elif not using_witness:
		actor_body.material_override = world.material_for(Color("#fff5d9") if invulnerable > 0.0 else hero_data.color)
	ranged_attack_started = false


func _sync_witness(delta: float, moving: bool, pace: float) -> void:
	if witness_actor == null or witness_actor.kind != hero or (witness_actor.fallen and stage != Stage.LOST):
		if witness_actor != null:
			witness_actor.hide()
			witness_actor.queue_free()
		witness_actor = WitnessVisual.new()
		actor.add_child(witness_actor)
		witness_actor.setup(hero)
	if witness_actor.motion != null:
		witness_actor.motion.steering = steering
		witness_actor.motion.gestures = gestures
	witness_actor.sync_pose(moving, primary_serial, primary_windup > 0.0, dash_time > 0.0, witness.rage >= 4 or witness.charged > 0, witness.charged > 0, pace, witness.recall_left > 0.0)
	if hero == Heroes.Kind.LON:
		if lynx == null:
			lynx = WitnessVisual.new()
			world.add_child(lynx)
			lynx.setup(hero, false, true)
		var point: Vector2 = witness.companion if witness.companion.is_finite() else witness.heel(self)
		lynx.sync_pet(skill_stage.surface_point(point), witness.animal_facing, witness.stride, witness.bite_left, delta)
	elif hero == Heroes.Kind.ASSASSIN and (witness.echo_left > 0.0 or witness_actor.echo.visible):
		witness_actor.sync_echo(skill_stage.surface_point(witness.echo_origin), witness.echo_direction, witness.echo_left, witness.echo_strike)


func _female_visual(kind: Heroes.Kind) -> QuaterniusHeroVisual:
	if female_actors.has(kind):
		return female_actors[kind]
	var visual: QuaterniusHeroVisual = QuaterniusHeroVisual.new()
	actor.add_child(visual)
	var model_path: String = VESPER_MODEL if kind == Heroes.Kind.VESPER else MIRA_MODEL
	var fallback_path: String = VESPER_FALLBACK_MODEL if kind == Heroes.Kind.VESPER else MIRA_FALLBACK_MODEL
	var cast_contact: float = 0.078 if kind == Heroes.Kind.MIRA else 0.043
	var loaded: bool = visual.load_model(model_path, HERO_CLIPS, HERO_MODEL_SCALE, cast_contact)
	if not loaded:
		push_warning("Не удалось загрузить новую модель: " + model_path)
		loaded = visual.load_model(fallback_path)
	if loaded:
		female_actors[kind] = visual
		if kind == Heroes.Kind.VESPER:
			PrototypeWorld.GroveWaylights.light_archer(world.grove_3d, visual)
		return visual
	push_warning("Не удалось загрузить модель героя: " + hero_data.name)
	actor.remove_child(visual)
	visual.free()
	female_actors[kind] = null
	return null


func _sync_enemies(delta: float) -> void:
	_release_enemy_models()
	if sylvaria != null and (queen == null or stage == Stage.THRONE_EXIT) and sylvaria.visible:
		sylvaria.reset()
	var healer_index: int = 0
	var visible_props: Dictionary[Vector2, bool] = {}
	var fallback_count: int = 0
	for enemy: Enemy in enemies:
		if enemy.kind == Foe.BARREL and world.barrel_models.has(enemy.pos):
			visible_props[enemy.pos] = true
			continue
		if enemy.kind == Foe.ROOT and world.root_models.has(enemy.pos):
			visible_props[enemy.pos] = true
			continue
		if enemy.kind == Foe.QUEEN:
			_sync_sylvaria(enemy, delta)
			continue
		if enemy.kind == Foe.HEALER:
			_sync_throne_healer(enemy, healer_index, delta)
			healer_index += 1
			continue
		var pack_guard: bool = enemy.kind == Foe.CRAWLER and _crawler_in_pack(enemy)
		if _sync_enemy_model(enemy, pack_guard, delta):
			continue
		if fallback_count == enemy_visuals.size():
			_resize_pool(enemy_visuals, fallback_count + 1)
		var visual: MeshInstance3D = enemy_visuals[fallback_count]
		visual.show()
		fallback_count += 1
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
		if _is_protected(enemy):
			color = Color("#9e9ddd")
		visual.material_override = world.material_for(color)
		visual.material_overlay = crawler_pack_overlay if pack_guard else _hit_overlay(enemy.flash)
	for index: int in range(fallback_count, enemy_visuals.size()):
		enemy_visuals[index].hide()
	for index: int in range(healer_index, throne_healer_models.size()):
		throne_healer_models[index].hide()
	for spot: Vector2 in world.barrel_models:
		world.barrel_models[spot].visible = visible_props.has(spot)
	for spot: Vector2 in world.root_models:
		world.root_models[spot].visible = visible_props.has(spot)


func _sync_sylvaria(enemy: Enemy, delta: float) -> void:
	if sylvaria == null:
		sylvaria = SylvariaVisual.new()
		animated_enemy_root.add_child(sylvaria)
	var clip: StringName = &"Idle"
	var fraction: float = fposmod(throne_time / 2.6, 1.0)
	var height: float = 0.0
	var light: float = 0.0
	var spell: Color = Color("#d898e9")
	if queen_intro_left > 0.0:
		var elapsed: float = QUEEN_INTRO_DURATION - queen_intro_left
		var from_seat: float = enemy.pos.y - THRONE_SEAT.y
		height = 0.29 - smoothstep(37.0, 46.0, from_seat) * 0.09
		height -= smoothstep(48.0, 58.0, from_seat) * 0.11 + smoothstep(59.0, 68.0, from_seat) * 0.09
		if elapsed < QUEEN_RISE_START:
			clip = &"ThroneStill"
			fraction = elapsed / 1.20
		elif elapsed < QUEEN_APPROACH_START:
			clip = &"ThroneRise"
			fraction = inverse_lerp(QUEEN_RISE_START, QUEEN_APPROACH_START, elapsed)
		else:
			clip = &"Walk"
			fraction = fposmod(queen_walk_distance / SylvariaVisual.STRIDE + 0.17, 1.0)
	elif queen_cast != QueenCast.NONE:
		var contact: float = 0.49
		match queen_cast:
			QueenCast.OPENING, QueenCast.FAN:
				clip = &"ThornFan"
				spell = Color("#f0a365") if phase == 3 else Color("#dc8eeb")
			QueenCast.SUMMON:
				clip = &"Summon"
				contact = 0.53
				spell = Color("#a7e6a1")
			QueenCast.WITHERING:
				clip = &"Withering"
				contact = 0.52
				spell = Color("#fc6378")
		var windup: float = QUEEN_CAST_WINDUP[queen_cast]
		var recovery: float = QUEEN_CAST_RECOVERY[queen_cast]
		var charge: float = clampf(1.0 - (queen_cast_left - recovery) / windup, 0.0, 1.0)
		fraction = contact * charge if queen_cast_left > recovery else lerpf(contact, 1.0, 1.0 - queen_cast_left / recovery)
		light = smoothstep(0.12, 0.84, charge) * smoothstep(0.0, 0.25, queen_cast_left)
	elif beam_charge > 0.0 or queen_beam_tail > 0.0:
		clip = &"DoomBeam"
		spell = Color("#ff694c")
		var charge: float = 1.0 - beam_charge / QUEEN_BEAM_WINDUP
		fraction = 0.62 * charge if beam_charge > 0.0 else lerpf(0.62, 1.0, 1.0 - queen_beam_tail / QUEEN_BEAM_RECOVERY)
		light = charge * smoothstep(0.0, 0.2, maxf(beam_charge, queen_beam_tail))
	elif intermission > 0.0:
		clip = &"Spiral"
		fraction = fposmod((8.0 - intermission) / 1.93, 1.0)
		light = 0.68 + sin(fraction * TAU * 2.0) * 0.21
	elif queen_moving:
		clip = &"Walk"
		fraction = fposmod(queen_walk_distance / SylvariaVisual.STRIDE, 1.0)
	var overlay: StandardMaterial3D = _hit_overlay(enemy.flash)
	sylvaria.sync(PrototypeWorld.ground_point(enemy.pos, height), queen_facing, clip, fraction, light, spell, throne_time, overlay, delta)


func _sync_throne_healer(enemy: Enemy, index: int, delta: float) -> void:
	if index == throne_healer_models.size():
		var figure: SylvariaHealerVisual = SylvariaHealerVisual.new()
		animated_enemy_root.add_child(figure)
		throne_healer_models.append(figure)
	var healer: SylvariaHealerVisual = throne_healer_models[index]
	if healer.subject != enemy.get_instance_id():
		healer.subject = enemy.get_instance_id()
		healer.recoil.clear()
	var appearance: float = 1.0 - enemy.heal_appear_left / HEALER_APPEAR_TIME
	var cast: float = 1.0 - enemy.heal_charge_left / HEALER_CAST_WINDUP if enemy.heal_charge_left > 0.0 else 0.0
	var pulse: float = enemy.heal_pulse_left / HEALER_PULSE_TIME
	healer.sync(PrototypeWorld.ground_point(enemy.pos), PrototypeWorld.ground_point(queen.pos), appearance, cast, pulse, throne_time, delta)


func _sync_enemy_model(enemy: Enemy, pack_guard: bool, delta: float) -> bool:
	if not ENEMY_MODELS.has(enemy.kind) or enemy.kind in unavailable_enemy_models:
		return false
	var greenhouse: bool = enemy.district == GroveEncounters.District.GREENHOUSE
	var spot: Vector3 = PrototypeWorld.ground_point(enemy.pos, world.greenhouse_floor_height if greenhouse else 0.0)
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
	model.sync_pose(spot, facing, enemy.windup, enemy.charge_left, enemy.bite_sequence, false, delta)
	var overlay_material: Material = _hit_overlay(enemy.flash)
	var covered: bool = _is_protected(enemy)
	if greenhouse:
		var guardian: bool = enemy.kind == Foe.GUARDIAN
		var ward: float = 0.70 if guardian else (0.52 if covered else 0.0)
		var impact: float = enemy.guard_source_left / GUARDIAN_PULSE_TIME if guardian else (enemy.flash / ENEMY_HIT_TIME if covered else 0.0)
		model.sync_greenhouse(1.0 - enemy.greenhouse_emergence_left / GREENHOUSE_EMERGENCE_TIME, ward, impact, time + enemy.pos.x * 0.007)
	if pack_guard:
		overlay_material = crawler_pack_overlay
	elif covered and not greenhouse:
		overlay_material = enemy_ward_overlay
	model.set_overlay(overlay_material)
	return true


func _release_enemy_models() -> void:
	for key: Enemy in animated_enemies.keys():
		if key in enemies:
			continue
		var model: BrambleEnemyVisual = animated_enemies[key]
		if model.recoil.falling and stage in [Stage.GROVE, Stage.PORTAL, Stage.THRONE]:
			continue
		model.release()
		var pool: Array = enemy_model_pool[key.kind]
		pool.append(model)
		animated_enemies.erase(key)


func _hit_overlay(remaining: float) -> StandardMaterial3D:
	if remaining <= 0.0:
		return null
	var progress: float = smoothstep(0.0, ENEMY_HIT_TIME, remaining)
	var level: int = clampi(ceili(progress * HIT_FADE_LEVELS) - 1, 0, HIT_FADE_LEVELS - 1)
	return enemy_hit_overlays[level]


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
		visual.mesh = preload("res://art/environment/pickups/rosebud.res") if gem.healing > 0.0 else preload("res://art/environment/pickups/shard.res")
		visual.position = skill_stage.surface_point(gem.pos, 0.19)
		visual.scale = Vector3.ONE * (0.39 if gem.healing > 0.0 else 0.34)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_resize_pool(shot_visuals, shots.size())
	for index: int in shots.size():
		var shot: Shot = shots[index]
		var visual: MeshInstance3D = shot_visuals[index]
		visual.position = skill_stage.surface_point(shot.pos, 0.39 if shot.queen_thorn else 0.37)
		if shot.dart_effect:
			if shot.art == Art.SHADE and shot.age < 0.06 and shot.cast_offset.is_zero_approx() and shot.source_position == class_effects.dash_origin:
				var echo: QuaterniusHeroVisual = skill_stage.shade
				if echo != null and echo.visible and echo.motion != null and echo.motion.accessory != null:
					shot.cast_offset = echo.motion.cast_point() - skill_stage.surface_point(shot.source_position, 0.37)
			visual.position += SkillStage.dart_offset(shot, shot.pos)
			visual.mesh = preload("res://art/heroes/vesper/shadow-feather.res")
			visual.material_override = skill_stage.feathers[SkillStage.projectile_style(shot)]
			visual.rotation = Vector3(PI * 0.5, atan2(shot.velocity.x, shot.velocity.y), 0.0)
			visual.rotate_object_local(Vector3.UP, 0.24 * sin(shot.age * 27.0))
			visual.scale = Vector3.ONE * (0.42 if shot.critical else 0.33)
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if shot.art in [Art.GLASS, Art.VOLLEY, Art.RAM, Art.SEAL]:
			var form: SkillStage.Forms.Form = SkillStage.Form.QUARTZ
			if shot.art == Art.VOLLEY:
				form = SkillStage.Form.THORN
			elif shot.art != Art.GLASS:
				form = SkillStage.Form.CRESCENT
			visual.mesh = skill_stage.models[form]
			visual.material_override = null
			visual.rotation = Vector3(shot.age * 8.0, -shot.velocity.angle() + PI * 0.5, 0.24)
			visual.scale = Vector3.ONE * (0.32 if form == SkillStage.Form.THORN else 0.45)
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if shot.hostile:
			if queen_thorn_mesh == null:
				queen_thorn_mesh = SylvariaVisual.thorn_mesh()
				queen_thorn_material.shader = SYLVARIA_THORN
				hostile_thorn_material.shader = SYLVARIA_THORN
				hostile_thorn_material.set_shader_parameter("magic", Color("#ff4635"))
			visual.mesh = queen_thorn_mesh
			var width: float = 1.41 if shot.queen_thorn else 1.17
			var length: float = 1.06 if shot.queen_thorn or shot.source == SHOOTER_HIT_SOURCE else 0.79
			visual.scale = Vector3(width, width, length)
			visual.rotation = Vector3(0.0, atan2(shot.velocity.x, shot.velocity.y), 0.0)
			visual.material_override = queen_thorn_material if shot.queen_thorn else hostile_thorn_material
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		visual.mesh = world.gem_mesh
		visual.scale = Vector3(0.09, 0.08, 0.30)
		visual.rotation = Vector3(0.0, atan2(-shot.velocity.x, -shot.velocity.y), 0.0)
		visual.material_override = world.material_for(hero_data.color)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _resize_pool(pool: Array[MeshInstance3D], count: int) -> void:
	while pool.size() < count:
		var item: MeshInstance3D = MeshInstance3D.new()
		world.add_child(item)
		pool.append(item)
	for index: int in pool.size():
		pool[index].visible = index < count


func _draw_projected_combat() -> void:
	if menu in [Menu.EPILOGUE, Menu.EXPEDITION, Menu.WAKE_PATH, Menu.WAKE_RELIC, Menu.BIOME_BRANCH, Menu.BIOME_KIT, Menu.BIOME_MANUAL, Menu.MASTERY, Menu.BIOME_TRAVEL, Menu.RETRAIN]:
		return
	if menu in [Menu.HOME, Menu.HERO_SELECT, Menu.MIRA_PROLOGUE, Menu.GLOSSARY, Menu.GLOSSARY_BUILD, Menu.SETTINGS, Menu.HISTORY, Menu.HISTORY_RESULT, Menu.REFUGE]:
		return
	if stage == Stage.THRONE and queen_intro_left > 0.0:
		_draw_throne_arrival(QUEEN_INTRO_DURATION - queen_intro_left)
	if stage == Stage.GROVE and time >= ALTAR_START and not altar_done and world.capture_visuals.altar_lights.is_empty():
		_ring(ALTAR, GroveMap.ALTAR_RADIUS, INK, 7.0)
		_ring(ALTAR, GroveMap.ALTAR_RADIUS, Color(GOLD, 0.6), 2.5)
		if altar_charge > 0.0:
			_ring(ALTAR, GroveMap.ALTAR_RADIUS, GOLD, 5.0, -PI / 2.0, TAU * altar_charge / ALTAR_HOLD_TIME)
	if stage == Stage.GROVE:
		_draw_district_progress()
		_draw_ambush()
	if seal_available:
		_ring(seal_position, 24.0, GOLD, 3.0)
	if slash_time > 0.0:
		AttackEffects.draw_glaive(screen_effects, slash_origin, slash_aim, slash_radius, slash_angle, slash_time / SLASH_DURATION, _project_position)
	skill_traces.casting_hand = Vector2.INF
	if hero == Heroes.Kind.LON and witness_actor != null and witness_actor.current in [&"Strike", &"Return"]:
		skill_traces.casting_hand = camera_3d.unproject_position(witness_actor.cast_point())
	skill_traces.paint(screen_effects, self, floor_projection, height_projection, skill_stage)
	attack_effects.draw_impacts(screen_effects, floor_projection, height_projection * 0.37, _project_position)
	feedback.numbers.draw(screen_effects, camera_3d, _project_position(player), hud.minimap.get_global_rect(), hud.build_panel.get_global_rect())
	_draw_enemy_support(screen_effects)
	_draw_ram_feedback(screen_effects)
	_draw_heal_feedback(screen_effects)
	mira_alchemy_visuals.draw_flasks(screen_effects, camera_3d, flasks)
	if stage == Stage.WAKE:
		wake.draw(screen_effects, _project_position)
	if stage == Stage.CRADLE:
		cradle.draw(screen_effects, _project_position)
	if stage == Stage.WATERWORKS and waterworks.warden_target != null and waterworks.warden_target.hp > 0.0:
		var target: Enemy = waterworks.warden_target
		if not waterworks.level.navigation.expanded:
			var chief: WaterworksRun.Warden = waterworks.level.warden
			if chief.vent_left > WaterworksRun.Warden.VENT_BURST:
				var alert: Vector2 = Vector2(chief.vent.global_position.x, chief.vent.global_position.z) / WORLD_SCALE
				var radius: float = WaterworksRun.Warden.VENT_RADIUS / WORLD_SCALE
				var pulse: float = (chief.vent_left - WaterworksRun.Warden.VENT_BURST) / WaterworksRun.Warden.VENT_WARNING
				_ring(alert, radius, Color("#281217"), 5.0)
				_ring(alert, radius, Color("#ff9256"), 2.7)
				_ring(alert, radius * pulse, Color("#ffe4ac"), 2.1)
			var vulnerable: bool = chief.state == WaterworksRun.Warden.State.RECOVERY
			EncounterMeter.draw(screen_effects, "Смотритель шлюзов", target.hp / target.max_hp, [0.70, 0.35], waterworks.warden_state(), vulnerable)
			EncounterMeter.bearing(screen_effects, _project_position(target.pos) + Vector2.UP * 52.0, GOLD)
	for enemy: Enemy in enemies:
		if enemy.windup > 0.0 and stage in [Stage.GROVE, Stage.PORTAL]:
			_draw_windup(enemy)
		if enemy.healing_barrel:
			var marker: Vector2 = _project_position(enemy.pos) - Vector2(0.0, 23.0)
			screen_effects.draw_circle(marker, 9.0, INK, true, -1.0, true)
			screen_effects.draw_line(marker - Vector2(5, 0), marker + Vector2(5, 0), MINT, 3.0, true)
			screen_effects.draw_line(marker - Vector2(0, 5), marker + Vector2(0, 5), MINT, 3.0, true)
	if sweep_flash > 0.0:
		_draw_golem_sector(screen_effects, sweep_pos, sweep_direction, sweep_flash / GOLEM_IMPACT_TIME)
	if stage == Stage.THRONE:
		if queen != null and queen_intro_left <= 0.0:
			_draw_queen_health(screen_effects, Vector2(432.0, 92.0))
		if queen != null:
			_draw_sylvaria_attacks()
			if queen_intro_left <= 0.0:
				_draw_duel_marker()
	elif stage == Stage.THRONE_EXIT:
		var phase_in: float = smoothstep(0.0, 0.9, throne_exit_open)
		_ring(THRONE_EXIT_POINT, THRONE_EXIT_RADIUS, Color(WARD, phase_in * 0.62), 2.0)
		_ring(THRONE_EXIT_POINT, THRONE_EXIT_RADIUS - 5.0, Color(WARD, phase_in * 0.34), 1.1)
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


func _draw_sylvaria_attacks() -> void:
	thorn_bloom.draw(screen_effects, _project_position)
	var recovery: float = QUEEN_CAST_RECOVERY[queen_cast]
	var charging: bool = queen_cast_left > recovery
	var effect_color: Color = Color("#d88fe7")
	if charging and queen_cast in [QueenCast.OPENING, QueenCast.FAN]:
		var opening: bool = queen_cast == QueenCast.OPENING
		var count: int = QUEEN_OPENING_SHOTS if opening else (7 if phase < 3 else 11)
		var spread: float = QUEEN_OPENING_SPREAD if opening else 0.14
		var charge: float = 1.0 - (queen_cast_left - recovery) / QUEEN_CAST_WINDUP[queen_cast]
		if phase == 3:
			effect_color = Color("#ffae80")
		for index: int in count:
			var angle: float = queen_facing.angle() + (float(index) - float(count - 1) * 0.5) * spread
			var axis: Vector2 = Vector2.from_angle(angle)
			var start: Vector2 = queen.pos + axis * 26.0
			var end: Vector2 = queen.pos + axis * lerpf(123.0, 242.0, charge)
			screen_effects.draw_line(_project_position(start), _project_position(end), Color(effect_color, 0.17 + charge * 0.42), 1.0 + charge, true)
			var seed: Vector2 = queen.pos + axis * lerpf(36.0, 169.0, charge)
			screen_effects.draw_circle(_project_position(seed), 1.25 + 1.10 * charge, Color(effect_color, 0.82), true, -1.0, true)
	elif queen_cast == QueenCast.SUMMON:
		var progress: float = 1.0 - queen_cast_left / (QUEEN_CAST_WINDUP[queen_cast] + recovery)
		var bloom: float = sin(progress * PI)
		for index: int in HEALER_COUNT:
			var point: Vector2 = _queen_healer_position(index)
			var shape: Color = Color(MINT, bloom * 0.75)
			_ring(point, lerpf(29.0, 15.0, progress), shape, 2.25)
			_ring(point, 21.0 + bloom * 7.0, Color(MINT, bloom * 0.33), 2.0, progress * TAU, PI)
	if intermission > 0.0 and beam_charge <= 0.0 and queen_beam_tail <= 0.0:
		var age: float = clampf(1.0 - spiral_time / 0.21, 0.0, 1.0)
		for curl: int in 4:
			_ring(queen.pos, 26.0 + age * 28.0, Color(effect_color, 0.61 * (1.0 - age)), 2.4, spiral_angle + curl * TAU / 4.0, PI * 0.31)
	if beam_charge > 0.0 or beam_flash > 0.0:
		_draw_sylvaria_beam()


func _draw_duel_marker() -> void:
	var radius: float = PLAYER_RADIUS + 5.0
	var color: Color = Color("#84f6eb") if dash_time <= 0.0 else Color.WHITE
	for angle: float in [0.0, PI]:
		_ring(player, radius, Color(INK, 0.93), 4.0, angle - 0.97, 1.94, 12)
		_ring(player, radius, color, 1.65, angle - 0.97, 1.94, 12)
	var at: Vector2 = _project_position(player + Vector2.DOWN * radius)
	screen_effects.draw_circle(at, 3.2, INK, true, -1.0, true)
	screen_effects.draw_circle(at, 1.8, color, true, -1.0, true)


func _draw_sylvaria_beam() -> void:
	var releasing: bool = beam_flash > 0.0
	var reach: float = beam_length if releasing else THRONE_RADIUS
	if not releasing:
		var cover: int = _pillar_hit(queen.pos, queen.pos + beam_direction * reach, 33.0)
		if cover >= 0:
			reach = (pillars[cover] - queen.pos).dot(beam_direction)
	var aim_end: Vector2 = queen.pos + beam_direction * reach
	var flank: Vector2 = beam_direction.orthogonal() * 27.0
	var charge: float = beam_flash / 0.23 if releasing else 1.0 - beam_charge / QUEEN_BEAM_WINDUP
	var tint: Color = Color("#fa865e")
	var end_a: Vector2 = _project_position(aim_end - flank)
	var end_b: Vector2 = _project_position(aim_end + flank)
	var start_a: Vector2 = _project_position(queen.pos - flank)
	var start_b: Vector2 = _project_position(queen.pos + flank)
	screen_effects.draw_colored_polygon(PackedVector2Array([start_a, end_a, end_b, start_b]), Color(tint, charge * (0.36 if releasing else 0.15)))
	screen_effects.draw_line(start_a, end_a, Color(tint, 0.21 + charge * 0.35), 1.4, true)
	screen_effects.draw_line(start_b, end_b, Color(tint, 0.21 + charge * 0.35), 1.4, true)
	var origin: Vector2 = _project_position(queen.pos)
	var end: Vector2 = _project_position(aim_end)
	if releasing:
		screen_effects.draw_line(origin, end, Color(tint, charge * 0.69), 11.0 + charge * 9.0, true)
		screen_effects.draw_line(origin, end, Color(Color("#fff0bd"), charge * 0.92), 3.0 + charge * 3.0, true)
	else:
		var spark: Vector2 = origin.lerp(end, charge)
		screen_effects.draw_line(origin, spark, Color(tint, 0.27 + charge * 0.57), 2.0, true)
		screen_effects.draw_circle(spark, 2.8 + charge * 2.0, Color(tint, 0.8), true, -1.0, true)


func _draw_windup(enemy: Enemy) -> void:
	match enemy.kind:
		Foe.GOLEM:
			var progress: float = clampf(1.0 - enemy.windup / GOLEM_WINDUP, 0.0, 1.0)
			_draw_golem_sector(screen_effects, enemy.pos, enemy.attack_direction, 1.0, progress)
		Foe.ROGACH:
			_draw_rogach_lane(screen_effects, enemy)
		Foe.SHOOTER:
			var power: float = smoothstep(0.02, 1.0, 1.0 - enemy.windup / SHOOTER_WINDUP)
			var point: Vector2 = _project_position(enemy.pos + enemy.attack_direction * 21.0) + height_projection * 0.86
			screen_effects.draw_circle(point, 3.0 + power * 5.5, Color("#ff321c", power * 0.43), true, -1.0, true)
			screen_effects.draw_circle(point, 1.4 + power * 2.0, Color("#ffe39a", power), true, -1.0, true)


func _draw_ambush() -> void:
	var progress: float = _ambush_progress()
	if progress <= 0.0:
		return
	var fade: float = smoothstep(0.0, 0.2, progress)
	for point: Vector2 in altar_wave:
		var heavy: bool = altar_wave[point] == Foe.ROGACH
		var ranged: bool = altar_wave[point] == Foe.SHOOTER
		var size: float = 23.0 if heavy else (19.0 if ranged else 13.0)
		var tint: Color = Color("#ffc276") if ranged else Color("#ff795a")
		_ring(point, size + 4.0, Color(INK, 0.72 * fade), 4.0)
		_ring(point, size + 4.0, Color(tint, 0.86 * fade), 2.0, -PI * 0.5, TAU * progress)
		_ring(point, size * (1.45 - progress), Color(tint, 0.44 * fade), 1.4)
		var center: Vector2 = _project_position(point)
		var length: float = 6.0 if heavy else 4.0
		screen_effects.draw_line(center + Vector2.UP * length, center + Vector2.DOWN * length, Color(tint, fade), 2.0, true)
		screen_effects.draw_line(center + Vector2.LEFT * 3.0, center + Vector2.RIGHT * 3.0, Color(tint, fade), 1.2, true)


func _draw_district_progress() -> void:
	var roots_remaining: int = grove_encounters.remaining[GroveEncounters.District.ROOTS]
	if roots_remaining != 0:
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
	if world.capture_visuals.garden_lights.is_empty():
		_ring(garden, GroveEncounters.RADIUS, Color("#a585a5"), 3.0)


func _ring(origin: Vector2, radius: float, color: Color, width: float, start: float = 0.0, sweep: float = TAU, segments: int = 24) -> void:
	var path: PackedVector2Array = []
	for index: int in segments + 1:
		var angle: float = start + sweep * float(index) / float(segments)
		path.append(_project_position(origin + Vector2.from_angle(angle) * radius))
	screen_effects.draw_polyline(path, color, width, true)
