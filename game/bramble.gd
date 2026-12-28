@abstract
extends Node3D

enum Stage { GROVE, PORTAL, THRONE, WON, LOST, WATERWORKS, THRONE_EXIT }
enum Foe { CRAWLER, SHOOTER, GOLEM, QUEEN, GUARDIAN, BARREL, ROOT, ROGACH, HEALER }
enum QueenCast { NONE, OPENING, FAN, SUMMON, WITHERING }
enum Menu {
	NONE, HOME, HERO_SELECT, GLOSSARY, GLOSSARY_BUILD, SETTINGS, HISTORY, HISTORY_RESULT,
	UPGRADE, REPLACE_SKILL, PAUSE, RESULT, ALTAR_REWARD, MIRA_PROLOGUE, REFUGE, BANISH,
}

const GroveMap = preload("res://game/grove_map.gd")
const GroveEncounters = preload("res://game/grove_encounters.gd")
const GroveNavigation = preload("res://game/grove_navigation.gd")
const ThornBloom = preload("res://game/thorn_bloom.gd")
const SylvariaBar = preload("res://game/sylvaria_bar.gd")
const CENTER := Vector2(640, 372)
const HALF_SCREEN := Vector2(640, 360)
const GROVE_ZOOM: float = 1.15
const THRONE_ZOOM: float = 0.76
const HUD_MARGIN: float = 94.0
const GROVE := GroveMap.BOUNDS
const ALTAR := GroveMap.ALTAR
const THRONE_RADIUS: float = 430.0
const THRONE_SAFE_RADIUS: float = 290.0
const THRONE_SEAT: Vector2 = CENTER + Vector2.UP * (THRONE_RADIUS + 41.0)
const THRONE_ENTRY: Vector2 = CENTER + Vector2.DOWN * (THRONE_RADIUS - 82.0)
const THRONE_EXIT_POINT: Vector2 = CENTER + Vector2.DOWN * (THRONE_RADIUS - 31.0)
const THRONE_EXIT_RADIUS: float = 27.0
const QUEEN_INTRO_DURATION: float = 6.87
const QUEEN_RISE_START: float = 0.52
const QUEEN_APPROACH_START: float = 2.32
const QUEEN_DAIS_STEP: float = 29.5
const QUEEN_OPENING_SHOTS: int = 9
const QUEEN_OPENING_SPREAD: float = 0.16
const QUEEN_CAST_WINDUP: Array[float] = [0.0, 0.67, 0.60, 0.79, 0.80]
const QUEEN_CAST_RECOVERY: Array[float] = [0.0, 0.47, 0.45, 0.46, 0.51]
const QUEEN_BEAM_WINDUP: float = 1.25
const QUEEN_BEAM_RECOVERY: float = 0.53
const QUEEN_SHIELD_TIME: float = 8.0
const QUEEN_PHASE_HP: Array[float] = [0.65, 0.30]
const QUEEN_WRATH_WARNING: float = 1.5
const QUEEN_WALK_SPEED: float = 79.0
const QUEEN_RUN_SPEED: float = 103.0
const PORTAL := GroveMap.PORTAL
const BOSS_LIMIT := 110.0
const LEVEL_CAP := 12
const ALTAR_START := 26.0
const ALTAR_HOLD_TIME: float = 9.0
const ALTAR_HEAL := 48.0
const ALTAR_DAMAGE_BONUS := 0.15
const GUARDIAN_TIMES: Array[float] = [70.0, 125.0, 150.0, 165.0, 180.0, 195.0]
const GUARDIAN_RANGE := 175.0
const GUARDIAN_REDUCTION := 0.50
const GUARDIAN_PULSE_TIME: float = 0.27
const GREENHOUSE_EMERGENCE_TIME: float = 0.57
const CRAWLER_REACH: float = 42.0
const CRAWLER_PACK_RADIUS: float = 76.0
const CRAWLER_PACK_ALLIES: int = 2
const CRAWLER_PACK_DAMAGE_FACTOR: float = 0.50
const GOLEM_START := 115.0
const SHOOTER_WINDUP: float = 0.32
const SHOOTER_RANGE: float = 440.0
const SHOOTER_HIT_SOURCE: String = "Выстрел стрелка"
const GOLEM_WINDUP: float = 0.95
const GOLEM_REACH: float = CRAWLER_REACH * 3.0
const GOLEM_HALF_ANGLE: float = PI / 3.0
const GOLEM_IMPACT_TIME: float = 0.23
const ROGACH_WINDUP: float = 0.55
const ROGACH_RANGE: float = 245.0
const ROGACH_CHARGE_TIME: float = 0.65
const ROGACH_START_SPEED: float = 280.0
const ROGACH_END_SPEED: float = 560.0
const ROGACH_TRAVEL: float = (ROGACH_START_SPEED + ROGACH_END_SPEED) * 0.5 * ROGACH_CHARGE_TIME
const HEALER_COUNT: int = 4
const HEALER_SPAWN_HP_FRACTION: float = 0.80
const HEALER_INTERVAL: float = 2.2
const HEALER_CAST_WINDUP: float = 0.53
const HEALER_APPEAR_TIME: float = 0.72
const HEALER_HEAL_FRACTION: float = 0.018
const HEALER_PULSE_TIME: float = 0.36
const ENEMY_HIT_TIME: float = 0.12
const SLASH_DURATION: float = 0.19
const RAM_IMPACT_DURATION: float = 0.25
const HEAL_FEEDBACK_DURATION: float = 0.65
const WAVES := [
	{"until": 50.0, "name": "Тихая роща", "interval": 1.90, "count": 1, "cap": 28, "shooters": 0.0},
	{"until": 145.0, "name": "Осада терновника", "interval": 1.56, "count": 2, "cap": 48, "shooters": 0.21},
	{"until": 205.0, "name": "Последний натиск", "interval": 1.12, "count": 3, "cap": 65, "shooters": 0.35},
]
const PLAYER_RADIUS := 13.0
const MIRA_FLASK_RANGE: float = 375.0
const INK := Color("#101520")
const GOLD := Color("#efc67a")
const MINT := Color("#68e0b9")
const DANGER := Color("#ff365f")
const SWORD_EDGE: Color = Color("#edf2ef")
const WARD := Color("#b7a1ef")
const HUD = preload("res://game/hud.gd")
const MiraPrologue = preload("res://game/mira_prologue.gd")
const Glossary = preload("res://game/glossary.gd")
const GrovePauseMap = preload("res://game/grove_pause_map.gd")
const RunHistory = preload("res://game/run_history.gd")
const RefugeProgress = preload("res://game/refuge_progress.gd")
const RootProfile = preload("res://game/root_profile.gd")
const RootRun = preload("res://game/root_run.gd")
const RootKind = RootProfile.NodeKind
const SETTINGS_PATH: String = "user://settings.cfg"
const SELECT_HERO_ON_RELOAD: StringName = &"bramble_select_hero_on_reload"
const Heroes = preload("res://game/heroes.gd")
const RunSkills = preload("res://game/run_skills.gd")
const AttackEffects = preload("res://game/attack_effects.gd")
const SporeTraps = preload("res://game/spore_traps.gd")
const GameAudio = preload("res://game/game_audio.gd")
const ClassBuild = preload("res://game/class_build.gd")
const ClassEffects = preload("res://game/class_effects.gd")
const Branch = ClassBuild.Branch
const Fusion = ClassBuild.Fusion
const PICKUP_RANGE := 92.0
const DRILL_BONUS: float = 0.03
const QUEEN_HEALTH: float = 14000.0

class Enemy:
	var kind: Foe
	var pos: Vector2
	var hp: float
	var max_hp: float
	var radius: float
	var terrain_radius: float
	var speed: float
	var attack: float = 1.4
	var flash: float
	var slow_time: float
	var windup: float
	var attack_direction := Vector2.RIGHT
	var charge_left: float = 0.0
	var charge_hit: bool = false
	var bite_sequence: int = 0
	var guard_source_left: float = 0.0
	var guard_source_position: Vector2 = Vector2.ZERO
	var greenhouse_emergence_left: float = 0.0
	var heal_pulse_left: float = 0.0
	var heal_appear_left: float = 0.0
	var heal_charge_left: float = 0.0
	var frost_mark: bool = false
	var frost_slow: float = 0.0
	var guard_break: float = 0.0
	var thorn_ready_at: float = 0.0
	var sword_ready_at: float = 0.0
	var venom_left: float = 0.0
	var venom_tick: float = 0.0
	var venom_stacks: int = 0
	var venom_stack_left: float = 0.0
	var carrier_left: float = 0.0
	var residue: float = 0.0
	var residue_left: float = 0.0
	var residue_tick: float = 0.0
	var protected_by: Enemy
	var district := -1
	var district_objective := false
	var healing_barrel := false
	var route: PackedVector2Array = []
	var route_index: int = 0
	var route_goal: Vector2 = Vector2.ZERO
	var route_retry_at: float = 0.0

	func _init(type: Foe, origin: Vector2, health: float, size: float, pace: float) -> void:
		kind = type
		pos = origin
		hp = health
		max_hp = health
		radius = size
		terrain_radius = 32.0 if type == Foe.GOLEM else size
		speed = pace


class RamImpact:
	var position: Vector2
	var angle: float
	var remaining: float = RAM_IMPACT_DURATION

	func _init(point: Vector2, direction: Vector2) -> void:
		position = point
		angle = direction.angle()


class Shot:
	var pos: Vector2
	var velocity: Vector2
	var age: float
	var life: float
	var power: float
	var hostile: bool
	var class_center: bool = false
	var class_edge: float = 0.0
	var dart_effect: bool = false
	var queen_thorn: bool = false
	var critical: bool = false
	var bonus_pierces: int = 0
	var source_position: Vector2
	var secondary: bool = false
	var damage_skill: String = ""
	var source: String
	var pierces: bool
	var returns: bool
	var returning: bool
	var hits: Array[Enemy] = []

	func _init(origin: Vector2, motion: Vector2, ttl: float, damage: float, enemy_shot: bool, damage_source: String = "") -> void:
		pos = origin
		source_position = origin
		velocity = motion
		life = ttl
		power = damage
		hostile = enemy_shot
		source = damage_source


class Gem:
	var pos: Vector2
	var value: int
	var healing: float

	func _init(origin: Vector2, amount: int, recovery: float) -> void:
		pos = origin
		value = amount
		healing = recovery


class Flask:
	var origin: Vector2
	var target: Vector2
	var duration: float
	var age: float = 0.0

	func _init(start: Vector2, destination: Vector2, flight_time: float) -> void:
		origin = start
		target = destination
		duration = flight_time


class AcidPool:
	var pos: Vector2
	var end: Vector2
	var strip: bool = false
	var radius: float
	var remaining: float
	var age: float = 0.0
	var tick_left := 0.0
	var damage: float
	var damage_skill: String = ""
	var growth: float = 0.0
	var max_radius: float = 0.0
	var strength: float = 0.0
	var quarantine_ready: bool = true

	func _init(origin: Vector2, size: float, duration: float, damage_per_tick: float) -> void:
		pos = origin
		end = origin
		radius = size
		remaining = duration
		damage = damage_per_tick


@onready var hud: HUD = $Interface/HUD
var mira_prologue: MiraPrologue
var grove_encounters: GroveEncounters = GroveEncounters.new()
var spore_traps: SporeTraps = SporeTraps.new(GroveMap.NESTS[GroveEncounters.District.GARDEN].position)
var rng := RandomNumberGenerator.new()
var stage: Stage = Stage.GROVE
var menu: Menu = Menu.HOME
var run_started: bool = false
var default_auto_aim: bool = true
var fullscreen: bool = false
var settings_from_pause: bool = false
var player := GroveMap.SPAWN
var grove_trunks: Array[Vector3] = []
var active_root_obstacles: Array[Vector3] = []
var river_banks: Array[Rect2] = GroveMap.river_obstacles()
var grove_walls: Array[Rect2] = river_banks
var grove_navigation: GroveNavigation = GroveNavigation.new()
var barrel_count := 0
var aim := Vector2.RIGHT
var dash_direction := Vector2.RIGHT
var hero: Heroes.Kind = Heroes.Kind.VESPER
var hero_data: Heroes.Profile = Heroes.profile(Heroes.Kind.VESPER)
var max_hp := 120.0
var hp := 120.0
var defeat_cause := ""
var time := 0.0
var throne_time := 0.0
var throne_return_stage: Stage = Stage.GROVE
var throne_return_position: Vector2 = Vector2.ZERO
var throne_return_enemies: Array[Enemy] = []
var throne_return_gems: Array[Gem] = []
var throne_return_barrels: int = 0
var throne_return_seal: bool = false
var auto_aim := true
var dash_cooldown := 0.0
var dash_time := 0.0
var invulnerable := 0.0
var fire_cooldown := 0.0
var spawn_cooldown := 0.0
var wave_index := 0
var sweep_pos := Vector2.ZERO
var sweep_direction: Vector2 = Vector2.RIGHT
var sweep_flash := 0.0
var xp := 0
var level := 1
var drill_rank: int = 0
var class_build: ClassBuild = ClassBuild.new()
var class_effects: ClassEffects = ClassEffects.new()
var combat_stats: Heroes.Stats = Heroes.Stats.new()
var branch_offers: Array[ClassBuild.Branch] = []
var common_offers: Array[RunSkills.Kind] = []
var banish_targets: Array[RunSkills.Kind] = []
var pending_skill: RunSkills.Kind = RunSkills.Kind.VOLLEY
var run_skills: RunSkills = RunSkills.new()
var run_history: RunHistory = RunHistory.new()
var refuge_progress: RefugeProgress = RefugeProgress.new()
var root_profile: RootProfile = RootProfile.new()
var root_run: RootRun = RootRun.new()
var hero_selection_from_refuge: bool = false
var hero_choices: Array[Heroes.Kind] = []
var skill_damage: Dictionary[String, float] = {}
var volley_pending: bool = false
var volley_direction: Vector2 = Vector2.RIGHT
var amber_target: Enemy
var amber_hits: int = 0
var dash_mark_target: Enemy
var acid_casts: int = 0
var carrier_ready: float = 0.0
var sword_angle: float = 0.0
var orbit_elapsed: float = 0.0
var active_strip: AcidPool
var roots_pos: Vector2 = Vector2.ZERO
var roots_left: float = 0.0
var spore_pending: bool = false
var spore_point: Vector2 = Vector2.ZERO
var chain_origin: Enemy
var mine_pos: Vector2 = Vector2.ZERO
var mine_left: float = 0.0
var mutated := false
var seal_available := false
var seal_position := Vector2.ZERO
var golem_spawned := false
var altar_done := false
var altar_charge := 0.0
var altar_reward_claimed := false
var altar_blessing := false
var next_guardian := 0
var banner := ""
var banner_time := 0.0
var enemies: Array[Enemy] = []
var shots: Array[Shot] = []
var gems: Array[Gem] = []
var flasks: Array[Flask] = []
var acid_pools: Array[AcidPool] = []
var ram_hits: Array[Enemy] = []
var breakthrough_contacts: Array[Enemy] = []
var breakthrough_rank: int = 0
var ram_healed := false
var ram_impacts: Array[RamImpact] = []
var heal_feedback_remaining: float = 0.0
var slash_origin := Vector2.ZERO
var slash_aim := Vector2.RIGHT
var slash_radius := 0.0
var slash_angle := 0.0
var slash_time := 0.0
var attack_effects: AttackEffects = AttackEffects.new()
var game_audio: GameAudio = GameAudio.new()
var audio_save_timer: Timer = Timer.new()
var queen: Enemy
var queen_healers_spawned: bool = false
var queen_intro_left: float = 0.0
var queen_cast: QueenCast = QueenCast.NONE
var queen_cast_left: float = 0.0
var queen_facing: Vector2 = Vector2.DOWN
var queen_moving: bool = false
var queen_walk_distance: float = 0.0
var queen_beam_tail: float = 0.0
var phase := 1
var phase_three_safe_until := INF
var intermission := 0.0
var spiral_time := 0.0
var spiral_angle := 0.0
var beam_cooldown := 0.0
var beam_charge := 0.0
var beam_flash := 0.0
var beam_direction := Vector2.RIGHT
var beam_length := 0.0
var beam_plants_bloom: bool = false
var thorn_bloom: ThornBloom = ThornBloom.new()
var pillars: Array[Vector2] = [
	CENTER + Vector2(-168, -139), CENTER + Vector2(168, -139),
	CENTER + Vector2(-168, 139), CENTER + Vector2(168, 139),
]
var pillar_hp: Array[int] = [3, 3, 3, 3]
var move_finger := -1
var touch_origin := Vector2.ZERO
var touch_axis := Vector2.ZERO
var touch_dash := false
var touch_controls := false


func _ready() -> void:
	_update_combat_stats()
	grove_encounters.spawn_requested.connect(_spawn_district_foe)
	grove_encounters.reward_requested.connect(_reward_district)
	grove_encounters.notice_requested.connect(_announce)
	grove_encounters.damage_requested.connect(_hurt)
	for index in GroveMap.BARRELS.size():
		var barrel := _spawn(Foe.BARREL, GroveMap.BARRELS[index])
		barrel.healing_barrel = index % 3 == 2
	_update_camera()
	hud.choice_selected.connect(_choose)
	add_child(game_audio)
	audio_save_timer.one_shot = true
	audio_save_timer.timeout.connect(_save_settings)
	add_child(audio_save_timer)
	hud.audio_level_changed.connect(_on_audio_level_changed)
	_load_settings()
	run_history.load_runs()
	refuge_progress.load_state()
	root_profile.load_state()
	if get_tree().root.has_meta(SELECT_HERO_ON_RELOAD):
		var from_refuge: bool = bool(get_tree().root.get_meta(SELECT_HERO_ON_RELOAD))
		get_tree().root.remove_meta(SELECT_HERO_ON_RELOAD)
		_show_hero_selection(from_refuge)
	else:
		_show_home()


func _reset(from_refuge: bool = false) -> void:
	get_tree().root.set_meta(SELECT_HERO_ON_RELOAD, from_refuge)
	get_tree().reload_current_scene()


func _show_home() -> void:
	if not audio_save_timer.is_stopped():
		audio_save_timer.stop()
		_save_settings()
	menu = Menu.HOME
	game_audio.set_menu_music(true)
	hud.show_home()


func _show_refuge() -> void:
	var arriving: bool = menu != Menu.HERO_SELECT
	menu = Menu.REFUGE
	game_audio.set_menu_music(false)
	hud.show_refuge(hero if run_started else Heroes.Kind.MIRA, refuge_progress.shard_found, refuge_progress.amulet_trace, arriving, refuge_progress.unlocked_heroes)
	hud.refuge_view.root_profile = root_profile


func _show_hero_selection(from_refuge: bool = false) -> void:
	hero_selection_from_refuge = from_refuge
	menu = Menu.HERO_SELECT
	game_audio.set_menu_music(true)
	hero_choices = refuge_progress.unlocked_heroes.duplicate()
	var profiles: Array[Heroes.Profile] = []
	for kind: Heroes.Kind in hero_choices:
		profiles.append(Heroes.profile(kind))
	hud.show_hero_selection(profiles)


func _leave_hero_selection() -> void:
	if hero_selection_from_refuge:
		_show_refuge()
	else:
		_show_home()


func _show_glossary(section: int) -> void:
	menu = Menu.GLOSSARY
	hud.show_glossary(section, QUEEN_HEALTH)


func _show_history() -> void:
	menu = Menu.HISTORY
	hud.show_history(run_history.runs)


func _show_settings() -> void:
	if menu != Menu.SETTINGS:
		settings_from_pause = menu == Menu.PAUSE
	menu = Menu.SETTINGS
	var window_mode: String = "Полноэкранный" if fullscreen else "Оконный"
	var aiming_automatically: bool = auto_aim if settings_from_pause else default_auto_aim
	var aim_mode: String = "Автоприцел" if aiming_automatically else "Прицел мышью"
	hud.show_settings(window_mode, aim_mode, game_audio.levels, settings_from_pause)


func _leave_settings() -> void:
	if settings_from_pause:
		if not audio_save_timer.is_stopped():
			audio_save_timer.stop()
			_save_settings()
		_pause()
	else:
		_show_home()


func _load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		fullscreen = bool(config.get_value("video", "fullscreen", false))
		default_auto_aim = bool(config.get_value("controls", "auto_aim", true))
		for index: int in GameAudio.SETTINGS_KEYS.size():
			var level: float = float(config.get_value("audio", GameAudio.SETTINGS_KEYS[index], game_audio.levels[index]))
			game_audio.set_level(index, level)
	auto_aim = default_auto_aim
	_apply_window_mode()


func _apply_window_mode() -> void:
	var window: Window = get_window()
	var is_fullscreen: bool = window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen != is_fullscreen:
		window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("controls", "auto_aim", default_auto_aim)
	for index: int in GameAudio.SETTINGS_KEYS.size():
		config.set_value("audio", GameAudio.SETTINGS_KEYS[index], game_audio.levels[index])
	var result: Error = config.save(SETTINGS_PATH)
	if result != OK:
		push_warning("Не удалось сохранить настройки: %s" % error_string(result))


func _on_audio_level_changed(channel: int, volume: float) -> void:
	game_audio.set_level(channel, volume)
	audio_save_timer.start(0.24)


func _unhandled_input(event: InputEvent) -> void:
	if menu == Menu.MIRA_PROLOGUE:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			mira_prologue.close_comic()
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		match menu:
			Menu.GLOSSARY, Menu.HISTORY:
				_show_home()
			Menu.HERO_SELECT:
				_leave_hero_selection()
			Menu.REFUGE:
				if not hud.refuge_view.close_details():
					_show_home()
			Menu.GLOSSARY_BUILD:
				_show_glossary(0)
			Menu.SETTINGS:
				_leave_settings()
			Menu.HISTORY_RESULT:
				_show_history()
			Menu.REPLACE_SKILL, Menu.BANISH:
				_show_upgrade_cards()
			Menu.PAUSE:
				_choose(0)
			Menu.NONE:
				_pause()
		return
	if menu != Menu.NONE:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_M or event.keycode == KEY_M:
			hud.toggle_map_overlay()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F10 or event.keycode == KEY_F10:
			match stage:
				Stage.GROVE, Stage.PORTAL:
					_enter_throne()
				Stage.THRONE:
					_leave_throne()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("toggle_aim") and not event.is_echo():
		auto_aim = not auto_aim
	if event is InputEventScreenTouch:
		touch_controls = true
		if not event.pressed and event.index == move_finger:
			move_finger = -1
			touch_axis = Vector2.ZERO
		elif event.pressed and event.position.x < 640 and move_finger == -1:
			move_finger = event.index
			touch_origin = event.position
		elif event.pressed and event.position.distance_to(Vector2(1165, 613)) < 62:
			touch_dash = true
		elif event.pressed and event.position.distance_to(Vector2(1207, 137)) < 32:
			_pause()
	elif event is InputEventScreenDrag and event.index == move_finger:
		touch_axis = ((event.position - touch_origin) / 62.0).limit_length()


func _pause() -> void:
	menu = Menu.PAUSE
	move_finger = -1
	touch_axis = Vector2.ZERO
	var controls := "WASD / стрелки — движение · Пробел / ПКМ — навык · Tab — прицел"
	if touch_controls:
		controls = "Левая половина — движение · Кнопка справа — навык"
	var spoils: String = "Добыча забега · Смола %d · Сердца %d" % [root_run.earned.x, root_run.earned.y]
	hud.show_menu("Пауза", "%s · %s\n%s\n%s" % [hero_data.name, hero_data.role, controls, spoils], [
		"Продолжить", "Настройки", "Выбрать героя заново", "Главное меню",
	])


func _choose(index: int) -> void:
	if menu == Menu.RESULT:
		match index:
			0:
				_reset()
			1:
				_show_home()
			2:
				_show_refuge()
		return
	if menu == Menu.REFUGE:
		match index:
			HUD.REFUGE_DEPART:
				if run_started:
					_reset(true)
				else:
					_show_hero_selection(true)
			HUD.REFUGE_BACK:
				_show_home()
		return
	if menu == Menu.PAUSE and index > 0:
		if index == 1:
			_show_settings()
		elif index == 2:
			_reset()
		else:
			_show_home()
		return
	if menu == Menu.HISTORY:
		if index == run_history.runs.size():
			_show_home()
		else:
			menu = Menu.HISTORY_RESULT
			hud.show_results(run_history.runs[index], true)
		return
	if menu == Menu.HISTORY_RESULT:
		_show_history()
		return
	if menu == Menu.BANISH:
		if index >= 0 and index < banish_targets.size() and root_run.banishes > 0:
			_banish_skill(banish_targets[index])
		_show_upgrade_cards()
		return
	if menu == Menu.REPLACE_SKILL:
		if index == run_skills.slots.size():
			_show_upgrade_cards()
		elif _equip_common(pending_skill, index):
			_resume_play()
		return
	if menu == Menu.HOME:
		match index:
			0:
				if run_started:
					_reset()
				else:
					_show_hero_selection()
			1:
				_show_glossary(0)
			2:
				_show_settings()
			HUD.HOME_REFUGE:
				_show_refuge()
			HUD.HOME_EXIT:
				get_tree().quit()
		return
	if menu == Menu.GLOSSARY:
		if index == Glossary.SECTIONS.size():
			_show_home()
		elif index < Glossary.SECTIONS.size():
			_show_glossary(index)
		else:
			var selected_hero: Heroes.Kind = Heroes.Kind.values()[index - Glossary.SECTIONS.size() - 1]
			menu = Menu.GLOSSARY_BUILD
			hud.show_hero_branches(selected_hero)
		return
	if menu == Menu.GLOSSARY_BUILD:
		_show_glossary(0)
		return
	if menu == Menu.SETTINGS:
		if index == 2:
			_leave_settings()
		else:
			if index == 0:
				fullscreen = not fullscreen
				_apply_window_mode()
			else:
				default_auto_aim = not (auto_aim if settings_from_pause else default_auto_aim)
				auto_aim = default_auto_aim
			_save_settings()
			_show_settings()
			hud.buttons[index].grab_focus()
		return
	if menu == Menu.HERO_SELECT:
		if index == hero_choices.size():
			_leave_hero_selection()
			return
		if index < 0 or index >= hero_choices.size():
			return
		run_started = true
		hero = hero_choices[index]
		hero_data = Heroes.profile(hero)
		root_run.start(root_profile)
		max_hp = hero_data.health + root_run.bonus(RootKind.VITALITY)
		hp = max_hp
		if hero == Heroes.Kind.MIRA:
			mira_prologue = MiraPrologue.new()
			hud.add_child(mira_prologue)
			mira_prologue.comic_closed.connect(_resume_play)
			hud.overlay.visibility_changed.connect(_sync_prologue_visibility)
			if mira_prologue.start_run():
				menu = Menu.MIRA_PROLOGUE
				hud.overlay.hide()
				game_audio.set_menu_music(false)
			if mira_prologue.waiting_for_enemy:
				_spawn(Foe.CRAWLER, player + Vector2(156.0, -72.0))
				spawn_cooldown = float(WAVES[0].interval)
			if menu == Menu.MIRA_PROLOGUE:
				return
	elif menu == Menu.UPGRADE:
		if index == HUD.REROLL or index == HUD.BANISH:
			_use_card_action(index)
			return
		if index < 0 or index >= maxi(1, branch_offers.size() + common_offers.size()):
			return
		if index < branch_offers.size():
			if not class_build.add_rank(hero, branch_offers[index]):
				return
			if class_build.fusion != Fusion.NONE:
				_reset_class_effects()
				_announce("Мутация · " + ClassBuild.fusion_name(class_build.fusion))
		elif index == branch_offers.size() + common_offers.size():
			drill_rank += 1
		else:
			var skill: RunSkills.Kind = common_offers[index - branch_offers.size()]
			if run_skills.needs_replacement(skill):
				_show_skill_replacement(skill)
				return
			if not _equip_common(skill):
				return
	elif menu == Menu.ALTAR_REWARD:
		if not altar_done or altar_reward_claimed:
			return
		altar_reward_claimed = true
		root_run.reward("altar", 5)
		if index == 0:
			var recovered := minf(ALTAR_HEAL, max_hp - hp)
			_heal(ALTAR_HEAL)
			_announce("Лечебные плоды · +%d HP" % ceili(recovered))
		else:
			altar_blessing = true
			_announce("Благословение терновника · +15% урона")
		if refuge_progress.find_shard():
			_announce(banner + " · найден осколок колбы")
	_resume_play()


func _resume_play() -> void:
	menu = Menu.NONE
	game_audio.set_menu_music(false)
	_update_combat_stats()
	hud.overlay.hide()
	_refresh_hud(true)
	_queue_combat_redraw()


func _sync_prologue_visibility() -> void:
	mira_prologue.set_menu_open(hud.overlay.visible)


func _show_skill_replacement(skill: RunSkills.Kind) -> void:
	menu = Menu.REPLACE_SKILL
	pending_skill = skill
	var cards: Array[String] = []
	var icons: Array[int] = []
	for kind: RunSkills.Kind in run_skills.slots:
		var rank: int = run_skills.ranks[kind]
		cards.append("Заменить «%s» · %d/2\n%s" % [RunSkills.NAMES[kind], rank, RunSkills.description(kind, rank)])
		icons.append(RunSkills.icon_index(kind))
	cards.append("Назад к выбору навыка")
	hud.show_menu("Замена навыка", "Новый навык: %s · 1/2" % RunSkills.NAMES[skill], cards, icons)


func _equip_common(skill: RunSkills.Kind, slot: int = -1) -> bool:
	var removed: RunSkills.Kind = skill
	if slot >= 0 and slot < run_skills.slots.size():
		removed = run_skills.slots[slot]
	if not run_skills.select(skill, slot):
		return false
	if removed != skill:
		match removed:
			RunSkills.Kind.VOLLEY:
				volley_pending = false
			RunSkills.Kind.MINE:
				mine_left = 0.0
				roots_left = 0.0
			RunSkills.Kind.BREAKTHROUGH:
				breakthrough_rank = 0
				breakthrough_contacts.clear()
			RunSkills.Kind.SPORES:
				spore_pending = false
			RunSkills.Kind.CHAIN:
				chain_origin = null
			RunSkills.Kind.FROST:
				for enemy: Enemy in enemies:
					enemy.frost_mark = false
			RunSkills.Kind.SUNDER:
				for enemy: Enemy in enemies:
					enemy.guard_break = 0.0
	var skill_name: String = RunSkills.NAMES[skill]
	if not skill_damage.has(skill_name):
		skill_damage[skill_name] = 0.0
	return true


func _physics_process(delta: float) -> void:
	if menu != Menu.NONE:
		return
	if stage == Stage.THRONE_EXIT:
		_update_player(delta)
		banner_time = maxf(0.0, banner_time - delta)
		_refresh_hud()
		return
	if mira_prologue != null:
		mira_prologue.tick(delta, _project_position, player)
	if stage != Stage.THRONE:
		time += delta
	elif queen_intro_left <= 0.0:
		throne_time += delta
	run_skills.tick(delta)
	heal_feedback_remaining = maxf(0.0, heal_feedback_remaining - delta)
	_update_ram_feedback(delta)
	attack_effects.advance(delta)
	_refresh_guardian_links()
	_update_flasks(delta)
	_update_player(delta)
	var in_grove: bool = stage == Stage.GROVE or stage == Stage.PORTAL
	if spore_traps.advance(delta, player, in_grove, _can_take_damage()):
		_hurt(SporeTraps.DAMAGE, "Ядовитые споры")
	_update_acid(delta)
	if _grove_portal_open() and _inside_grove_portal(player):
		_enter_throne()
	elif stage == Stage.GROVE:
		_update_grove(delta)
	elif stage == Stage.THRONE:
		_update_queen(delta)
	_update_enemies(delta)
	_update_shots(delta)
	_update_class_effects(delta)
	_update_common_effects(delta)
	if stage == Stage.WON:
		_finish(true)
	elif hp <= 0.0 or (stage == Stage.THRONE and throne_time >= BOSS_LIMIT):
		_finish(false)
	elif stage != Stage.WATERWORKS and altar_done and not altar_reward_claimed:
		_offer_altar_reward()
	else:
		_collect(delta)
	banner_time = maxf(0.0, banner_time - delta)
	_refresh_hud()
	_queue_combat_redraw()


@abstract func _queue_combat_redraw() -> void


func _update_player(delta: float) -> void:
	var axis := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move_finger >= 0:
		axis = touch_axis
	var aiming_automatically: bool = auto_aim or touch_controls
	var mouse_position: Vector2 = Vector2.ZERO
	if not aiming_automatically:
		mouse_position = _aim_position()
		var mouse_direction: Vector2 = player.direction_to(mouse_position)
		if mouse_direction != Vector2.ZERO:
			aim = mouse_direction
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	dash_time = maxf(0.0, dash_time - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	slash_time = maxf(0.0, slash_time - delta)
	if (Input.is_action_just_pressed("dash") or touch_dash) and dash_cooldown <= 0.0:
		var dash_aim: Vector2 = aim
		if axis != Vector2.ZERO:
			dash_aim = axis.normalized()
		elif aiming_automatically:
			var target: Enemy = _visible_target()
			if target != null and target.pos != player:
				dash_aim = player.direction_to(target.pos)
		_start_dash(dash_aim)
	touch_dash = false
	var gale: float = RunSkills.GALE_BONUS if run_skills.ranks[RunSkills.Kind.GALE] > 0 and run_skills.gale_left > 0.0 else 0.0
	var speed: float = hero_data.speed * (1.0 + gale) * root_run.factor(RootKind.STRIDE)
	var movement := dash_direction * 780.0 if dash_time > 0.0 else axis * speed
	var previous := player
	player += movement * delta
	if stage in [Stage.THRONE, Stage.THRONE_EXIT]:
		player = CENTER + (player - CENTER).limit_length(THRONE_RADIUS - PLAYER_RADIUS)
		for index in pillars.size():
			var offset := player - pillars[index]
			if pillar_hp[index] > 0 and offset.length_squared() < 36.0 * 36.0:
				var away := offset.normalized() if offset != Vector2.ZERO else Vector2.DOWN
				player = pillars[index] + away * 36.0
	else:
		player = _move_across_field(previous, player, delta)
	if active_strip != null:
		if dash_time > 0.0:
			active_strip.end = player
		else:
			if class_build.fusion == Fusion.SPREAD:
				class_effects.cues.fusion(Fusion.SPREAD, active_strip.pos, active_strip.end, active_strip.radius)
			else:
				_branch_cue(Branch.STRIP, active_strip.pos, active_strip.end, active_strip.radius)
			active_strip = null
	if dash_time <= 0.0 and class_effects.dash_tracked:
		class_effects.dash_tracked = false
		_finish_class_dash()
	if hero == Heroes.Kind.GARRUK:
		_update_stance(delta, axis)
	if dash_time > 0.0:
		var breakthrough_ready: bool = breakthrough_rank > 0 and _crossed_breakthrough_targets(previous)
		if hero == Heroes.Kind.GARRUK:
			_hit_with_ram(previous)
		if breakthrough_ready:
			_trigger_breakthrough()
	_update_camera()
	fire_cooldown -= delta
	if stage in [Stage.WON, Stage.THRONE_EXIT] or queen_intro_left > 0.0:
		return
	var attack_position: Vector2 = mouse_position
	if aiming_automatically:
		var target_range: float = 400.0 if hero == Heroes.Kind.MIRA else INF
		var target: Enemy = _visible_target(target_range)
		if target == null:
			if fire_cooldown <= 0.0 and hero == Heroes.Kind.MIRA:
				fire_cooldown = 0.10
			return
		attack_position = target.pos
		if attack_position != player:
			aim = player.direction_to(attack_position)
	if fire_cooldown > 0.0:
		return
	match hero:
		Heroes.Kind.VESPER:
			_fire_darts()
		Heroes.Kind.GARRUK:
			_swing()
		Heroes.Kind.MIRA:
			_throw_flask(attack_position)


func _visible_target(max_distance: float = INF) -> Enemy:
	var visible_area: Rect2 = get_viewport().get_visible_rect()
	var best: float = max_distance
	var target: Enemy
	for enemy: Enemy in enemies:
		if not visible_area.has_point(_project_position(enemy.pos)):
			continue
		var distance: float = _target_distance(enemy)
		if distance < best:
			best = distance
			target = enemy
	return target


@abstract func _aim_position() -> Vector2


func _move_across_field(origin: Vector2, target: Vector2, _delta: float) -> Vector2:
	return GroveMap.walk(origin, target, PLAYER_RADIUS, grove_navigation.circles, grove_walls)


@abstract func _project_position(point: Vector2) -> Vector2


func _target_distance(enemy: Enemy) -> float:
	if not _can_hit_enemy(enemy):
		return INF
	var distance: float = player.distance_to(enemy.pos)
	if enemy.kind in [Foe.BARREL, Foe.ROOT]:
		return distance + 90.0 if distance < 155.0 else INF
	return distance


func _start_dash(direction: Vector2) -> void:
	dash_direction = direction
	dash_time = 0.23 if hero == Heroes.Kind.VESPER else 0.20
	dash_cooldown = combat_stats.dash
	breakthrough_rank = run_skills.ranks[RunSkills.Kind.BREAKTHROUGH]
	breakthrough_contacts.clear()
	volley_pending = run_skills.ranks[RunSkills.Kind.VOLLEY] > 0
	volley_direction = direction
	_start_class_dash()
	if run_skills.ranks[RunSkills.Kind.MINE] > 0:
		mine_pos = player
		mine_left = 5.0 + RunSkills.MINE_ARM
	if hero == Heroes.Kind.GARRUK:
		ram_hits.clear()
		ram_healed = false
	elif hero == Heroes.Kind.MIRA:
		_mira_dash()


func _fire_darts() -> void:
	fire_cooldown = combat_stats.interval
	_fire_thorn_volley()
	var feather: int = class_build.active_rank(Branch.FEATHER)
	var mutation: ClassBuild.Fusion = class_build.fusion
	var count: int = 5 if feather == 3 else (3 if feather > 0 or mutation in [Fusion.CROSSFIRE, Fusion.FLANKS] else 1)
	if feather > 0:
		_branch_cue(Branch.FEATHER, player, player + aim, 58.0)
	var spread: float = 0.27 if feather >= 2 else 0.18
	for index: int in count:
		var deviation: float = (index - (count - 1) * 0.5) * spread
		var center: bool = index * 2 == count - 1
		var critical: bool = rng.randf() * 100.0 < float(combat_stats.crit)
		var damage: float = combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR * (1.0 if center else 0.66)
		if critical:
			damage *= combat_stats.crit_multiplier
		var shot: Shot = Shot.new(player, aim.rotated(deviation) * 650.0, 1.35, damage, false)
		shot.dart_effect = true
		shot.critical = critical
		shot.class_center = center
		if not center and mutation == Fusion.FLANKS:
			shot.class_edge = signf(deviation)
		shot.damage_skill = hero_data.attack if center else _class_source(Branch.FEATHER)
		shot.returns = mutated
		shot.bonus_pierces = 1 if feather == 3 else 0
		shots.append(shot)
	if class_effects.shadow_ready and dash_time <= 0.0:
		_fire_shadow()


func _fire_shadow() -> void:
	var point: Vector2 = class_effects.dash_origin
	var opposite: Vector2 = point.direction_to(player + aim * 210.0)
	var power: float = combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	match class_build.fusion:
		Fusion.EXECUTION:
			return
		Fusion.CROSSFIRE:
			var target: Enemy = _visible_target(350.0)
			var convergence: Vector2 = target.pos if target != null else player + aim * 210.0
			class_effects.cues.fusion(Fusion.CROSSFIRE, point, convergence, 52.0, 0.0, player)
			var from_shadow: Vector2 = point.direction_to(convergence)
			var from_player: Vector2 = player.direction_to(convergence)
			for lane: int in range(-1, 2):
				_launch_class_dart(point, from_shadow.rotated(0.13 * lane), power * 0.90, Branch.SHADOW)
				_launch_class_dart(player, from_player.rotated(0.13 * lane), power * 0.60, Branch.SHADOW)
		Fusion.CORRIDOR:
			class_effects.cues.fusion(Fusion.CORRIDOR, point, player, 23.0)
			class_effects.arm(point, player, 23.0, power * 2.5, _class_source(Branch.SHADOW))
			_launch_class_dart(point, point.direction_to(player), power * 1.1, Branch.SHADOW, 2)
		Fusion.SEAM:
			class_effects.cues.fusion(Fusion.SEAM, point, player, 28.0)
			class_effects.arm(point, player, 28.0, power * 2.8, _class_source(Branch.PINS), 0.10, 0.0, 0.45)
			class_effects.anchors.clear()
		_:
			var rank: int = class_build.active_rank(Branch.SHADOW)
			_branch_cue(Branch.SHADOW, point, point + opposite * 68.0, 20.0)
			for lane: int in rank:
				var offset: float = (lane - (rank - 1) * 0.5) * 0.16
				_launch_class_dart(point, opposite.rotated(offset), power * 0.90, Branch.SHADOW)
	class_effects.shadow_ready = false


func _launch_class_dart(origin: Vector2, direction: Vector2, power: float, branch: ClassBuild.Branch, pierce: int = 0) -> void:
	if direction.is_zero_approx():
		return
	var dart: Shot = Shot.new(origin, direction * 730.0, 0.49, power, false)
	dart.dart_effect = hero == Heroes.Kind.VESPER
	dart.secondary = true
	dart.bonus_pierces = pierce
	dart.damage_skill = _class_source(branch)
	shots.append(dart)


func _branch_cue(id: ClassBuild.Branch, origin: Vector2, end: Vector2, radius: float, delay: float = 0.0) -> void:
	if class_build.fusion == Fusion.NONE:
		class_effects.cues.branch(id, origin, end, radius, delay)


func _class_source(branch: ClassBuild.Branch) -> String:
	if class_build.fusion != Fusion.NONE:
		return ClassBuild.fusion_name(class_build.fusion)
	return ClassBuild.BRANCH_NAMES[branch]


func _can_hit_enemy(enemy: Enemy) -> bool:
	return enemy.hp > 0.0 and (enemy.kind != Foe.QUEEN or (intermission <= 0.0 and queen_intro_left <= 0.0))


func _class_hittable(enemy: Enemy) -> bool:
	return enemy.kind not in [Foe.BARREL, Foe.ROOT] and _can_hit_enemy(enemy)


func _nearest_class_target(point: Vector2, reach: float, except: Enemy) -> Enemy:
	var nearest: Enemy
	var best: float = reach * reach
	for enemy: Enemy in enemies:
		if enemy == except or not _class_hittable(enemy):
			continue
		var distance: float = point.distance_squared_to(enemy.pos)
		if distance < best:
			nearest = enemy
			best = distance
	return nearest


func _amber_mark(enemy: Enemy, needed: int, allow_release: bool = true) -> bool:
	if amber_target != enemy:
		amber_target = enemy
		amber_hits = 0
	elif amber_hits >= needed and allow_release:
		amber_target = null
		amber_hits = 0
		return true
	amber_hits = mini(needed, amber_hits + 1)
	return false


func _class_dart_hit(shot: Shot, enemy: Enemy) -> float:
	# A volley can trigger a mutation once, even with the returning seal or pierce.
	if shot.class_edge != 0.0:
		var edge: Vector2 = shot.velocity.normalized().rotated(0.92 * shot.class_edge)
		shot.class_edge = 0.0
		class_effects.cues.fusion(Fusion.FLANKS, enemy.pos + edge * 28.0, enemy.pos + edge * 158.0, 21.0)
		class_effects.arm(enemy.pos + edge * 28.0, enemy.pos + edge * 158.0, 21.0, shot.power * 1.10, _class_source(Branch.RICOCHET))
		return 0.0
	shot.class_center = false
	var power: float = combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	var rank: int = class_build.active_rank(Branch.AMBER)
	var mutation: ClassBuild.Fusion = class_build.fusion
	var direction: Vector2 = shot.velocity.normalized()
	if rank > 0 and _amber_mark(enemy, 3 if rank == 1 else 2):
		_branch_cue(Branch.AMBER, enemy.pos, enemy.pos + direction, 49.0)
		var crit: float = power * (2.30 if rank == 3 else 1.85)
		return maxf(0.0, crit - shot.power)
	match mutation:
		Fusion.NEEDLES:
			if _amber_mark(enemy, 2):
				class_effects.cues.fusion(Fusion.NEEDLES, enemy.pos, enemy.pos + direction, 113.0)
				for lane: int in range(-2, 3):
					_launch_class_dart(enemy.pos + direction * (enemy.radius + 6.0), direction.rotated(lane * 0.18), power * 0.90, Branch.AMBER, 2)
				return power * 0.90
		Fusion.SCREEN:
			if not _trigger_pins(enemy.pos, shot.power, true):
				var tangent: Vector2 = direction.orthogonal() * 74.0
				class_effects.place(enemy.pos - tangent, enemy.pos + tangent, 3.4)
		Fusion.EXECUTION:
			var can_release: bool = class_effects.shadow_ready and dash_mark_target == enemy and dash_time <= 0.0
			if _amber_mark(enemy, 2, can_release):
				var origin: Vector2 = class_effects.dash_origin
				class_effects.cues.fusion(Fusion.EXECUTION, origin, enemy.pos, 40.0)
				_launch_class_dart(origin, origin.direction_to(enemy.pos), power * 2.4, Branch.SHADOW, 1)
				class_effects.shadow_ready = false
				return power * 0.65
		Fusion.CLOSED_LOOP:
			if _amber_mark(enemy, 2):
				_ricochet_dart(enemy, power, 210.0, true)
				return power * 0.60
		Fusion.ANCHOR:
			if _amber_mark(enemy, 2):
				class_effects.cues.fusion(Fusion.ANCHOR, enemy.pos, enemy.pos + direction, 82.0)
				class_effects.arm(enemy.pos, enemy.pos, 82.0, power * 1.65, _class_source(Branch.PINS))
				return power * 0.65
		Fusion.RELAY:
			_trigger_pins(enemy.pos, power, false)
			class_effects.place(enemy.pos, enemy.pos, 4.0)
			var nearby: Enemy = _nearest_class_target(enemy.pos, 142.0, enemy)
			if nearby != null:
				class_effects.place(nearby.pos, nearby.pos, 4.0)
	if mutation != Fusion.NONE:
		return 0.0
	var ricochet: int = class_build.active_rank(Branch.RICOCHET)
	if ricochet > 0:
		_ricochet_dart(enemy, power, 122.0 if ricochet == 1 else 185.0, ricochet == 3)
	var pins: int = class_build.active_rank(Branch.PINS)
	if pins > 0:
		_trigger_pins(enemy.pos, power, false)
		class_effects.shots_land += 1
		if class_effects.shots_land >= (3 if pins == 1 else 2):
			class_effects.shots_land = 0
			class_effects.place(enemy.pos, enemy.pos, 3.0, 1.35 if pins == 3 else 1.0)
	return 0.0


func _trigger_pins(point: Vector2, power: float, screen: bool) -> bool:
	for index: int in range(class_effects.anchors.size() - 1, -1, -1):
		var anchor: ClassEffects.Anchor = class_effects.anchors[index]
		if not _hit_segment(point, anchor.point, anchor.end, 109.0):
			continue
		class_effects.anchors.remove_at(index)
		var source: String = _class_source(Branch.PINS)
		if screen:
			class_effects.cues.fusion(Fusion.SCREEN, anchor.point, anchor.end, 30.0)
			class_effects.arm(anchor.point, anchor.end, 30.0, power * 1.60, source)
		elif class_build.fusion == Fusion.RELAY:
			var delay: float = 0.12
			class_effects.cues.fusion(Fusion.RELAY, anchor.point, point, 31.0)
			class_effects.arm(anchor.point, point, 17.0, power * 1.25, source)
			for next: ClassEffects.Anchor in class_effects.anchors:
				class_effects.cues.fusion(Fusion.RELAY, anchor.point, next.point, 31.0, delay)
				class_effects.arm(anchor.point, next.point, 19.0, power * 1.10, source, delay)
				anchor = next
				delay += 0.12
			class_effects.anchors.clear()
		else:
			_branch_cue(Branch.PINS, anchor.point, anchor.point, 62.0 * anchor.strength)
			class_effects.arm(anchor.point, anchor.point, 77.0 * anchor.strength, power * 1.25, source)
		return true
	return false


func _ricochet_dart(enemy: Enemy, power: float, reach: float, may_return: bool) -> void:
	var next: Enemy = _nearest_class_target(enemy.pos, reach, enemy)
	if next != null or may_return:
		var finish: Vector2 = next.pos if next != null else enemy.pos
		if class_build.fusion == Fusion.CLOSED_LOOP:
			class_effects.cues.fusion(Fusion.CLOSED_LOOP, enemy.pos, finish, 40.0)
		else:
			_branch_cue(Branch.RICOCHET, enemy.pos, finish, 42.0)
	var source: String = _class_source(Branch.RICOCHET)
	if next != null:
		var direction: Vector2 = enemy.pos.direction_to(next.pos)
		_launch_class_dart(enemy.pos + direction * (enemy.radius + 7.0), direction, power * 0.85, Branch.RICOCHET)
		if class_build.fusion == Fusion.CLOSED_LOOP:
			class_effects.arm(next.pos, enemy.pos, 15.0, power * 0.80, source, 0.20)
	elif may_return:
		class_effects.arm(enemy.pos, enemy.pos, 40.0, power * 0.70, source, 0.16)


func _start_class_dash() -> void:
	class_effects.dash_origin = player
	class_effects.dash_tracked = not class_build.selected.is_empty()
	class_effects.dash_charged = _stance_ready()
	if hero == Heroes.Kind.VESPER:
		class_effects.shadow_ready = false
		dash_mark_target = amber_target if amber_hits >= 2 else null
	elif hero == Heroes.Kind.GARRUK:
		if class_build.fusion == Fusion.SIEGE_RAM and class_effects.dash_charged:
			invulnerable = maxf(invulnerable, dash_time + 0.30)
		class_effects.charge = 0.0


func _finish_class_dash() -> void:
	var origin: Vector2 = class_effects.dash_origin
	var mutation: ClassBuild.Fusion = class_build.fusion
	match hero:
		Heroes.Kind.VESPER:
			class_effects.shadow_ready = class_build.active_rank(Branch.SHADOW) > 0 or mutation in [Fusion.CROSSFIRE, Fusion.EXECUTION, Fusion.CORRIDOR, Fusion.SEAM]
			class_effects.shadow_left = 4.0
			if mutation == Fusion.SEAM:
				class_effects.anchors.clear()
				class_effects.place(origin, player, 4.0)
		Heroes.Kind.GARRUK:
			_garruk_dash_finish(origin)
		Heroes.Kind.MIRA:
			if mutation == Fusion.SURGE:
				var endpoint: Vector2 = player + dash_direction * 105.0
				class_effects.cues.fusion(Fusion.SURGE, origin, endpoint, 58.0)
				var wave: ClassEffects.Field = class_effects.arm(origin, endpoint, 58.0, 35.0 + level * 4.0, _class_source(Branch.SLUDGE), 0.0, 56.0, 0.65)
				wave.residue = true
			elif mutation == Fusion.FUSE:
				for anchor: ClassEffects.Anchor in class_effects.anchors:
					if anchor.point.is_equal_approx(origin):
						class_effects.cues.fusion(Fusion.FUSE, anchor.end, player, 35.0)
						_class_trail(anchor.end, player, _class_source(Branch.RETORT))
						class_effects.anchors.erase(anchor)
						break


func _class_trail(origin: Vector2, finish: Vector2, source: String) -> void:
	for step: int in 3:
		var from: Vector2 = origin.lerp(finish, float(step) / 3.0)
		var to: Vector2 = origin.lerp(finish, float(step + 1) / 3.0)
		class_effects.arm(from, to, 28.0, 21.0 + level * 2.0, source, 0.10 + step * 0.14)


func _update_class_effects(delta: float) -> void:
	var fields: Array[ClassEffects.Field] = class_effects.advance(delta)
	for field: ClassEffects.Field in fields:
		for index: int in range(enemies.size() - 1, -1, -1):
			var enemy: Enemy = enemies[index]
			if not _hit_segment(enemy.pos, field.start, field.end, field.radius + enemy.radius):
				continue
			if field.inner_radius > 0.0 and enemy.pos.distance_to(field.start) + enemy.radius < field.inner_radius:
				continue
			if field.push != 0.0 and enemy.kind in [Foe.CRAWLER, Foe.SHOOTER]:
				var direction: Vector2 = field.end.direction_to(enemy.pos) if field.start.is_equal_approx(field.end) else field.start.direction_to(field.end)
				_push_small_foe(enemy, direction * field.push)
			if field.residue and _class_hittable(enemy):
				enemy.residue = maxf(enemy.residue, 1.0)
				enemy.residue_left = maxf(enemy.residue_left, 0.42)
			if field.slow > 0.0 and enemy.kind in [Foe.CRAWLER, Foe.SHOOTER, Foe.ROGACH]:
				enemy.frost_slow = maxf(enemy.frost_slow, field.slow)
			_damage_enemy(index, field.damage, field.source, false)
	if hero == Heroes.Kind.MIRA:
		_update_venom(delta)
	if amber_target != null and not _class_hittable(amber_target):
		amber_target = null
		amber_hits = 0


func _reset_class_effects() -> void:
	class_effects = ClassEffects.new()
	amber_target = null
	amber_hits = 0
	dash_mark_target = null
	acid_casts = 0
	carrier_ready = 0.0
	if hero == Heroes.Kind.VESPER:
		for shot: Shot in shots:
			shot.class_center = false
			shot.class_edge = 0.0
	if hero == Heroes.Kind.MIRA:
		flasks.clear()
		acid_pools.clear()
		active_strip = null
		for enemy: Enemy in enemies:
			enemy.venom_left = 0.0
			enemy.venom_stacks = 0
			enemy.venom_stack_left = 0.0
			enemy.carrier_left = 0.0
			enemy.residue_tick = 0.0
			enemy.residue = 0.0
			enemy.residue_left = 0.0


func _fire_thorn_volley() -> void:
	var rank: int = run_skills.ranks[RunSkills.Kind.VOLLEY]
	if not volley_pending or rank == 0 or dash_time > 0.0:
		return
	volley_pending = false
	for lane in range(-1, 2):
		var origin: Vector2 = player + volley_direction.orthogonal() * float(lane) * 19.0
		var thorn: Shot = Shot.new(origin, volley_direction * 690.0, 0.48, 42.0, false)
		thorn.secondary = true
		thorn.damage_skill = RunSkills.NAMES[RunSkills.Kind.VOLLEY]
		thorn.bonus_pierces = rank - 1
		shots.append(thorn)


func _swing() -> void:
	var hook: int = class_build.active_rank(Branch.HOOK)
	var mutation: ClassBuild.Fusion = class_build.fusion
	var charged_swing: bool = _stance_ready() and mutation not in [Fusion.BASTION, Fusion.SIEGE_RAM]
	var stance: int = class_build.active_rank(Branch.STANCE)
	var reach: float = combat_stats.radius + (20.0 if hook >= 2 else 0.0)
	var half_angle: float = deg_to_rad(float(combat_stats.angle) / 2.0)
	if hook == ClassBuild.MAX_RANK or charged_swing and (stance == ClassBuild.MAX_RANK or mutation == Fusion.IRON_GRIP):
		half_angle += 0.30
	var power: float = combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	var extra: float = power * (0.85 if stance == ClassBuild.MAX_RANK else 0.50) if charged_swing else 0.0
	var did_hit: bool = false
	var center: Vector2 = player + aim * reach * 0.62
	for index: int in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		var offset: Vector2 = enemy.pos - player
		if offset.length() > reach + enemy.radius or offset != Vector2.ZERO and aim.dot(offset.normalized()) < cos(half_angle):
			continue
		var pull: bool = hook > 0 and offset.length() >= reach * 0.66 or mutation == Fusion.REAPER or charged_swing and mutation == Fusion.IRON_GRIP
		if pull and enemy.kind in [Foe.CRAWLER, Foe.SHOOTER]:
			_push_small_foe(enemy, (center - enemy.pos).limit_length(82.0 if hook == ClassBuild.MAX_RANK or mutation != Fusion.NONE else 47.0))
		var before: float = enemy.hp
		_damage_enemy(index, power + extra, hero_data.attack, true, extra, _class_source(Branch.STANCE))
		if enemy.hp < before:
			var direction: Vector2 = aim if offset.is_zero_approx() else offset.normalized()
			attack_effects.add_impact(AttackEffects.Kind.GLAIVE, enemy.pos - direction * minf(10.0, enemy.radius * 0.5), direction)
		did_hit = true
	var removed_shots: bool = false
	if charged_swing and mutation == Fusion.IRON_GRIP:
		for index: int in range(shots.size() - 1, -1, -1):
			var shot: Shot = shots[index]
			var offset: Vector2 = shot.pos - player
			if shot.hostile and offset.length() <= reach and aim.dot(offset.normalized()) >= cos(half_angle):
				shots.remove_at(index)
				removed_shots = true
	if not did_hit and not removed_shots and (auto_aim or touch_controls):
		fire_cooldown = 0.07
		return
	fire_cooldown = combat_stats.interval
	_fire_thorn_volley()
	if charged_swing and mutation == Fusion.IRON_GRIP:
		class_effects.cues.fusion(Fusion.IRON_GRIP, player, center, reach * 0.72)
	elif hook > 0:
		_branch_cue(Branch.HOOK, player, center, reach)
	_garruk_swing_effect(center, power, charged_swing)
	if charged_swing:
		class_effects.charge = 0.0
	slash_origin = player
	slash_aim = aim
	slash_radius = reach
	slash_angle = half_angle
	slash_time = SLASH_DURATION
	if mutated:
		var wave: Shot = Shot.new(player + aim * reach, aim * 375.0, 0.45, combat_stats.damage * 0.45, false)
		wave.pierces = true
		wave.damage_skill = "Печать Возвышения"
		shots.append(wave)


func _garruk_swing_effect(point: Vector2, power: float, charged: bool) -> void:
	var mutation: ClassBuild.Fusion = class_build.fusion
	var rank: int = class_build.active_rank(Branch.RIFT)
	match mutation:
		Fusion.REAPER:
			class_effects.cues.fusion(Fusion.REAPER, player, point, combat_stats.sword_radius)
			class_effects.orbit_center = point
			class_effects.reaper_left = TAU / combat_stats.sword_speed
		Fusion.MILL:
			if class_effects.anchors.is_empty():
				var contact: Vector2 = player + aim * combat_stats.sword_radius
				class_effects.place(contact, contact, 3.3)
		Fusion.FAULT:
			for anchor: ClassEffects.Anchor in class_effects.anchors:
				class_effects.cues.fusion(Fusion.FAULT, anchor.end, anchor.point, 28.0)
				_class_trail(anchor.end, anchor.point, _class_source(Branch.RIFT))
			class_effects.anchors.clear()
		Fusion.KEYSTONE:
			if charged and not class_effects.anchors.is_empty():
				var stone: ClassEffects.Anchor = class_effects.anchors.pop_back()
				class_effects.cues.fusion(Fusion.KEYSTONE, stone.point, stone.point + aim * 225.0, 29.0)
				class_effects.arm(stone.point, stone.point + aim * 225.0, 29.0, power * 1.60, _class_source(Branch.RIFT), 0.12, 42.0)
	if rank == 0 and mutation != Fusion.JAWS:
		return
	var triggered: bool = false
	for index: int in range(class_effects.anchors.size() - 1, -1, -1):
		var crack: ClassEffects.Anchor = class_effects.anchors[index]
		if crack.point.distance_to(point) > (115.0 if rank >= 2 or mutation == Fusion.JAWS else 78.0):
			continue
		class_effects.anchors.remove_at(index)
		triggered = true
		if mutation == Fusion.JAWS:
			class_effects.cues.fusion(Fusion.JAWS, crack.point, player, 112.0)
			class_effects.arm(crack.point, crack.point, 112.0, power * 1.25, _class_source(Branch.RIFT), 0.11, -64.0)
		else:
			_branch_cue(Branch.RIFT, crack.point, player, 70.0)
			class_effects.arm(crack.point, crack.point, 70.0, power * (1.05 if rank == 3 else 0.70), _class_source(Branch.RIFT))
	if not triggered:
		class_effects.place(point, point, 3.7 if rank >= 2 or mutation == Fusion.JAWS else 2.1)


func _stance_threshold() -> float:
	return 0.56 if class_build.active_rank(Branch.STANCE) >= 2 or class_build.fusion != Fusion.NONE else 0.88


func _stance_ready() -> bool:
	return class_effects.charge >= _stance_threshold()


func _update_stance(delta: float, movement: Vector2) -> void:
	var mutation: ClassBuild.Fusion = class_build.fusion
	if class_build.active_rank(Branch.STANCE) == 0 and mutation not in [Fusion.IRON_GRIP, Fusion.BASTION, Fusion.SIEGE_RAM, Fusion.KEYSTONE]:
		return
	if dash_time > 0.0:
		return
	if movement.is_zero_approx():
		var ready_before: bool = _stance_ready()
		class_effects.charge = minf(_stance_threshold(), class_effects.charge + delta)
		if _stance_ready() and not ready_before:
			_branch_cue(Branch.STANCE, player, player + aim, 49.0)
		if _stance_ready() and not ready_before and mutation == Fusion.KEYSTONE:
			class_effects.anchors.clear()
			class_effects.place(player, player, 20.0)
	elif mutation == Fusion.BASTION and _stance_ready():
		class_effects.charge = 0.0
		var front: Vector2 = player + movement.normalized() * 122.0
		class_effects.cues.fusion(Fusion.BASTION, player, front, 65.0)
		class_effects.arm(player, front, 65.0, 48.0 + level * 5.0, _class_source(Branch.STANCE), 0.04, 42.0)
	else:
		class_effects.charge = maxf(0.0, class_effects.charge - delta * 3.5)


func _block_class_shot(shot: Shot) -> bool:
	if not _stance_ready() or not _can_take_damage() or aim.dot(-shot.velocity.normalized()) < 0.45:
		return false
	if class_build.active_rank(Branch.STANCE) == 0 and class_build.fusion != Fusion.BASTION:
		return false
	class_effects.charge = 0.0
	attack_effects.add_impact(AttackEffects.Kind.GLAIVE, player + aim * 18.0, aim)
	return true


func _garruk_dash_finish(origin: Vector2) -> void:
	var rank: int = class_build.active_rank(Branch.RAM)
	var power: float = maxf(25.0, combat_stats.ram * 0.40)
	var source: String = _class_source(Branch.RAM)
	if rank > 0:
		_branch_cue(Branch.RAM, origin, player, 78.0 if rank == 1 else 114.0)
		class_effects.arm(player, player, 78.0 if rank == 1 else 114.0, power, source, 0.0, 78.0 if rank == 3 else 38.0)
	match class_build.fusion:
		Fusion.REVERSE_HOOK:
			class_effects.cues.fusion(Fusion.REVERSE_HOOK, origin, player, 64.0)
			class_effects.arm(origin, player, 64.0, power * 1.15, source, 0.0, 95.0)
		Fusion.STEEL_CHARGE:
			class_effects.cues.fusion(Fusion.STEEL_CHARGE, origin, player, 48.0)
			var offset: Vector2 = dash_direction.orthogonal() * 48.0
			for side: float in [-1.0, 1.0]:
				class_effects.arm(origin + offset * side, player + offset * side, 26.0, power * 1.18, source)
		Fusion.FAULT:
			class_effects.place(origin, player, 6.0)
		Fusion.SIEGE_RAM:
			if class_effects.dash_charged:
				class_effects.cues.fusion(Fusion.SIEGE_RAM, player, player + dash_direction, 116.0)
				for lane: int in range(-2, 3):
					_launch_class_dart(player, dash_direction.rotated(lane * 0.27), power * 1.35, Branch.RAM, 1)


func _crossed_breakthrough_targets(previous: Vector2) -> bool:
	if previous.is_equal_approx(player):
		return false
	for enemy: Enemy in enemies:
		if enemy in breakthrough_contacts or not _class_hittable(enemy):
			continue
		if not _hit_segment(enemy.pos, previous, player, enemy.radius + PLAYER_RADIUS):
			continue
		breakthrough_contacts.append(enemy)
		if breakthrough_contacts.size() >= RunSkills.BREAKTHROUGH_TARGETS:
			return true
	return false


func _trigger_breakthrough() -> void:
	if breakthrough_rank == 2:
		dash_cooldown = maxf(0.0, dash_cooldown - combat_stats.dash * RunSkills.BREAKTHROUGH_REFUND)
	breakthrough_rank = 0
	breakthrough_contacts.clear()
	var radius: float = RunSkills.BREAKTHROUGH_RADIUS
	attack_effects.add_impact(AttackEffects.Kind.BREAKTHROUGH, player, dash_direction, radius)
	_common_area(player, radius, RunSkills.BREAKTHROUGH_DAMAGE, RunSkills.Kind.BREAKTHROUGH)


func _hit_with_ram(previous: Vector2) -> void:
	for index in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[index]
		if enemy in ram_hits or not _can_hit_enemy(enemy) or not _hit_segment(enemy.pos, previous, player, enemy.radius + 18.0):
			continue
		if enemy.kind not in [Foe.BARREL, Foe.ROOT] and not ram_healed:
			_heal_with_feedback(combat_stats.heal)
			ram_healed = true
		var contact: Vector2 = enemy.pos - dash_direction * enemy.radius
		ram_impacts.append(RamImpact.new(contact, dash_direction))
		ram_hits.append(enemy)
		_damage_enemy(index, combat_stats.ram, hero_data.skill)


func _update_ram_feedback(delta: float) -> void:
	for index in range(ram_impacts.size() - 1, -1, -1):
		var impact: RamImpact = ram_impacts[index]
		impact.remaining -= delta
		if impact.remaining <= 0.0:
			ram_impacts.remove_at(index)


func _throw_flask(target: Vector2) -> void:
	var offset: Vector2 = (target - player).limit_length(MIRA_FLASK_RANGE)
	var flight_time: float = lerpf(0.14, 0.30, offset.length() / MIRA_FLASK_RANGE)
	flasks.append(Flask.new(player, player + offset, flight_time))
	_fire_thorn_volley()
	fire_cooldown = combat_stats.interval


func _update_flasks(delta: float) -> void:
	for index: int in range(flasks.size() - 1, -1, -1):
		var flask: Flask = flasks[index]
		flask.age += delta
		if flask.age >= flask.duration:
			flasks.remove_at(index)
			_add_acid(flask.target)


func _add_acid(position: Vector2) -> void:
	var pool: AcidPool = AcidPool.new(position, combat_stats.radius, combat_stats.duration, combat_stats.damage)
	var mycelium: int = class_build.active_rank(Branch.MYCELIUM)
	var mutation: ClassBuild.Fusion = class_build.fusion
	if mycelium > 0 or mutation in [Fusion.BOIL, Fusion.CARRIER, Fusion.BOG]:
		pool.growth = 25.0
		_branch_cue(Branch.MYCELIUM, position, position + aim, pool.radius)
		pool.max_radius = pool.radius + (43.0 if mycelium >= 2 or mutation != Fusion.NONE else 24.0)
		pool.remaining += 0.75 if mycelium >= 2 or mutation != Fusion.NONE else 0.0
	if mycelium == ClassBuild.MAX_RANK or mutation == Fusion.BOG:
		pool.strength = 0.48
	acid_pools.append(pool)
	attack_effects.add_impact(AttackEffects.Kind.ACID_SPLASH, position, Vector2.RIGHT, pool.radius)
	_on_flask_concentrate(position)


func _on_flask_concentrate(position: Vector2) -> void:
	var retort: int = class_build.active_rank(Branch.RETORT)
	var mutation: ClassBuild.Fusion = class_build.fusion
	if retort == 0 and mutation not in [Fusion.FUSE, Fusion.PRESS]:
		return
	acid_casts += 1
	if retort > 0:
		_burst_concentrates(position, false)
	if acid_casts >= (3 if retort == 1 else 2):
		acid_casts = 0
		class_effects.place(position, position, 6.0, 1.25 if retort == ClassBuild.MAX_RANK else 1.0)


func _burst_concentrates(position: Vector2, all: bool) -> void:
	for index: int in range(class_effects.anchors.size() - 1, -1, -1):
		var anchor: ClassEffects.Anchor = class_effects.anchors[index]
		if all or anchor.point.distance_to(position) <= 105.0:
			_branch_cue(Branch.RETORT, anchor.point, anchor.point + aim, 88.0 * anchor.strength, 0.10)
			class_effects.arm(anchor.point, anchor.point, 88.0 * anchor.strength, 31.0 + level * 4.0, _class_source(Branch.RETORT), 0.10)
			class_effects.anchors.remove_at(index)


func _mira_dash() -> void:
	var strip: int = class_build.active_rank(Branch.STRIP)
	var mutation: ClassBuild.Fusion = class_build.fusion
	if class_build.active_rank(Branch.RETORT) > 0:
		_burst_concentrates(player, true)
	if mutation == Fusion.PRESS:
		_press_residue()
	elif strip > 0 or mutation in [Fusion.SPREAD, Fusion.FUSE, Fusion.QUARANTINE]:
		_start_acid_strip(strip if strip > 0 else ClassBuild.MAX_RANK)
	else:
		_detonate_pools()


func _nearest_concentrate(position: Vector2) -> ClassEffects.Anchor:
	var closest: ClassEffects.Anchor
	var distance: float = INF
	for anchor: ClassEffects.Anchor in class_effects.anchors:
		var candidate: float = anchor.point.distance_squared_to(position)
		if candidate < distance:
			distance = candidate
			closest = anchor
	return closest


func _start_acid_strip(rank: int) -> void:
	var nearest: AcidPool
	var best: float = INF
	var origin: Vector2 = player
	var mutation: ClassBuild.Fusion = class_build.fusion
	if mutation == Fusion.FUSE:
		var concentrate: ClassEffects.Anchor = _nearest_concentrate(player)
		if concentrate != null:
			origin = concentrate.point
			class_effects.anchors.erase(concentrate)
			class_effects.place(player, origin, 1.0)
	for pool: AcidPool in acid_pools:
		if pool.strip:
			continue
		var distance: float = pool.pos.distance_squared_to(origin)
		if distance < best:
			best = distance
			nearest = pool
	if nearest == null:
		if origin.is_equal_approx(player):
			return
		nearest = AcidPool.new(origin, combat_stats.radius, combat_stats.duration, combat_stats.damage)
		acid_pools.append(nearest)
	nearest.strip = true
	nearest.damage_skill = _class_source(Branch.STRIP)
	nearest.pos = origin
	nearest.end = player
	nearest.radius = 36.0 if rank < 3 or mutation == Fusion.SPREAD else 51.0
	nearest.growth = 25.0 if mutation == Fusion.SPREAD else 0.0
	nearest.max_radius = 94.0 if mutation == Fusion.SPREAD else nearest.radius
	nearest.strength = 0.52 if rank == ClassBuild.MAX_RANK else 0.0
	nearest.remaining = 1.1 + 0.55 * rank
	nearest.age = 0.0
	nearest.tick_left = 0.0
	active_strip = nearest


func _update_acid(delta: float) -> void:
	carrier_ready = maxf(0.0, carrier_ready - delta)
	for pool_index: int in range(acid_pools.size() - 1, -1, -1):
		var pool: AcidPool = acid_pools[pool_index]
		pool.age += delta
		pool.remaining -= delta
		if pool.remaining <= 0.0:
			acid_pools.remove_at(pool_index)
			continue
		if pool.growth > 0.0:
			pool.radius = move_toward(pool.radius, pool.max_radius, pool.growth * delta)
		pool.tick_left -= delta
		if pool.tick_left > 0.0:
			continue
		pool.tick_left += 0.31
		for index: int in range(enemies.size() - 1, -1, -1):
			var enemy: Enemy = enemies[index]
			if not _hit_segment(enemy.pos, pool.pos, pool.end, pool.radius + enemy.radius):
				continue
			enemy.slow_time = 0.42
			if pool.strength > 0.0 and enemy.kind in [Foe.CRAWLER, Foe.SHOOTER, Foe.ROGACH]:
				enemy.frost_slow = maxf(enemy.frost_slow, pool.strength)
			if _class_hittable(enemy):
				_acid_class_contact(enemy, pool)
			var before: float = enemy.hp
			if pool.damage_skill.is_empty():
				_damage_enemy(index, pool.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR, hero_data.attack)
			else:
				_damage_enemy(index, pool.damage, pool.damage_skill, false)
			if enemy.hp < before:
				attack_effects.add_impact(AttackEffects.Kind.ACID_TICK, enemy.pos, Vector2.RIGHT, enemy.radius)


func _acid_class_contact(enemy: Enemy, pool: AcidPool) -> void:
	var mutation: ClassBuild.Fusion = class_build.fusion
	var plague: int = class_build.active_rank(Branch.PLAGUE)
	if mutation == Fusion.QUARANTINE and pool.strip and pool.quarantine_ready and enemy.venom_left > 0.0:
		pool.quarantine_ready = false
		class_effects.cues.fusion(Fusion.QUARANTINE, pool.pos, pool.end, pool.radius)
		class_effects.arm(pool.pos, pool.end, pool.radius, 38.0 + level * 4.0, _class_source(Branch.PLAGUE), 0.12, 0.0, 0.65)
	if plague > 0 or mutation in [Fusion.CARRIER, Fusion.QUARANTINE, Fusion.LIVING_FLASK, Fusion.FEVER]:
		var repeated: bool = enemy.venom_left > 0.0
		var can_stack: bool = plague == ClassBuild.MAX_RANK or mutation in [Fusion.LIVING_FLASK, Fusion.FEVER]
		if not pool.strip or mutation != Fusion.QUARANTINE:
			_infect(enemy, 2.05 if plague >= 2 or mutation != Fusion.NONE else 1.25, can_stack)
		if mutation == Fusion.LIVING_FLASK and repeated and enemy.venom_stacks >= 3:
			enemy.venom_stacks = 1
			class_effects.cues.fusion(Fusion.LIVING_FLASK, enemy.pos, enemy.pos + aim, 72.0)
			class_effects.arm(enemy.pos, enemy.pos, 72.0, 28.0 + level * 4.2, _class_source(Branch.RETORT), 0.11)
		elif mutation == Fusion.CARRIER and repeated and carrier_ready <= 0.0 and enemy.carrier_left <= 0.0:
			carrier_ready = 0.6
			enemy.carrier_left = 2.4
	var sludge: int = class_build.active_rank(Branch.SLUDGE)
	if sludge == 0 and mutation not in [Fusion.BOG, Fusion.PRESS, Fusion.FEVER]:
		return
	enemy.residue_left = 0.47
	if enemy.residue_tick > 0.0:
		return
	enemy.residue_tick = 0.26
	var increment: float = 1.4 if sludge >= 2 or mutation != Fusion.NONE else 1.0
	if mutation == Fusion.BOG:
		if enemy.pos.distance_to(pool.pos) <= pool.radius * 0.58:
			increment += 1.0
		else:
			enemy.frost_slow = maxf(enemy.frost_slow, 0.72)
	enemy.residue += increment
	if enemy.residue >= 3.0 and mutation != Fusion.PRESS:
		_burst_residue(enemy)


func _infect(enemy: Enemy, duration: float, stack: bool) -> void:
	if enemy.venom_left <= 0.0:
		enemy.venom_tick = 0.38
		enemy.venom_stacks = 1
	elif stack and enemy.venom_stack_left <= 0.0:
		enemy.venom_stacks = mini(3, enemy.venom_stacks + 1)
		enemy.venom_stack_left = 0.32
	enemy.venom_left = maxf(enemy.venom_left, duration)


func _burst_residue(enemy: Enemy) -> void:
	var mutation: ClassBuild.Fusion = class_build.fusion
	var rank: int = class_build.active_rank(Branch.SLUDGE)
	var power: float = 13.0 + level * 2.5
	enemy.residue = 0.0
	if mutation == Fusion.BOG:
		class_effects.cues.fusion(Fusion.BOG, enemy.pos, enemy.pos + aim, 64.0)
		power *= 1.50
	elif mutation == Fusion.FEVER:
		var nearby: Enemy = _nearest_class_target(enemy.pos, 145.0, enemy)
		class_effects.cues.fusion(Fusion.FEVER, enemy.pos, nearby.pos if nearby != null else enemy.pos, 49.0)
		if nearby == null:
			power *= 1.0 + enemy.venom_stacks * 0.25
			_infect(enemy, 2.35, true)
		else:
			_infect(nearby, 1.75, true)
	var area: bool = rank == ClassBuild.MAX_RANK or mutation != Fusion.NONE
	_branch_cue(Branch.SLUDGE, enemy.pos, enemy.pos + aim, 64.0 if area else 25.0)
	class_effects.arm(enemy.pos, enemy.pos, 64.0 if area else 18.0, power, _class_source(Branch.SLUDGE), 0.0, 0.0, 0.55 if area else 0.0)


func _press_residue() -> void:
	var concentrate: ClassEffects.Anchor = _nearest_concentrate(player)
	var center: Vector2 = player if concentrate == null else concentrate.point
	var power: float = 35.0 + level * 3.8
	if concentrate != null:
		class_effects.anchors.erase(concentrate)
	for enemy: Enemy in enemies:
		if enemy.residue <= 0.0 or enemy.pos.distance_to(center) > 165.0:
			continue
		power += minf(3.2, enemy.residue) * 5.0
		enemy.residue = 0.0
	class_effects.cues.fusion(Fusion.PRESS, center, center + aim, 126.0)
	class_effects.arm(center, center, 126.0, minf(power, 145.0 + level * 6.0), _class_source(Branch.RETORT), 0.34, 36.0, 0.50)


func _update_venom(delta: float) -> void:
	for index: int in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		var carried: float = enemy.carrier_left
		enemy.carrier_left = maxf(0.0, carried - delta)
		if carried > 1.90 and enemy.carrier_left <= 1.90:
			var spores: AcidPool = AcidPool.new(enemy.pos, combat_stats.radius * 0.61, 1.65, combat_stats.damage * 0.46)
			spores.damage_skill = _class_source(Branch.MYCELIUM)
			class_effects.cues.fusion(Fusion.CARRIER, enemy.pos, enemy.pos + aim, spores.radius)
			acid_pools.append(spores)
		enemy.venom_stack_left = maxf(0.0, enemy.venom_stack_left - delta)
		enemy.residue_tick = maxf(0.0, enemy.residue_tick - delta)
		enemy.residue_left = maxf(0.0, enemy.residue_left - delta)
		if enemy.residue > 0.0 and enemy.residue_left <= 0.0:
			if class_build.fusion == Fusion.PRESS:
				enemy.residue = maxf(0.0, enemy.residue - delta * 0.85)
			else:
				_burst_residue(enemy)
		enemy.venom_left = maxf(0.0, enemy.venom_left - delta)
		if enemy.venom_left <= 0.0:
			continue
		enemy.venom_tick -= delta
		if enemy.venom_tick <= 0.0:
			enemy.venom_tick += 0.60
			_damage_enemy(index, (6.0 + level * 1.25) * enemy.venom_stacks, _class_source(Branch.PLAGUE), false)


func _transfer_venom(enemy: Enemy) -> void:
	if enemy.venom_left <= 0.0:
		return
	var mutation: ClassBuild.Fusion = class_build.fusion
	if class_build.active_rank(Branch.PLAGUE) == 0 and mutation != Fusion.LIVING_FLASK:
		return
	var next: Enemy = _nearest_class_target(enemy.pos, 132.0, enemy)
	if next != null:
		_branch_cue(Branch.PLAGUE, enemy.pos, next.pos, 17.0)
		_infect(next, maxf(0.80, enemy.venom_left), false)
		if mutation == Fusion.LIVING_FLASK:
			next.venom_stacks = maxi(next.venom_stacks, 2)


func _detonate_pools() -> void:
	var burst_radius: float = combat_stats.burst_radius
	var burst_positions: Array[Vector2] = []
	for pool: AcidPool in acid_pools:
		burst_positions.append(pool.pos)
		attack_effects.add_impact(AttackEffects.Kind.ACID_SPLASH, pool.pos, Vector2.RIGHT, burst_radius)
		if class_build.fusion == Fusion.BOIL:
			class_effects.cues.fusion(Fusion.BOIL, pool.pos, pool.pos + aim, pool.radius)
			var source: String = _class_source(Branch.MYCELIUM)
			var inner: ClassEffects.Field = class_effects.arm(pool.pos, pool.pos, pool.radius * 1.03, 30.0 + level * 3.0, source, 0.12)
			inner.inner_radius = pool.radius * 0.43
			var outer: ClassEffects.Field = class_effects.arm(pool.pos, pool.pos, pool.radius * 1.64, 19.0 + level * 2.0, source, 0.31)
			outer.inner_radius = pool.radius * 0.87
	acid_pools.clear()
	active_strip = null
	if burst_positions.is_empty():
		return
	for index: int in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		for center: Vector2 in burst_positions:
			if enemy.pos.distance_to(center) <= burst_radius + enemy.radius:
				_damage_enemy(index, combat_stats.burst, hero_data.skill)
				break


func _grove_portal_open() -> bool:
	return stage == Stage.PORTAL or (stage == Stage.GROVE and altar_done and grove_encounters.remaining.max() == -1)


func _update_grove(delta: float) -> void:
	if time >= float(WAVES.back().until):
		stage = Stage.PORTAL
		grove_encounters.close()
		active_root_obstacles.clear()
		_refresh_grove_navigation()
		for index in range(enemies.size() - 1, -1, -1):
			if enemies[index].kind != Foe.BARREL:
				enemies.remove_at(index)
		shots.clear()
		flasks.clear()
		acid_pools.clear()
		active_strip = null
		ram_hits.clear()
		sweep_flash = 0.0
		_heal((max_hp - hp) * 0.5)
		_announce("Войди в портал в Тронный зал")
		return
	if time >= float(WAVES[wave_index].until):
		wave_index += 1
		spawn_cooldown = 0.0
		_announce(WAVES[wave_index].name)
	var wave: Dictionary = WAVES[wave_index]
	sweep_flash = maxf(0.0, sweep_flash - delta)
	grove_encounters.advance(delta, player, PLAYER_RADIUS)
	var foes := enemies.size() - barrel_count
	if next_guardian < GUARDIAN_TIMES.size() and time >= GUARDIAN_TIMES[next_guardian] and foes + 3 <= int(wave.cap):
		_spawn_guardian_group()
		next_guardian += 1
		foes += 3
	spawn_cooldown -= delta
	if spawn_cooldown <= 0.0:
		spawn_cooldown = wave.interval
		for index in mini(wave.count, wave.cap - foes):
			_spawn_near_view(_pick_foe(wave.shooters))
	_advance_altar(delta)
	if time >= GOLEM_START and not golem_spawned:
		golem_spawned = true
		_spawn_near_view(Foe.GOLEM)
		_announce("Шипастый голем несёт Печать")
	elif time - delta < ALTAR_START and time >= ALTAR_START:
		_announce("Алтарь Жатвы · удерживай круг %d секунд" % int(ALTAR_HOLD_TIME))


func _advance_altar(delta: float) -> void:
	if time < ALTAR_START or altar_done:
		return
	if player.distance_to(ALTAR) <= GroveMap.ALTAR_RADIUS:
		altar_charge = minf(ALTAR_HOLD_TIME, altar_charge + delta * root_run.factor(RootKind.HARVEST))
	else:
		altar_charge = maxf(0.0, altar_charge - delta * 0.65)
	if altar_charge < ALTAR_HOLD_TIME:
		return
	altar_done = true
	_add_gem(ALTAR, 55)
	for index: int in 8:
		var spot: Vector2 = ALTAR + Vector2.from_angle(index * TAU / 8.0) * 165.0
		_spawn(Foe.CRAWLER, spot)
	_announce("Алтарь Жатвы пробудился")


func _pick_foe(chance: float) -> Foe:
	var rogach_chance: float = 0.0 if wave_index == 0 else (0.08 if wave_index == 1 else 0.12)
	if rogach_chance > 0.0 and rng.randf() < rogach_chance:
		return Foe.ROGACH
	return Foe.SHOOTER if chance > 0.0 and rng.randf() < chance else Foe.CRAWLER


func _spawn_guardian_group() -> void:
	var guardian := _spawn_near_view(Foe.GUARDIAN)
	var flank := guardian.pos.direction_to(player).orthogonal() * 32.0
	var bounds_start := GROVE.position + Vector2(24, 24)
	var bounds_end := GROVE.end - Vector2(24, 24)
	var escort: Foe = Foe.SHOOTER if wave_index == WAVES.size() - 1 else Foe.CRAWLER
	_spawn(escort, (guardian.pos + flank).clamp(bounds_start, bounds_end))
	_spawn(Foe.SHOOTER, (guardian.pos - flank).clamp(bounds_start, bounds_end))
	if next_guardian == 0:
		_announce("Лоза-хранитель защищает врагов фиолетовыми связями")


func _spawn_near_view(kind: Foe) -> Enemy:
	var angle := rng.randf_range(0, TAU)
	var bounds_start := GROVE.position + Vector2(24, 24)
	var bounds_end := GROVE.end - Vector2(24, 24)
	for offset in 8:
		var direction := Vector2.from_angle(angle + offset * TAU / 8.0)
		var spot := (player + direction * rng.randf_range(455.0, 685.0)).clamp(bounds_start, bounds_end)
		if spot.distance_squared_to(player) >= 430.0 * 430.0:
			return _spawn(kind, spot)
	return _spawn(kind, player.move_toward(GroveMap.SPAWN, 480.0))


func _spawn_district_foe(kind: GroveEncounters.Spawn, point: Vector2, district: int, objective: bool) -> void:
	var types := [Foe.ROOT, Foe.GUARDIAN, Foe.SHOOTER, Foe.CRAWLER]
	var enemy := _spawn(types[kind], point)
	enemy.district = district
	enemy.district_objective = objective
	if district == GroveEncounters.District.GREENHOUSE:
		enemy.greenhouse_emergence_left = GREENHOUSE_EMERGENCE_TIME
	if enemy.kind == Foe.ROOT:
		active_root_obstacles.append(Vector3(point.x, point.y, enemy.radius))
		_refresh_grove_navigation()


func _spawn(kind: Foe, spot: Vector2) -> Enemy:
	var enemy: Enemy
	match kind:
		Foe.CRAWLER:
			enemy = Enemy.new(kind, spot, 23.0 + time * 0.13, 13.0, 132.0 + time * 0.16)
		Foe.SHOOTER:
			enemy = Enemy.new(kind, spot, 48.0 + time * 0.16, 19.0, 100.0)
		Foe.GOLEM:
			enemy = Enemy.new(kind, spot, 1400.0, 42.0, 67.0)
		Foe.GUARDIAN:
			enemy = Enemy.new(kind, spot, 107.0 + time * 0.27, 23, 86)
		Foe.BARREL:
			enemy = Enemy.new(kind, spot, 24, 16, 0)
			barrel_count += 1
		Foe.ROOT:
			enemy = Enemy.new(kind, spot, 155, 24, 0)
		Foe.ROGACH:
			enemy = Enemy.new(kind, spot, 125.0 + time * 0.25, 23.0, 100.0)
		Foe.HEALER:
			enemy = Enemy.new(kind, spot, 750.0, 22.0, 0.0)
		_:
			enemy = Enemy.new(kind, spot, QUEEN_HEALTH, 35, 0)
	if stage == Stage.GROVE and wave_index == WAVES.size() - 1 and enemy.kind in [Foe.CRAWLER, Foe.SHOOTER, Foe.GUARDIAN]:
		enemy.speed *= 1.12
	if stage in [Stage.GROVE, Stage.PORTAL] and enemy.kind not in [Foe.BARREL, Foe.ROOT]:
		var bank: Vector2 = GroveMap.bank_spawn(enemy.pos, enemy.terrain_radius, river_banks)
		enemy.pos = grove_navigation.spawn_position(bank, enemy.terrain_radius)
	enemies.append(enemy)
	return enemy


func _refresh_guardian_links() -> void:
	for enemy in enemies:
		enemy.protected_by = null
	for guardian in enemies:
		if guardian.kind != Foe.GUARDIAN:
			continue
		var nearest: Enemy
		var second: Enemy
		var best := GUARDIAN_RANGE * GUARDIAN_RANGE
		var next_best := best
		for ally in enemies:
			if ally.protected_by != null or ally.kind not in [Foe.CRAWLER, Foe.SHOOTER]:
				continue
			var greenhouse := GroveEncounters.District.GREENHOUSE
			if (guardian.district == greenhouse or ally.district == greenhouse) and guardian.district != ally.district:
				continue
			var distance := guardian.pos.distance_squared_to(ally.pos)
			if distance < best:
				second = nearest
				next_best = best
				nearest = ally
				best = distance
			elif distance < next_best:
				second = ally
				next_best = distance
		if nearest != null:
			nearest.protected_by = guardian
		if second != null:
			second.protected_by = guardian


func _is_protected(enemy: Enemy) -> bool:
	var guardian := enemy.protected_by
	return guardian != null and guardian.hp > 0.0 and enemy.pos.distance_squared_to(guardian.pos) < GUARDIAN_RANGE * GUARDIAN_RANGE


func _update_enemies(delta: float) -> void:
	for enemy: Enemy in enemies:
		enemy.flash = maxf(0.0, enemy.flash - delta)
		enemy.greenhouse_emergence_left = maxf(0.0, enemy.greenhouse_emergence_left - delta)
		enemy.guard_source_left = maxf(0.0, enemy.guard_source_left - delta)
		enemy.heal_pulse_left = maxf(0.0, enemy.heal_pulse_left - delta)
		if enemy.kind in [Foe.QUEEN, Foe.BARREL, Foe.ROOT]:
			continue
		var direction: Vector2 = enemy.pos.direction_to(player)
		var distance: float = enemy.pos.distance_to(player)
		enemy.attack -= delta
		if enemy.kind == Foe.HEALER:
			_update_queen_healer(enemy, delta)
			continue
		enemy.slow_time = maxf(0.0, enemy.slow_time - delta)
		enemy.frost_slow = maxf(0.0, enemy.frost_slow - delta)
		enemy.guard_break = maxf(0.0, enemy.guard_break - delta)
		if enemy.charge_left > 0.0:
			_update_rogach_charge(enemy, delta)
			continue
		if enemy.windup > 0.0:
			enemy.windup = maxf(0.0, enemy.windup - delta)
			if enemy.windup == 0.0:
				_resolve_enemy_attack(enemy)
			continue
		if enemy.attack <= 0.0:
			if enemy.kind == Foe.CRAWLER and distance <= CRAWLER_REACH:
				if not direction.is_zero_approx():
					enemy.attack_direction = direction
				enemy.bite_sequence += 1
				_hurt(8.0, "Укус ползуна")
				enemy.attack = 0.56
				continue
			if _start_enemy_windup(enemy, direction, distance):
				continue
		var hold_distance: float = 0.0
		if enemy.kind == Foe.SHOOTER:
			hold_distance = 205.0
		elif enemy.kind == Foe.GUARDIAN:
			hold_distance = 112.0
		elif enemy.kind == Foe.CRAWLER:
			hold_distance = enemy.radius + PLAYER_RADIUS
		elif enemy.kind == Foe.ROGACH:
			hold_distance = enemy.radius + PLAYER_RADIUS
			if direction != Vector2.ZERO:
				enemy.attack_direction = direction
		if distance > hold_distance and enemy.district != GroveEncounters.District.GREENHOUSE:
			var pace := 1.0
			if enemy.slow_time > 0.0:
				pace -= combat_stats.slow / 100.0
			if enemy.frost_slow > 0.0:
				pace = minf(pace, 0.55)
			if stage == Stage.THRONE:
				enemy.pos += direction * enemy.speed * pace * delta
			else:
				_pursue_in_grove(enemy, enemy.speed * pace * delta)
		if enemy.kind == Foe.GUARDIAN and distance < enemy.radius + PLAYER_RADIUS:
			_hurt(12.0, "Столкновение с лозой-хранителем")


func _pursue_in_grove(enemy: Enemy, stride: float) -> void:
	if enemy.route_index < enemy.route.size() and enemy.route_goal.distance_squared_to(player) > 96.0 * 96.0:
		enemy.route.clear()
		enemy.route_index = 0
	while enemy.route_index < enemy.route.size() and enemy.pos.distance_squared_to(enemy.route[enemy.route_index]) < 4.0:
		enemy.route_index += 1
	var pursuit: Vector2 = GroveMap.walking_target(enemy.pos, player, enemy.terrain_radius)
	if enemy.route_index < enemy.route.size():
		pursuit = enemy.route[enemy.route_index]
	var previous: Vector2 = enemy.pos
	var step: Vector2 = previous.move_toward(pursuit, stride)
	enemy.pos = GroveMap.walk(previous, step, enemy.terrain_radius, grove_navigation.circles, grove_walls)
	var requested: Vector2 = step - previous
	if time >= enemy.route_retry_at and (enemy.pos - previous).dot(requested) < requested.length_squared() * 0.5:
		enemy.route = grove_navigation.route(enemy.pos, player, enemy.terrain_radius)
		enemy.route_index = 0
		enemy.route_goal = player
		enemy.route_retry_at = time + 0.45


func _refresh_grove_navigation() -> void:
	var circles: Array[Vector3] = grove_trunks if active_root_obstacles.is_empty() else grove_trunks + active_root_obstacles
	grove_navigation.set_obstacles(circles, grove_walls)


func _start_enemy_windup(enemy: Enemy, direction: Vector2, distance: float) -> bool:
	if enemy.kind == Foe.SHOOTER and distance <= SHOOTER_RANGE:
		enemy.windup = SHOOTER_WINDUP
	elif enemy.kind == Foe.GOLEM and distance <= GOLEM_REACH:
		enemy.windup = GOLEM_WINDUP
	elif enemy.kind == Foe.ROGACH and distance <= ROGACH_RANGE:
		enemy.windup = ROGACH_WINDUP
	else:
		return false
	enemy.attack_direction = direction if direction != Vector2.ZERO else Vector2.DOWN
	return true


func _resolve_enemy_attack(enemy: Enemy) -> void:
	match enemy.kind:
		Foe.SHOOTER:
			_enemy_burst(enemy.pos, enemy.attack_direction.angle(), 1, 0.0, 380.0, 11.0, SHOOTER_HIT_SOURCE)
			enemy.attack = 1.05
		Foe.GOLEM:
			sweep_pos = enemy.pos
			sweep_direction = enemy.attack_direction
			sweep_flash = GOLEM_IMPACT_TIME
			if _golem_cleave_hits(sweep_pos, sweep_direction, player):
				_hurt(32.0, "Удар Шипастого голема")
			enemy.attack = 2.65
		Foe.ROGACH:
			enemy.charge_left = ROGACH_CHARGE_TIME
			enemy.charge_hit = false


func _golem_cleave_hits(origin: Vector2, facing: Vector2, target: Vector2) -> bool:
	var offset: Vector2 = target - origin
	var distance: float = offset.length()
	if distance > GOLEM_REACH and not is_equal_approx(distance, GOLEM_REACH):
		return false
	var alignment: float = offset.normalized().dot(facing)
	var edge: float = cos(GOLEM_HALF_ANGLE)
	return offset.is_zero_approx() or alignment >= edge or is_equal_approx(alignment, edge)


func _update_rogach_charge(enemy: Enemy, delta: float) -> void:
	var step: float = minf(delta, enemy.charge_left)
	var progress: float = 1.0 - (enemy.charge_left - step * 0.5) / ROGACH_CHARGE_TIME
	var speed: float = lerpf(ROGACH_START_SPEED, ROGACH_END_SPEED, progress)
	var previous: Vector2 = enemy.pos
	var destination: Vector2 = previous + enemy.attack_direction * speed * step
	enemy.pos = GroveMap.walk(previous, destination, enemy.terrain_radius, grove_navigation.circles, grove_walls)
	if not enemy.charge_hit and _hit_segment(player, previous, enemy.pos, enemy.radius + PLAYER_RADIUS):
		enemy.charge_hit = true
		_hurt(24.0, "Таран Рогача")
	enemy.charge_left = maxf(0.0, enemy.charge_left - step)
	if enemy.charge_left == 0.0 or not destination.is_equal_approx(enemy.pos):
		enemy.charge_left = 0.0
		enemy.attack = 2.0


func _update_queen_healer(healer: Enemy, delta: float) -> void:
	healer.heal_appear_left = maxf(0.0, healer.heal_appear_left - delta)
	if healer.heal_charge_left > 0.0:
		healer.heal_charge_left = maxf(0.0, healer.heal_charge_left - delta)
		if healer.heal_charge_left == 0.0:
			_try_heal_queen(healer)
	elif healer.attack <= 0.0 and healer.heal_appear_left <= 0.0:
		if stage == Stage.THRONE and queen != null and queen.hp < queen.max_hp and intermission <= 0.0:
			healer.heal_charge_left = HEALER_CAST_WINDUP
			healer.attack = HEALER_INTERVAL


func _try_heal_queen(healer: Enemy) -> void:
	if stage != Stage.THRONE or queen == null or queen.hp <= 0.0 or intermission > 0.0:
		return
	if queen.hp < queen.max_hp:
		queen.hp = minf(queen.max_hp, queen.hp + queen.max_hp * HEALER_HEAL_FRACTION)
		healer.heal_pulse_left = HEALER_PULSE_TIME
		queen.heal_pulse_left = HEALER_PULSE_TIME


func _enemy_burst(origin: Vector2, angle: float, count: int, spread: float, speed: float, damage: float, source: String, queen_thorn: bool = false) -> void:
	for index in count:
		var direction := Vector2.from_angle(angle + (index - (count - 1) * 0.5) * spread)
		var shot: Shot = Shot.new(origin, direction * speed, 4.3, damage, true, source)
		shot.queen_thorn = queen_thorn
		shots.append(shot)


func _update_shots(delta: float) -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		shot.age += delta
		if shot.age >= shot.life:
			shots.remove_at(index)
			continue
		if shot.returns and not shot.returning and shot.age >= 0.50:
			shot.returning = true
			shot.hits.clear()
			shot.power *= 0.75
		if shot.returning:
			shot.velocity = shot.pos.direction_to(player) * 760.0
			if shot.pos.distance_to(player) < 25.0:
				shots.remove_at(index)
				continue
		var previous := shot.pos
		shot.pos += shot.velocity * delta
		if shot.hostile:
			if stage == Stage.THRONE and _pillar_hit(previous, shot.pos, 23.0) >= 0:
				shots.remove_at(index)
			elif _hit_segment(player, previous, shot.pos, PLAYER_RADIUS + 4.0):
				if _block_class_shot(shot):
					shots.remove_at(index)
					continue
				if _can_take_damage() and run_skills.block_shot():
					_announce("Зеркальный осколок · снаряд отражён")
					var reflected: Shot = Shot.new(player, player.direction_to(shot.source_position) * 620.0, 1.1, shot.power * 3.0, false)
					reflected.secondary = true
					reflected.damage_skill = RunSkills.NAMES[RunSkills.Kind.MIRROR]
					reflected.bonus_pierces = run_skills.ranks[RunSkills.Kind.MIRROR] - 1
					shots.append(reflected)
				else:
					_hurt(shot.power, shot.source)
				shots.remove_at(index)
		else:
			for enemy_index in range(enemies.size() - 1, -1, -1):
				var enemy := enemies[enemy_index]
				if enemy in shot.hits or not _hit_segment(enemy.pos, previous, shot.pos, enemy.radius + 4.0) or not _can_hit_enemy(enemy):
					continue
				shot.hits.append(enemy)
				var before: float = enemy.hp
				var extra: float = 0.0
				if (shot.class_center or shot.class_edge != 0.0) and _class_hittable(enemy):
					extra = _class_dart_hit(shot, enemy)
				var critical_hit: bool = shot.critical or extra > 0.0
				_damage_enemy(enemy_index, shot.power + extra, shot.damage_skill, not shot.secondary, extra, _class_source(Branch.AMBER), critical_hit, shot.velocity)
				if shot.dart_effect and enemy.hp < before:
					var effect: AttackEffects.Kind = AttackEffects.Kind.CRITICAL_DART if critical_hit else AttackEffects.Kind.DART
					var contact: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.pos, previous, shot.pos)
					attack_effects.add_impact(effect, contact, shot.velocity.normalized())
				if not shot.returns and not shot.pierces:
					if shot.bonus_pierces == 0:
						shots.remove_at(index)
						break
					shot.bonus_pierces -= 1
				if stage == Stage.WON:
					return


func _damage_enemy(index: int, damage: float, source: String, primary: bool = true, upgrade_power: float = 0.0, upgrade_name: String = "", critical: bool = false, direction: Vector2 = Vector2.ZERO) -> void:
	if stage == Stage.WON:
		return
	var enemy := enemies[index]
	if not _can_hit_enemy(enemy):
		return
	var field_factor: float = _field_damage_factor(enemy)
	damage *= field_factor
	upgrade_power *= field_factor
	var is_foe: bool = enemy.kind not in [Foe.BARREL, Foe.ROOT]
	var base_damage: float = damage
	var frost_rank: int = run_skills.ranks[RunSkills.Kind.FROST]
	if frost_rank > 0 and is_foe and primary:
		if enemy.frost_mark:
			enemy.frost_mark = false
			damage *= 1.25
			if frost_rank == 2:
				for nearby: Enemy in enemies:
					if nearby.kind in [Foe.CRAWLER, Foe.SHOOTER] and nearby.pos.distance_squared_to(enemy.pos) <= 125.0 * 125.0:
						nearby.frost_slow = 1.0
		elif enemy.kind in [Foe.GOLEM, Foe.GUARDIAN, Foe.QUEEN] and run_skills.frost_left <= 0.0:
			run_skills.frost_left = RunSkills.FROST_COOLDOWN
			enemy.frost_mark = true
			if enemy.kind != Foe.QUEEN:
				enemy.frost_slow = 1.1
	var after_frost: float = damage
	var sunder_rank: int = run_skills.ranks[RunSkills.Kind.SUNDER]
	if sunder_rank > 0 and enemy.kind == Foe.GUARDIAN:
		damage *= 1.0 + RunSkills.SUNDER_BONUS
	if sunder_rank == 2 and enemy.guard_break > 0.0:
		damage *= 1.25
	var after_sunder: float = damage
	var spores_ready: bool = run_skills.spore_kills >= RunSkills.SPORE_KILLS
	damage *= 1.0 + DRILL_BONUS * drill_rank
	if altar_blessing:
		damage *= 1.0 + ALTAR_DAMAGE_BONUS
	var previous_hp: float = enemy.hp
	var ordinary_guard: float = 1.0
	var applied_guard: float = 1.0
	if enemy.kind == Foe.QUEEN:
		_damage_queen(damage)
	else:
		if _is_protected(enemy):
			var guardian: Enemy = enemy.protected_by
			if guardian.guard_source_left <= 0.0:
				guardian.guard_source_position = enemy.pos
				guardian.guard_source_left = GUARDIAN_PULSE_TIME
				guardian.attack_direction = guardian.pos.direction_to(enemy.pos)
				guardian.bite_sequence += 1
			var ignored: float = RunSkills.SUNDER_BONUS if sunder_rank > 0 else 0.0
			ordinary_guard = 1.0 - GUARDIAN_REDUCTION
			applied_guard = 1.0 - GUARDIAN_REDUCTION * (1.0 - ignored)
		if enemy.kind == Foe.CRAWLER and _crawler_in_pack(enemy):
			ordinary_guard *= CRAWLER_PACK_DAMAGE_FACTOR
			applied_guard *= CRAWLER_PACK_DAMAGE_FACTOR
		damage *= applied_guard
		enemy.hp -= damage
		enemy.flash = ENEMY_HIT_TIME
		if enemy.hp <= 0.0:
			enemies.remove_at(index)
			if is_foe and hero == Heroes.Kind.MIRA:
				_transfer_venom(enemy)
			if enemy.kind == Foe.GUARDIAN and sunder_rank == 2:
				for ally: Enemy in enemies:
					if ally.protected_by == enemy:
						ally.guard_break = 3.0
			if is_foe and run_skills.ranks[RunSkills.Kind.SPORES] > 0 and not spores_ready:
				run_skills.spore_kills += 1
			_reward(enemy)
	var dealt: float = previous_hp - maxf(0.0, enemy.hp)
	if dealt <= 0.0:
		return
	var direct: bool = primary and not (hero == Heroes.Kind.MIRA and source == hero_data.attack)
	_enemy_impact(enemy, dealt, direction, critical, direct, applied_guard < 1.0 or field_factor < 1.0)
	if not is_foe:
		return
	var base_applied: float = minf(dealt, (base_damage - upgrade_power) * ordinary_guard)
	var skill_applied: float = minf(dealt, base_damage * ordinary_guard)
	var frost_applied: float = minf(dealt, after_frost * ordinary_guard)
	var sunder_applied: float = minf(dealt, after_sunder * applied_guard)
	var drill_applied: float = minf(dealt, after_sunder * applied_guard * (1.0 + DRILL_BONUS * drill_rank))
	_record_skill_damage(source, base_applied)
	_record_skill_damage(upgrade_name, skill_applied - base_applied)
	_record_skill_damage(RunSkills.NAMES[RunSkills.Kind.FROST], frost_applied - skill_applied)
	_record_skill_damage(RunSkills.NAMES[RunSkills.Kind.SUNDER], sunder_applied - frost_applied)
	_record_skill_damage("Боевая выучка", drill_applied - sunder_applied)
	_record_skill_damage("Благословение терновника", dealt - drill_applied)
	_heal(run_skills.leech(dealt))
	if primary:
		if spores_ready and run_skills.ranks[RunSkills.Kind.SPORES] > 0:
			run_skills.spore_kills = 0
			spore_pending = true
			spore_point = enemy.pos
		if run_skills.ranks[RunSkills.Kind.CHAIN] > 0 and run_skills.chain_left <= 0.0:
			run_skills.chain_left = RunSkills.CHAIN_COOLDOWN
			chain_origin = enemy


@abstract func _enemy_impact(enemy: Enemy, amount: float, direction: Vector2, critical: bool, direct: bool, guarded: bool) -> void


func _field_damage_factor(_enemy: Enemy) -> float:
	return 1.0


func _crawler_in_pack(crawler: Enemy) -> bool:
	var allies: int = 0
	for nearby: Enemy in enemies:
		if nearby == crawler or nearby.kind != Foe.CRAWLER or nearby.pos.distance_squared_to(crawler.pos) > CRAWLER_PACK_RADIUS * CRAWLER_PACK_RADIUS:
			continue
		allies += 1
		if allies >= CRAWLER_PACK_ALLIES:
			return true
	return false


func _record_skill_damage(source: String, amount: float) -> void:
	if amount > 0.0001:
		skill_damage[source] = skill_damage.get(source, 0.0) + amount


func _push_small_foe(enemy: Enemy, motion: Vector2) -> void:
	if stage == Stage.THRONE:
		enemy.pos = CENTER + (enemy.pos + motion - CENTER).limit_length(THRONE_RADIUS - enemy.radius)
	else:
		enemy.pos = GroveMap.walk(enemy.pos, enemy.pos + motion, enemy.terrain_radius, grove_navigation.circles, grove_walls)


func _update_common_effects(delta: float) -> void:
	if spore_pending:
		spore_pending = false
		if run_skills.ranks[RunSkills.Kind.SPORES] > 0:
			_common_area(spore_point, RunSkills.SPORE_RADIUS[run_skills.ranks[RunSkills.Kind.SPORES]], RunSkills.SPORE_DAMAGE, RunSkills.Kind.SPORES)
	if chain_origin != null:
		_apply_chain()
	_update_mine(delta)
	orbit_elapsed += delta
	sword_angle = fposmod(sword_angle + combat_stats.sword_speed * delta, TAU)
	var thorn_count: int = run_skills.ranks[RunSkills.Kind.ORBIT]
	if thorn_count > 0 or combat_stats.sword_radius > 0.0:
		_update_orbits(thorn_count)


func _common_area(center: Vector2, radius: float, damage: float, skill: RunSkills.Kind) -> void:
	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		if enemy.pos.distance_to(center) <= radius + enemy.radius:
			_damage_enemy(index, damage, RunSkills.NAMES[skill], false)


func _apply_chain() -> void:
	var visited: Array[Enemy] = [chain_origin]
	var origin: Vector2 = chain_origin.pos
	chain_origin = null
	for jump in run_skills.ranks[RunSkills.Kind.CHAIN]:
		var nearest: float = RunSkills.CHAIN_RANGE * RunSkills.CHAIN_RANGE
		var target_index: int = -1
		for index in enemies.size():
			var enemy: Enemy = enemies[index]
			if enemy in visited or not _class_hittable(enemy):
				continue
			var distance: float = origin.distance_squared_to(enemy.pos)
			if distance < nearest:
				nearest = distance
				target_index = index
		if target_index < 0:
			break
		var target: Enemy = enemies[target_index]
		visited.append(target)
		origin = target.pos
		_damage_enemy(target_index, RunSkills.CHAIN_DAMAGE, RunSkills.NAMES[RunSkills.Kind.CHAIN], false)


func _orbit_point(index: int) -> Vector2:
	return player + Vector2.from_angle(orbit_elapsed * 4.25 + PI * index) * RunSkills.ORBIT_RADIUS


func _sword_direction(index: int) -> Vector2:
	return Vector2.from_angle(sword_angle + PI * index)


func _sword_origin() -> Vector2:
	return class_effects.orbit_center if class_effects.reaper_left > 0.0 else player


func _sword_radius() -> float:
	if class_effects.reaper_left > 0.0:
		return 63.0
	if class_build.fusion == Fusion.BASTION and _stance_ready():
		return 44.0
	return combat_stats.sword_radius


func _update_orbits(thorn_count: int) -> void:
	var radius: float = _sword_radius()
	var origin: Vector2 = _sword_origin()
	var sword_contact: float = 23.0 if class_build.active_rank(Branch.SWORDS) == ClassBuild.MAX_RANK or class_build.fusion != Fusion.NONE else 15.0
	if class_build.fusion == Fusion.MILL and not class_effects.anchors.is_empty():
		var crack: ClassEffects.Anchor = class_effects.anchors[0]
		for blade: int in 2:
			if crack.point.distance_to(origin + _sword_direction(blade) * radius) <= 27.0:
				class_effects.cues.fusion(Fusion.MILL, crack.point, origin, 102.0)
				class_effects.arm(crack.point, crack.point, 102.0, 55.0 + level * 4.0, _class_source(Branch.RIFT))
				class_effects.anchors.pop_front()
				break
	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		if combat_stats.sword_radius > 0.0 and orbit_elapsed >= enemy.sword_ready_at:
			for blade in 2:
				var direction: Vector2 = _sword_direction(blade)
				var center: Vector2 = origin + direction * radius
				if _hit_segment(enemy.pos, center - direction * 14.0, center + direction * 18.0, sword_contact + enemy.radius):
					enemy.sword_ready_at = orbit_elapsed + 0.62
					_branch_cue(Branch.SWORDS, origin, center, radius)
					_damage_enemy(index, 26.0 + level * 3.0, _class_source(Branch.SWORDS), false)
					break
		if enemy.hp <= 0.0 or orbit_elapsed < enemy.thorn_ready_at:
			continue
		for thorn in thorn_count:
			if enemy.pos.distance_to(_orbit_point(thorn)) <= RunSkills.ORBIT_CONTACT + enemy.radius:
				enemy.thorn_ready_at = orbit_elapsed + 0.75
				_damage_enemy(index, RunSkills.ORBIT_DAMAGE, RunSkills.NAMES[RunSkills.Kind.ORBIT], false)
				break


func _update_mine(delta: float) -> void:
	mine_left = maxf(0.0, mine_left - delta)
	roots_left = maxf(0.0, roots_left - delta)
	var rank: int = run_skills.ranks[RunSkills.Kind.MINE]
	if rank == 2 and roots_left > 0.0:
		for enemy: Enemy in enemies:
			if enemy.kind != Foe.QUEEN and enemy.pos.distance_squared_to(roots_pos) <= pow(RunSkills.MINE_RADIUS + enemy.radius, 2.0):
				enemy.frost_slow = maxf(enemy.frost_slow, 0.25)
	if mine_left <= 0.0 or rank == 0 or mine_left > 5.0:
		return
	for enemy: Enemy in enemies:
		if _class_hittable(enemy) and enemy.pos.distance_to(mine_pos) <= 32.0 + enemy.radius:
			mine_left = 0.0
			if rank == 2:
				roots_pos = mine_pos
				roots_left = 1.6
			_common_area(mine_pos, RunSkills.MINE_RADIUS, RunSkills.MINE_DAMAGE, RunSkills.Kind.MINE)
			return


func _hit_segment(point: Vector2, start: Vector2, finish: Vector2, radius: float) -> bool:
	return point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, start, finish)) <= radius * radius


func _pillar_hit(start: Vector2, finish: Vector2, radius: float) -> int:
	var nearest := INF
	var result := -1
	for index in pillars.size():
		if pillar_hp[index] <= 0 or not _hit_segment(pillars[index], start, finish, radius):
			continue
		var distance := start.distance_squared_to(pillars[index])
		if distance < nearest:
			nearest = distance
			result = index
	return result


func _can_take_damage() -> bool:
	return hp > 0.0 and invulnerable <= 0.0 and dash_time <= 0.0


func _hurt(damage: float, source: String = "") -> void:
	if _can_take_damage():
		hp = maxf(0.0, hp - maxf(1.0, damage - hero_data.armor - root_run.bonus(RootKind.ARMOR)))
		if hp == 0.0:
			defeat_cause = source
		invulnerable = 0.65


func _heal(amount: float) -> void:
	if hp > 0.0:
		hp = minf(max_hp, hp + amount)


func _heal_with_feedback(amount: float) -> void:
	var previous_hp: float = hp
	_heal(amount)
	if hp > previous_hp:
		heal_feedback_remaining = HEAL_FEEDBACK_DURATION


func _reward_district(spot: Vector2, amount: int, recovery: float) -> void:
	root_run.reward("district_%d_%d" % [roundi(spot.x), roundi(spot.y)], 3)
	_add_gem(spot, amount, recovery)


func _reward(enemy: Enemy) -> void:
	if enemy.kind == Foe.HEALER:
		return
	if enemy.kind in [Foe.GUARDIAN, Foe.ROGACH]:
		root_run.elite()
	if enemy.kind == Foe.BARREL:
		barrel_count -= 1
		_add_gem(enemy.pos, 6 + root_run.bonus(RootKind.SALVAGE), 15.0 if enemy.healing_barrel else 0.0)
		return
	if enemy.district_objective:
		grove_encounters.report_objective_defeated(enemy.district, enemy.pos)
	if enemy.kind == Foe.ROOT:
		active_root_obstacles.erase(Vector3(enemy.pos.x, enemy.pos.y, enemy.radius))
		_refresh_grove_navigation()
		return
	if mira_prologue != null:
		mira_prologue.enemy_defeated(enemy.pos)
	if enemy.kind == Foe.GOLEM:
		root_run.reward("golem", 8, 1)
		seal_position = enemy.pos
		seal_available = true
		_add_gem(enemy.pos, 60)
		_announce("Подбери Печать Возвышения")
	else:
		var experience := 5 if enemy.kind == Foe.CRAWLER else 9
		if enemy.kind == Foe.GUARDIAN:
			experience = 18
		_add_gem(enemy.pos, experience)
		if rng.randf() < 0.065:
			_heal(10.0)


func _add_gem(spot: Vector2, amount: int, recovery: float = 0.0) -> void:
	if gems.size() < 140:
		gems.append(Gem.new(spot, amount, recovery))
	else:
		gems.back().value += amount
		gems.back().healing += recovery


func _collect(delta: float) -> void:
	if seal_available and player.distance_to(seal_position) <= 36.0:
		seal_available = false
		mutated = true
		_update_combat_stats()
		_announce(hero_data.seal)
	for index in range(gems.size() - 1, -1, -1):
		var gem := gems[index]
		var distance := gem.pos.distance_to(player)
		if distance <= 20.0:
			xp += gem.value
			var gale_rank: int = run_skills.ranks[RunSkills.Kind.GALE]
			if gale_rank > 0:
				run_skills.gale_left = RunSkills.GALE_TIMES[gale_rank]
			if gem.healing > 0.0:
				_heal_with_feedback(gem.healing)
			gems.remove_at(index)
		elif distance < PICKUP_RANGE * root_run.factor(RootKind.MAGNET):
			gem.pos = gem.pos.move_toward(player, 400.0 * delta * root_run.factor(RootKind.PULL))
	var required := _xp_goal()
	if xp < required or level >= LEVEL_CAP:
		return
	xp -= required
	level += 1
	_update_combat_stats()
	_offer_upgrade()


func _offer_altar_reward() -> void:
	menu = Menu.ALTAR_REWARD
	move_finger = -1
	touch_axis = Vector2.ZERO
	var heal_text := "Лечебные плоды\nВосстановить до %d HP" % int(ALTAR_HEAL)
	if is_equal_approx(hp, max_hp):
		heal_text += " · здоровье полное"
	hud.show_menu("Алтарь Жатвы", "Выбери одну награду", [
		heal_text,
		"Благословение терновника\n+15% ко всему урону до конца забега",
	])


func _offer_upgrade() -> void:
	branch_offers.clear()
	common_offers.clear()
	if level == ClassBuild.CLASS_LEVELS[0]:
		var available: Array[ClassBuild.Branch] = class_build.options(hero)
		branch_offers.append(available[rng.randi_range(0, available.size() - 1)])
		common_offers = run_skills.candidates(rng, 2, root_run.excluded)
	elif level in ClassBuild.CLASS_LEVELS or level == LEVEL_CAP:
		branch_offers = class_build.options(hero)
	if branch_offers.is_empty():
		common_offers = run_skills.candidates(rng, root_run.card_count(level), root_run.excluded)
	_show_upgrade_cards()


func _show_upgrade_cards() -> void:
	var cards: Array[String] = []
	var icons: Array[int] = []
	menu = Menu.UPGRADE
	move_finger = -1
	touch_axis = Vector2.ZERO
	for branch: ClassBuild.Branch in branch_offers:
		cards.append(_upgrade_card(branch))
		icons.append(-1)
	if not branch_offers.is_empty() and common_offers.is_empty():
		var branch_hint: String = "Улучши одну из двух веток"
		if class_build.selected.is_empty():
			branch_hint = "Выбери первую ветку"
		elif class_build.selected.size() == 1:
			branch_hint = "Выбери вторую ветку. Этот выбор определит мутацию"
		hud.show_branch_choices(level, branch_hint, cards, hero_data.color)
		return
	for skill: RunSkills.Kind in common_offers:
		cards.append(run_skills.card(skill))
		icons.append(RunSkills.icon_index(skill))
	if cards.is_empty():
		cards.append("Боевая выучка\nБонус к урону %d%% → %d%%" % [
			roundi(DRILL_BONUS * drill_rank * 100.0), roundi(DRILL_BONUS * (drill_rank + 1) * 100.0),
		])
		icons.append(-1)
	var hint: String = "У общих навыков два слота"
	if not branch_offers.is_empty():
		cards[0] = "Классовая ветка · " + cards[0]
		hint = "Возьми ветку героя или один из двух общих навыков"
	var first_branch: ClassBuild.Branch = branch_offers[0] if not branch_offers.is_empty() else Branch.NONE
	hud.show_skill_draft("Уровень %d" % level, hint, cards, icons, hero_data, first_branch)
	if not common_offers.is_empty():
		banish_targets.clear()
		for offer: RunSkills.Kind in common_offers:
			if run_skills.ranks[offer] == 0:
				banish_targets.append(offer)
		hud.show_card_actions(root_run.rerolls, root_run.banishes if not banish_targets.is_empty() else 0)


func _use_card_action(action: int) -> void:
	if common_offers.is_empty():
		return
	if action == HUD.REROLL and root_run.rerolls > 0:
		var draft: Array[RunSkills.Kind] = run_skills.candidates(rng, common_offers.size(), root_run.excluded, common_offers)
		if draft.size() != common_offers.size() or draft.all(func(skill: RunSkills.Kind) -> bool: return skill in common_offers):
			return
		root_run.rerolls -= 1
		common_offers = draft
		_show_upgrade_cards()
	elif action == HUD.BANISH and root_run.banishes > 0 and not banish_targets.is_empty():
		menu = Menu.BANISH
		var cards: Array[String] = []
		var icons: Array[int] = []
		for skill: RunSkills.Kind in banish_targets:
			cards.append("%s\n%s" % [RunSkills.NAMES[skill], RunSkills.description(skill, 1)])
			icons.append(RunSkills.icon_index(skill))
		cards.append("Назад к выбору навыка")
		hud.show_skill_draft("Изгнание", "Убери одну карту до конца забега. Взамен появится другая.", cards, icons, hero_data)


func _banish_skill(skill: RunSkills.Kind) -> void:
	var index: int = common_offers.find(skill)
	if index < 0 or run_skills.ranks[skill] > 0 or root_run.banishes <= 0:
		return
	var blocked: Array[RunSkills.Kind] = root_run.excluded.duplicate()
	blocked.append_array(common_offers)
	var replacement: Array[RunSkills.Kind] = run_skills.candidates(rng, 1, blocked)
	if replacement.is_empty():
		return
	root_run.banishes -= 1
	root_run.excluded.append(skill)
	common_offers[index] = replacement[0]


func _upgrade_card(branch: ClassBuild.Branch) -> String:
	var rank: int = class_build.ranks[branch] + 1
	var card: String = "%s · %d/3\n%s" % [ClassBuild.BRANCH_NAMES[branch], rank, ClassBuild.rank_text(branch, rank)]
	var recipe: ClassBuild.Fusion = Fusion.NONE
	if class_build.selected.size() == 1:
		recipe = ClassBuild.recipe(class_build.selected[0], branch)
	elif class_build.selected.size() == 2 and rank == ClassBuild.MAX_RANK:
		var other: ClassBuild.Branch = class_build.selected[1] if branch == class_build.selected[0] else class_build.selected[0]
		if class_build.ranks[other] == ClassBuild.MAX_RANK:
			recipe = ClassBuild.recipe(other, branch)
	if recipe != Fusion.NONE:
		card += "\nМутация · %s\n%s" % [ClassBuild.fusion_name(recipe), ClassBuild.fusion_text(recipe)]
	return card


func _update_combat_stats() -> void:
	combat_stats = Heroes.combat_stats(hero, level, mutated)
	combat_stats.damage *= root_run.factor(RootKind.EDGE)
	combat_stats.dash *= 1.0 - root_run.bonus(RootKind.HASTE) * 0.01
	var swords: int = class_build.active_rank(Branch.SWORDS)
	if class_build.fusion in [Fusion.REAPER, Fusion.MILL, Fusion.BASTION]:
		swords = 3
	if swords > 0:
		combat_stats.sword_radius = 100.0 if swords == 3 else 78.0
		combat_stats.sword_speed = 5.7 if swords >= 2 else 3.7
	hud.update_class_build(class_build)


func _xp_goal() -> int:
	return 19 + level * 6


func _enter_throne() -> void:
	throne_return_stage = stage
	throne_return_position = player
	if _grove_portal_open() and _inside_grove_portal(player):
		throne_return_position = PORTAL + Vector2(0.0, 80.0)
	throne_return_enemies = enemies
	throne_return_gems = gems
	throne_return_barrels = barrel_count
	throne_return_seal = seal_available
	stage = Stage.THRONE
	player = THRONE_ENTRY
	enemies = []
	gems = []
	barrel_count = 0
	throne_time = 0.0
	phase = 1
	phase_three_safe_until = INF
	intermission = 0.0
	spiral_time = 0.0
	spiral_angle = 0.0
	beam_cooldown = 0.0
	beam_charge = 0.0
	beam_flash = 0.0
	pillar_hp.fill(3)
	queen_intro_left = QUEEN_INTRO_DURATION
	queen_cast = QueenCast.NONE
	queen_cast_left = 0.0
	queen_facing = Vector2.DOWN
	queen_moving = false
	queen_walk_distance = 0.0
	queen_beam_tail = 0.0
	queen = _spawn(Foe.QUEEN, THRONE_SEAT)
	queen_healers_spawned = false
	_clear_arena_effects()
	seal_available = false
	_update_camera()
	_announce("Сильвария поднимается с трона")


func _leave_throne() -> void:
	stage = throne_return_stage
	player = throne_return_position
	enemies = throne_return_enemies
	gems = throne_return_gems
	throne_return_enemies = []
	throne_return_gems = []
	barrel_count = throne_return_barrels
	seal_available = throne_return_seal
	queen = null
	queen_intro_left = 0.0
	queen_cast = QueenCast.NONE
	queen_cast_left = 0.0
	throne_time = 0.0
	_clear_arena_effects()
	_update_camera()
	_announce("Терновая роща")


func _clear_arena_effects() -> void:
	thorn_bloom.clear()
	beam_plants_bloom = false
	shots.clear()
	acid_pools.clear()
	ram_hits.clear()
	ram_impacts.clear()
	breakthrough_rank = 0
	breakthrough_contacts.clear()
	attack_effects.clear()
	active_strip = null
	volley_pending = false
	_reset_class_effects()
	roots_left = 0.0
	spore_pending = false
	chain_origin = null
	mine_left = 0.0
	heal_feedback_remaining = 0.0


@abstract func _update_camera() -> void
@abstract func _inside_grove_portal(point: Vector2) -> bool


func _update_queen(delta: float) -> void:
	queen_moving = false
	if queen_intro_left > 0.0:
		queen_intro_left = maxf(0.0, queen_intro_left - delta)
		var elapsed: float = QUEEN_INTRO_DURATION - queen_intro_left
		if elapsed >= QUEEN_APPROACH_START:
			var start: Vector2 = THRONE_SEAT + Vector2.DOWN * QUEEN_DAIS_STEP
			var progress: float = inverse_lerp(QUEEN_APPROACH_START, QUEEN_INTRO_DURATION, elapsed)
			var ramp: float = 0.13
			var approach: float = (progress - ramp * 0.5) / (1.0 - ramp)
			if progress < ramp:
				approach = progress * progress / (2.0 * ramp * (1.0 - ramp))
			elif progress > 1.0 - ramp:
				approach = 1.0 - pow(1.0 - progress, 2.0) / (2.0 * ramp * (1.0 - ramp))
			var next: Vector2 = start.lerp(CENTER, approach)
			next.x += sin(approach * TAU) * sin(approach * PI) * 13.0
			var previous: Vector2 = queen.pos if elapsed - delta >= QUEEN_APPROACH_START else start
			var step: Vector2 = next - previous
			queen.pos = next
			queen_walk_distance += step.length()
			if step.length_squared() > 0.0025:
				queen_facing = step.normalized()
			queen_moving = true
		if queen_intro_left <= 0.0:
			_start_queen_cast(QueenCast.OPENING)
			_announce("Веер шипов · уклонись")
		return
	beam_flash = maxf(0.0, beam_flash - delta)
	queen_beam_tail = maxf(0.0, queen_beam_tail - delta)
	var thorn_damage: float = thorn_bloom.advance(delta, player)
	if thorn_damage > 0.0:
		_hurt(thorn_damage, "Бутон терний Сильварии" if thorn_bloom.impact == ThornBloom.Zone.BUD else "Терновый венец Сильварии")
	if _throne_hazard_active() and player.distance_to(CENTER) > THRONE_SAFE_RADIUS:
		_hurt(13.0, "Терновое кольцо Сильварии")
	if queen_cast != QueenCast.NONE:
		_update_queen_cast(delta)
		return
	var spiraling: bool = intermission > 0.0
	if intermission > 0.0:
		intermission = maxf(0.0, intermission - delta)
		if intermission <= 0.0:
			_announce("Сильвария снова уязвима")
	if phase >= 2 and queen_beam_tail <= 0.0:
		_update_beam(delta)
	if beam_charge > 0.0 or queen_beam_tail > 0.0:
		return
	if thorn_bloom.zone != ThornBloom.Zone.NONE:
		queen.attack = maxf(0.0, queen.attack - delta)
		_move_queen(delta)
		return
	if spiraling:
		spiral_time -= delta
		if spiral_time <= 0.0:
			spiral_angle += 0.33
			_enemy_burst(queen.pos, spiral_angle, 4, TAU / 4.0, 155.0, 12.0, "Спираль Сильварии", true)
			spiral_time = 0.21
		return
	if not queen_healers_spawned and queen.hp <= queen.max_hp * HEALER_SPAWN_HP_FRACTION:
		_start_queen_cast(QueenCast.SUMMON)
		return
	queen.attack -= delta
	if queen.attack <= 0.0:
		_start_queen_cast(QueenCast.FAN)
	else:
		_move_queen(delta)


func _start_queen_cast(action: QueenCast) -> void:
	queen_cast = action
	queen_cast_left = QUEEN_CAST_WINDUP[action] + QUEEN_CAST_RECOVERY[action]
	var aim: Vector2 = queen.pos.direction_to(player)
	if aim != Vector2.ZERO:
		queen_facing = aim
	queen_moving = false


func _update_queen_cast(delta: float) -> void:
	var before: float = queen_cast_left
	queen_cast_left = maxf(0.0, before - delta)
	var recovery: float = QUEEN_CAST_RECOVERY[queen_cast]
	if before > recovery and queen_cast_left <= recovery:
		match queen_cast:
			QueenCast.OPENING:
				_enemy_burst(queen.pos, queen_facing.angle(), QUEEN_OPENING_SHOTS, QUEEN_OPENING_SPREAD, 265.0, 15.0, "Первый веер Сильварии", true)
			QueenCast.FAN:
				var count: int = 7 if phase < 3 else 11
				_enemy_burst(queen.pos, queen_facing.angle(), count, 0.14, 190.0 + phase * 18.0, 15.0, "Веер Сильварии", true)
			QueenCast.SUMMON:
				_summon_queen_healers()
	if queen_cast_left <= 0.0:
		if queen_cast in [QueenCast.OPENING, QueenCast.FAN]:
			queen.attack = (2.8 if phase < 3 else 1.8) - QUEEN_CAST_WINDUP[QueenCast.FAN] - recovery
		queen_cast = QueenCast.NONE


func _move_queen(delta: float) -> void:
	var toward: Vector2 = queen.pos.direction_to(player)
	if toward == Vector2.ZERO:
		toward = queen_facing
	var spacing: float = clampf((queen.pos.distance_to(player) - 155.0) / 85.0, -0.75, 1.25)
	var side: float = -1.0 if int(throne_time / 7.0) % 2 == 0 else 1.0
	var direction: Vector2 = (toward * spacing + toward.orthogonal() * side * 0.82).normalized()
	var speed: float = QUEEN_RUN_SPEED if phase == 3 else QUEEN_WALK_SPEED
	var limit: float = THRONE_RADIUS - 70.0
	if phase == 3:
		var safe_limit: float = THRONE_SAFE_RADIUS - 40.0
		var current_radius: float = queen.pos.distance_to(CENTER)
		if current_radius > safe_limit:
			direction = (direction + queen.pos.direction_to(CENTER) * 1.65).normalized()
		limit = clampf(current_radius, safe_limit, limit)
	var next: Vector2 = CENTER + (queen.pos + direction * speed * delta - CENTER).limit_length(limit)
	var obstacle: int = _pillar_hit(queen.pos, next, queen.radius + 31.0)
	if obstacle >= 0:
		var out: Vector2 = pillars[obstacle].direction_to(queen.pos)
		var slide: Vector2 = out.orthogonal()
		if slide.dot(direction) < 0.0:
			slide = -slide
		next = queen.pos + (slide + out * 0.43).normalized() * speed * delta
		next = CENTER + (next - CENTER).limit_length(limit)
	var movement: Vector2 = next - queen.pos
	if movement.length_squared() > 0.0001:
		queen.pos = next
		queen_facing = movement.normalized()
		queen_moving = true
		queen_walk_distance += movement.length()


func _throne_hazard_active() -> bool:
	return stage == Stage.THRONE and phase == 3 and throne_time >= phase_three_safe_until


func _summon_queen_healers() -> void:
	queen_healers_spawned = true
	for index: int in HEALER_COUNT:
		var healer: Enemy = _spawn(Foe.HEALER, _queen_healer_position(index))
		healer.heal_appear_left = HEALER_APPEAR_TIME
		healer.attack = 0.82 + float(index) * 0.28
	_announce("Сильвария · уничтожь лекарей")


func _queen_healer_position(index: int) -> Vector2:
	var angle: float = PI * 0.25 + float(index) * TAU / HEALER_COUNT
	return CENTER + Vector2.from_angle(angle) * 130.0


func _damage_queen(power: float) -> void:
	if intermission > 0.0:
		return
	queen.hp -= power
	queen.flash = ENEMY_HIT_TIME
	if phase == 1 and queen.hp <= queen.max_hp * QUEEN_PHASE_HP[0]:
		queen.hp = queen.max_hp * QUEEN_PHASE_HP[0]
		phase = 2
		intermission = QUEEN_SHIELD_TIME
		if not queen_healers_spawned:
			_summon_queen_healers()
		beam_cooldown = 0.8
		queen_cast = QueenCast.NONE
		_announce("Гибельный луч · уйди из полосы или встань за колонну")
	elif phase == 2 and queen.hp <= queen.max_hp * QUEEN_PHASE_HP[1]:
		queen.hp = queen.max_hp * QUEEN_PHASE_HP[1]
		thorn_bloom.clear()
		beam_plants_bloom = false
		phase = 3
		phase_three_safe_until = throne_time + QUEEN_WRATH_WARNING
		beam_charge = 0.0
		beam_flash = 0.0
		queen_beam_tail = 0.0
		beam_cooldown = 1.35
		_start_queen_cast(QueenCast.WITHERING)
		_announce("Ярость Увядания · сместись к центру")
	elif queen.hp <= 0.0:
		thorn_bloom.clear()
		beam_plants_bloom = false
		queen.hp = 0.0
		stage = Stage.WON


func _update_beam(delta: float) -> void:
	if beam_charge > 0.0:
		beam_charge = maxf(0.0, beam_charge - delta)
		if beam_charge <= 0.0:
			var endpoint := queen.pos + beam_direction * THRONE_RADIUS
			var blocked_by := _pillar_hit(queen.pos, endpoint, 33.0)
			beam_length = THRONE_RADIUS
			if blocked_by >= 0:
				beam_length = (pillars[blocked_by] - queen.pos).dot(beam_direction)
				pillar_hp[blocked_by] -= 1
			elif beam_plants_bloom and intermission <= 0.0:
				thorn_bloom.plant(player, phase == 3)
			beam_plants_bloom = false
			var relative := player - queen.pos
			var along := relative.dot(beam_direction)
			if along >= 0.0 and along <= beam_length and absf(relative.cross(beam_direction)) <= 27.0 + PLAYER_RADIUS:
				_hurt(36.0, "Гибельный луч Сильварии")
			beam_flash = 0.23
			queen_beam_tail = QUEEN_BEAM_RECOVERY
			beam_cooldown = 2.2 if intermission > 0.0 else 5.5
	else:
		beam_cooldown -= delta
		if beam_cooldown <= 0.0:
			beam_direction = queen.pos.direction_to(player)
			if beam_direction == Vector2.ZERO:
				beam_direction = Vector2.DOWN
			queen_facing = beam_direction
			beam_plants_bloom = intermission <= 0.0
			beam_charge = QUEEN_BEAM_WINDUP


func _announce(content: String) -> void:
	banner = content
	banner_time = 4.2


func _refresh_hud(snap: bool = false) -> void:
	var seconds := ceili(maxf(0.0, BOSS_LIMIT - throne_time)) if stage == Stage.THRONE else int(time)
	var aim_mode: String = "Автоприцел" if auto_aim or touch_controls else "Прицел мышью"
	var objective: String = WAVES[wave_index].name
	if stage == Stage.PORTAL:
		objective = "Войди в портал"
	elif _grove_portal_open():
		objective = "Роща очищена · портал открыт"
	elif stage == Stage.THRONE_EXIT:
		objective = "Войди в портал в Водоводы"
		seconds = ceili(maxf(0.0, BOSS_LIMIT - throne_time))
	elif queen != null:
		objective = "Пробуждение Сильварии" if queen_intro_left > 0.0 else "Сильвария · фаза %d из 3" % phase
		if stage != Stage.THRONE:
			seconds = ceili(maxf(0.0, BOSS_LIMIT - throne_time))
	var active_skill: String = hero_data.skill
	if class_build.active_rank(Branch.STRIP) > 0:
		active_skill = ClassBuild.BRANCH_NAMES[Branch.STRIP]
	elif class_build.fusion in [Fusion.SPREAD, Fusion.BOIL, Fusion.FUSE, Fusion.QUARANTINE, Fusion.SURGE, Fusion.PRESS]:
		active_skill = ClassBuild.fusion_name(class_build.fusion)
	hud.update_player(hero_data, hp, max_hp, level, xp, _xp_goal() if level < LEVEL_CAP else 0, dash_cooldown, snap, active_skill)
	var notice := banner if banner_time > 0.0 else ("Благословение терновника · +15% урона" if altar_blessing else "")
	if stage == Stage.THRONE:
		if beam_charge > 0.0:
			notice = "Гибельный луч · укройся за колонной или отойди вбок" if pillar_hp.max() > 0 else "Гибельный луч · отойди вбок"
		elif thorn_bloom.zone == ThornBloom.Zone.BUD:
			notice = "Бутон терний · выйди из круга"
		elif thorn_bloom.zone == ThornBloom.Zone.CROWN:
			notice = "Терновый венец · в центр или за край кольца"
		elif intermission > 0.0:
			notice = "Сильвария неуязвима ещё %d с" % ceili(intermission)
	hud.update_run(seconds, objective, notice, aim_mode)
	hud.update_build(run_skills, skill_damage, touch_controls or OS.has_feature("mobile"))
	var portal_open: bool = _grove_portal_open() or queen != null
	var altar: GrovePauseMap.Altar = GrovePauseMap.Altar.WAITING
	if altar_reward_claimed:
		altar = GrovePauseMap.Altar.CLAIMED
	elif portal_open:
		altar = GrovePauseMap.Altar.CLOSED
	elif altar_done:
		altar = GrovePauseMap.Altar.REWARD_READY
	elif time >= ALTAR_START:
		altar = GrovePauseMap.Altar.ACTIVE
	hud.update_grove_maps(player, queen == null, grove_encounters.remaining, altar, altar_charge / ALTAR_HOLD_TIME, portal_open)


func _specialization() -> String:
	if class_build.fusion != Fusion.NONE:
		return ClassBuild.fusion_name(class_build.fusion)
	var names: PackedStringArray = []
	for branch: ClassBuild.Branch in class_build.selected:
		names.append(ClassBuild.BRANCH_NAMES[branch])
	return "Не выбрана" if names.is_empty() else " + ".join(names)


func _class_build() -> PackedStringArray:
	var lines: PackedStringArray = []
	for branch: ClassBuild.Branch in class_build.selected:
		lines.append("%s · %d/3" % [ClassBuild.BRANCH_NAMES[branch], class_build.ranks[branch]])
	if class_build.fusion != Fusion.NONE:
		lines.append("Мутация · %s\n%s" % [ClassBuild.fusion_name(class_build.fusion), ClassBuild.fusion_text(class_build.fusion)])
	if mutated:
		lines.append("Печать Возвышения · " + hero_data.seal)
	if drill_rank > 0:
		lines.append("Боевая выучка · +%d%% урона" % roundi(DRILL_BONUS * drill_rank * 100.0))
	return lines


func _finish(won: bool) -> void:
	var reason := "Сильвария повержена"
	if not won:
		if hp > 0.0:
			reason = "Истекло время дуэли"
		else:
			reason = defeat_cause if not defeat_cause.is_empty() else "Потеряно всё здоровье"
	_complete_run(won, reason, "Фаза %d из 3" % phase if queen != null else "До босса не дошли")


func _complete_run(won: bool, reason: String, reached: String) -> void:
	if menu == Menu.RESULT:
		return
	root_run.settle(root_profile, "finish")
	stage = Stage.WON if won else Stage.LOST
	menu = Menu.RESULT
	var record: RunHistory.Record = RunHistory.Record.new()
	record.won = won
	record.reason = reason
	record.hero = hero_data.name
	record.specialization = _specialization()
	record.elapsed = int(time + throne_time)
	record.reached = reached
	record.reward = root_run.banked
	record.reward_pending = root_run.earned != root_run.banked
	record.date = Time.get_datetime_string_from_system(false, true)
	record.build = _class_build()
	var equipped: String = run_skills.equipped_text()
	record.build.append("Общие навыки · %s" % (equipped if not equipped.is_empty() else "Нет"))
	record.damage.assign(skill_damage)
	run_history.add(record)
	_show_run_result(record)


func _show_run_result(record: RunHistory.Record) -> void:
	hud.show_results(record)


func _draw_ram_feedback(canvas: CanvasItem) -> void:
	for impact: RamImpact in ram_impacts:
		var fraction: float = impact.remaining / RAM_IMPACT_DURATION
		var distance: float = lerpf(24.0, 5.0, fraction)
		for tilt: float in [-0.65, 0.0, 0.65]:
			var direction: Vector2 = Vector2.from_angle(impact.angle + tilt)
			var tip: Vector2 = impact.position + direction * distance
			var screen_start: Vector2 = _project_position(tip - direction * 7.0)
			var screen_tip: Vector2 = _project_position(tip)
			canvas.draw_line(screen_start, screen_tip, Color(INK, fraction), 5.0, true)
			canvas.draw_line(screen_start, screen_tip, Color(GOLD, fraction), 2.5, true)


func _draw_heal_feedback(canvas: CanvasItem) -> void:
	if heal_feedback_remaining <= 0.0:
		return
	var fraction: float = heal_feedback_remaining / HEAL_FEEDBACK_DURATION
	var label_position: Vector2 = _project_position(player) + Vector2(21.0, -30.0 - 21.0 * (1.0 - fraction))
	var opacity: float = minf(1.0, fraction * 2.5)
	var font: Font = ThemeDB.fallback_font
	canvas.draw_string_outline(font, label_position, "+HP", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, 5, Color(INK, opacity))
	canvas.draw_string(font, label_position, "+HP", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color(MINT, opacity))


func _draw_attack_feedback(canvas: CanvasItem, ground: Callable = Callable(), air: Callable = Callable()) -> void:
	for shot: Shot in shots:
		if shot.dart_effect:
			AttackEffects.draw_dart(canvas, shot.pos, shot.velocity, shot.age, shot.critical, shot.secondary, air)
	attack_effects.draw_impacts(canvas, ground, air)
	var project: Callable = ground if ground.is_valid() else _project_position
	class_effects.draw(canvas, project, hero_data.color)
	if amber_target != null and amber_hits > 0:
		var marker: Vector2 = project.call(amber_target.pos) - Vector2(0.0, 21.0)
		for index: int in amber_hits:
			canvas.draw_circle(marker + Vector2((index - (amber_hits - 1) * 0.5) * 7.0, 0.0), 2.8, GOLD, true, -1.0, true)
	if _stance_ready():
		var marker: Vector2 = project.call(player)
		canvas.draw_arc(marker, 22.0, aim.angle() - 0.95, aim.angle() + 0.95, 14, GOLD, 2.5, true)


func _draw_golem_sector(canvas: Node2D, origin: Vector2, facing: Vector2, strength: float) -> void:
	var center: Vector2 = _project_position(origin)
	var fan: PackedVector2Array = [center]
	var angle: float = facing.angle()
	for index: int in 25:
		var heading: float = angle + lerpf(-GOLEM_HALF_ANGLE, GOLEM_HALF_ANGLE, float(index) / 24.0)
		fan.append(_project_position(origin + Vector2.from_angle(heading) * GOLEM_REACH))
	canvas.draw_colored_polygon(fan, Color(DANGER, strength * 0.18))
	fan.append(center)
	canvas.draw_polyline(fan, Color(INK, strength), 6.0, true)
	canvas.draw_polyline(fan, Color(DANGER, strength), 3.0, true)


func _draw_rogach_lane(canvas: Node2D, enemy: Enemy) -> void:
	var edge: Vector2 = enemy.attack_direction.orthogonal() * (enemy.radius + PLAYER_RADIUS)
	var finish: Vector2 = enemy.pos + enemy.attack_direction * ROGACH_TRAVEL
	var path: PackedVector2Array = [
		_project_position(enemy.pos + edge), _project_position(finish + edge),
		_project_position(finish - edge), _project_position(enemy.pos - edge),
	]
	var progress: float = 1.0 - enemy.windup / ROGACH_WINDUP
	canvas.draw_colored_polygon(path, Color(GOLD, 0.10 + progress * 0.21))
	path.append(path[0])
	canvas.draw_polyline(path, Color(GOLD, 0.55 + progress * 0.45), 2.5, true)


func _draw_queen_health(canvas: Node2D, origin: Vector2) -> void:
	var healers: int = 0
	if queen_healers_spawned:
		for enemy: Enemy in enemies:
			if enemy.kind == Foe.HEALER and enemy.hp > 0.0:
				healers += 1
	SylvariaBar.draw(canvas, origin, queen.hp / queen.max_hp, QUEEN_PHASE_HP, intermission / QUEEN_SHIELD_TIME, queen.heal_pulse_left / HEALER_PULSE_TIME, healers)


func _draw_enemy_support(canvas: Node2D) -> void:
	for enemy: Enemy in enemies:
		if enemy.district == GroveEncounters.District.GREENHOUSE:
			continue
		var protected: bool = _is_protected(enemy)
		if not protected and enemy.kind != Foe.GUARDIAN:
			continue
		var point: Vector2 = _project_position(enemy.pos)
		if protected:
			var guardian: Vector2 = _project_position(enemy.protected_by.pos)
			canvas.draw_line(guardian, point, Color("#29223e"), 5.0, true)
			canvas.draw_dashed_line(guardian, point, WARD, 2.0, 8.0, true, true)
		if enemy.kind == Foe.GUARDIAN:
			canvas.draw_arc(point, 14.0, 0.0, TAU, 24, WARD, 2.0, true)
			if enemy.guard_source_left > 0.0:
				var source: Vector2 = _project_position(enemy.guard_source_position)
				var progress: float = 1.0 - enemy.guard_source_left / GUARDIAN_PULSE_TIME
				canvas.draw_line(source, point, Color(WARD, 0.6 * (1.0 - progress)), 2.0, true)
				canvas.draw_circle(source.lerp(point, progress), 5.0, Color("#f2e6ff"), true, -1.0, true)


func _draw_touch(canvas: CanvasItem) -> void:
	if move_finger >= 0:
		canvas.draw_arc(touch_origin, 62, 0, TAU, 32, GOLD, 2.0, true)
		canvas.draw_circle(touch_origin + touch_axis * 48.0, 12, GOLD, true, -1.0, true)
	var dash_center: Vector2 = Vector2(1165, 613)
	var color: Color = GOLD if dash_cooldown <= 0.0 else Color("#797b97")
	canvas.draw_circle(dash_center, 48, INK, true, -1.0, true)
	canvas.draw_arc(dash_center, 48, 0, TAU, 36, color, 2.0, true)
	canvas.draw_string(ThemeDB.fallback_font, dash_center + Vector2(-29, 7), "Рывок", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color)
	var pause_center: Vector2 = Vector2(1207, 137)
	canvas.draw_circle(pause_center, 25, INK, true, -1.0, true)
	for offset: int in [-4, 4]:
		canvas.draw_line(pause_center + Vector2(offset, -8), pause_center + Vector2(offset, 8), GOLD, 3, true)
