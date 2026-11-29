@abstract
extends Node3D

enum Stage { GROVE, PORTAL, THRONE, WON, LOST }
enum Foe { CRAWLER, SHOOTER, GOLEM, QUEEN, GUARDIAN, BARREL, ROOT, ROGACH, HEALER }
enum Menu {
	NONE, HOME, HERO_SELECT, GLOSSARY, SETTINGS, HISTORY, HISTORY_RESULT,
	UPGRADE, REPLACE_SKILL, PAUSE, RESULT, ALTAR_REWARD,
}
enum Upgrade { WEAPON, SPECIALTY, DRILL, COMMON }

const GroveMap = preload("res://game/grove_map.gd")
const GroveEncounters = preload("res://game/grove_encounters.gd")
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
const QUEEN_INTRO_DURATION: float = 2.7
const QUEEN_RISE_START: float = 0.30
const QUEEN_APPROACH_START: float = 1.30
const QUEEN_OPENING_WINDUP: float = 0.60
const QUEEN_OPENING_SHOTS: int = 9
const QUEEN_OPENING_SPREAD: float = 0.16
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
const CRAWLER_REACH: float = 42.0
const CRAWLER_PACK_RADIUS: float = 76.0
const CRAWLER_PACK_ALLIES: int = 2
const CRAWLER_PACK_DAMAGE_FACTOR: float = 0.50
const CRAWLER_PACK_COLOR: Color = Color("#f1ad55")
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
const HEALER_HEAL_FRACTION: float = 0.018
const HEALER_PULSE_TIME: float = 0.36
const SLASH_DURATION: float = 0.19
const RAM_IMPACT_DURATION: float = 0.25
const HEAL_FEEDBACK_DURATION: float = 0.65
const WAVES := [
	{"until": 50.0, "name": "Тихая роща", "interval": 1.90, "count": 1, "cap": 28, "shooters": 0.0},
	{"until": 145.0, "name": "Осада терновника", "interval": 1.56, "count": 2, "cap": 48, "shooters": 0.21},
	{"until": 205.0, "name": "Последний натиск", "interval": 1.12, "count": 3, "cap": 65, "shooters": 0.35},
]
const PLAYER_RADIUS := 13.0
const INK := Color("#101520")
const GOLD := Color("#efc67a")
const MINT := Color("#68e0b9")
const DANGER := Color("#ff365f")
const SWORD_EDGE: Color = Color("#edf2ef")
const WARD := Color("#b7a1ef")
const HUD = preload("res://game/hud.gd")
const Glossary = preload("res://game/glossary.gd")
const GrovePauseMap = preload("res://game/grove_pause_map.gd")
const RunHistory = preload("res://game/run_history.gd")
const SETTINGS_PATH: String = "user://settings.cfg"
const SELECT_HERO_ON_RELOAD: StringName = &"bramble_select_hero_on_reload"
const Heroes = preload("res://game/heroes.gd")
const RunSkills = preload("res://game/run_skills.gd")
const AttackEffects = preload("res://game/attack_effects.gd")
const SporeTraps = preload("res://game/spore_traps.gd")
const GameAudio = preload("res://game/game_audio.gd")
const Mastery = Heroes.Mastery
const PICKUP_RANGE := 92.0
const DRILL_BONUS: float = 0.03
const QUEEN_HEALTH: float = 14000.0

class Enemy:
	var kind: Foe
	var pos: Vector2
	var hp: float
	var max_hp: float
	var radius: float
	var speed: float
	var attack: float = 1.4
	var flash: float
	var slow_time: float
	var windup: float
	var attack_direction := Vector2.RIGHT
	var charge_left: float = 0.0
	var charge_hit: bool = false
	var guard_source_left: float = 0.0
	var guard_source_position: Vector2 = Vector2.ZERO
	var heal_pulse_left: float = 0.0
	var frost_mark: bool = false
	var frost_slow: float = 0.0
	var guard_break: float = 0.0
	var thorn_ready_at: float = 0.0
	var sword_ready_at: float = 0.0
	var dart_slow: float = 0.0
	var protected_by: Enemy
	var district := -1
	var district_objective := false
	var healing_barrel := false

	func _init(type: Foe, origin: Vector2, health: float, size: float, pace: float) -> void:
		kind = type
		pos = origin
		hp = health
		max_hp = health
		radius = size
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
	var edge_volley: Array[Enemy] = []
	var outer_dart: bool = false
	var dart_effect: bool = false
	var critical: bool = false
	var bonus_pierces: int = 0
	var source_position: Vector2
	var secondary: bool = false
	var damage_skill: String = ""
	var upgrade_power: float = 0.0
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


class AcidPool:
	var pos: Vector2
	var end: Vector2
	var strip: bool = false
	var radius: float
	var remaining: float
	var tick_left := 0.0
	var damage: float
	var damage_skill: String = ""
	var upgrade_power: float = 0.0

	func _init(origin: Vector2, size: float, duration: float, damage_per_tick: float) -> void:
		pos = origin
		end = origin
		radius = size
		remaining = duration
		damage = damage_per_tick


@onready var hud: HUD = $Interface/HUD
var grove_encounters: GroveEncounters = GroveEncounters.new()
var spore_traps: SporeTraps = SporeTraps.new(GroveMap.NESTS[GroveEncounters.District.GARDEN].position)
var rng := RandomNumberGenerator.new()
var stage: Stage = Stage.GROVE
var menu: Menu = Menu.HOME
var default_auto_aim: bool = true
var fullscreen: bool = false
var player := GroveMap.SPAWN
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
var weapon_rank := 0
var specialty_rank := 0
var drill_rank: int = 0
var mastery := Mastery.NONE
var combat_stats: Heroes.Stats = Heroes.Stats.new()
var base_combat_stats: Heroes.Stats = Heroes.Stats.new()
var offered_upgrades: Array[Upgrade] = []
var common_offers: Dictionary[int, RunSkills.Kind] = {}
var pending_skill: RunSkills.Kind = RunSkills.Kind.VOLLEY
var run_skills: RunSkills = RunSkills.new()
var run_history: RunHistory = RunHistory.new()
var skill_damage: Dictionary[String, float] = {}
var volley_pending: bool = false
var volley_direction: Vector2 = Vector2.RIGHT
var shadow_pending: bool = false
var shadow_position: Vector2 = Vector2.ZERO
var sword_angle: float = 0.0
var orbit_elapsed: float = 0.0
var active_strip: AcidPool
var acid_seed_left: float = 0.0
var roots_pos: Vector2 = Vector2.ZERO
var roots_left: float = 0.0
var spore_pending: bool = false
var spore_point: Vector2 = Vector2.ZERO
var chain_origin: Enemy
var mine_pos: Vector2 = Vector2.ZERO
var mine_left: float = 0.0
var fused := false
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
var queen_opening_left: float = 0.0
var queen_opening_angle: float = 0.0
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
	grove_encounters.reward_requested.connect(_add_gem)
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
	if get_tree().root.has_meta(SELECT_HERO_ON_RELOAD):
		get_tree().root.remove_meta(SELECT_HERO_ON_RELOAD)
		_show_hero_selection()
	else:
		_show_home()


func _reset(select_hero: bool) -> void:
	if select_hero:
		get_tree().root.set_meta(SELECT_HERO_ON_RELOAD, true)
	get_tree().reload_current_scene()


func _show_home() -> void:
	if not audio_save_timer.is_stopped():
		audio_save_timer.stop()
		_save_settings()
	menu = Menu.HOME
	game_audio.set_menu_music(true)
	hud.show_home()


func _show_hero_selection() -> void:
	menu = Menu.HERO_SELECT
	game_audio.set_menu_music(true)
	hud.show_hero_selection(Heroes.profiles)


func _show_glossary(section: int) -> void:
	menu = Menu.GLOSSARY
	hud.show_glossary(section, QUEEN_HEALTH)


func _show_history() -> void:
	menu = Menu.HISTORY
	hud.show_history(run_history.runs)


func _show_settings() -> void:
	menu = Menu.SETTINGS
	var window_mode: String = "Полноэкранный" if fullscreen else "Оконный"
	var aim_mode: String = "Автоприцел" if default_auto_aim else "Прицел мышью"
	hud.show_settings(window_mode, aim_mode, game_audio.levels)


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
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		match menu:
			Menu.HERO_SELECT, Menu.GLOSSARY, Menu.SETTINGS, Menu.HISTORY:
				_show_home()
			Menu.HISTORY_RESULT:
				_show_history()
			Menu.REPLACE_SKILL:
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
	hud.show_menu("Пауза", "%s · %s\n%s" % [hero_data.name, hero_data.role, controls], [
		"Продолжить", "Выбрать героя заново", "Главное меню",
	])


func _choose(index: int) -> void:
	if menu == Menu.RESULT:
		_reset(index == 0)
		return
	if menu == Menu.PAUSE and index > 0:
		_reset(index == 1)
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
	if menu == Menu.REPLACE_SKILL:
		if index == run_skills.slots.size():
			_show_upgrade_cards()
		elif _equip_common(pending_skill, index):
			_resume_play()
		return
	if menu == Menu.HOME:
		match index:
			0:
				_show_hero_selection()
			1:
				_show_glossary(0)
			2:
				_show_settings()
			3:
				_show_history()
		return
	if menu == Menu.GLOSSARY:
		if index == Glossary.SECTIONS.size():
			_show_home()
		else:
			_show_glossary(index)
		return
	if menu == Menu.SETTINGS:
		if index == 2:
			_show_home()
		else:
			if index == 0:
				fullscreen = not fullscreen
				_apply_window_mode()
			else:
				default_auto_aim = not default_auto_aim
				auto_aim = default_auto_aim
			_save_settings()
			_show_settings()
			hud.buttons[index].grab_focus()
		return
	if menu == Menu.HERO_SELECT:
		if index == Heroes.profiles.size():
			_show_home()
			return
		hero = Heroes.Kind.values()[index]
		hero_data = Heroes.profile(hero)
		max_hp = hero_data.health
		hp = max_hp
	elif menu == Menu.UPGRADE:
		match offered_upgrades[index]:
			Upgrade.WEAPON:
				weapon_rank += 1
				mastery = _upgrade_mastery(weapon_rank, Mastery.WEAPON)
			Upgrade.SPECIALTY:
				specialty_rank += 1
				mastery = _upgrade_mastery(specialty_rank, Mastery.SPECIALTY)
			Upgrade.DRILL:
				drill_rank += 1
			Upgrade.COMMON:
				var skill: RunSkills.Kind = common_offers[index]
				if run_skills.needs_replacement(skill):
					_show_skill_replacement(skill)
					return
				if not _equip_common(skill):
					return
		if hero == Heroes.Kind.VESPER and weapon_rank == 3 and specialty_rank == 3 and not fused:
			fused = true
			_announce("Веер Тысячи Игл · пробивающие дротики")
	elif menu == Menu.ALTAR_REWARD:
		if not altar_done or altar_reward_claimed:
			return
		altar_reward_claimed = true
		if index == 0:
			var recovered := minf(ALTAR_HEAL, max_hp - hp)
			_heal(ALTAR_HEAL)
			_announce("Лечебные плоды · +%d HP" % ceili(recovered))
		else:
			altar_blessing = true
			_announce("Благословение терновника · +15% урона")
	_resume_play()


func _resume_play() -> void:
	menu = Menu.NONE
	game_audio.set_menu_music(false)
	_update_combat_stats()
	hud.overlay.hide()
	_refresh_hud(true)
	_queue_combat_redraw()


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
	if stage != Stage.THRONE:
		time += delta
	elif queen_intro_left <= 0.0:
		throne_time += delta
	run_skills.tick(delta)
	heal_feedback_remaining = maxf(0.0, heal_feedback_remaining - delta)
	_update_ram_feedback(delta)
	attack_effects.advance(delta)
	_refresh_guardian_links()
	_update_player(delta)
	var in_grove: bool = stage == Stage.GROVE or stage == Stage.PORTAL
	if spore_traps.advance(delta, player, in_grove, _can_take_damage()):
		_hurt(SporeTraps.DAMAGE, "Ядовитые споры")
	_update_acid(delta)
	if stage == Stage.GROVE:
		_update_grove(delta)
	elif stage == Stage.PORTAL and player.distance_to(PORTAL) < 39.0:
		_enter_throne()
	elif stage == Stage.THRONE:
		_update_queen(delta)
	_update_enemies(delta)
	_update_shots(delta)
	_update_common_effects(delta)
	if stage == Stage.WON:
		_finish(true)
	elif hp <= 0.0 or throne_time >= BOSS_LIMIT:
		_finish(false)
	elif altar_done and not altar_reward_claimed:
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
	var speed: float = hero_data.speed * (1.0 + gale)
	if queen == null:
		speed *= GroveMap.movement_factor(player)
	var movement := dash_direction * 780.0 if dash_time > 0.0 else axis * speed
	var previous := player
	player += movement * delta
	if stage == Stage.THRONE:
		player = CENTER + (player - CENTER).limit_length(THRONE_RADIUS - PLAYER_RADIUS)
		for index in pillars.size():
			var offset := player - pillars[index]
			if pillar_hp[index] > 0 and offset.length_squared() < 36.0 * 36.0:
				var away := offset.normalized() if offset != Vector2.ZERO else Vector2.DOWN
				player = pillars[index] + away * 36.0
	else:
		player = player.clamp(GROVE.position + Vector2.ONE * PLAYER_RADIUS, GROVE.end - Vector2.ONE * PLAYER_RADIUS)
	if active_strip != null:
		if dash_time > 0.0:
			active_strip.end = player
		else:
			active_strip = null
	if dash_time > 0.0:
		var breakthrough_ready: bool = breakthrough_rank > 0 and _crossed_breakthrough_targets(previous)
		if hero == Heroes.Kind.GARRUK:
			_hit_with_ram(previous)
		if breakthrough_ready:
			_trigger_breakthrough()
	_update_camera()
	fire_cooldown -= delta
	if stage == Stage.WON or queen_intro_left > 0.0:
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


@abstract func _project_position(point: Vector2) -> Vector2


func _target_distance(enemy: Enemy) -> float:
	var distance := player.distance_to(enemy.pos)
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
	shadow_pending = hero == Heroes.Kind.VESPER and mastery == Mastery.SPECIALTY
	shadow_position = player
	if run_skills.ranks[RunSkills.Kind.MINE] > 0:
		mine_pos = player
		mine_left = 5.0 + RunSkills.MINE_ARM
	if hero == Heroes.Kind.GARRUK:
		ram_hits.clear()
		ram_healed = false
	elif hero == Heroes.Kind.MIRA:
		if combat_stats.strip_duration > 0.0:
			_start_acid_strip()
		else:
			_detonate_pools()


func _fire_darts() -> void:
	fire_cooldown = combat_stats.interval
	_fire_thorn_volley()
	var count: int = combat_stats.count
	var edge_hits: Array[Enemy] = []
	var fire_shadow: bool = shadow_pending and dash_time <= 0.0
	var shadow_aim: Vector2 = shadow_position.direction_to(player + aim * 300.0)
	for index in count:
		var deviation: float = (index - (count - 1) * 0.5) * combat_stats.spread
		var center: bool = index * 2 == count - 1
		var damage: float = combat_stats.damage * (1.0 if center else 0.66)
		var crit_roll: float = rng.randf() * 100.0
		var critical: bool = crit_roll < float(combat_stats.crit)
		if critical:
			damage *= combat_stats.crit_multiplier
		var attack_damage: float = damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
		var shot: Shot = Shot.new(player, aim.rotated(deviation) * 650.0, 1.35, attack_damage, false)
		shot.dart_effect = true
		shot.critical = critical
		shot.damage_skill = hero_data.attack if center else hero_data.weapon
		if center:
			var base_power: float = base_combat_stats.damage
			if crit_roll < float(base_combat_stats.crit):
				base_power *= base_combat_stats.crit_multiplier
			shot.upgrade_power = maxf(0.0, damage - base_power) * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
		shot.outer_dart = mastery == Mastery.WEAPON and (index == 0 or index == count - 1)
		shot.edge_volley = edge_hits
		shot.returns = mutated
		shot.pierces = fused
		shots.append(shot)
		if fire_shadow:
			var copy: Shot = Shot.new(shadow_position, shadow_aim.rotated(deviation) * 650.0, 1.35, damage * 0.42, false)
			copy.dart_effect = true
			copy.secondary = true
			copy.damage_skill = "Тень охотницы"
			shots.append(copy)
	if fire_shadow:
		shadow_pending = false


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
	var reach: float = combat_stats.radius
	var half_angle := deg_to_rad(float(combat_stats.angle) / 2.0)
	var power: float = combat_stats.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	var upgrade_power: float = (combat_stats.damage - base_combat_stats.damage) * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
	var did_hit := false
	for index in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[index]
		var offset := enemy.pos - player
		if offset.length() <= reach + enemy.radius and (offset == Vector2.ZERO or aim.dot(offset.normalized()) >= cos(half_angle)):
			if mastery == Mastery.WEAPON and enemy.kind in [Foe.CRAWLER, Foe.SHOOTER] and offset.length() >= reach * 0.67:
				var arc_center: Vector2 = player + aim * reach * 0.67
				_push_small_foe(enemy, (arc_center - enemy.pos).limit_length(72.0))
			var before: float = enemy.hp
			_damage_enemy(index, power, hero_data.attack, true, upgrade_power, hero_data.weapon)
			if enemy.hp < before:
				var direction: Vector2 = aim if offset.is_zero_approx() else offset.normalized()
				attack_effects.add_impact(AttackEffects.Kind.GLAIVE, enemy.pos - direction * minf(10.0, enemy.radius * 0.5), direction)
			did_hit = true
	if not did_hit and auto_aim:
		fire_cooldown = 0.07
		return
	fire_cooldown = combat_stats.interval
	_fire_thorn_volley()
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


func _crossed_breakthrough_targets(previous: Vector2) -> bool:
	if previous.is_equal_approx(player):
		return false
	for enemy: Enemy in enemies:
		if enemy.kind in [Foe.BARREL, Foe.ROOT] or enemy in breakthrough_contacts:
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
		if enemy in ram_hits or not _hit_segment(enemy.pos, previous, player, enemy.radius + 18.0):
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
	_add_acid(player + (target - player).limit_length(375.0))
	_fire_thorn_volley()
	fire_cooldown = combat_stats.interval


func _add_acid(position: Vector2) -> void:
	var pool: AcidPool = AcidPool.new(position, combat_stats.radius, combat_stats.duration, combat_stats.damage)
	pool.upgrade_power = maxf(0.0, pool.damage - base_combat_stats.damage)
	acid_pools.append(pool)
	attack_effects.add_impact(AttackEffects.Kind.ACID_SPLASH, position, Vector2.RIGHT, pool.radius)


func _start_acid_strip() -> void:
	var nearest: AcidPool
	var best: float = INF
	for pool: AcidPool in acid_pools:
		if pool.strip:
			continue
		var distance: float = pool.pos.distance_squared_to(player)
		if distance < best:
			best = distance
			nearest = pool
	if nearest == null:
		return
	nearest.strip = true
	nearest.damage_skill = hero_data.specialty
	nearest.pos = player
	nearest.end = player
	nearest.radius = nearest.radius * (0.64 if mastery == Mastery.SPECIALTY else 0.46)
	nearest.remaining = combat_stats.strip_duration
	nearest.tick_left = 0.0
	active_strip = nearest


func _update_acid(delta: float) -> void:
	acid_seed_left = maxf(0.0, acid_seed_left - delta)
	for pool_index in range(acid_pools.size() - 1, -1, -1):
		var pool: AcidPool = acid_pools[pool_index]
		pool.remaining -= delta
		if pool.remaining <= 0.0:
			acid_pools.remove_at(pool_index)
			continue
		pool.tick_left -= delta
		if pool.tick_left > 0.0:
			continue
		pool.tick_left += 0.31
		for index in range(enemies.size() - 1, -1, -1):
			var enemy: Enemy = enemies[index]
			if not _hit_segment(enemy.pos, pool.pos, pool.end, pool.radius + enemy.radius):
				continue
			enemy.slow_time = 0.42
			if pool.strip and mastery == Mastery.SPECIALTY:
				enemy.frost_slow = maxf(enemy.frost_slow, 0.48)
			var before: float = enemy.hp
			if pool.damage_skill.is_empty():
				var attack_damage: float = pool.damage * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
				var upgrade_power: float = pool.upgrade_power * Heroes.BASIC_ATTACK_DAMAGE_FACTOR
				_damage_enemy(index, attack_damage, hero_data.attack, true, upgrade_power, hero_data.weapon)
			else:
				_damage_enemy(index, pool.damage, pool.damage_skill)
			if enemy.hp < before:
				attack_effects.add_impact(AttackEffects.Kind.ACID_TICK, enemy.pos, Vector2.RIGHT, enemy.radius)


func _detonate_pools() -> void:
	var burst_positions: Array[Vector2] = []
	for pool: AcidPool in acid_pools:
		burst_positions.append(pool.pos)
	acid_pools.clear()
	if burst_positions.is_empty():
		return
	var burst_radius: float = combat_stats.burst_radius
	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		for center: Vector2 in burst_positions:
			if enemy.pos.distance_to(center) <= burst_radius + enemy.radius:
				_damage_enemy(index, combat_stats.burst, hero_data.skill)
				break


func _update_grove(delta: float) -> void:
	if time >= float(WAVES.back().until):
		stage = Stage.PORTAL
		grove_encounters.close()
		for index in range(enemies.size() - 1, -1, -1):
			if enemies[index].kind != Foe.BARREL:
				enemies.remove_at(index)
		shots.clear()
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
		altar_charge = minf(ALTAR_HOLD_TIME, altar_charge + delta)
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
		enemy.guard_source_left = maxf(0.0, enemy.guard_source_left - delta)
		enemy.heal_pulse_left = maxf(0.0, enemy.heal_pulse_left - delta)
		if enemy.kind in [Foe.QUEEN, Foe.BARREL, Foe.ROOT]:
			continue
		var direction: Vector2 = enemy.pos.direction_to(player)
		var distance: float = enemy.pos.distance_to(player)
		enemy.attack -= delta
		if enemy.kind == Foe.HEALER:
			if enemy.attack <= 0.0:
				_try_heal_queen(enemy)
			continue
		enemy.slow_time = maxf(0.0, enemy.slow_time - delta)
		enemy.dart_slow = maxf(0.0, enemy.dart_slow - delta)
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
			if enemy.dart_slow > 0.0:
				pace = minf(pace, 0.75)
			if enemy.frost_slow > 0.0:
				pace = minf(pace, 0.55)
			enemy.pos += direction * enemy.speed * pace * delta
		if enemy.kind == Foe.GUARDIAN and distance < enemy.radius + PLAYER_RADIUS:
			_hurt(12.0, "Столкновение с лозой-хранителем")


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
	enemy.pos = destination.clamp(GROVE.position + Vector2.ONE * enemy.radius, GROVE.end - Vector2.ONE * enemy.radius)
	if not enemy.charge_hit and _hit_segment(player, previous, enemy.pos, enemy.radius + PLAYER_RADIUS):
		enemy.charge_hit = true
		_hurt(24.0, "Таран Рогача")
	enemy.charge_left = maxf(0.0, enemy.charge_left - step)
	if enemy.charge_left == 0.0 or not destination.is_equal_approx(enemy.pos):
		enemy.charge_left = 0.0
		enemy.attack = 2.0


func _try_heal_queen(healer: Enemy) -> void:
	if stage != Stage.THRONE or queen == null or queen.hp <= 0.0 or intermission > 0.0:
		return
	healer.attack = HEALER_INTERVAL
	if queen.hp < queen.max_hp:
		queen.hp = minf(queen.max_hp, queen.hp + queen.max_hp * HEALER_HEAL_FRACTION)
		healer.heal_pulse_left = HEALER_PULSE_TIME
		queen.heal_pulse_left = HEALER_PULSE_TIME


func _enemy_burst(origin: Vector2, angle: float, count: int, spread: float, speed: float, damage: float, source: String) -> void:
	for index in count:
		var direction := Vector2.from_angle(angle + (index - (count - 1) * 0.5) * spread)
		shots.append(Shot.new(origin, direction * speed, 4.3, damage, true, source))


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
			shot.upgrade_power *= 0.75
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
				if enemy in shot.hits or not _hit_segment(enemy.pos, previous, shot.pos, enemy.radius + 4.0):
					continue
				shot.hits.append(enemy)
				var before: float = enemy.hp
				_damage_enemy(enemy_index, shot.power, shot.damage_skill, not shot.secondary, shot.upgrade_power, hero_data.specialty)
				if shot.dart_effect and enemy.hp < before:
					var effect: AttackEffects.Kind = AttackEffects.Kind.CRITICAL_DART if shot.critical else AttackEffects.Kind.DART
					var contact: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.pos, previous, shot.pos)
					attack_effects.add_impact(effect, contact, shot.velocity.normalized())
				if shot.outer_dart and shot.edge_volley.size() < 2 and enemy not in shot.edge_volley and enemy.kind not in [Foe.ROOT, Foe.BARREL, Foe.QUEEN]:
					shot.edge_volley.append(enemy)
					shot.outer_dart = false
					enemy.dart_slow = 1.0
					if shot.edge_volley.size() == 2:
						for target: Enemy in shot.edge_volley:
							target.frost_slow = 1.0
				if not shot.returns and not shot.pierces:
					if shot.bonus_pierces == 0:
						shots.remove_at(index)
						break
					shot.bonus_pierces -= 1
				if stage == Stage.WON:
					return


func _damage_enemy(index: int, damage: float, source: String, primary: bool = true, upgrade_power: float = 0.0, upgrade_name: String = "") -> void:
	if stage == Stage.WON:
		return
	var enemy := enemies[index]
	if enemy.kind == Foe.QUEEN and (intermission > 0.0 or queen_intro_left > 0.0):
		return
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
			var ignored: float = RunSkills.SUNDER_BONUS if sunder_rank > 0 else 0.0
			ordinary_guard = 1.0 - GUARDIAN_REDUCTION
			applied_guard = 1.0 - GUARDIAN_REDUCTION * (1.0 - ignored)
		if enemy.kind == Foe.CRAWLER and _crawler_in_pack(enemy):
			ordinary_guard *= CRAWLER_PACK_DAMAGE_FACTOR
			applied_guard *= CRAWLER_PACK_DAMAGE_FACTOR
		damage *= applied_guard
		enemy.hp -= damage
		enemy.flash = 0.12
		if enemy.hp <= 0.0:
			enemies.remove_at(index)
			if is_foe and hero == Heroes.Kind.MIRA and mastery == Mastery.WEAPON and acid_seed_left <= 0.0:
				for pool: AcidPool in acid_pools:
					if _hit_segment(enemy.pos, pool.pos, pool.end, pool.radius + enemy.radius):
						acid_seed_left = 2.0
						var spores: AcidPool = AcidPool.new(enemy.pos, combat_stats.radius * 0.65, 1.8, combat_stats.damage * 0.75)
						spores.damage_skill = "Цепкие споры"
						acid_pools.append(spores)
						break
			if enemy.kind == Foe.GUARDIAN and sunder_rank == 2:
				for ally: Enemy in enemies:
					if ally.protected_by == enemy:
						ally.guard_break = 3.0
			if is_foe and run_skills.ranks[RunSkills.Kind.SPORES] > 0 and not spores_ready:
				run_skills.spore_kills += 1
			_reward(enemy)
	if not is_foe or previous_hp <= enemy.hp:
		return
	var dealt: float = previous_hp - maxf(0.0, enemy.hp)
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
	enemy.pos += motion
	if stage == Stage.THRONE:
		enemy.pos = CENTER + (enemy.pos - CENTER).limit_length(THRONE_RADIUS - enemy.radius)
	else:
		enemy.pos = enemy.pos.clamp(GROVE.position, GROVE.end)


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
			if enemy in visited or enemy.kind in [Foe.BARREL, Foe.ROOT]:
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


func _update_orbits(thorn_count: int) -> void:
	var sword_contact: float = 23.0 if mastery == Mastery.SPECIALTY else 15.0
	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Enemy = enemies[index]
		if combat_stats.sword_radius > 0.0 and orbit_elapsed >= enemy.sword_ready_at:
			for blade in 2:
				var direction: Vector2 = _sword_direction(blade)
				var center: Vector2 = player + direction * combat_stats.sword_radius
				if _hit_segment(enemy.pos, center - direction * 14.0, center + direction * 18.0, sword_contact + enemy.radius):
					enemy.sword_ready_at = orbit_elapsed + 0.62
					_damage_enemy(index, 42.0 + level * 4.0, hero_data.specialty, false)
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
		if enemy.kind not in [Foe.BARREL, Foe.ROOT] and enemy.pos.distance_to(mine_pos) <= 32.0 + enemy.radius:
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
		hp = maxf(0.0, hp - maxf(1.0, damage - hero_data.armor))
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


func _reward(enemy: Enemy) -> void:
	if enemy.kind == Foe.HEALER:
		return
	if enemy.kind == Foe.BARREL:
		barrel_count -= 1
		_add_gem(enemy.pos, 6, 15.0 if enemy.healing_barrel else 0.0)
		return
	if enemy.district_objective:
		grove_encounters.report_objective_defeated(enemy.district, enemy.pos)
	if enemy.kind == Foe.ROOT:
		return
	if enemy.kind == Foe.GOLEM:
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
		elif distance < PICKUP_RANGE:
			gem.pos = gem.pos.move_toward(player, 400.0 * delta)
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
	offered_upgrades.clear()
	common_offers.clear()
	if weapon_rank < 3 and (level < 3 or specialty_rank >= 3 or level % 2 == 1):
		offered_upgrades.append(Upgrade.WEAPON)
	if specialty_rank < 3 and (level < 3 or offered_upgrades.is_empty()):
		offered_upgrades.append(Upgrade.SPECIALTY)
	if offered_upgrades.is_empty():
		offered_upgrades.append(Upgrade.DRILL)
	if level >= 3:
		for skill: RunSkills.Kind in run_skills.candidates(rng):
			common_offers[offered_upgrades.size()] = skill
			offered_upgrades.append(Upgrade.COMMON)
	_show_upgrade_cards()


func _show_upgrade_cards() -> void:
	var cards: Array[String] = []
	var icons: Array[int] = []
	for index: int in offered_upgrades.size():
		match offered_upgrades[index]:
			Upgrade.WEAPON, Upgrade.SPECIALTY:
				var weapon: bool = offered_upgrades[index] == Upgrade.WEAPON
				cards.append(_upgrade_card(weapon))
				icons.append(10 + int(hero) * 2 + int(not weapon))
			Upgrade.DRILL:
				cards.append("Боевая выучка\nБонус к урону атак %d%% → %d%%" % [
					roundi(DRILL_BONUS * drill_rank * 100.0), roundi(DRILL_BONUS * (drill_rank + 1) * 100.0),
				])
				icons.append(-1)
			Upgrade.COMMON:
				var skill: RunSkills.Kind = common_offers[index]
				cards.append(run_skills.card(skill))
				icons.append(RunSkills.icon_index(skill))
	menu = Menu.UPGRADE
	move_finger = -1
	touch_axis = Vector2.ZERO
	var hint := "У общих навыков два слота"
	if mastery == Mastery.NONE:
		hint = "Первая ветка 3-го ранга даёт специализацию"
	elif hero == Heroes.Kind.VESPER and not fused:
		hint = "Перо и янтарь сливаются, когда оба третьего ранга"
	hud.show_menu("Уровень %d" % level, hint, cards, icons)


func _upgrade_card(weapon: bool) -> String:
	var next_weapon := weapon_rank + int(weapon)
	var next_specialty := specialty_rank + int(not weapon)
	var rank := next_weapon if weapon else next_specialty
	var title: String = hero_data.weapon if weapon else hero_data.specialty
	var next_mastery := _upgrade_mastery(rank, Mastery.WEAPON if weapon else Mastery.SPECIALTY)
	var next_stats := Heroes.combat_stats(hero, level, next_weapon, next_specialty, next_mastery, mutated)
	var card := "%s · %d/3\n%s" % [title, rank, Heroes.upgrade_preview(hero, weapon, combat_stats, next_stats)]
	if next_mastery != mastery:
		card += "\nСпециализация · " + (hero_data.weapon_mastery if weapon else hero_data.specialty_mastery)
		card += "\n" + Heroes.mastery_effect(hero, next_mastery)
	if hero == Heroes.Kind.VESPER and next_weapon == 3 and next_specialty == 3 and not fused:
		card += "\nСлияние · дротики начинают пробивать врагов"
	return card


func _upgrade_mastery(rank: int, branch: Heroes.Mastery) -> Heroes.Mastery:
	return branch if rank == 3 and mastery == Mastery.NONE else mastery


func _update_combat_stats() -> void:
	combat_stats = Heroes.combat_stats(hero, level, weapon_rank, specialty_rank, mastery, mutated)
	base_combat_stats = Heroes.combat_stats(hero, level, 0, 0, Mastery.NONE, mutated)
	hud.update_build_branches(hero_data, weapon_rank, specialty_rank, mastery, _build_branch_tip(true), _build_branch_tip(false))


func _build_branch_tip(weapon: bool) -> String:
	var branch: Heroes.Mastery = Mastery.WEAPON if weapon else Mastery.SPECIALTY
	var rank: int = weapon_rank if weapon else specialty_rank
	var mastery_without_branch: Heroes.Mastery = Mastery.NONE if mastery == branch else mastery
	var untrained: Heroes.Stats = Heroes.combat_stats(hero, level, 0 if weapon else weapon_rank, specialty_rank if weapon else 0, mastery_without_branch, mutated)
	var trained: Heroes.Stats = combat_stats
	if rank == 0:
		trained = Heroes.combat_stats(hero, level, 1 if weapon else weapon_rank, specialty_rank if weapon else 1, mastery, mutated)
	var tip: String = "На 1-м ранге:\n" if rank == 0 else "Эффекты текущего ранга:\n"
	tip += Heroes.upgrade_preview(hero, weapon, untrained, trained)
	if mastery == branch:
		tip += "\n" + Heroes.mastery_effect(hero, mastery)
	return tip


func _xp_goal() -> int:
	return 19 + level * 6


func _enter_throne() -> void:
	throne_return_stage = stage
	throne_return_position = player
	if stage == Stage.PORTAL and player.distance_to(PORTAL) < 39.0:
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
	queen_opening_left = 0.0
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
	queen_opening_left = 0.0
	throne_time = 0.0
	_clear_arena_effects()
	_update_camera()
	_announce("Терновая роща")


func _clear_arena_effects() -> void:
	shots.clear()
	acid_pools.clear()
	ram_hits.clear()
	ram_impacts.clear()
	breakthrough_rank = 0
	breakthrough_contacts.clear()
	attack_effects.clear()
	active_strip = null
	volley_pending = false
	shadow_pending = false
	roots_left = 0.0
	spore_pending = false
	chain_origin = null
	mine_left = 0.0
	heal_feedback_remaining = 0.0


@abstract func _update_camera() -> void


func _update_queen(delta: float) -> void:
	if queen_intro_left > 0.0:
		queen_intro_left = maxf(0.0, queen_intro_left - delta)
		var elapsed: float = QUEEN_INTRO_DURATION - queen_intro_left
		var approach: float = smoothstep(QUEEN_APPROACH_START, QUEEN_INTRO_DURATION, elapsed)
		queen.pos = THRONE_SEAT.lerp(CENTER, approach)
		if queen_intro_left <= 0.0:
			queen_opening_angle = CENTER.angle_to_point(player) if player != CENTER else PI * 0.5
			queen_opening_left = QUEEN_OPENING_WINDUP
			_announce("Веер шипов · уклонись")
		return
	if queen_opening_left > 0.0:
		queen_opening_left = maxf(0.0, queen_opening_left - delta)
		if queen_opening_left <= 0.0:
			_enemy_burst(queen.pos, queen_opening_angle, QUEEN_OPENING_SHOTS, QUEEN_OPENING_SPREAD, 265.0, 15.0, "Первый веер Сильварии")
			queen.attack = 2.8
		return
	beam_flash = maxf(0.0, beam_flash - delta)
	if intermission > 0.0:
		intermission -= delta
		if intermission <= 0.0:
			_announce("Сильвария снова уязвима")
		spiral_time -= delta
		if spiral_time <= 0.0:
			spiral_angle += 0.33
			_enemy_burst(queen.pos, spiral_angle, 4, TAU / 4.0, 155.0, 12.0, "Спираль Сильварии")
			spiral_time = 0.21
	if phase >= 2:
		_update_beam(delta)
	if intermission > 0.0:
		return
	if not queen_healers_spawned and queen.hp <= queen.max_hp * HEALER_SPAWN_HP_FRACTION:
		_summon_queen_healers()
	queen.attack -= delta
	if queen.attack <= 0.0:
		var count := 7 if phase < 3 else 11
		_enemy_burst(queen.pos, queen.pos.angle_to_point(player), count, 0.14, 190.0 + phase * 18.0, 15.0, "Веер Сильварии")
		queen.attack = 2.8 if phase < 3 else 1.8
	if _throne_hazard_active() and player.distance_to(CENTER) > THRONE_SAFE_RADIUS:
		_hurt(13.0, "Терновое кольцо Сильварии")


func _throne_hazard_active() -> bool:
	return phase == 3 and throne_time >= phase_three_safe_until


func _summon_queen_healers() -> void:
	queen_healers_spawned = true
	for index: int in HEALER_COUNT:
		var angle: float = PI * 0.25 + float(index) * TAU / HEALER_COUNT
		var point: Vector2 = CENTER + Vector2.from_angle(angle) * 130.0
		var healer: Enemy = _spawn(Foe.HEALER, point)
		healer.attack = 0.8 + float(index) * 0.28
	_announce("Сильвария · уничтожь лекарей")


func _damage_queen(power: float) -> void:
	if intermission > 0.0:
		return
	queen.hp -= power
	queen.flash = 0.12
	if phase == 1 and queen.hp <= queen.max_hp * 0.65:
		queen.hp = queen.max_hp * 0.65
		phase = 2
		intermission = 8.0
		beam_cooldown = 0.8
		_announce("Гибельный луч · уйди из полосы или встань за колонну")
	elif phase == 2 and queen.hp <= queen.max_hp * 0.30:
		queen.hp = queen.max_hp * 0.30
		phase = 3
		phase_three_safe_until = throne_time + 1.5
		_announce("Ярость Увядания · сместись к центру")
	elif queen.hp <= 0.0:
		queen.hp = 0.0
		stage = Stage.WON


func _update_beam(delta: float) -> void:
	if beam_charge > 0.0:
		beam_charge -= delta
		if beam_charge <= 0.0:
			var endpoint := queen.pos + beam_direction * THRONE_RADIUS
			var blocked_by := _pillar_hit(queen.pos, endpoint, 33.0)
			beam_length = THRONE_RADIUS
			if blocked_by >= 0:
				beam_length = (pillars[blocked_by] - queen.pos).dot(beam_direction)
				pillar_hp[blocked_by] -= 1
			var relative := player - queen.pos
			var along := relative.dot(beam_direction)
			if along >= 0.0 and along <= beam_length and absf(relative.cross(beam_direction)) <= 27.0 + PLAYER_RADIUS:
				_hurt(36.0, "Гибельный луч Сильварии")
			beam_flash = 0.23
			beam_cooldown = 2.2 if intermission > 0.0 else 5.5
	else:
		beam_cooldown -= delta
		if beam_cooldown <= 0.0:
			beam_direction = queen.pos.direction_to(player)
			if beam_direction == Vector2.ZERO:
				beam_direction = Vector2.DOWN
			beam_charge = 1.25


func _announce(content: String) -> void:
	banner = content
	banner_time = 4.2


func _refresh_hud(snap: bool = false) -> void:
	var seconds := ceili(maxf(0.0, BOSS_LIMIT - throne_time)) if stage == Stage.THRONE else int(time)
	var aim_mode: String = "Автоприцел" if auto_aim or touch_controls else "Прицел мышью"
	var objective: String = WAVES[wave_index].name
	if stage == Stage.PORTAL:
		objective = "Войди в портал"
	elif queen != null:
		objective = "Пробуждение Сильварии" if queen_intro_left > 0.0 else "Сильвария · фаза %d из 3" % phase
		if stage != Stage.THRONE:
			seconds = ceili(maxf(0.0, BOSS_LIMIT - throne_time))
	var active_skill: String = hero_data.skill
	if hero == Heroes.Kind.MIRA and combat_stats.strip_duration > 0.0:
		active_skill = hero_data.specialty
	hud.update_player(hero_data, hp, max_hp, level, xp, _xp_goal() if level < LEVEL_CAP else 0, dash_cooldown, snap, active_skill)
	var notice := banner if banner_time > 0.0 else ("Благословение терновника · +15% урона" if altar_blessing else "")
	hud.update_run(seconds, objective, notice, aim_mode)
	hud.update_build(run_skills, skill_damage, touch_controls or OS.has_feature("mobile"))
	var portal_open: bool = stage == Stage.PORTAL or queen != null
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
	match mastery:
		Mastery.WEAPON:
			return hero_data.weapon
		Mastery.SPECIALTY:
			return hero_data.specialty
	return "Не выбрана"


func _class_build() -> PackedStringArray:
	var lines: PackedStringArray = [
		"%s · %d/3" % [hero_data.weapon, weapon_rank],
		"%s · %d/3" % [hero_data.specialty, specialty_rank],
	]
	if mastery != Mastery.NONE:
		lines.append(Heroes.mastery_effect(hero, mastery))
	if fused:
		lines.append("Веер Тысячи Игл · дротики пробивают врагов")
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
	stage = Stage.WON if won else Stage.LOST
	menu = Menu.RESULT
	var record: RunHistory.Record = RunHistory.Record.new()
	record.won = won
	record.reason = reason
	record.hero = hero_data.name
	record.specialization = _specialization()
	record.elapsed = int(time + throne_time)
	record.reached = "Фаза %d из 3" % phase if queen != null else "До босса не дошли"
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
	if stage == Stage.GROVE or stage == Stage.PORTAL:
		spore_traps.draw(canvas, ground if ground.is_valid() else _project_position)
	for shot: Shot in shots:
		if shot.dart_effect:
			AttackEffects.draw_dart(canvas, shot.pos, shot.velocity, shot.age, shot.critical, shot.secondary, air)
	attack_effects.draw_impacts(canvas, ground, air)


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
	var size: Vector2 = Vector2(416.0, 8.0)
	canvas.draw_rect(Rect2(origin, size), INK)
	size.x *= clampf(queen.hp / queen.max_hp, 0.0, 1.0)
	var pulse: float = queen.heal_pulse_left / HEALER_PULSE_TIME
	canvas.draw_rect(Rect2(origin, size), DANGER.lerp(MINT, pulse))


func _draw_enemy_support(canvas: Node2D) -> void:
	for enemy: Enemy in enemies:
		var protected: bool = _is_protected(enemy)
		var pack_guard: bool = enemy.kind == Foe.CRAWLER and _crawler_in_pack(enemy)
		if not protected and not pack_guard and enemy.kind != Foe.GUARDIAN and enemy.kind != Foe.HEALER:
			continue
		var point: Vector2 = _project_position(enemy.pos)
		if pack_guard:
			var radius: float = point.distance_to(_project_position(enemy.pos + Vector2(enemy.radius + 6.0, 0.0)))
			canvas.draw_arc(point, radius, 0.0, TAU, 24, INK, 4.5, true)
			canvas.draw_arc(point, radius, 0.0, TAU, 24, CRAWLER_PACK_COLOR, 2.0, true)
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
		elif enemy.kind == Foe.HEALER and queen != null:
			var destination: Vector2 = _project_position(queen.pos)
			canvas.draw_line(point, destination, Color(MINT, 0.35), 2.0, true)
			if enemy.heal_pulse_left > 0.0:
				var progress: float = 1.0 - enemy.heal_pulse_left / HEALER_PULSE_TIME
				canvas.draw_circle(point.lerp(destination, progress), 5.0, MINT, true, -1.0, true)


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
