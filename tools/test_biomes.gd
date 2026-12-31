extends SceneTree

const Journey = preload("res://game/biome_journey.gd")
const Layout = preload("res://game/biome_layout.gd")
const Map = preload("res://game/wake_map.gd")
const Route = preload("res://game/wake_route.gd")
const Site = Map.Site
const Growth = Journey.Growth

var checked: int = 0
var failed: int = 0
var paths: int = 0
var world: Map


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var batches: int = clampi(int(args[0]), 1, 200) if not args.is_empty() else 2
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


func _journey(roll: int) -> void:
	world = null
	var run: Journey = Journey.new()
	run.start(roll)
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
			run.advance()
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
