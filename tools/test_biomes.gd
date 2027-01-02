extends SceneTree

const Journey = preload("res://game/biome_journey.gd")
const Layout = preload("res://game/biome_layout.gd")
const Map = preload("res://game/wake_map.gd")
const Route = preload("res://game/wake_route.gd")
const Site = Map.Site
const Haven = preload("res://game/biome_haven.gd")
const Lessons = preload("res://game/refuge_lessons.gd")
const Growth = Journey.Growth
const Training = preload("res://game/biome_training.gd")
const RootRun = preload("res://game/root_run.gd")
const Skills = RootRun.Skills
const Study = Haven.Profile.Study

var checked: int = 0
var failed: int = 0
var paths: int = 0
var world: Map


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var batches: int = clampi(int(args[0]), 1, 200) if not args.is_empty() else 2
	_growth()
	_studies()
	_training()
	_surplus()
	_leech()
	_homecoming()
	for sample: int in batches:
		_journey(92831 + sample * 4157)
		for area: int in Map.TITLES.size():
			for step: int in range(1, Journey.MAPS + 1):
				var roll: int = 1 + hash([sample, area, step]) % Journey.MAX_SEED
				world = Layout.new(area as Map.Region, roll, step)
				_layout()
	print("Maps %d   Routes %d   Checks %d   Failed %d" % [batches * 9, paths, checked, failed])
	quit(1 if failed > 0 else 0)


func _check(valid: bool, label: String) -> void:
	checked += 1
	if not valid:
		failed += 1
		var seed_id: int = world.map_seed if world != null else -1
		printerr("FAIL %s  seed %d" % [label, seed_id])


func _studies() -> void:
	var task: Study = Study.new()
	_check(not task.complete(Study.Kind.NONE, 0.0), "no study selected")
	for kind: Study.Kind in [Study.Kind.HARVEST, Study.Kind.SCOUT, Study.Kind.HUNT]:
		task = Study.new()
		task.kind = kind
		var deadline: float = Study.DEADLINES[kind]
		_check(not task.complete(Study.Kind.NONE, 1.0), "unrelated event")
		_check(task.complete(kind, deadline - 0.1) and not task.complete(kind, deadline - 0.05), "one study payout")
		task = Study.new()
		task.kind = kind
		_check(not task.complete(kind, deadline) and not task.complete(kind, deadline + 1.0), "expired study")


func _homecoming() -> void:
	var path: String = "user://probe-home-%s.cfg" % Crypto.new().generate_random_bytes(10).hex_encode()
	var altar: Haven.Profile = Haven.Profile.new(path)
	var roots: Haven.Roots = Haven.Roots.new()
	var home: Haven = Haven.new()
	var run: Journey = Journey.new()
	_check(altar.select_study(Study.Kind.SCOUT), "save study")
	roots.start(altar)
	run.start(94281)
	roots.reward("story", 25, 4)
	home.arrive(run, false)
	_check(home.store(roots, altar), "story deposit")
	run.choose(0)
	var first: int = run.region
	roots.reward("treasure", 34, 3)
	run.advance(true)
	run.advance()
	run.advance()
	home.arrive(run, false)
	altar.locked = true
	_check(not altar.select_study(Study.Kind.HUNT) and altar.study == Study.Kind.SCOUT, "locked study")
	_check(not home.store(roots, altar) and run.cargo == 4 and altar.resin == 25, "failed payout")
	altar.locked = false
	_check(home.store(roots, altar) and home.store(roots, altar), "retry")
	_check(altar.bonds.gifts[first] == 4 and altar.resin == 59 and run.cargo == 0, "paid once")
	var draft: Haven.Bonds = altar.edit_bonds()
	_check(not draft.offer(first) and not draft.learn(first, 2), "lesson order")
	for rank: int in range(1, 4):
		var beats: PackedFloat32Array = Lessons.figure(first, rank)
		_check(beats.size() >= Lessons.goal(rank) and draft.learn(first, rank), "lesson")
		if rank < 3:
			_check(draft.offer(first), "gift")
	_check(draft.gifts[first] == 0 and not draft.offer(first) and altar.save_bonds(draft), "gift cost")
	roots.prepare(altar)
	_check(roots.step == first and roots.lesson == 3 and roots.inspired, "buff")
	run.choose(1)
	run.advance()
	roots.reward("lost", 33, 2)
	home.lose(run, roots, altar, 851)
	var again: Haven.Profile = Haven.Profile.new(path)
	again.load_state()
	_check(again.study == Study.Kind.SCOUT, "study survives lesson, payout and loss")
	_check(again.resin == 59 and again.hearts == 7 and roots.banked == roots.earned and run.cargo == 0, "loss")
	_check(again.bonds.active == first and not again.bonds.inspired, "once per departure")
	var rematch: Journey = Haven.new().prepare(702, again.bonds)
	_check(run.region not in rematch.options() and rematch.run_seed == 851, "new itinerary")
	_check(DirAccess.remove_absolute(path) == OK, "cleanup test profile")


func _journey(roll: int) -> void:
	world = null
	var run: Journey = Journey.new()
	run.start(roll)
	for region: int in Map.TITLES.size():
		var alternate: Journey = Journey.new()
		alternate.start(roll, region)
		_check(region not in alternate.options() and alternate.options().size() == 2, "death reroll")
	var level: int = Growth.LEVEL_CAP
	for completed: int in 28:
		var choices: PackedInt32Array = run.options()
		_check(choices.size() == 2 and choices[0] != choices[1] and run.region not in choices, "choice")
		_check(run.completed == completed and run.crossroads, "crossroads")
		run.choose(completed % 2)
		for step: int in range(1, 4):
			var depth: int = completed * 3 + step
			_check(run.depth() == depth and run.leg == step and not run.crossroads, "depth")
			level = mini(99, level + (2 if depth <= 9 else 1))
			_check(run.level_limit() == level, "XP cap")
			var copy: Journey = Journey.new()
			_check(copy.restore(run.snapshot(), run.region, level), "restore")
			_check(copy.map_seed() == run.map_seed() and copy.options() == run.options(), "stable map")
			_check(copy.cargo == run.cargo and run.cargo == step - 1, "carried gifts")
			var inflated: Dictionary = run.snapshot()
			inflated.cargo = step * 2
			_check(not copy.restore(inflated, run.region, level), "invalid cargo")
			run.advance()
		_check(run.cargo == 3, "three gifts")
		run.cargo = 0
	var broken: Dictionary = run.snapshot()
	broken.leg = 0
	_check(not run.restore(broken, run.region, level), "invalid leg")


func _path(start: Vector2, dest: Site) -> void:
	var target: Vector2 = world.approach(dest)
	var route: PackedVector2Array = world.route(start, target)
	paths += 1
	_check(world.available(target) and not route.is_empty() and route[-1].distance_to(target) < 1.0, "route to " + Map.Site.keys()[dest])


func _layout() -> void:
	_check(world.available(world.spawn, 35.0), "spawn")
	_check(not world.unlocked(Site.ARENA), "premature arena")
	world.rebuild()
	_path(world.spawn, Site.LOCK)
	for district: Map.District in world.districts:
		_check(not Geometry2D.triangulate_polygon(district.rim).is_empty(), "shore")
		for vertex: Vector2 in district.rim:
			_check(Map.BOUNDS.has_point(vertex), "vertex")
	for road: Map.Road in world.roads:
		_check(world.districts[road.start].contains(road.path[0], 76.0), "bridge start")
		_check(world.districts[road.finish].contains(road.path[-1], 76.0), "bridge end")
	world.started = true
	world.rebuild()
	_path(world.approach(Site.LOCK), Site.HALL)
	if world.leg == 3:
		if world.region == Map.Region.KILNS:
			world.direct = true
		else:
			world.first = true
		world.rebuild()
		_path(world.approach(Site.HALL), Site.FOCUS)
		world.first = false
		world.direct = false
		world.second = true
		if world.region == Map.Region.KILNS:
			world.first = true
		world.rebuild()
		_path(world.approach(Site.HALL), Site.FOCUS)
	world.first = true
	world.second = true
	world.rebuild()
	if world.leg == 2:
		for stash: Site in Route.STASHES:
			_path(world.spawn, stash)
	world.final_open = true
	world.rebuild()
	_path(world.spawn, Site.WATCH)
	_check(not world.unlocked(Site.ARENA), "locked final bridge")
	world.vigil = true
	world.rebuild()
	for i: int in world.places.size():
		var site: Site = i as Site
		_check(world.ground(world.features[i], 34.0) == world.places[i].land, "landmark")
		_path(world.spawn, site)
	world.sealed = true
	world.rebuild()
	_check(world.available(world.center(Site.ARENA), 112.0), "boss spawn")
	_path(world.center(Site.ARENA), Site.ARENA)


func _growth() -> void:
	var total: int = 0
	for level: int in range(1, Growth.GROVE_LIMIT):
		var needed: int = Growth.chapter_goal(level, Growth.GROVE_LIMIT)
		_check(needed > 0 and needed >= Growth.goal(level - 1), "grove costs")
		_check(Growth.chapter_goal(level, Growth.WATERWORKS_LIMIT) <= Growth.goal(Growth.GROVE_LIMIT), "catch up in canals")
		total += needed
	_check(total == 1130, "grove XP budget")
	for chapter: int in [Growth.GROVE_LIMIT, Growth.WATERWORKS_LIMIT, Growth.LEVEL_CAP]:
		_check(Growth.chapter_goal(chapter, chapter) == 0, "chapter cap")
		_check(Growth.slots(chapter) == 2 + int(chapter > 12) + int(chapter > 16), "skill slots")
	_check(Growth.rank_limit(12) == 2 and Growth.rank_limit(13) == 3, "awakened skills")
	var path: Journey = Journey.new()
	path.start(4567)
	path.choose(0)
	for n: int in range(Growth.BIOME_CAP - Growth.LEVEL_CAP):
		path.ranks.fill(n)
		var tier: int = int(n >= 3) + int(n >= 7) + int(n >= 12)
		for index: int in Journey.MASTERIES.size():
			_check(path.grade(index) == tier, "trait grade")
			_check(path.percent(index, 1) > path.percent(index) and path.modifier(index, 1) != path.modifier(index), "visible mastery change")
		_check(Growth.biome_goal(Growth.LEVEL_CAP + n) > 0, "biome XP budget")
	_check(Growth.biome_goal(Growth.BIOME_CAP) == 0 and path.armor(79) < 1 and path.tempo(79) < 1, "late limits")
	path.completed = 23
	_check(path.depth() == Growth.LAST_GROWTH_MAP and path.level_limit() == Growth.BIOME_CAP, "last growth map")
	var life: float = path.life_scale()
	var danger: float = path.danger_scale()
	path.completed = 100
	_check(is_equal_approx(path.life_scale(), life) and is_equal_approx(path.danger_scale(), danger), "plateau")


func _surplus() -> void:
	var run: RootRun = RootRun.new()
	run.collect_surplus(12, 12, 1000)
	_check(run.earned == Vector2i.ZERO, "no surplus outside a run")
	run.id = "surplus"
	for map_id: int in [12, 16, 20, 21, 22, 89, 90, 91]:
		var limit: int = map_id if map_id <= 20 else Growth.biome_limit(map_id - 20)
		var cost: int = Growth.resin_cost(limit)
		var maximum: int = Growth.resin_limit(limit)
		var before: Vector2i = run.earned
		run.collect_surplus(map_id, limit, cost - 1)
		_check(run.overflow == cost - 1 and run.earned == before, "partial surplus")
		var saved: RootRun = RootRun.new()
		saved.restore(run.snapshot(), run.id)
		saved.collect_surplus(map_id, limit, 1)
		_check(saved.earned == before + Vector2i.RIGHT, "saved surplus")
		saved.collect_surplus(map_id, limit, cost * 10)
		run.restore(saved.snapshot(), saved.id)
		run.collect_surplus(map_id, limit, cost)
		_check(run.earned == before + Vector2i(maximum, 0), "surplus once per map")
		if map_id == 20:
			run.banked = run.earned
	var bank: Vector2i = run.banked
	var cargo: Vector2i = run.earned - bank
	_check(run.forfeit() == cargo and run.earned == bank, "risk only unbanked surplus")
	var legacy: Dictionary = run.snapshot()
	legacy.erase("overflow_map")
	legacy.erase("overflow")
	var restored: RootRun = RootRun.new()
	restored.restore(legacy, run.id)
	_check(restored.overflow == 0 and restored.earned == bank, "legacy chest")


func _leech() -> void:
	var skills: Skills = Skills.new()
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 749837
	var offers: int = 0
	for attempt: int in 2000:
		if Skills.Kind.LEECH in skills.candidates(dice, 2):
			offers += 1
	_check(offers >= 200 and offers <= 400, "leech offer rate")
	for rank: int in range(1, 4):
		skills.set_level(13)
		_check(skills.select(Skills.Kind.LEECH), "leech rank")
		skills.tick(1.0)
		_check(is_equal_approx(skills.leech(10.0), 10.0 * Skills.LEECH_RATES[rank]), "leech ratio")
		skills.tick(1.0)
		var full: float = skills.leech(10000.0)
		_check(is_equal_approx(full, Skills.LEECH_LIMITS[rank]) and is_zero_approx(skills.leech(10000.0)), "leech burst cap")
		skills.tick(0.5)
		_check(is_equal_approx(skills.leech(10000.0), full * 0.5), "leech recovery")


func _training() -> void:
	var route: Journey = Journey.new()
	route.start(2395)
	for completed: int in [0, 1, 2, 3, 5, 6, 12, 27]:
		route.completed = completed
		var stage: int = int(completed >= 1) + int(completed >= 3) + int(completed >= 6)
		_check(route.pressure() == stage, "late patterns")
	for points: int in range(Growth.BIOME_CAP - Growth.LEVEL_CAP + 1):
		route.ranks = PackedInt32Array([points, 0, 0])
		var plan: Training = Training.new(route)
		_check(not plan.ready() and plan.available() == 0, "unchanged allocation")
		plan.change(2)
		plan.change(Training.DECREASE + 2)
		_check(plan.preview.ranks == route.ranks, "empty point guard")
		plan.change(Training.CLEAR)
		_check(not plan.ready() and plan.available() == points, "reclaim points")
		for threshold: int in [3, 7, 12, Growth.BIOME_CAP - Growth.LEVEL_CAP]:
			plan.change(Training.ADVANCE + 1)
			_check(plan.preview.ranks[1] == mini(points, threshold), "next trait")
			_check(plan.preview.allocated() + plan.available() == points, "fixed budget")
		_check(plan.ready() == (points > 0) and route.ranks[0] == points, "uncommitted preview")
		for step: int in points:
			plan.change(Training.DECREASE + 1)
			plan.change(0)
		_check(not plan.ready() and plan.preview.ranks == route.ranks, "original allocation")
