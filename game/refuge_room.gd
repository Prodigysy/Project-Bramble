extends Node3D

const World = preload("res://game/refuge_world.gd")
const Furnishings = preload("res://game/refuge_furnishings.gd")
const RefugeDancers = preload("res://game/refuge_dancers.gd")
const Heroes = preload("res://game/heroes.gd")
const GarrukVisual = preload("res://game/garruk_3d_visual.gd")
const HeroVisual = preload("res://game/quaternius_hero_visual.gd")
const CLIPS: Dictionary[String, String] = {"female_idle": "idle", "female_run": "run", "female_punch": "throw", "female_runningjump": "dash", "female_death": "death"}
const CELL: float = 0.48
const PLAYER_RADIUS: float = 0.31
const SPEED: float = 4.65
const SPOTS: Dictionary[int, Vector2] = {
	Station.MAP: Vector2(5.18, 16.23),
	Station.DOOR: Vector2(3.20, 19.25),
	Station.BENCH: Vector2(4.0, 6.61),
	Station.ALTAR: Vector2(15.15, 7.72),
	Station.DANCERS: Vector2(24.68, 11.62),
}
const CAPTIONS: Dictionary[int, String] = {
	Station.MAP: "Карта выхода",
	Station.DOOR: "Выйти в Рощу",
	Station.BENCH: "Верстак Миры",
	Station.ALTAR: "Алтарь Корней",
	Station.DANCERS: "Танцовщицы",
}

enum Station { NONE, MAP, DOOR, BENCH, ALTAR, DANCERS }

var world: World = World.new()
var furnishings: Furnishings = Furnishings.new()
var dancers: RefugeDancers = RefugeDancers.new()
var camera: Camera3D = Camera3D.new()
var player: CharacterBody3D = CharacterBody3D.new()
var avatar: Node3D = Node3D.new()
var garruk: GarrukVisual
var female: HeroVisual
var hero: Heroes.Kind = Heroes.Kind.MIRA
var first_visit: bool = true
var navigation: AStarGrid2D = AStarGrid2D.new()
var route: PackedVector2Array = PackedVector2Array()
var route_cursor: int = 0
var station: Station = Station.NONE


func _ready() -> void:
	world.name = "WingAboveTheCanal"
	add_child(world)
	furnishings.build(world)
	_build_pathfind()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 27.8
	camera.position = Vector3(15.80, 29.0, 44.6)
	add_child(camera)
	camera.look_at(Vector3(15.18, 0.0, 9.91))
	camera.make_current()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.position = World.SPAWN
	player.name = "RefugeGuest"
	add_child(player)
	var capsule: CollisionShape3D = CollisionShape3D.new()
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = PLAYER_RADIUS
	body.height = 1.42
	capsule.position.y = 0.70
	capsule.shape = body
	player.add_child(capsule)
	player.add_child(avatar)
	dancers.position = world.point(World.DANCE, 0.012)
	add_child(dancers)


func visit(as_hero: Heroes.Kind, found: bool, traced: bool, arriving: bool) -> void:
	if first_visit or hero != as_hero:
		_make_hero(as_hero)
		hero = as_hero
		first_visit = false
		arriving = true
	if arriving:
		player.position = World.SPAWN
		avatar.rotation.y = PI
	furnishings.set_evidence(found, traced)
	if dancers.dancer_index == -1:
		dancers.select_dancer.call_deferred(0)
	reset_route()
	_update_station()


func _make_hero(kind: Heroes.Kind) -> void:
	for node: Node in avatar.get_children():
		avatar.remove_child(node)
		node.queue_free()
	garruk = null
	female = null
	if kind == Heroes.Kind.GARRUK:
		garruk = GarrukVisual.new()
		avatar.add_child(garruk)
	else:
		female = HeroVisual.new()
		avatar.add_child(female)
		var path: String = "res://art/heroes/mira/mira.glb" if kind == Heroes.Kind.MIRA else "res://art/heroes/vesper/vesper.glb"
		if not female.load_model(path, CLIPS, 0.81):
			var backup: String = "res://art/prototype/quaternius-women/Mira.glb" if kind == Heroes.Kind.MIRA else "res://art/prototype/quaternius-women/Vesper.glb"
			female.load_model(backup)


func step(heading: Vector2, delta: float) -> void:
	var before: Vector3 = player.position
	var speed: float = SPEED
	if not heading.is_zero_approx():
		reset_route()
	elif route_cursor < route.size():
		var here: Vector2 = Vector2(before.x, before.z)
		while route_cursor < route.size() and here.distance_squared_to(route[route_cursor]) < 0.0081:
			route_cursor += 1
		if route_cursor < route.size():
			var next_point: Vector2 = route[route_cursor]
			heading = here.direction_to(next_point)
			speed = minf(SPEED, here.distance_to(next_point) / delta)
	player.velocity = Vector3(heading.x, 0.0, heading.y) * speed
	player.move_and_slide()
	if not world.on_floor(Vector2(player.position.x, player.position.z), 0.025):
		player.position = before
	var moving: bool = player.position.distance_squared_to(before) > 0.00002
	if moving:
		avatar.rotation.y = rotate_toward(avatar.rotation.y, atan2(heading.x, heading.y), delta * 14.0)
	if female != null and female.animator != null:
		female.sync_pose(moving, false, false, false)
	if garruk != null:
		garruk.sync_pose(moving, false, false, false)
	furnishings.update_door(player.position, delta)
	_update_station()


func _update_station() -> void:
	var closest: float = 2.0 * 2.0
	var now: Station = Station.NONE
	var here: Vector2 = Vector2(player.position.x, player.position.z)
	for id: int in SPOTS:
		var at: Vector2 = SPOTS[id]
		if here.distance_squared_to(at) <= closest:
			closest = here.distance_squared_to(at)
			now = id as Station
	station = now


func marker(id: Station) -> Vector2:
	var at: Vector2 = SPOTS[id]
	return camera.unproject_position(world.point(at, 0.65))


func request_route(screen_point: Vector2) -> void:
	var origin: Vector3 = camera.project_ray_origin(screen_point)
	var ray: Vector3 = camera.project_ray_normal(screen_point)
	var ground: Vector3 = origin - ray * (origin.y / ray.y)
	var target: Vector2 = Vector2(ground.x, ground.z)
	for id: int in SPOTS:
		if marker(id as Station).distance_squared_to(screen_point) <= 23.0 * 23.0:
			target = SPOTS[id]
			break
	var from: Vector2i = _near_cell(Vector2(player.position.x, player.position.z))
	var to: Vector2i = _near_cell(target)
	if from.x < 0 or to.x < 0:
		return
	route = navigation.get_point_path(from, to)
	route_cursor = 0


func reset_route() -> void:
	if not route.is_empty():
		route.clear()
	route_cursor = 0


func _build_pathfind() -> void:
	navigation.region = Rect2i(0, 0, 64, 49)
	navigation.cell_size = Vector2.ONE * CELL
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for z: int in navigation.region.size.y:
		for x: int in navigation.region.size.x:
			var id: Vector2i = Vector2i(x, z)
			var here: Vector2 = navigation.get_point_position(id)
			var blocked: bool = not world.on_floor(here)
			for area: Rect2 in world.walk_obstacles:
				if area.grow(PLAYER_RADIUS + 0.11).has_point(here):
					blocked = true
					break
			navigation.set_point_solid(id, blocked)


func _near_cell(at: Vector2) -> Vector2i:
	var center: Vector2i = Vector2i((at / CELL).round())
	var best: Vector2i = Vector2i(-1, -1)
	var nearest: float = 1.78
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			var option: Vector2i = center + Vector2i(x, y)
			if not navigation.region.has_point(option) or navigation.is_point_solid(option):
				continue
			var distance: float = at.distance_squared_to(navigation.get_point_position(option))
			if distance < nearest:
				nearest = distance
				best = option
	return best
