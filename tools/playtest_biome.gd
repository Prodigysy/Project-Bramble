extends SceneTree

const Game = preload("res://game/bramble_3d.gd")
const Base = preload("res://game/bramble.gd")
const Heroes = Base.Heroes
const Build = Base.ClassBuild
const Kind = Heroes.Kind
const Run = Game.WakeRun
const Map = Game.WakeMap
const Region = Map.Region
const Site = Map.Site
const Menu = Base.Menu
const Skill = Base.RunSkills.Kind
const STEP: float = 1.0 / 60.0
const MAX_TICKS: int = 60 * 720

var game: Game
var sample: int = 0
var kit: int = 1
var custom: Array[Skill] = []
var focus: int = -1
var target: int = 0
var count: int = 1
var tick: int = 0
var sprint: bool = false
var gait: float = 1.0
var path: PackedVector2Array = PackedVector2Array()
var destination: Vector2 = Vector2.INF
var records: Array[Dictionary] = []
var error: String = ""


func _initialize() -> void:
	if DisplayServer.get_name() != "headless" or not ProjectSettings.globalize_path("user://").contains("QA"):
		printerr("Use a headless QA copy with a separate user directory.")
		quit(2)
		return
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var hero_id: int = int(args[0]) if not args.is_empty() else -1
	sample = int(args[1]) if args.size() > 1 else 0
	kit = int(args[2]) if args.size() > 2 else 1
	target = int(args[3]) if args.size() > 3 else 0
	count = int(args[4]) if args.size() > 4 else 1
	if (hero_id != -1 and hero_id not in Kind.values()) or sample < 0 or kit not in [0, 1, 2] or target not in Region.values() or count < 1:
		printerr("Expected hero (-1 for all), sample, kit, preferred biome and biome count.")
		quit(2)
		return
	if args.size() > 5 and args[5] != "-":
		for value: String in args[5].split(","):
			if not Skill.has(value) or Skill[value] in custom:
				printerr("Unknown or duplicate skill " + value)
				quit(2)
				return
			custom.append(Skill[value] as Skill)
		if custom.size() != Base.RunSkills.SLOT_COUNT:
			printerr("Pass four distinct skill names.")
			quit(2)
			return
	if args.size() > 6:
		if not args[6].is_valid_int() or int(args[6]) not in [-1, 0, 1, 2]:
			printerr("Expected mastery rotation (-1) or focus (0, 1, 2).")
			quit(2)
			return
		focus = int(args[6])
	var errors: int = 0
	for hero: Kind in Kind.values():
		if hero_id >= 0 and hero != hero_id:
			continue
		await _play(hero)
		if not error.is_empty():
			errors += 1
		game.queue_free()
		await process_frame
		await process_frame
	quit(1 if errors > 0 else 0)


func _play(hero: Kind) -> void:
	error = ""
	records.clear()
	tick = 0
	gait = 1.0
	seed(5249 + sample)
	var folder: String = "user://probe-%d-%d/" % [hero, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var scene: PackedScene = load("res://game/bramble_3d.tscn") as PackedScene
	game = scene.instantiate() as Game
	game.game_audio.levels[0] = 0.0
	game.root_profile = Base.RootProfile.new(folder + "roots.cfg")
	game.refuge_progress.path = folder + "refuge.cfg"
	game.checkpoint = Game.WaterworksCheckpoint.new(folder + "save.cfg")
	root.add_child(game)
	game.run_history = Base.RunHistory.new(folder + "history.cfg")
	game.set_physics_process(false)
	game.rng.seed = 8844 + sample
	game.refuge_progress.unlock_biomes()
	game._show_refuge()
	game.auto_aim = true
	var seen: PackedInt32Array = PackedInt32Array()
	for completed: int in count:
		if game.menu != Menu.REFUGE:
			error = "Missing refuge"
			break
		game._choose(Base.HUD.REFUGE_BIOMES)
		if game.menu != Menu.WAKE_PATH or game.charting == null:
			error = "Missing atlas"
			break
		var journey: Game.Journey = game.charting
		var choices: PackedInt32Array = journey.options()
		var index: int = 1 if choices[0] in seen else 0
		if target in choices and target not in seen:
			index = choices.find(target)
		seen.append(choices[index])
		game._choose(index)
		if completed == 0:
			game._choose(game.hero_choices.find(hero))
			game._choose(sample % 5)
			game._choose((sample + 1) % 4)
			if custom.is_empty():
				game._choose(kit)
			else:
				game._choose(Game.Prep.MANUAL)
				for skill: Skill in custom:
					game._choose(skill)
				game._choose(Game.Prep.ACCEPT)
				if game.preparing == null or game.preparing.chosen != custom:
					error = "Incorrect skill selection"
					break
			game._choose(Game.Prep.ACCEPT)
		var secured: Vector2i = game.root_run.banked
		for leg: int in range(1, 4):
			for frame: int in 4:
				await process_frame
			if game.menu != Menu.NONE or game.wake == null or game.wake.map.leg != leg:
				error = "Incorrect entry at map %d" % leg
				break
			if game.root_run.banked != secured or game.wake.map.region != seen[-1]:
				error = "Early payout or incorrect biome"
				break
			await _leg()
			if game.hp <= 0.0 or not error.is_empty():
				break
		if game.hp <= 0.0 or not error.is_empty():
			break
		if game.journey.completed != completed + 1 or game.root_run.banked != game.root_run.earned:
			error = "Incorrect return"
			break
	if game.menu == Menu.REFUGE and error.is_empty():
		game._choose(Base.HUD.REFUGE_BIOMES)
		game._choose(Game.Prep.FINISH)
	if game.hp > 0.0 and error.is_empty() and game.stage != Base.Stage.WON:
		error = "Incomplete run"
	if game.hp <= 0.0 and (game.root_run.earned != game.root_run.banked or game.checkpoint.read() or game.root_profile.bonds.lost_region != seen[-1]):
		error = "Incorrect loss"
	print("PLAYTEST ", JSON.stringify({
		"hero": game.hero_data.name, "sample": sample, "kit": kit if custom.is_empty() else -1, "focus": focus, "areas": records,
		"fusion": Build.fusion_name(game.class_build.fusion), "skills": game.run_skills.equipped_text(),
		"damage": game.skill_damage, "level": game.level, "hp": game.hp, "max_hp": game.max_hp,
		"resin": game.root_profile.resin, "hearts": game.root_profile.hearts, "gifts": game.root_profile.bonds.gifts,
		"seconds": int(game.time), "cause": game.defeat_cause, "won": game.stage == Base.Stage.WON, "error": error,
	}))


func _itinerary(layout: Map) -> Array[Site]:
	var order: Array[Site] = []
	if layout.leg == 1:
		order.assign([Site.LOCK, Site.FOCUS])
	elif layout.leg == 2:
		var caches: Array[Site] = Run.Route.STASHES.duplicate()
		var at: Vector2 = game.player
		for i: int in 2:
			var nearest: Site = caches[0]
			for site: Site in caches:
				if at.distance_squared_to(layout.center(site)) < at.distance_squared_to(layout.center(nearest)):
					nearest = site
			order.append(nearest)
			caches.erase(nearest)
			at = layout.center(nearest)
		order.append(Site.WATCH)
	else:
		order.assign([Site.LOCK, Site.HALL])
		if layout.region == Region.HARBOR:
			var hall: Vector2 = layout.center(Site.HALL)
			order.append(Site.WEST if hall.distance_squared_to(layout.center(Site.WEST)) < hall.distance_squared_to(layout.center(Site.EAST)) else Site.EAST)
		elif layout.region == Region.ARCHIVE:
			order.append(Site.WEST)
		order.append_array([Site.FOCUS, Site.WATCH, Site.ARENA])
	return order


func _leg() -> void:
	var run: Run = game.wake
	var layout: Map = run.map
	var route: Run.Route = run.route
	var order: Array[Site] = _itinerary(layout)
	var initial: float = game.time
	var minimum: float = game.hp
	var hits: int = 0
	var boss: int = -1
	var before_boss: int = -1
	var idle: int = 0
	var progress: int = 0
	destination = Vector2.INF
	path.clear()
	for frame: int in MAX_TICKS:
		if game.hp <= 0.0 or game.menu in [Menu.RESULT, Menu.BIOME_TRAVEL, Menu.REFUGE]:
			break
		if game.menu == Menu.MASTERY:
			game._choose(focus if focus >= 0 else (game.level + 1) % 3)
		if game.menu == Menu.UPGRADE:
			game._choose(0)
		if game.menu == Menu.REPLACE_SKILL:
			game._choose(1)
		if game.menu == Menu.WAKE_RELIC:
			game._choose(0 if route.orbit_pending or layout.region == Region.ARCHIVE else 1)
		if order.is_empty():
			error = "Missing area objective"
			return
		var site: Site = order[0]
		var cleared: bool = site in route.cleared
		if site in route.complete or (site == Site.HALL and cleared and layout.region == Region.HARBOR):
			order.pop_front()
			idle = 0
			continue
		if cleared and route.nearest() == site and game.menu == Menu.NONE:
			var interact: InputEventKey = InputEventKey.new()
			interact.pressed = true
			interact.physical_keycode = KEY_E
			game._unhandled_input(interact)
			continue
		if run.chief != null and boss == -1:
			boss = int(game.time)
			before_boss = roundi(game.hp)
		var active: bool = site in route.visited and not cleared
		var enemy: Base.Enemy = _enemy(site, active) if not cleared else null
		if run.chief != null and not run.chief.alive():
			enemy = null
		var goal: Vector2 = layout.center(site) if site == Site.ARENA else layout.approach(site)
		if enemy != null:
			goal = enemy.pos
		tick += 1
		game.move_finger = 0
		game.touch_axis = _axis(goal, enemy != null)
		game.touch_dash = sprint
		var old_hp: float = game.hp
		await physics_frame
		game._physics_process(STEP)
		if game.hp < old_hp:
			hits += 1
			minimum = minf(minimum, game.hp)
		var current: int = route.cleared.size() + route.visited.size()
		idle = 0 if current > progress else idle + 1
		progress = current
		if idle > (14400 if boss >= 0 else 7800):
			break
	if game.hp > 0.0 and game.menu not in [Menu.BIOME_TRAVEL, Menu.REFUGE]:
		error = "Blocked at %s" % str(order)
	records.append({
		"region": Map.TITLES[layout.region], "map": layout.leg, "seed": layout.map_seed,
		"level": game.level, "hp": roundi(game.hp), "minimum": roundi(minimum), "hits": hits,
		"seconds": roundi(game.time - initial), "hp_at_boss": before_boss,
		"boss_seconds": int(game.time) - boss if boss >= 0 else 0,
	})


func _enemy(site: Site, active: bool) -> Base.Enemy:
	var nearest: Base.Enemy
	var best: float = INF
	for foe: Base.Enemy in game.enemies:
		var distance: float = game.player.distance_to(foe.pos)
		var unit: Run.Unit = game.wake.units.get(foe)
		if unit == null or unit.fading or (not active and distance > 495.0):
			continue
		if unit.site != site and distance > 866.0:
			continue
		if unit.chief:
			distance += 145.0
		if distance < best:
			best = distance
			nearest = foe
	return nearest


func _drive(goal: Vector2) -> Vector2:
	var here: Vector2 = game.player
	if here.distance_squared_to(goal) < 256.0:
		return Vector2.ZERO
	var layout: Map = game.wake.map
	if goal.distance_to(destination) > 49.0 or path.is_empty() or tick % 31 == 0:
		destination = goal
		path = layout.route(here, goal)
	while path.size() > 1 and (here.distance_to(path[0]) < 14.0 or layout.clear_path(here, path[1], 19.5)):
		path.remove_at(0)
	var next: Vector2 = path[0] if not path.is_empty() else goal
	if here.distance_to(next) < 6.0 and path.size() < 2:
		next = goal
	sprint = here.distance_to(next) > 377.0 and game.dash_cooldown <= 0.0
	return here.direction_to(next)


func _unsafe(pos: Vector2, mark: Run.Danger.Mark) -> bool:
	if mark.windup - mark.age >= 0.72 or not mark.contains(pos):
		return false
	if mark.damage <= 0.0:
		return mark.type == Run.Danger.Shape.LANE and mark.caster != null
	return not mark.fired or mark.lifetime > 0.38


func _axis(goal: Vector2, combat: bool) -> Vector2:
	sprint = false
	var here: Vector2 = game.player
	var run: Run = game.wake
	var urgent: bool = false
	var immediate: bool = false
	for mark: Run.Danger.Mark in run.danger.marks:
		if _unsafe(here, mark):
			urgent = true
			if mark.windup - mark.age < 0.41:
				immediate = true
	if not combat and not urgent:
		return _drive(goal)
	var best: float = INF
	var heading: Vector2 = Vector2.ZERO
	var close: bool = game.hero in [Kind.GARRUK, Kind.SWORDSMAN, Kind.ASSASSIN]
	var reach: float = 73.0 if close else 228.0
	var forward: Vector2 = here.direction_to(goal)
	var distance: float = here.distance_to(goal)
	if not urgent and (distance > reach + 212.0 or not run.map.clear_path(here, goal, 14.0)):
		var direction: Vector2 = _drive(goal)
		if not direction.is_zero_approx():
			return direction
	if close and not urgent and distance > 107.0:
		sprint = distance > 233.0 and game.dash_cooldown <= 0.0
		return forward
	if tick % 106 == 0:
		gait = -gait
	for index: int in 16:
		var dir: Vector2 = Vector2.from_angle(index * TAU / 16.0)
		var stop: Vector2 = here + dir * (81.0 if close and not urgent else 133.0)
		if not run.map.available(stop, 26.0) or not run.map.available(here.lerp(stop, 0.5), 22.0):
			continue
		var price: float = absf(stop.distance_to(goal) - reach) * 0.58 - (forward.orthogonal() * gait).dot(dir) * 79.0
		for mark: Run.Danger.Mark in run.danger.marks:
			if _unsafe(stop, mark):
				price += 1000.0
			if _unsafe(here.lerp(stop, 0.72), mark):
				price += 90.0
		for shot: Base.Shot in game.shots:
			if shot.hostile and stop.distance_to(shot.pos + shot.velocity * 0.42) < 40.0:
				price += 146.0
		if price < best:
			best = price
			heading = dir
	sprint = game.dash_cooldown <= 0.0 and (immediate or best > 300.0 or tick % 160 < 16)
	return _drive(goal) if heading.is_zero_approx() else heading
